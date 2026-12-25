# 3. Instalar o FXServer

**Ao final:** o FXServer está instalado em `/opt/fivem`, com usuário próprio e
license key válida, e subiu uma vez à mão.

Rode tudo como root (`sudo -i`).

## Passo 1: crie o usuário do serviço

O servidor nunca roda como root. Este usuário não faz login:

```bash
groupadd --system fivemadm
useradd --system --gid fivemadm --no-create-home \
  --home-dir /opt/fivem --shell /usr/sbin/nologin fivem
id fivem
```

## Passo 2: crie as pastas

```bash
install -d -o root  -g fivemadm -m 750 /opt/fivem /opt/fivem/artifacts /opt/fivem/backups
install -d -o fivem -g fivemadm -m 750 /opt/fivem/logs /opt/fivem/packages
```

A estrutura final fica assim:

```text
/opt/fivem/
├── artifacts/<BUILD>/          binários do FXServer, uma pasta por versão
├── current -> artifacts/<BUILD>  versão em uso
├── server-data/                configuração, resources e dados do txAdmin
├── packages/                   pacotes baixados e seus hashes
├── logs/
└── backups/
```

Binários e dados ficam separados. Trocar de versão é só apontar `current` para
outra pasta.

## Passo 3: baixe o artefato recomendado

A API do Cfx.re informa a versão recomendada e o link:

```bash
API=https://changelogs-live.fivem.net/api/changelog/versions/linux/server
BUILD=$(curl -fsS "$API" | jq -r .recommended)
URL=$(curl -fsS "$API" | jq -r .recommended_download)
echo "build: $BUILD"
echo "url:   $URL"
```

As duas linhas precisam ter valor. Baixe, teste e registre o hash:

```bash
cd /opt/fivem/packages
curl -fL -o "fx-$BUILD.tar.xz" "$URL"
xz -t "fx-$BUILD.tar.xz" && sha256sum "fx-$BUILD.tar.xz" | tee -a SHA256SUMS
```

O Cfx.re não publica hash oficial. O registro serve para você perceber se o
arquivo mudar depois.

## Passo 4: extraia e ative

```bash
mkdir "/opt/fivem/artifacts/$BUILD"
tar -xJf "fx-$BUILD.tar.xz" -C "/opt/fivem/artifacts/$BUILD" --no-same-owner
chown -R root:fivemadm "/opt/fivem/artifacts/$BUILD"
chmod -R g+rX,o-rwx "/opt/fivem/artifacts/$BUILD"
ln -sfn "artifacts/$BUILD" /opt/fivem/current
ls -l /opt/fivem/current/run.sh
```

O último comando deve listar o `run.sh`.

## Passo 5: baixe os resources básicos

```bash
git clone --depth 1 https://github.com/citizenfx/cfx-server-data.git /opt/fivem/server-data
install -d "/opt/fivem/server-data/resources/[system]"
cp -a /opt/fivem/current/alpine/opt/cfx-server/citizen/system_resources/chat \
  "/opt/fivem/server-data/resources/[system]/"
```

O `chat` é copiado à parte porque vem dentro do artefato, e não no
`cfx-server-data`.

## Passo 6: crie a license key

1. Entre em <https://portal.cfx.re/servers/registration-keys> com a sua conta.
2. Crie uma key nova.
3. Copie o valor. Ele é secreto: não cole em chat, print ou commit.

## Passo 7: configure

```bash
cd "$HOME/FIVEM"
install -m 640 templates/server-minimo.cfg   /opt/fivem/server-data/server.cfg
install -m 600 templates/secrets.cfg.example /opt/fivem/server-data/secrets.cfg
nano /opt/fivem/server-data/secrets.cfg
```

Preencha a linha da license key e salve (`Ctrl+O`, `Enter`, `Ctrl+X`):

```cfg
set sv_licenseKey "<SUA_LICENSE_KEY>"
```

Deixe o resto como está; a senha do banco entra no capítulo 5. Ajuste o dono dos
arquivos:

```bash
chown -R fivem:fivemadm /opt/fivem/server-data
```

## Passo 8: suba uma vez à mão

```bash
cd /opt/fivem/server-data
runuser -u fivem -- env HOME=/opt/fivem /opt/fivem/current/run.sh +exec server.cfg
```

Procure por estas linhas:

```text
Server license key authentication succeeded. Welcome!
Started resource chat
```

Em **outro terminal** da VPS, confira se ele responde:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:30120/info.json
```

O esperado é `200`. Volte ao terminal do servidor e pare com `Ctrl+C`.

## Problemas comuns

| Mensagem | Causa | Correção |
|---|---|---|
| `does not have a license key specified` | key vazia ou `secrets.cfg` não lido | confira o passo 7 e a linha `exec secrets.cfg` |
| `Couldn't find resource chat` | o `chat` não foi copiado | repita o passo 5 e o `chown` do passo 7 |
| `Permission denied` | dono errado | repita o `chown` do passo 7 e o passo 4 |
| `curl` não devolve `200` | o servidor não terminou de subir, ou caiu | leia as últimas linhas do terminal do servidor |

**Próximo:** [4. Serviço e txAdmin](04-txadmin.md)
