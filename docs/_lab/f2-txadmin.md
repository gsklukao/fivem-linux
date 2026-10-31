# F2 — txAdmin embutido (painel LAN/tailnet) e operação diária

**Data:** 31/10/2026
**Host:** servidor de teste — Ubuntu 26.04 LTS
**Artefato:** FXServer **35245** (`current` → `artifacts/35245`) — *atualizado
para **38055** na F2b, ver [`f2b-artifact-38055.md`](f2b-artifact-38055.md)*
**txAdmin:** **v8.1.1** (embutido no artefato, em
`citizen/system_resources/monitor`)
**Objetivo da fase:** sair do console por SSH e passar a administrar pelo
painel web, **sem publicar nada na WAN**.

---

## 1. O que é o txAdmin "embutido"

O txAdmin **não é um daemon separado**. Ele é um *resource* do sistema
(`monitor`) que vem dentro do próprio artefato:

```text
/opt/fivem/current/alpine/opt/cfx-server/citizen/system_resources/monitor
└── core/index.js   -> txAdmin v8.1.1 (bundle minificado)
```

O `run.sh` do artefato inicia o `FXServer`; esse processo carrega o resource
`monitor`, e **o txAdmin é quem dá o spawn no processo de jogo** (servidor
filho). Ou seja, a árvore de processos fica assim:

```text
systemd (fivem.service)
└── ld-musl ... FXServer            <- PID principal (txAdmin/monitor) :40120
    └── ld-musl ... FXServer        <- servidor de jogo              :30120
```

Há **dois modos** de operação, e a diferença é uma única flag:

| Modo | Como inicia | O que acontece |
|---|---|---|
| Clássico | `run.sh +exec server.cfg` | sobe direto o servidor de jogo; **sem painel** |
| Monitor (txAdmin) | `run.sh` **sem** `+exec` | sobe o txAdmin na `40120`; o painel sobe o jogo com o `server.cfg` |

**Decisão da fase:** modo **monitor**. O systemd continua dono do processo
(sandbox, cgroup, restart), e o dia a dia passa a ser pelo navegador.

---

## 2. Configuração aplicada

### 2.1 Unit (`/etc/systemd/system/fivem.service`)

Três mudanças em relação à F1:

```ini
# 1) dados do txAdmin (admins, bans, logs) dentro do server-data
Environment=TXHOST_DATA_PATH=/opt/fivem/server-data/txData

# 2) SEM "+exec server.cfg": é isso que liga o modo monitor/painel
ExecStart=/bin/sh -c 'exec 0<>/run/fivem/stdin; exec /opt/fivem/current/run.sh'

# 3) desligamento: SIGINT só no processo principal
KillMode=mixed
KillSignal=SIGINT
TimeoutStopSec=90
```

Por que `TXHOST_DATA_PATH`: o default do txAdmin é `<pasta do artefato>/txData`,
que fica **somente leitura** (`ProtectSystem=strict`) → o painel não consegue
gravar config/admins. Com a env, tudo vai para `server-data/txData` (que já está
em `ReadWritePaths`).

### 2.2 Primeiro acesso (feito pelo dono)

1. `systemctl daemon-reload && systemctl start fivem`
2. O painel subiu em `0.0.0.0:40120` e mostrou um **PIN** de 4 dígitos no log.
3. Configuração inicial: link de conta **Cfx.re**, criação do admin
   (`admin`), escolha **Existing Server Data** →
   `dataPath = /opt/fivem/server-data/`.
4. Nome do projeto definido no painel: `Recon-D_Virus`.

Evidência (`txData/default/logs/admin.log`):

```text
[16:01:42][admin] created admins file
[16:04:14][admin] Config changes: general.serverName, server.dataPath
[16:08:29][admin] logged in from 10.0.0.2 via password auth
[16:09:47][admin] logged in from 10.0.0.2 via cfxre auth
[16:10:40][admin] Added whitelist approval for fivem:1000000.
```

