# 01 — Instalação base e primeiro boot (LAN only)

Este capítulo condensa a fase **F1** em ordem de execução. O log completo, com
saídas reais e tentativas que falharam, está em [`_lab/f1-install.md`](_lab/f1-install.md).

**Objetivo:** FXServer rodando por `systemd`, com usuário dedicado, artefato
verificável, firewall fechado e zero exposição na WAN.

> Tempo estimado: 30–45 min. Pré-requisitos em [`COMO-COMECAR.md`](COMO-COMECAR.md).
> Convenção: interface WAN chamada `wan0` e LAN `lan1`. Ajuste aos seus nomes
> (`ens18`, `eth0`, `enp1s0`…).

---

## 1. Baseline (5 minutos que economizam horas)

Antes de instalar, registre o "antes":

```bash
hostnamectl > $HOME/baseline.txt
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT >> $HOME/baseline.txt
free -h >> $HOME/baseline.txt
ip -br addr >> $HOME/baseline.txt
ss -lntup >> $HOME/baseline.txt
systemd-analyze blame | head -20 >> $HOME/baseline.txt
```

Checagens que já derrubaram instalação alheia:

```bash
grep -o 'sse4_2' /proc/cpuinfo | head -1     # precisa retornar sse4_2
nproc && free -g && df -h /
```

## 2. Pacotes e ajustes do sistema

```bash
apt-get update -qq
apt-get install -y restic iotop curl ca-certificates
```

Desligue o que não serve em headless (o `upower` falha com
`user.max_user_namespaces = 0`):

```bash
systemctl mask --now upower.service
```

## 3. Usuário e grupo dedicados

Nunca rode o FXServer como `root`.

```bash
groupadd --system fivemadm
useradd --system --gid fivemadm --no-create-home \
        --home-dir /opt/fivem --shell /usr/sbin/nologin fivem
id fivem    # uid dedicado, gid dedicado (exemplo)
```

## 4. Layout de diretórios

```text
/opt/fivem/
├── artifacts/
│   ├── 38055/                 # binários (root:fivemadm, 750)
│   ├── packages/fx-38055.tar.xz
│   ├── MANIFEST               # build, URL, SHA-256, data
│   └── SHA256SUMS
├── current -> artifacts/38055 # troca de versão = troca de symlink
├── server-data/               # fivem:fivemadm, 750
│   ├── resources/
│   ├── server.cfg             # 640
│   └── secrets.cfg            # 600  (fora do git)
├── logs/                      # fivem:fivemadm, 750
└── backups/                   # root:fivemadm, 750
```

Separar binário de dados é o que permite **rollback sem perder nada**: basta
reapontar `current`.

## 5. Artefato com hash conferido

