# F2b — Atualização do artefato: 35245 → 38055 (txAdmin 8.1.1 → 8.1.2)

**Data:** 31/10/2026
**Host:** servidor de teste
**Antes:** FXServer 35245 + txAdmin 8.1.1 (game build 3258)
**Depois:** FXServer **38055** + txAdmin **8.1.2** (game build 3889)
**Rollback:** `artifacts/35245` mantido intacto + `backups/txData-f2-20261031-162710.tar.gz`

---

## 1. Por que atualizar

O txAdmin embutido no 35245 já avisava:

```text
[tx:UpdateChecker] This version of txAdmin is outdated.
[tx:UpdateChecker] A patch (bug fix) update is available for txAdmin.
```

O txAdmin **não se auto-atualiza** quando é embutido: a versão vem do artefato.
Como o projeto ainda não tem população nem recursos de terceiros, este é o
momento mais barato para trocar o build — antes de instalar Qbox/ox.

## 2. Como descobrir a versão certa (API oficial)

```bash
curl -s https://changelogs-live.fivem.net/api/changelog/versions/linux/server
```

Retorno (resumido, 31/10/2026):

```json
{
  "recommended": "35245", "recommended_txadmin": "8.1.1",
  "latest": "38055",      "latest_txadmin": "8.1.2",
  "critical": "7290"
}
```

**Decisão:** ir para o **38055 "latest"**, não para o "recommended".
Motivo: o recommended está congelado num build antigo (é o que já tínhamos); o
latest traz o txAdmin 8.1.2 (correções de painel) e nativos/OneSync mais
recentes, que os recursos modernos (Qbox/ox) assumem. O risco é aceitável
porque existe rollback pronto.

## 3. Procedimento executado (passo a passo)

### 3.1 Parar e salvar o estado

```bash
systemctl stop fivem
tar -czf $HOME/FIVEM/backups/txData-f2-$(date +%Y%m%d-%H%M%S).tar.gz \
    -C /opt/fivem/server-data txData server.cfg secrets.cfg
```

### 3.2 Baixar e conferir

```bash
cd /opt/fivem/artifacts/packages
curl -fL -o fx-38055.tar.xz \
  https://runtime.fivem.net/artifacts/fivem/build_proot_linux/master/38055-9f0e34e1cbdfc34fd05079416791f01938279097/fx.tar.xz
xz -t fx-38055.tar.xz && sha256sum fx-38055.tar.xz
```

```text
http=200 bytes=70966116
2e541a27eb8d20500b52bad470374e3db170d8176244cc9baaa40c491129107b  fx-38055.tar.xz
```

A Cfx.re **não publica** SHA-256 oficial dos artefatos; o que dá para fazer é
fixar o hash local (aqui no `MANIFEST`/`SHA256SUMS`) para detectar troca de
arquivo depois. A confiança vem do HTTPS em `runtime.fivem.net` — por isso é
importante **não** baixar artefato de espelho/mirror de terceiro.

### 3.3 Extrair em diretório novo (nunca sobrescrever o antigo)

```bash
install -d -o fivem -g fivemadm -m 750 /opt/fivem/artifacts/38055
tar -xJf packages/fx-38055.tar.xz -C /opt/fivem/artifacts/38055 --no-same-owner
chown -R fivem:fivemadm /opt/fivem/artifacts/38055
grep -m1 version /opt/fivem/artifacts/38055/alpine/opt/cfx-server/citizen/system_resources/monitor/fxmanifest.lua
```

```text
version '8.1.2'
```

### 3.4 Trocar o symlink de forma atômica

```bash
cd /opt/fivem
ln -sfn artifacts/38055 current.new && mv -T current.new current
ls -l current
# current -> artifacts/38055
```

O `mv -T` troca o link de uma vez: não existe janela em que `current` não
aponte para nada.

### 3.5 Subir e validar

```bash
systemctl start fivem
```

```text
active
tcp  0.0.0.0:30120   <- jogo
udp  0.0.0.0:30120
tcp  0.0.0.0:40120   <- painel (txAdmin v8.1.2)
```

Boot no log:

```text
[svadhesive] Server license key authentication succeeded. Welcome!
[script:monitor] [txAdmin] Resource v8.1.2 threads and commands set up. All Ready.
Found 20 resources.
Started resource chat / mapmanager / spawnmanager / basic-gamemode / baseevents
```

