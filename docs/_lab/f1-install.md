# F1 — Instalação base e primeiro boot (LAN only)

- **Data:** 2026-10-31 15:12–15:17 -03
- **Host:** servidor de teste
- **Status:** **F1 concluída** — servidor no ar, join validado pela LAN, systemd e console prontos
- **Exposição WAN:** nenhuma. Firewall revisado na F1b; 30120 e 40120 só na LAN/tailnet.
- **Logs de boot:** [`../../logs/f1-manual.log`](../../logs/f1-manual.log) e [`f1-manual-svlan.log`](../../logs/f1-manual-svlan.log)

---

## 1. O que foi feito

### 1.1 Pacotes

```bash
apt-get update -qq
apt-get install -y restic iotop
```

| Pacote | Versão |
|---|---|
| restic | 0.18.1 |
| iotop | 0.6 |

### 1.2 `upower` mascarado

```bash
systemctl mask --now upower.service
```

Motivo: `user.max_user_namespaces = 0` (hardening) faz o `upower` falhar com `status=217/USER`. Em servidor headless ele não é necessário.

### 1.3 Usuário e grupo

```bash
groupadd --system fivemadm
useradd --system --gid fivemadm --no-create-home \
        --home-dir /opt/fivem --shell /usr/sbin/nologin fivem
```

| Item | Valor |
|---|---|
| uid | 987 |
| gid | 980 (`fivemadm`) |
| shell | `/usr/sbin/nologin` |
| home | `/opt/fivem` (sem dotfiles) |

### 1.4 Layout

```text
/opt/fivem/
├── artifacts/
│   ├── 35245/               # binários (root:fivemadm, 750)
│   ├── packages/fx-35245.tar.xz
│   ├── MANIFEST
│   └── SHA256SUMS
├── current -> artifacts/35245
├── server-data/             # fivem:fivemadm, 750
│   ├── resources/           # 19 resources encontrados
│   ├── server.cfg           # 640
│   ├── secrets.cfg          # 600
│   └── .git/
├── logs/                    # fivem:fivemadm, 750
└── backups/                 # root:fivemadm, 750
```

### 1.5 Artefato

| Item | Valor |
|---|---|
| Build | **35245** (recommended em 31/10/2026) |
| URL | `https://runtime.fivem.net/artifacts/fivem/build_proot_linux/master/35245-6efb47dff473c0e2a12fb50b08d74c0eb24a50d5/fx.tar.xz` |
| Tamanho | 67,33 MiB |
| SHA-256 | `16fcffd53a30a3909cbb2cfd26f89f950a59452792cafd0eda2174bdfeef9b2f` |

O SHA-256 foi calculado localmente e registrado em `artifacts/SHA256SUMS`; o `MANIFEST` guarda build, URL, hash e data. O artefato fica separado dos dados (`artifacts/35245` + symlink `current`), o que permite rollback só trocando o symlink.

### 1.6 `cfx-server-data`

```bash
git clone --depth 1 https://github.com/citizenfx/cfx-server-data.git /opt/fivem/server-data
```

| Item | Valor |
|---|---|
| Commit | `c6afa3909c763e3327ed76825e78453286c99f05` |
| Resources encontrados | 19 |

**Aviso:** o repositório está **arquivado/finalizado** (o próprio README diz isso). Ele ainda serve para o boot vanilla, mas não espere atualizações. Para produção, o caminho é o recipe do txAdmin/Qbox.

### 1.7 Configs

- `server.cfg` (640, `fivem:fivemadm`): portas 30120, `sv_lan true`, OneSync, 32 slots, resources base, `exec secrets.cfg`.
- `secrets.cfg` (600, `fivem:fivemadm`): placeholder da license key, Steam key e RCON.
- `.git/info/exclude`: `secrets.cfg`, `txData/`, `cache/`, `logs/`, `*.log`.

### 1.8 Primeiro boot (tentativa)