Config resultante (`txData/default/config.json`) — o txAdmin só grava o que
difere do default:

```json
{
  "version": 2,
  "general": { "serverName": "Recon-D_Virus" },
  "server": { "dataPath": "/opt/fivem/server-data/" }
}
```

O **PIN deixa de existir** depois que a conta de admin é criada.

### 2.3 O `server.cfg` continua sendo o nosso

Detalhe importante para as próximas fases: no modo monitor, o txAdmin inicia o
jogo com (`/proc/<pid>/cmdline` do filho):

```text
... FXServer +set citizen_dir ... +set onesync on +set txAdmin-version 8.1.1
    +set txAdminServerMode true +exec server.cfg
```

Ou seja: **o `server.cfg` do `server-data` é o que vale**. O painel adiciona
convars próprias (`txAdmin-*`, `sv_appearAllowlisted`, `sv_allowlistInstructions`),
mas `ensure`, `endpoint_*`, `sv_maxclients` etc. vêm do nosso arquivo. Portanto
o ciclo `fivem edit` + `fivem restart` (ou o editor/restart do painel) continua
sendo o caminho para mudar configuração.

### 2.4 Firewall

A regra da F1b já estava correta — `40120/tcp` **somente** `lan1` + `tailscale0`
com contador:

```nft
iifname { "lan1", "tailscale0" } tcp dport 40120 counter accept
```

Foi só removida uma linha comentada órfã (`#	tcp dport 40120 accept`) que
sobrou no bloco do Tailscale. Backup antes da mudança:
`backups/nftables.conf.f2-20261031-162437`.

Nada de WAN: as regras de publicação continuam **comentadas**.

---

## 3. Operação no dia a dia (modo txAdmin)

| Ação | Como |
|---|---|
| Painel | `http://192.168.1.1:40120` (LAN) ou `http://100.64.0.10:40120` (tailnet) |
| Status rápido | `fivem` |
| Parar / iniciar / reiniciar | `fivem stop` / `start` / `restart` |
| Log do serviço | `fivem log -f` |
| Console do jogo | **console do painel** (aba Console) |
| Recuperação (painel fora) | `fivem console` → fala com o **monitor**, não com o jogo |
| Editar config | `fivem edit` (ou editor do painel) + restart |
| Quem está online | painel → Players, ou `fivem players` |

**Limitação assumida:** `fivem send` e `fivem say` **não funcionam** neste modo.
O FIFO de stdin agora vai para o **monitor**; o servidor de jogo recebe
comandos pelo pipe privado do txAdmin. O script `fivem` detecta isso
(`require_classic`) e avisa em vez de falhar silenciosamente. Consequência
prática: `say`/`ensure`/`refresh` vão pelo console do painel.

---

## 4. Erros e correções

### 4.1 `FATAL ERROR: E1005` — `citizen_root convar not set`

- **Sintoma:** ao subir com `+exec server.cfg` na `ExecStart`, o txAdmin
  abortava e o serviço entrava em `core-dump`:
  ```text
  -------------------- FATAL ERROR: E1005 --------------------
  citizen_root convar not set
  Convar: undefined
  ```
- **Causa:** o modo monitor só funciona quando o processo **não** recebe
  `+exec`; é o `run.sh` do artefato que define `citizen_dir`/`citizen_root` e
  entra em modo monitor. Passando `+exec`, o FXServer tenta subir "clássico"
  com o resource `monitor` carregado, sem as convars que ele exige.
- **Correção:** remover `+exec server.cfg` da unit (o cfg passa a ser aplicado
  pelo txAdmin, que já chama `+exec server.cfg` no filho).
- **Status:** corrigido.

### 4.2 SIGSEGV + `Botan::System_Error: System_RNG read failed error code 9` no stop

- **Sintoma:** `systemctl stop fivem` → o filho sai com `SIGSEGV`, e o journal
  registra `Main process exited, code=dumped, status=11/SEGV` /
  `Failed with result 'core-dump'`.