Baixe do [servidor de artefatos](https://runtime.fivem.net/artifacts/fivem/build_proot_linux/master/)
e confira o SHA-256 **antes** de extrair:

```bash
cd /opt/fivem/artifacts/packages
curl -fLO https://runtime.fivem.net/artifacts/fivem/build_proot_linux/master/<BUILD>/<COMMIT>/fx.tar.xz
sha256sum fx.tar.xz | tee -a ../SHA256SUMS
mkdir -p /opt/fivem/artifacts/<BUILD>
tar -xJf fx.tar.xz -C /opt/fivem/artifacts/<BUILD>
ln -sfn /opt/fivem/artifacts/<BUILD> /opt/fivem/current
```

Na referência: build **38055**, ~67 MiB. Guarde no `MANIFEST` build, URL, hash e
data — é o que permite responder "qual versão estava no ar quando quebrou?".

## 6. `server-data` e arquivos de configuração

```bash
git clone --depth 1 https://github.com/citizenfx/cfx-server-data.git /opt/fivem/server-data
```

> O `cfx-server-data` está **arquivado** pelo próprio CitizenFX. Serve para o
> boot vanilla; para produção o caminho é o recipe do txAdmin/Qbox (F4).

Permissões e segredo:

```bash
chown -R fivem:fivemadm /opt/fivem/server-data
chmod 640 /opt/fivem/server-data/server.cfg
install -m 600 /dev/null /opt/fivem/server-data/secrets.cfg
printf '# no git, modo 600\nset sv_licenseKey "COLE_AQUI"\n' > /opt/fivem/server-data/secrets.cfg
```

E no topo do `server.cfg`:

```cfg
exec secrets.cfg
```

Regra do projeto: license key e senha de banco **só** existem dentro de
`secrets.cfg`. Política completa em [`SEGREDOS.md`](SEGREDOS.md).

## 7. Primeiro boot — e o erro que todo mundo encontra

Antes de criar serviço, teste à mão para ver o log na sua frente:

```bash
runuser -u fivem -- bash -c 'cd /opt/fivem/server-data && \
  /opt/fivem/current/run.sh +exec server.cfg'
```

Se aparecer:

```text
This server does not have a license key specified. Please set the sv_licenseKey
console variable to a key from https://portal.cfx.re/servers/registration-keys.
[svadhesive] Error: This server does not have a license key specified.
```

…não é bug seu. **`sv_lan` não dispensa a license key** nos builds recentes,
apesar do que diz a documentação antiga. Testado com `+set sv_lan 1` e o
resultado foi o mesmo. Crie a key em <https://portal.cfx.re> e coloque no
`secrets.cfg`.

Boot correto:

```text
[svadhesive] Authenticating server license key...
[svadhesive] Server license key authentication succeeded. Welcome!
[resources] Started resource mapmanager / spawnmanager / baseevents / chat
```

## 8. `systemd`

Unidade versionada em [`templates/fivem.service`](../templates/fivem.service).
O que importa:

- `User=fivem`, `Group=fivemadm`, `WorkingDirectory=/opt/fivem/server-data`;
- sandbox: `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`, `PrivateDevices`,
  `NoNewPrivileges`, `CapabilityBoundingSet=` (vazio), `RestrictAddressFamilies`,
  `SystemCallFilter=@system-service`;
- **sem** `MemoryDenyWriteExecute` (o JIT do V8 precisa de página executável);
- limites: `CPUQuota`, `MemoryHigh`, `MemoryMax`, `TasksMax`, `LimitNOFILE`.

```bash
install -m 644 templates/fivem.service /etc/systemd/system/fivem.service
systemctl daemon-reload
systemctl enable --now fivem
systemctl status fivem --no-pager
```

Se a unit reiniciar em loop com `start-limit-hit`, o motivo está no `journalctl`
— quase sempre key ausente ou permissão de escrita no `server-data`.

## 9. Firewall: LAN sim, WAN não

O erro clássico é abrir `30120` "para testar" e esquecer. A regra precisa ser
explícita na interface **interna**:

```nft
iifname { "lan1", "tailscale0" } tcp dport 30120 accept
iifname { "lan1", "tailscale0" } udp dport 30120 accept
iifname { "lan1", "tailscale0" } tcp dport 40120 accept   # txAdmin
```

`40120` é HTTP/**TCP** — não precisa de UDP. Valide antes de aplicar:

```bash
nft -c -f /etc/nftables.conf   # -c = check, não aplica
nft -f /etc/nftables.conf      # aplica de forma atômica
```

> Se houver Tailscale na máquina, **nunca** use `flush ruleset`: apaga as
> tabelas da VPN e você perde o acesso.

## 10. Verificação final

```bash
ss -lntup | grep -E '30120|40120'
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:30120/info.json
systemctl is-active fivem
journalctl -u fivem -b --no-pager | tail -20
```

Esperado: `30120` em TCP e UDP, `/info.json` respondendo `200`, serviço `active`,
nenhum `Access denied` no boot.

## Erros desta fase (todos já vividos)

| Sintoma | Causa | Correção |
|---|---|---|
| `This server does not have a license key` | key ausente; `sv_lan` não dispensa | preencher `secrets.cfg` |
| `start-limit-hit` em loop | key ausente ou erro de permissão no `server-data` | ler `journalctl`, corrigir e `systemctl reset-failed fivem` |
| `status=217/USER` no `upower` | `user.max_user_namespaces = 0` | `systemctl mask --now upower.service` |
| Porta aberta "só para testar" | regra sem `iifname` na interface | ver [`03-wan-f3.md`](03-wan-f3.md) |
| Servidor não aparece na lista | `sv_lan true` (proposital) | é esperado: só LAN até a F3 |

Próximo passo: [`_lab/f2-txadmin.md`](_lab/f2-txadmin.md).