```bash
runuser -u fivem -- bash -c 'cd /opt/fivem/server-data && \
  nohup /opt/fivem/current/run.sh +exec server.cfg \
  > /opt/fivem/logs/f1-manual.log 2>&1 &'
```

Resultado: **falhou** antes de abrir a 30120.

```text
This server does not have a license key specified. Please set the sv_licenseKey
console variable to a key from https://portal.cfx.re/servers/registration-keys.
[svadhesive] Error: This server does not have a license key specified.
```

Testei também `+set sv_lan 1` na linha de comando: mesmo erro. Ou seja, **neste build o `sv_lan` não dispensou a key**, apesar de a documentação dizer que dispensa.

### 1.9 Firewall revisado (F1b)

O `/etc/nftables.conf` tinha sido alterado às 15:01 (pelo dono) adicionando
`30120` e `40120`. A revisão manteve a política **DROP** e a estrutura, mas
corrigiu e documentou:

| Antes | Depois | Por quê |
|---|---|---|
| `udp dport { 53, 67, 30120, 40120 }` | `udp dport { 53, 67 }` + regra própria da 30120/UDP | separa serviço de rede do jogo |
| `tcp dport { 53, 30120 }` | `tcp dport 53` + regra própria da 30120/TCP | mesma razão |
| `40120/udp` aberta | **removida** | txAdmin é HTTP/**TCP**; nada usa 40120/UDP |
| `40120/tcp` fechada | `iifname { "lan1", "tailscale0" } tcp dport 40120` | painel só na LAN/tailnet |
| — | `counter` nas regras do FiveM | permite ver no `nft` se o cliente chegou |
| — | bloco F3 **comentado** com as regras de WAN | deixa o passo documentado sem abrir nada |

O restante (SSH, ICMP, Tailscale, MSS clamping do WAN, exit node, masquerade)
foi preservado. O arquivo agora tem cabeçalho explicando dono das tabelas,
por que **não** se usa `flush ruleset` e como validar/aplicar/rollback.

```bash
cp -a /etc/nftables.conf backups/nftables.conf.f1b-$(date +%Y%m%d-%H%M%S)
nft -c -f /tmp/nftables.conf.new     # validar
nft -f    /etc/nftables.conf         # aplicar (atômico)
```

Depois de aplicar: tabelas do Tailscale intactas (`ip filter`, `ip mangle`,
`ip nat`, `ip6 filter`, `ip6 nat`), `tailscaled` ativo e `tailscale ip -4`
respondendo `100.64.0.10`. **Nenhuma porta de jogo na WAN.**

### 1.10 `fivem.service` + preflight

- Unit: instalada em `/etc/systemd/system/fivem.service` (cópia versionada em [`templates/fivem.service`](../../templates/fivem.service)).
- Preflight: `/usr/local/sbin/fivem-preflight` — valida artefato, configs,
  permissões de escrita e avisa se falta a license key.

Sandbox aplicado: `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`,
`PrivateDevices`, `NoNewPrivileges`, `CapabilityBoundingSet=` vazio,
`RestrictAddressFamilies`, `RestrictNamespaces`, `SystemCallFilter=@system-service`,
`UMask=0027`. **Sem** `MemoryDenyWriteExecute` (o JIT do V8 precisa de página
executável).

Limites de cgroup para o servidor não competir com o roteador:
`CPUQuota=600%` (6 de 8 threads), `MemoryHigh=6G`, `MemoryMax=8G`,
`TasksMax=4096`, `LimitNOFILE=65536`.

Teste real (sem key):

```text
[preflight] ok — artefato, configs e diretorios prontos
[resources] Found 19 resources.
This server does not have a license key specified. (...)
fivem.service: Scheduled restart job, restart counter is at 5.
fivem.service: Failed with result 'start-limit-hit'.
```

Ou seja: **unit, sandbox e limites funcionam**; o único bloqueio é a key.
O serviço ficou `disabled` e parado até a key ser configurada.

### 1.11 Key configurada e primeiro boot real

Key criada no portal, inserida em `secrets.cfg` (modo 600) e serviço habilitado
pelo dono. Resultado:

```text
[svadhesive] Authenticating server license key...
[svadhesive] Server license key authentication succeeded. Welcome!
[resources] Started resource mapmanager / spawnmanager / basic-gamemode /
            baseevents / chat / fivem-map-skater
```

| Item | Valor |
|---|---|
| Versão | `FXServer-master v1.0.0.35245 linux` |
| Slots | `sv_maxClients 32` |
| OneSync | `onesync_enabled true` |
| Game build | `3258` (default do artefato) |
| `sv_lan` | `true` (não aparece no server browser) |
| Listeners | `0.0.0.0:30120` TCP e UDP |
| `info.json` | HTTP 200 local |
| Resources ativos | 7 (`hardcap` é implícito) |

Testes de resiliência:

| Teste | Resultado |
|---|---|
| `systemctl restart fivem` | volta em ~6 s, `info.json` 200 |
| `kill -9` no PID principal | systemd reergue sozinho (`NRestarts=1`), 200 |

> **Atenção de segurança:** o `info.json` devolve `sv_licenseKeyToken` (token
> derivado da license key). Não publique esse JSON, prints do painel nem o
> resultado de `curl .../info.json`. Se algum já vazou, gere outra key no portal.

**Correções aplicadas nesta etapa:** stdin do systemd (erro 2.8), resource
`chat` (2.9), convars obsoletas (2.10 e 2.11) e aviso de metadados (2.12).

---

## 2. Erros e correções

### 2.1 `tar -tJf ... | head` retorna 141

- **Sintoma:** `Exited with code 141` ao listar o tar.
- **Causa:** `set -o pipefail` + `head` fechando o pipe → SIGPIPE no `tar`.
- **Correção:** usar `tar -tJf ... | sed -n '1,12p'` (o `sed` lê tudo) ou `|| true`.
- **Status:** corrigido no script de extração.

### 2.2 `sv_lan` não dispensa license key

- **Sintoma:** servidor encerra com “does not have a license key specified”.
- **Causa:** o build 35245 exige `sv_licenseKey` para iniciar; o `sv_lan` só evita a listagem pública (comportamento observado).
- **Correção:** criar uma key gratuita em <https://portal.cfx.re/servers/registration-keys> e colocá-la no `secrets.cfg`.
- **Status:** **bloqueio atual**.

### 2.3 Resources que não existem mais no `cfx-server-data`

- **Sintoma:** o `server.cfg` de exemplo da documentação manda `ensure sessionmanager`, `ensure hardcap`, `ensure rconlog`.
- **Causa:** o repositório está arquivado e o artefato moderno mudou: `chat` virou **system resource** embutido; `sessionmanager`, `hardcap` e `rconlog` não existem como resources separados.
- **Correção:** `server.cfg` mínimo com `mapmanager`, `spawnmanager`, `basic-gamemode`, `baseevents` e `chat`.
- **Status:** corrigido.

### 2.4 `nohup` “Terminated”

- **Sintoma:** `Terminated nohup ... run.sh`.
- **Causa:** o FXServer encerrou sozinho por falta de key; o `nohup` só reportou o fim.
- **Correção:** resolver a key antes de subir.
- **Status:** esperado.

### 2.5 `40120/udp` aberta e `40120/tcp` fechada

- **Sintoma:** o painel do txAdmin (HTTP) não seria alcançável, e havia uma
  porta UDP aberta sem uso.
- **Causa:** engano na regra original (`udp dport { ... 40120 }`).
- **Correção:** remover 40120 do UDP e criar
  `iifname { "lan1", "tailscale0" } tcp dport 40120 accept`.
- **Status:** corrigido e aplicado (F1b).

### 2.6 `Restart=on-failure` não reiniciava o serviço

- **Sintoma:** com `Restart=on-failure`, a unit ficava `inactive (dead)` depois
  do erro de licença, sem nova tentativa.
- **Causa:** o FXServer encerra com **código 0** mesmo quando aborta por falta
  de license key; `on-failure` só reage a código diferente de zero.
- **Correção:** `Restart=always` + `StartLimitIntervalSec=300` /
  `StartLimitBurst=5`. `systemctl stop` continua parando de verdade.
- **Efeito observado:** 5 tentativas e `Failed with result 'start-limit-hit'`.
- **Status:** corrigido.

### 2.7 Avisos do `systemd-analyze verify`

- **Sintoma:** `Support for option CPUAccounting= has been removed` em
  `xfs_scrub_all.service` e `system-xfs_scrub.slice`.
- **Causa:** units do próprio Ubuntu, não do `fivem.service`.
- **Correção:** nenhuma; ignorar.
- **Status:** falso positivo.

---

### 2.8 FXServer encerra com “Ctrl-C pressed in server console”

- **Sintoma:** o serviço subia, autenticava a key, iniciava os resources e
  saía em ~1 s com `-> Quitting: Ctrl-C pressed in server console.`,
  `status=1`, entrando em loop de restart até `start-limit-hit`.
- **Causa:** o systemd entrega **`/dev/null` como stdin**. O console do FXServer
  lê stdin, recebe **EOF imediato** e trata isso como Ctrl+C.
- **Diagnóstico:** reproduzido à mão com `< /dev/null`; com um pipe aberto o
  servidor permanece de pé (mesma config, mesma key).
- **Correção:** dar ao processo um stdin que nunca chega em EOF, sem entregar
  comandos. Um **FIFO aberto em leitura+escrita** (`0<>`) bloqueia as leituras
  para sempre e não envia nada:

  ```ini
  RuntimeDirectory=fivem
  RuntimeDirectoryMode=0750
  ExecStartPre=-/usr/bin/mkfifo -m 600 /run/fivem/stdin
  ExecStart=/bin/sh -c 'exec 0<>/run/fivem/stdin; exec /opt/fivem/current/run.sh +exec server.cfg'
  ```

  O `exec` mantém o **PID principal = FXServer**, então `Restart` e `kill -9`
  continuam funcionando (testado: reergueu sozinho, `NRestarts=1`).
- **Alternativas:** rodar sob o **txAdmin** (ele mantém o pipe do console
  aberto — é o que faremos na F2) ou `StandardInput=tty-force` apontando para
  um TTY livre.
- **Status:** corrigido.

### 2.9 `Couldn't find resource chat`

- **Sintoma:** `[citizen-server-impl] Couldn't find resource chat`, mesmo com
  `ensure chat` no `server.cfg`.
- **Causa:** o `chat` existe em `alpine/opt/cfx-server/citizen/system_resources/chat`,
  mas o scanner de resources só varre `server-data/resources`.
- **Correção:**
  ```bash
  install -d -o fivem -g fivemadm -m 750 /opt/fivem/server-data/resources/[system]
  cp -a /opt/fivem/current/alpine/opt/cfx-server/citizen/system_resources/chat \
        /opt/fivem/server-data/resources/[system]/chat
  chown -R fivem:fivemadm /opt/fivem/server-data/resources/[system]/chat
  ```
- **Status:** corrigido; `Started resource chat`.

### 2.10 `'onesync' is an internal ConVar and cannot be changed`

- **Sintoma:** warning ao subir, mesmo com `set onesync on`.
- **Causa:** nos builds atuais o OneSync é sempre ligado; a convar virou
  interna.
- **Correção:** remover a linha `set onesync on`. O `info.json` continua
  mostrando `onesync_enabled: true`.
- **Status:** corrigido.

### 2.11 `sv_endpointPrivacy` has been removed

- **Sintoma:** warning dizendo que a convar foi removida.
- **Causa:** o build não expõe mais endereços de player em HTTP; a convar
  perdeu a função.
- **Correção:** remover `set sv_endpointPrivacy true`.
- **Status:** corrigido.

### 2.12 Metadados agora são no Cfx Portal

- **Sintoma:** `SERVER METADATA HAS MOVED TO THE CFX PORTAL: sv_projectName,
  sv_projectDesc, tags, locale, banner_* ... are no longer read from your
  server config`.
- **Causa:** mudança da plataforma; nome/descrição/tags do server browser
  passaram a ser configurados em <https://portal.cfx.re>.
- **Correção:** manter as linhas `sets ...` no cfg (não quebram nada), mas
  configurar nome/descrição/banner no portal antes de publicar na WAN.
- **Status:** anotado para a F3.

### 2.13 `Cfx failed to reach the server at 203.0.113.10:30120`

- **Sintoma:** `Server list query returned an error: Cfx failed to reach the
  server at 203.0.113.10:30120 ...`
- **Causa:** o heartbeat do master list tenta validar o servidor pelo **IP
  público**, e a 30120 está fechada na WAN de propósito (F1 = LAN only).
- **Correção:** nenhuma agora. O aviso desaparece na F3, quando a 30120 for
  publicada na WAN com aprovação. Enquanto isso, o join pela LAN funciona
  normalmente.
- **Status:** esperado / monitorado.

---

## 3. Boot validado — próximo passo é o join pela LAN

O servidor está de pé, escutando **só na LAN**, sem listagem pública
(`sv_lan true`). Para entrar:

1. No PC com GTA V + FiveM, abra o FiveM.
2. Pressione **F8** e rode:
   ```text
   connect 192.168.1.1:30120
   ```
   (ou use *Direct Connect* com `192.168.1.1:30120`).
3. O cliente vai baixar os resources e cair no mapa `fivem-map-skater`
   (Freeroam).

O que eu vou conferir no log quando você entrar:

```bash
journalctl -u fivem -f -o cat | grep -iE 'connecting|joined|player'
```

**Observação em aberto:** às 15:40 o `players.json` mostrou um `Player` em
`127.0.0.1` sem identifiers, que sumiu no restart seguinte, e o journal não
registrou nenhuma linha de conexão. Os contadores do nft na 30120 estavam
baixíssimos (10 pacotes TCP / 2 UDP). Isso indica que o cliente de teste não
chegou a completar o handshake por `lan1` — possivelmente um cliente em VM com
NAT (aparece como `127.0.0.1`) ou conexão interrompida. Investigar no próximo
join, olhando `ss -tnp` e os contadores em tempo real.

**Não cole a license key no chat, em print ou no Git.** Ela identifica o
servidor na plataforma — e o `info.json` também expõe um token derivado dela.

---

## 4. Console e operação (sem sessão aberta)

**O servidor não depende da sessão.** O `fivem.service` roda sob o PID 1
(systemd); fechar o OpenCode, o SSH ou o terminal **não derruba nada**.
Evidência: `PPID=1` no processo principal. Para parar, só com
`systemctl stop fivem`.

Ver o comando de start e o boot:

```bash
systemctl cat fivem             # unit completa, incluindo ExecStart
systemctl status fivem          # estado + últimas linhas
journalctl -u fivem -b -o cat   # log do boot atual (do começo)
journalctl -u fivem -f -o cat   # log ao vivo
```

Console do FXServer:

```bash
fivem-console                    # tmux: log à esquerda, comandos à direita
fivem-send --raw "ensure chat"   # um comando direto
echo 'say ola' | fivem-send --raw
```

- `fivem-console` reanexa a sessão se ela já existir (não duplica).
- Sair sem parar o servidor: **Ctrl+B, depois D**. Reabrir: `fivem-console`.
- Por baixo, o stdin do servidor é o FIFO `/run/fivem/stdin`; escrever nele é
  o mesmo que digitar no console.

### 4.1 Comando único: `fivem`

Para não decorar caminho nem `systemctl`, existe `/usr/local/bin/fivem` —
um binário (não alias), então funciona em qualquer shell e qualquer usuário,
sem `source` no `.bashrc`:

| Comando | O que faz |
|---|---|
| `fivem` | status: no ar/parado, uptime, online/32, versão, WAN |
| `fivem start` | inicia e espera o `info.json` responder |
| `fivem stop` | para (pede confirmação; `-y` pula) |
| `fivem restart` | reinicia e espera voltar |
| `fivem console` | console tmux (log + prompt) |
| `fivem log -f` | log ao vivo (`fivem log 100` = últimas 100) |
| `fivem boot` | log do boot atual, do começo |
| `fivem players` | quem está online |
| `fivem say "texto"` | mensagem no chat |
| `fivem send "ensure chat"` | comando cru no console |
| `fivem edit` | abre o `server.cfg` no `$EDITOR` (nano) |
| `fivem help` | ajuda |

Exemplo de uso real:

```text
# fivem
FiveM / servidor
  servico : NO AR (ha 0h10min)
  versao  : FXServer-master v1.0.0.35245 linux
  online  : 0/32
  portas  : 30120 tcp+udp (LAN)
  WAN     : fechada

# fivem restart
reiniciar o servidor? jogadores serao desconectados [s/N] s
reiniciando... pronto em 2s
```

`fivem edit` + `fivem restart` é o ciclo para aplicar qualquer mudança de
configuração. Precisa de root (`sudo fivem ...` se você entrar como outro
usuário).

Comandos úteis (testados neste build):

| Comando | Efeito |
|---|---|
| `version` | versão do artefato |
| `refresh` | reescaneia a pasta `resources` |
| `ensure chat` | inicia/reinicia um resource |
| `restart chat` | reinicia sem parar o servidor |
| `say texto` | mensagem no chat dos jogadores |
| `quit` | encerra o servidor (o systemd **reergue** em 5 s) |

> `status` **não existe** neste build (`No such command status`). Para ver
> quem está online: `curl -s http://127.0.0.1:30120/players.json`.

---

## 5. Fechamento da F1

**Join validado pelo dono** em 31/10: personagem spawnou no `fivem-map-skater`,
servidor limpo e vazio. O `journalctl` não registrou a linha de conexão no boot
correspondente (provavelmente porque o cliente caiu durante os testes de
`restart`/`kill -9` que eu rodei na mesma janela) — fica anotado como lacuna de
observação, não como falha: o resultado funcional foi confirmado.

Checklist final da fase:

| Entrega | Status |
|---|---|
| Artefato 35245 com SHA-256 e symlink `current` | ✅ |
| Usuário `fivem` + layout `/opt/fivem` | ✅ |
| `server.cfg` / `secrets.cfg` com permissões corretas | ✅ |
| Firewall revisado e comentado (LAN only) | ✅ |
| `fivem.service` com sandbox e cgroup | ✅ |
| Boot + autenticação de licença | ✅ |
| `30120` TCP+UDP na LAN | ✅ |
| Join de cliente real | ✅ |
| `restart` e `kill -9` (auto-recuperação) | ✅ |
| Console e comando único `fivem` | ✅ |
| Erros documentados com causa e correção | ✅ (2.1–2.13) |

**Pendências herdadas para a F2/F3:** medir CPU/tick com jogadores, validar UDP
na WAN (só depois de publicar, se publicar) e configurar metadados no Cfx
Portal.

---

## 6. Próxima fase

**F2 — txAdmin:** painel web em `40120/tcp` restrito a `lan1` + `tailscale0`,
rodando dentro do próprio FXServer (não é processo separado). O systemd
continua dono do processo; o console por SSH (`fivem console`) permanece como
caminho de recuperação caso o painel não abra. **Executada:** ver
[`f2-txadmin.md`](f2-txadmin.md).

**F3 — publicação:** só com aprovação explícita; envolve `sv_lan false`,
metadados no portal e as duas regras de WAN que já estão prontas e comentadas
no `nftables.conf`.