- **Causa:** com o `KillMode` padrão, o systemd manda `SIGINT` para **todos os
  processos do cgroup** ao mesmo tempo. O processo do jogo recebe Ctrl+C *e*
  tem os arquivos/socket fechados durante o shutdown, e o RNG do Botan (usado
  no TLS) falha com `EBADF` (`error code 9`) → exceção não tratada → crash.
- **Correção:** `KillMode=mixed` — o `SIGINT` vai **só** para o monitor, que
  envia `quit` ao filho e espera ele salvar e sair.
- **Resultado observado:** o desligamento agora é orquestrado pelo txAdmin:
  ```text
  [tx:Manager] Got SIGINT, shutting down...
  [citizen-server-main] -> Quitting: host shutting down
  [tx:FXProc][<pid>] FXServer Exited (SIGSEGV).
  ```
  O jogo ainda imprime `SIGSEGV` **na saída** e o systemd marca `code=dumped`.
  Isso é comportamento do artefato 35245 (bug conhecido de shutdown do
  CitizenFX/txAdmin no Linux), **não** perda de dados: o `Quitting: host
  shutting down` aparece antes, ou seja, o servidor já salvou e fechou. O
  serviço não reinicia porque o stop foi pedido.
- **Não aplicado de propósito:** `SuccessExitStatus=SEGV` esconderia o aviso.
  Preferimos deixar visível até testar um artefato mais novo.
- **Status:** mitigado (desligamento limpo do ponto de vista de dados); crash
  de saída documentado como upstream.

### 4.3 `Argument count mismatch (passed 1, wanted 2)` (2× por boot)

- **Sintoma:** duas linhas iguais em todo boot, uma antes de "Scanning
  resources" e outra logo depois de "Started resource monitor".
- **Causa:** o txAdmin monta a lista de convars de allowlist e, com a allowlist
  **desabilitada**, envia `sets sv_allowlistInstructions ""` (valor **vazio**).
  Na linha de comando o valor vazio desaparece e o engine recebe o comando com
  1 argumento só; o mesmo acontece no envio em runtime (por isso 2 ocorrências).
- **Correção:** nenhuma necessária — é cosmético e não afeta boot, allowlist
  (que está desligada) nem o jogo. Se a allowlist for ativada com uma mensagem
  de rejeição preenchida, o valor deixa de ser vazio.
- **Status:** documentado (upstream v8.1.1).

### 4.4 `ProcSubset=pid` → `/proc/uptime` indisponível

- **Sintoma:** `[pidusage] We couldn't find uptime from /proc/uptime` a cada
  60 s.
- **Causa:** `ProcSubset=pid` esconde `/proc/uptime` do processo; o txAdmin usa
  para calcular CPU/RAM.
- **Correção:** remover `ProcSubset=pid` e manter `ProtectProc=invisible` (que
  já esconde os `/proc/<pid>` dos outros usuários).
- **Status:** corrigido.

### 4.5 Painel em `0.0.0.0` (e não em um IP só)

- **Sintoma/risco:** `TXHOST_INTERFACE` default é `0.0.0.0`.
- **Decisão:** **manter**. Amarrar em `192.168.1.1` quebraria o acesso pela
  tailnet; amarrar em `100.64.0.10` quebraria a LAN. Quem restringe é o
  firewall (`lan1` + `tailscale0`), e a WAN continua fechada.
- **Status:** aceito.

### 4.6 txAdmin 8.1.1 desatualizado (8.1.2 disponível)

- **Sintoma:** `[tx:UpdateChecker] This version of txAdmin is outdated. A patch
  (bug fix) update is available`.
- **Causa:** o txAdmin **embutido não se auto-atualiza**; a versão vem do
  artefato.
- **Correção:** só atualizando o artefato (novo build > 35245) — decisão
  adiada para a F3/F4, porque troca também a versão de jogo suportada e exige
  novo ciclo de teste.