Painel:

```text
HTTP/1.1 200 OK
Server: txAdmin v8.1.2
```

Estado preservado: admin `admin` continua em `txData/admins.json`,
`serverName` `Recon-D_Virus`, `dataPath` igual, `sv_lan true`, 32 slots e
`current` apontando para 38055.

## 4. Rollback (se der errado)

```bash
systemctl stop fivem
cd /opt/fivem
ln -sfn artifacts/35245 current.new && mv -T current.new current
systemctl start fivem
```

Os dois artefatos ficam no disco (`35245` 282 MB + `38055` 285 MB + 136 MB de
pacotes). Como o servidor é um lab e há 158 GB livres, o custo de manter o
anterior é irrelevante — **só apague o antigo depois de um join validado + 1
semana de uso**.

## 5. Erros, mudanças e observações

### 5.1 O SEGV no shutdown **não** era do nosso sandbox

- **Sintoma:** no 38055 o stop continua terminando em
  `FXServer Exited (SIGSEGV)` / `main process ... status=11/SEGV`.
- **Teste de isolamento:** rodamos o artefato **fora do systemd** (sem
  sandbox, sem cgroup, como `fivem`, com FIFO no stdin) e enviamos `SIGINT`
  só no monitor:
  ```text
  [tx:Manager] Got SIGINT, shutting down...
  [citizen-server-main] -> Quitting: host shutting down
  [tx:FXProc][<pid>] FXServer Exited (SIGSEGV).
  Segmentation fault (core dumped)
  ```
- **Conclusão:** o crash de saída é do próprio CitizenFX/txAdmin no Linux
  (também presente no 35245), **não** do `SystemCallFilter`, do
  `ProtectSystem` ou do `KillMode`. Como o `Quitting: host shutting down`
  acontece antes, o servidor salva e fecha; o crash é na destruição do
  processo.
- **Correção:** nenhuma. Não usar `SuccessExitStatus=SEGV`: isso faria um
  crash *em execução* também ser tratado como sucesso e quebraria o
  `Restart=always`.

### 5.2 Game build mudou: 3258 → 3889

O txAdmin 8.1.2 aplica por padrão o build mais novo suportado pelo artefato
(`sv_enforceGameBuild 3889`). Consequência: o cliente FiveM precisa estar
atualizado (o launcher baixa a versão de jogo pedida pelo servidor). Se algum
jogador tiver build antiga, vai falhar — pode-se fixar outro build em
*Settings → FXServer → Game Build* no painel.

### 5.3 `Argument count mismatch` continua

O aviso cosmético (allowlist vazia, ver `f2-txadmin.md` §4.3) **persiste no
8.1.2** — confirma que é comportamento do txAdmin, não do artefato.

### 5.4 `sv_maxclients` mudou de nome no `info.json`

No 38055 a chave virou **`sv_maxClients`** (C maiúsculo); quem procurava
`sv_maxclients` (como o `fivem status` antigo) via vazio. Valor confirmado:
`sv_maxClients = 32`. O `fivem status` foi ajustado para ler o nome novo (com
fallback para o antigo).

## 6. Checklist da atualização

| Item | Status |
|---|---|
| Backup do `txData` + configs antes da troca | ✅ |
| Download oficial + `xz -t` + SHA-256 registrado | ✅ |
| Extração em diretório novo (sem sobrescrever) | ✅ |
| txAdmin 8.1.2 confirmado no artefato | ✅ |
| Symlink trocado de forma atômica | ✅ |
| Boot: licença, 20 resources, `30120` TCP+UDP | ✅ |
| Painel `40120` respondendo como 8.1.2 | ✅ |
| Admin/config/txData preservados | ✅ |
| WAN fechada | ✅ |
| `MANIFEST`/`SHA256SUMS` atualizados | ✅ |
| Artefato anterior mantido para rollback | ✅ |
| **Join de cliente real no 38055** | ⏳ pendente (testar do PC) |

## 7. Próximo passo

Com o artefato atualizado, a **F4** (MariaDB 11.8 + Qbox + ox) começa sobre um
build novo, sem precisar revalidar tudo depois. Antes de instalar recursos,
fazer o **join de teste** para confirmar o build 3889 no cliente.