- **Status:** pendente (decisão).

### 4.7 `SVG` do teste isolado (systemd-run) também dava SEGV

- **Sintoma:** no teste com `systemd-run` o stop terminava em
  `status=11/SEGV`.
- **Causa:** o teste não herdava `KillMode=mixed`, então reproduzia exatamente
  o problema 4.2 — serviu de prova de que a causa era o sinal no cgroup
  inteiro.
- **Status:** encerrado (era o mesmo bug).

### 4.8 `This server has bans or whitelisting enabled ... but you have none` (join recusado)

- **Sintoma:** ao conectar pela LAN, o cliente é recusado com:
  ```text
  [txAdmin] This server has bans or whitelisting enabled, which requires every
  player to have at least one identifier, but you have none.
  If you own this server, make sure sv_lan is disabled in your server.cfg.
  ```
- **Causa:** com `sv_lan true`, o cliente FiveM **não envia identifiers**
  (privacidade do modo LAN). O txAdmin (com `txAdmin-checkPlayerJoin`) faz
  `GetPlayerIdentifiers(player)` e exige `#playerIds > 1`; sem identifiers ele
  recusa **qualquer** jogador, inclusive admin. Código:
  `monitor/resource/sv_main.lua` → `handleConnections`.
- **Correção:** `set sv_lan false` no `server.cfg` + restart.
  ```bash
  fivem edit      # troca set sv_lan true -> false
  fivem restart
  curl -s http://127.0.0.1:30120/info.json | jq .vars.sv_lan   # false
  ```
- **Por que isso não publica o servidor:** `sv_lan` só controla listagem/coleta
  de identifiers; quem barra a internet é o **firewall**. `30120` continua
  liberado apenas em `lan1`/`tailscale0` e as regras de WAN seguem comentadas.
  O heartbeat do master list continua falhando (aviso 2.13) — esperado.
- **Status:** corrigido (F2b, no join de teste).

---

## 5. Fechamento da F2

| Entrega | Status |
|---|---|
| txAdmin embutido (v8.1.1) subindo com o serviço | ✅ |
| `TXHOST_DATA_PATH` fora do artefato (gravável) | ✅ |
| Conta de admin criada + login Cfx.re | ✅ |
| `dataPath` apontando para `/opt/fivem/server-data/` | ✅ |
| Autostart: painel sobe o jogo (`30120` TCP+UDP) | ✅ |
| Painel acessível só por LAN/tailnet (`40120/tcp`) | ✅ |
| WAN | ✅ fechada |
| `KillMode=mixed` (stop orquestrado pelo txAdmin) | ✅ |
| `fivem send/say` bloqueados com aviso claro | ✅ |
| Templates sincronizados (`fivem.service`, `fivem`, `nftables.conf`) | ✅ |
| Erros 4.1–4.8 documentados | ✅ |

**Pendências herdadas:**

- Na F5: **backup do `txData`** (admins, bans, logs) junto com o dump do banco.
  Hoje `fivem`/restic ainda não cobrem o `txData`.
- Medir CPU/tick com jogadores reais antes de subir slots.
- `sv_licenseKeyToken` aparece no `info.json` — nunca publicar esse JSON.

---

## 6. Próxima fase

**F3 — publicação na WAN:** só com aprovação explícita. O `sv_lan false` já foi
feito no join de teste (F2b); falta configurar os metadados no Cfx Portal,
descomentar as duas regras de `30120` em `wan0` e fazer o teste de entrada
externo. Nada disso foi feito.

**Alternativa recomendada (F4 antes da F3):** montar MariaDB 11.8 + Qbox +
`ox_lib`/`oxmysql`/`ox_inventory`/`ox_target` ainda em LAN. O servidor só fica
interessante para o público quando tem framework e recursos; publicar um
vanilla na WAN não gera valor e só aumenta a exposição.
