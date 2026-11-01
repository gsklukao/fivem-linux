# F4 — MariaDB + Qbox (ox_lib, oxmysql, ox_inventory, ox_target)

**by XxKingxX**

> **Status: concluída no servidor** (boot limpo, banco conectado, 13 resources no ar).
> Falta apenas o teste de join/criação de personagem no cliente — é o item final
> deste documento (§9.5).
>
> Host: servidor de teste · Ubuntu 26.04 LTS · FXServer **38055** · txAdmin **8.1.2** ·
> MariaDB **11.8.6** · Qbox (`qbx_core` **1.24.1**).

---

## 1. O que a F4 entrega

Até a F2b o servidor era **vanilla**: subia, aceitava conexão e nada mais. A F4
transforma isso em um servidor de RP jogável:

| Antes (F2b) | Depois (F4) |
|---|---|
| `basic-gamemode` + mapa `skater` | `qbx_core`: multichar, spawn, dinheiro, jobs, grupos |
| sem banco | MariaDB local (`127.0.0.1`), base `qbox` |
| sem inventário | `ox_inventory` (50 slots / 30 kg por jogador) |
| sem interação 3D | `ox_target` |
| sem persistência | personagens, veículos e inventário em tabelas |

O resultado é a base sobre a qual as próximas fases (garagens, empregos,
telefone, whitelist etc.) são instaladas — sem precisar reinstalar nada.

---

## 2. Decisões (e o que a documentação oficial diz)

### 2.1 MariaDB 11.8.6, não 12.3 LTS

A documentação do Qbox manda usar **MariaDB** (MySQL **não** é suportado) e cita
a versão LTS mais nova. O `qbx_core` exige **≥ 10.9**; o `oxmysql` funciona em
qualquer 10.6+.

O pacote do Ubuntu 26.04 é o **11.8.6** (`1:11.8.6-5ubuntu0.1`). Instalar a 12.3
significaria adicionar o repositório oficial da MariaDB, ganhar uma dependência
externa de repositório e um `apt upgrade` que pode trocar o motor por baixo do
banco. Para um servidor de aprendizado que já está no ar, **ficamos com o pacote
da distro**:

- atende com folga o mínimo do framework (10.9);
- recebe atualização de segurança pelo `apt` normal;
- é a mesma versão que qualquer tutorial de VPS Ubuntu vai encontrar.

Se no futuro precisarmos de 12.3 (por exemplo, por causa de um recurso que exija
`JSON_TABLE` novo), o caminho é o repositório oficial da MariaDB — e aí sim vale
um documento próprio, com dump/restore no meio.

### 2.2 Instalação manual, não a "recipe" do txAdmin

O Qbox recomenda instalar pelo **txAdmin** (recipe), que baixa recursos, cria
banco e escreve o `server.cfg`. Optamos por fazer **na mão**:

- o host é Linux e o recipe assume caminhos/portas do Windows em vários pontos;
- cada arquivo que entra no servidor fica auditável (versão, hash, origem);
- o tutorial precisa mostrar *o que* o recipe faria, senão ninguém aprende.

O preço é mais digitação — que é exatamente o conteúdo deste documento.

### 2.3 Layout `[ox]` / `[qbox]`

Os recursos ficam em pastas com colchetes, como o Qbox organiza:

```text
/opt/fivem/server-data/resources/
├── [ox]/
│   ├── cfxlua-require/     # fornece o resource "require"
│   ├── ox_lib/
│   ├── oxmysql/
│   ├── ox_inventory/
│   └── ox_target/
└── [qbox]/
    ├── qbx_core/
    └── qbx_vehicles/
```

Os colchetes são só convenção: o FXServer varre subpastas recursivamente. Servem
para separar "framework" de "bibliotecas" e facilitar a vida quando chegarem 30
resources.

---

## 3. MariaDB: instalação e tuning

### 3.1 Instalar

```bash
apt-get install -y mariadb-server
systemctl is-active mariadb
mariadb --version
```

Saída real:

```text
active
mariadb from 11.8.6-MariaDB, client 15.2 for debian-linux-gnu (x86_64)
```

O `apt` já habilita o serviço no boot (`systemctl is-enabled mariadb` → `enabled`).

### 3.2 Configuração do motor

Arquivo novo em `/etc/mysql/mariadb.conf.d/99-fivem.cnf` (cópia versionada em
`templates/mariadb-99-fivem.cnf`):

```ini
[mysqld]
bind-address                 = 127.0.0.1
skip-name-resolve
innodb_buffer_pool_size     = 512M
innodb_log_file_size        = 128M
innodb_flush_log_at_trx_commit = 2
max_connections             = 64
table_open_cache            = 2000
character-set-server        = utf8mb4
collation-server            = utf8mb4_unicode_ci
```

Cada linha tem um motivo:

| Diretiva | Por quê |
|---|---|
| `bind-address = 127.0.0.1` | o banco **nunca** escuta na LAN/WAN; só o FXServer local fala com ele |
| `skip-name-resolve` | todo cliente é `127.0.0.1`; resolver DNS reverso só gasta tempo |
| `innodb_buffer_pool_size = 512M` | o host também é roteador (NAT/DNS/DHCP) e roda o FXServer com limite de 8 GiB |
| `innodb_flush_log_at_trx_commit = 2` | grava log em disco 1×/s em vez de a cada commit: menos I/O, perda máxima de ~1 s em queda de energia |
| `max_connections = 64` | 32 jogadores + conexões do framework; folga sem abrir demais |
| `utf8mb4` / `utf8mb4_unicode_ci` | acentos e emoji em nomes de personagem |

Aplicar e conferir:

```bash
systemctl restart mariadb
ss -lntp | grep 3306
mariadb -e "SELECT VERSION() AS versao, @@character_set_server AS charset,
                   @@innodb_buffer_pool_size/1024/1024 AS pool_mb,
                   @@bind_address AS bind;"
```

```text
LISTEN 0  62  127.0.0.1:3306  0.0.0.0:*
versao                                       charset  pool_mb  bind
11.8.6-MariaDB-5ubuntu0.1 from Ubuntu        utf8mb4  512.0    127.0.0.1
```

> **Firewall:** não existe regra para `3306` — a política de entrada é `drop` e,
> como o `bind-address` é loopback, nem seria alcançável. Não abra essa porta.

---

## 4. Banco e usuário dedicados

Nada de usar `root` no `mysql_connection_string`. O servidor ganha um usuário
próprio, com senha aleatória, criada na hora e **nunca impressa**:

```bash
PASS=$(openssl rand -hex 16)
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS qbox CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'qbox'@'127.0.0.1' IDENTIFIED BY '$PASS';
CREATE USER IF NOT EXISTS 'qbox'@'localhost' IDENTIFIED BY '$PASS';
GRANT ALL PRIVILEGES ON qbox.* TO 'qbox'@'127.0.0.1';
GRANT ALL PRIVILEGES ON qbox.* TO 'qbox'@'localhost';
FLUSH PRIVILEGES;
SQL
```

Teste da credencial (sem ecoar a senha):

```bash
mariadb -h 127.0.0.1 -u qbox -p"$PASS" qbox -e "SELECT CURRENT_USER() AS usuario, DATABASE() AS banco;"
```

```text
usuario          banco
qbox@127.0.0.1   qbox
```

### 4.1 A string de conexão vai para o `secrets.cfg`

O `server.cfg` é versionado; segredo não entra nele. O `oxmysql` lê a convar
`mysql_connection_string`, escrita em `/opt/fivem/server-data/secrets.cfg`:

```text
set mysql_connection_string "mysql://qbox:<senha>@127.0.0.1/qbox?charset=utf8mb4"
```

Permissões:

```bash
chown fivem:fivemadm /opt/fivem/server-data/secrets.cfg
chmod 600            /opt/fivem/server-data/secrets.cfg
```

> **Regra do projeto:** senha do banco e `sv_licenseKey` só existem dentro do
> `secrets.cfg`. Não vão para o Git, para print, para issue nem para o chat.
> O `server.cfg` termina com `exec secrets.cfg`.

---

## 5. Schemas (SQL)

Só dois arquivos `.sql` entram na mão. Todo o resto o framework cria sozinho.

```bash
mariadb qbox < "/opt/fivem/server-data/resources/[qbox]/qbx_core/qbx_core.sql"
mariadb qbox < "/opt/fivem/server-data/resources/[qbox]/qbx_vehicles/vehicles.sql"
mariadb qbox -e "SHOW TABLES;"
```

```text
Tables_in_qbox
bans
player_groups
players
player_vehicles
```

| Arquivo | Tabelas | Papel |
|---|---|---|
| `qbx_core.sql` | `players`, `bans`, `player_groups` | personagem, banimentos, grupos/permissões |
| `vehicles.sql` | `player_vehicles` | veículos por `citizenid` (FK com `ON DELETE CASCADE`) |

### 5.1 O que **não** está no SQL (e aparece depois)

Depois do primeiro boot com o banco conectado, `SHOW TABLES` mostra duas tabelas
a mais:

```text
ox_inventory
users
```

- `users` — criada em runtime por `qbx_core/server/storage/players.lua`; guarda
  as contas (`license`, `license2`, `fivem`, `discord`) antes do personagem.
- `ox_inventory` — criada por `ox_inventory/modules/mysql/server.lua`; guarda o
  inventário de cada dono (`owner` + `name` + JSON `data`).

Se você rodar só o SQL e olhar o banco, elas "não existem". Elas nascem no boot —
por isso o `fivem db` (abaixo) mostra 6 tabelas.

---

## 6. Recursos: versões, hashes e download

### 6.1 Versões usadas

Todas as versões vieram do release **latest** de cada repositório (a mesma regra
da F2b: *latest* com o anterior guardado para rollback).

| Recurso | Versão | Origem |
|---|---|---|
| `qbx_core` | **1.24.1** | `qbox-project/qbx_core` |
| `qbx_vehicles` | **1.4.2** | `qbox-project/qbx_vehicles` |
| `ox_lib` | **3.41.0** | `overextended/ox_lib` |
| `oxmysql` | **2.14.3** | `overextended/oxmysql` |
| `ox_inventory` | **2.48.1** | `overextended/ox_inventory` |
| `ox_target` | **1.18.1** | `overextended/ox_target` |

### 6.2 Dependências declaradas (leia antes de baixar)

| Recurso | Exige |
|---|---|
| `qbx_core` | artefato ≥ *server:10731*, OneSync, `ox_lib` ≥ **3.20.0**, `ox_inventory` ≥ **2.42.1**, `inventory:framework = qbx` |
| `qbx_core` (persistência) | `qbx_vehicles` ≥ **1.4.1** |
| `ox_lib` | artefato ≥ *server:7290*, OneSync, resource **`require`** |
| `ox_inventory` | `oxmysql`, `ox_lib`, OneSync; bridge Qbox exige `qbx_core` ≥ 1.18.1 e `qbx_vehicles` ≥ 1.2.0 |
| `qbx_vehicles` | `qbx_core` ≥ 1.2.0, `oxmysql`, `ox_lib` |

Duas coisas mordem aqui: **`require`** não é um recurso que você baixa — vem
dentro do zip do `ox_lib`, na pasta `cfxlua-require`, e precisa ser copiado com
esse nome. E **`qbx_vehicles` não é opcional**: sem ele o `ox_inventory` não
carrega o bridge qbx (§11.3).

### 6.3 Download, hash e extração

```bash
install -d -m 750 -o fivem -g fivemadm /opt/fivem/packages
cd /opt/fivem/packages

for r in qbox-project/qbx_core qbox-project/qbx_vehicles overextended/ox_lib \
         overextended/oxmysql overextended/ox_inventory overextended/ox_target; do
  n=$(basename "$r")
  curl -fsSL --max-time 120 -o "$n.zip" \
       "https://github.com/$r/releases/latest/download/$n.zip" && echo "ok $n"
done

sha256sum *.zip | tee SHA256SUMS
```

Hashes gravados (confira antes de extrair):

```text
33d5386b850e69fef8b7ac2ebf0e7ad78899e19299fe5e208cbc5c08d4cdae19  ox_inventory.zip
fc7cdbcf2860bcbf692172516de13339bb4e509a4d5ad367c26ea4a1a69e3193  ox_lib.zip
f6db8f612a36a8a75fccde300e8c4135696b5bbca5770cd7f26458949e1f7872  oxmysql.zip
c404463199f5563399ff681b5e18641d8c9292d988c9c90b8e7e505b8e0768a7  ox_target.zip
5d0aec887c598a96917c7a67f132ced82190271414971a3b70ec123ecd03ece5  qbx_core.zip
24b1c364aeb71b582110fff2d1e6ae59444f5aefd8f24250c55386786290e1bf  qbx_vehicles.zip
```

Extrair (os zips já trazem uma pasta com o nome do recurso):

```bash
cd /opt/fivem/server-data/resources
install -d -o fivem -g fivemadm -m 750 "[ox]" "[qbox]"

for n in ox_lib oxmysql ox_inventory ox_target; do
  unzip -qo /opt/fivem/packages/$n.zip -d "[ox]"
done
unzip -qo /opt/fivem/packages/qbx_core.zip     -d "[qbox]"
unzip -qo /opt/fivem/packages/qbx_vehicles.zip -d "[qbox]"

chown -R fivem:fivemadm "[ox]" "[qbox]"
chmod -R g-w           "[ox]" "[qbox]"
```

O zip do `ox_lib` contém **duas** pastas:

```bash
unzip -l /opt/fivem/packages/ox_lib.zip | awk '{print $4}' | cut -d/ -f1 | sort -u
```

```text
cfxlua-require
ox_lib
```

Por isso a extração em `[ox]` já deixa o `cfxlua-require` no lugar — é ele que
declara `provide 'require'` e satisfaz a dependência do `ox_lib`.

---

## 7. `server.cfg` da F4

### 7.1 Convars do inventário (antes do `ensure`)

```cfg
setr inventory:framework "qbx"      # obrigatório para o qbx_core
setr inventory:target "true"        # usa ox_target
setr inventory:slots 50             # slots por jogador
setr inventory:weight 30000         # peso máximo em gramas (30 kg)
```

O padrão do `ox_inventory` é `esx`. Sem `inventory:framework "qbx"` o
`qbx_core` **não sobe** (§11.2).

### 7.2 Ordem de `ensure` (e por quê)

```cfg
ensure mapmanager
ensure spawnmanager
ensure baseevents
ensure chat

ensure oxmysql
ensure cfxlua-require
ensure ox_lib
ensure ox_target      # precisa subir ANTES do ox_inventory (aviso oficial)
ensure ox_inventory

ensure qbx_core
ensure qbx_vehicles
```

| Ordem | Motivo |
|---|---|
| `oxmysql` antes de tudo que usa banco | `ox_lib`/`qbx_core` carregam `@oxmysql/lib/MySQL.lua` |
| `cfxlua-require` antes do `ox_lib` | `ox_lib` declara `dependencies { 'require' }` |
| `ox_lib` antes de `ox_target`/`ox_inventory`/`qbx_core` | todos carregam `@ox_lib/init.lua` |
| `ox_target` antes de `ox_inventory` | sem isso: `Warning: ox_target is not loaded - it should start before ox_inventory` |
| `ox_inventory` antes de `qbx_core` | o core valida `ox_inventory ≥ 2.42.1` no boot |
| `qbx_core` antes de `qbx_vehicles` | `qbx_vehicles` usa `@qbx_core/modules/lib.lua` e `require '@qbx_core.modules.hooks'` |

> `basic-gamemode` **saiu** do `server.cfg` (a pasta continua em `[gamemodes]`).
> Ele respawna todo mundo no mapa `skater` e briga com o multichar/spawn do
> `qbx_core`.

### 7.3 ACEs: por que essa parte existe

```cfg
add_principal identifier.license2:<license do dono> group.admin
add_ace group.admin admin allow
add_ace group.admin command allow
add_ace group.admin command.quit deny
add_ace group.admin command.add_ace deny
add_ace group.admin command.add_principal deny
add_ace group.admin command.remove_ace deny
add_ace group.admin command.remove_principal deny
```

Os comandos do Qbox (`/car`, `/tp`, `/tpm`, `/revive`, `/setjob`…) são
registrados como **restricted** para o principal `group.admin`. Ao registrar, o
`ox_lib` tenta criar o ACE em runtime:

```lua
-- ox_lib/imports/addCommand/server.lua
if not IsPrincipalAceAllowed(restricted, ace) then
    lib.addAce(restricted, ace)   -- ExecuteCommand("add_ace ...")
end
```

`ExecuteCommand` chamado **de dentro de um script** roda no contexto do recurso,
não no do console — e recurso não tem permissão de mexer em ACE. Resultado: 20
linhas de `Access denied for command add_ace.` por boot (§11.8).

Declarando o ACE no `cfg`, o `IsPrincipalAceAllowed` já responde `true`, o
`ox_lib` não tenta criar nada e o boot fica limpo. O `command allow` dá ao grupo
admin todos os comandos; os quatro `deny` impedem que um admin **no jogo** se dê
permissões novas (quem edita ACE é o `cfg`, revisado e versionado).

O `group.admin` neste servidor é o dono. **O `add_principal` é obrigatório no
`cfg`**: o txAdmin v8.1.2 só escreve essa linha durante o *recipe* (instalação) —
ele **não** cria o principal a cada boot (conferido no bundle do monitor:
`grep -c add_principal core/index.js` → 1, dentro do `handleRecipe`). Sem a
linha, o `group.admin` fica vazio e todo comando restrito é negado.

O `admin allow` é um ACE **separado** de `command allow`: o `qbx_core` exige
`IsPlayerAceAllowed(source, 'admin')` dentro de `IsOptin()` antes de rodar
qualquer comando de admin (`requireOptIn = true`). Sem ele o `/optin` não faz
nada e o `/setjob` responde *"You are not opted in for admin duty"*.
Ver `docs/_lab/f4d-police.md` §7.

---

## 8. Ajustes de configuração do `qbx_core`

Três arquivos foram enxugados para refletir **o que está instalado**. Sem isso o
boot enche de `warn` (ou o personagem quebra no primeiro login).

### 8.1 `config/shared.lua` — `starterItems`

Original: `phone`, `id_card` e `driver_license`. Os dois últimos usam
`exports.qbx_idcard:GetMetaLicense(...)` e dão `assert` se o resource
`qbx_idcard` não estiver rodando. Como ele não faz parte da F4:

```lua
-- F4: apenas itens que existem no ox_inventory deste servidor.
-- id_card/driver_license exigem o resource qbx_idcard (fase futura).
starterItems = {
    { name = 'phone', amount = 1 },
}
```

### 8.2 `config/client.lua` — `startingApartment`

```lua
startingApartment = false, -- F4: sem qbx_spawn instalado -> usa defaultSpawn do core
```

Com `true` o core tenta abrir o seletor de apartamento, que mora no `qbx_spawn`.
Desligado, o personagem nasce no `defaultSpawn`:

```lua
defaultSpawn = vec4(-540.58, -212.02, 37.65, 208.88),
```

### 8.3 `config/server.lua` — `characterDataTables`

O core valida no boot se cada tabela listada existe (para apagar as linhas quando
o personagem é deletado). O padrão traz `properties`, `bank_accounts_new`,
`npwd_*`, etc. — nada disso está instalado. Reduzido ao que existe:

```lua
characterDataTables = {
    {'player_vehicles', 'citizenid'},
    {'player_groups',   'citizenid'},
    {'players',         'citizenid'},
},
```

Sem esse ajuste: uma linha de `Warning: Table '<x>' does not exist in database,
please remove it from qbx_core/config/server.lua or create the table` para cada
tabela fantasma (§11.5).

---

## 9. Validação

### 9.1 Boot

```bash
fivem restart -y
fivem boot | grep -E "Started resource|Database server|denied|Warning"
```

```text
[           resources] Started resource monitor
[           resources] Started resource mapmanager
[           resources] Started resource spawnmanager
[           resources] Started resource baseevents
[           resources] Started resource chat
[           resources] Started resource oxmysql
[           resources] Started resource cfxlua-require
[           resources] Started resource ox_lib
[           resources] Started resource ox_target
[           resources] Started resource ox_inventory
[           resources] Started resource qbx_core
[           resources] Started resource qbx_vehicles
[      script:oxmysql] [11.8.6-MariaDB-5ubuntu0.1 from Ubuntu] Database server connection established!
```

Sem `Warning`, sem `SCRIPT ERROR`, sem `Access denied`.

### 9.2 Inventário e core

```text
[ script:ox_inventory] [ox_inventory] [INFO] Inventory has loaded 218 items
[     script:qbx_core]
[     script:qbx_core] Welcome to Qbox!
```

### 9.3 Banco

```bash
fivem db
```

```text
Banco (MariaDB local)
  versao : 11.8.6-MariaDB-5ubuntu0.1 from Ubuntu
  banco  : qbox (0.31 MB)
  tabelas: 6
  jogadores: 0
  conexoes: 11 (64 max)
  backup : /opt/fivem/backups/db/qbox-20261031-165032.sql.gz
```

### 9.4 Backup do banco

```bash
fivem db backup
```

```text
backup: /opt/fivem/backups/db/qbox-20261031-165032.sql.gz (4.0K)
retencao: 1 arquivos em /opt/fivem/backups/db
```

O comando faz `mysqldump --single-transaction --quick --routines --events`,
comprime, testa o `.gz` (`gzip -t`), deixa o arquivo em `600` e mantém os **14**
mais novos. Rode antes de qualquer `apt upgrade` do MariaDB, antes de importar
resource novo e antes de mexer em config do framework.

### 9.5 Teste no jogo (o que falta)

No PC com GTA V + FiveM, na mesma LAN:

1. **F8** → `connect 192.168.1.1:30120`
2. criar personagem (multichar do `qbx_core`)
3. conferir: nasce em `-540.58, -212.02, 37.65`, abre o inventário (tecla `TAB`
   ou `/inventory`), tem 1 celular, sem erro no canto da tela.

No servidor, depois do login:

```bash
mariadb qbox -e "SELECT citizenid, name, job, JSON_EXTRACT(money,'$.cash') AS cash FROM players;"
```

Se aparecer a linha do personagem, a F4 está fechada de ponta a ponta.

**Resultado do primeiro join (31/10 17:14):** o personagem foi criado
(`Pikolino`, `citizenid JEN7XNKL`) e o chat funcionou, mas o ped **não era
renderizado** na tela do cliente — andava e dirigia, invisível. Causa e correção
em §11.11.

**Segundo join (31/10 18:37):** ped **visível** depois do *Play*
(`spawnAt: vis=true alpha=255 cam=-1`), anda e dirige. Inventário/celular conferidos
no banco em 31/10 19:15 (`players.inventory`: `phone` nos 2 personagens) e aparência
na F4b (`f4b-aparencia.md`). Checklist da F4 fechado.

---

## 10. Operação no dia a dia

```bash
fivem                  # status (versão, online, WAN)
fivem restart -y       # aplicar mudanças de cfg
fivem log -f           # log ao vivo
fivem db               # versão, tabelas, tamanho, último backup
fivem db backup        # dump comprimido + retenção de 14
mariadb qbox -e "SHOW TABLES;"
```

Console de jogo (comandos como `/car`, `/tp`) é o do **painel**:
`http://192.168.1.1:40120` (LAN) ou `http://100.64.0.10:40120` (tailnet).

> Continua valendo: `fivem send`/`fivem say` não funcionam no modo txAdmin — o
> FIFO fala com o monitor, não com o servidor.

---

## 11. Erros e correções

### 11.1 `mariadb-server` não estava instalado (porta 3306 livre)

Esperado: o host não tinha banco. O detalhe é que **não havia** nem
`mysql-common` compilado com servidor — só a biblioteca cliente
(`libmysqlclient24`), dependência de outro pacote. Instalar `mariadb-server`
resolveu e o `apt` puxou o resto.

### 11.2 `inventory:framework must be set to "qbx"` (servidor encerra no boot)

O `qbx_core` valida quatro coisas antes de subir:

```lua
if not lib.checkDependency('ox_lib', '3.20.0', true) then ...
elseif not lib.checkDependency('ox_inventory', '2.42.1', true) then ...
elseif GetConvar('inventory:framework', '') ~= 'qbx' then ...
elseif GetConvarInt('onesync_enableInfinity', 0) ~= 1 then ...
```

O `ox_inventory` usa `esx` como padrão (`GetConvar('inventory:framework', 'esx')`).
Sem a convar `setr inventory:framework "qbx"`, o core chama
`ExecuteCommand('quit immediately')` e o servidor morre em loop
(`Restart=always`).

**Correção:** a seção §7.1, colocada **antes** dos `ensure`.

### 11.3 `ox_inventory` não carrega o bridge: `qbx_vehicles v1.2.0 or higher is required`

```text
[ script:ox_inventory] SCRIPT ERROR: ... an error occurred while loading module 'server'
[ script:ox_inventory] 	@ox_inventory/server.lua:3: an error occurred while loading module 'modules.bridge.server'
[ script:ox_inventory] 	@ox_inventory/modules/bridge/qbx/server.lua:2: qbx_vehicles v1.2.0 or higher is required
```

O bridge Qbox do inventário depende de **dois** recursos: `qbx_core` e
`qbx_vehicles`. O `qbx_vehicles` não estava na lista inicial (o Qbox trata como
"recurso do framework", mas é baixado à parte). Além do erro, o
`qbx_core/server/vehicle-persistence.lua` tem
`assert(lib.checkDependency('qbx_vehicles', '1.4.1', true))`.

**Correção:** baixar e extrair `qbx_vehicles` (§6.3), garantir
`ensure qbx_vehicles` **depois** do `qbx_core` e importar o `vehicles.sql`.

### 11.4 `Warning: ox_target is not loaded - it should start before ox_inventory`

O `ox_inventory` procura o `ox_target` no `onResourceStart`. A ordem no `cfg`
estava `ox_inventory` → `ox_target`.

**Correção:** inverter (§7.2). O aviso sumiu no boot seguinte.

### 11.5 `Warning: Table '<x>' does not exist in database ...` (7 linhas)

`properties`, `bank_accounts_new`, `playerskins`, `player_mails`,
`player_outfits`, `player_vehicles` (antes do SQL), e as `npwd_*`: todas listadas
em `characterDataTables` sem existir no banco.

**Correção:** reduzir a lista às três tabelas reais (§8.3). O aviso de
`player_vehicles` desapareceu quando o `vehicles.sql` foi importado; os outros
com o ajuste do config.

### 11.6 `assert(GetResourceState('qbx_idcard') == 'started', ...)` ao criar personagem

Os `starterItems` padrão dão `id_card` e `driver_license`, mas o metadata deles
sai de `exports.qbx_idcard:GetMetaLicense(...)`. Sem o resource, o primeiro login
estoura um `assert` no meio da criação do personagem.

**Correção:** `starterItems` só com `phone` (§8.1). `id_card` volta quando o
`qbx_idcard` (e o `qbx_licenses`) entrarem.

### 11.7 Personagem nascendo no lugar errado / pedindo apartamento

`startingApartment = true` mostra o seletor de apartamento do `qbx_spawn`. Sem
esse resource, o fluxo trava.

**Correção:** `startingApartment = false` (§8.2) → spawn no `defaultSpawn` do
core.

### 11.8 `Access denied for command add_ace.` — 20× por boot

```text
[                 cmd] Access denied for command add_ace.
[                 cmd] Access denied for command add_ace.
... (20 linhas)
```

Origem: `ox_lib/resource/acl/server.lua:19`, chamado por
`ox_lib/imports/addCommand/server.lua:156` quando um comando `restricted` é
registrado, e por `qbx_core/server/functions.lua:299` (`AddPermission`).

Causa: `ExecuteCommand` a partir de um script executa **como o recurso**, que não
tem o ACE `command.add_ace`. O console recusa, e o `ox_lib` tenta de novo no boot
seguinte (o ACE nunca foi criado).

**Correção:** declarar os ACEs no `server.cfg` (§7.3). Com
`add_ace group.admin command allow`, o `IsPrincipalAceAllowed` do `ox_lib`
devolve `true` e nenhum `add_ace` é tentado. Verificado: 20 → 0 linhas.

> Efeito colateral documentado: o comando `/addpermission` do Qbox (que usa
> `AddPermission` → `lib.addAce`) também é negado. É o comportamento desejado —
> permissão de admin se edita no `cfg`, não pelo jogo.

### 11.9 `No such command a.` / `No such command ver.` (cosmético, origem não confirmada)

```text
[                 cmd] No such command a.
[                 cmd] No such command ver.
```

Duas linhas, uma vez por boot, sempre no fim da sequência de `Started resource`.
O que já foi descartado:

- não vem de nenhum script do `server-data` (`grep -rn ExecuteCommand
  resources/` só acha o `add_ace` do ox_lib, os `txa*` do monitor e um
  `quit immediately`);
- não vem do `fivem.service`, do `fivem-preflight` nem do CLI `fivem`;
- **permanece** com o servidor reduzido a `mapmanager`, `spawnmanager`,
  `baseevents` e `chat` (teste de bisseção, com todos os `ensure` da F4
  comentados);
- a partir do log do txAdmin, só existe com o `cfg` da F4 (boots da F2 não têm).

Não afeta nada: o servidor sobe, o banco conecta, o join funciona. Fica
registrado como ruído cosmético do par artefato 38055 + txAdmin 8.1.2 em modo
monitor, para não perder tempo de quem vier depois. Se algum dia isso virar
problema, o próximo passo é `strace -f -e trace=write` no processo pai durante um
boot para identificar quem escreve no stdin do servidor filho.

### 11.10 `Argument count mismatch (passed 1, wanted 2)` continua

Já documentado na F2 (§4.3) e na F2b (§5.3): é o txAdmin mandando
`sets sv_allowlistInstructions ""` (valor vazio = 1 argumento). Cosmético,
persistente no 8.1.2, sem efeito.

### 11.11 Personagem criado, mas invisível na tela

Sintoma: multichar cria o personagem, o chat funciona, o ped anda e dirige
(`F8` sem erro), mas nada é renderizado no cliente. No banco a linha existia
(`citizenid JEN7XNKL`, cid 1) e a posição salva era
`-2163.87, 1134.51, -24.37` — exatamente o preview do multichar
(`characters.locations[3]`), ou seja, o ped nunca foi teleportado.

Causa: `spawnAt()` do `qbx_core` chamava `exports.spawnmanager:spawnPlayer`
(fluxo legado). Depois do `SetPlayerModel` feito pelo multichar, o `spawnPlayer`
do `spawnmanager` cai no caminho de "freeze" e devolve o ped invisível/sem
colisão.

Correção em `qbx_core/client/character.lua` (backup em
`backups/qbx_core-character.lua.f4-20261031-172141`):

- `spawnAt()` deixa de usar `spawnmanager` e faz
  `RequestCollisionAtCoord` → `NetworkResurrectLocalPlayer` → `SetEntityVisible`
  / `SetEntityCollision` / `SetPlayerControl`, `ShutdownLoadingScreen` e fade-in;
- reaplica a visibilidade depois do fade (algum script pode mexer no meio);
- `spawnLastLocation()` ganha guarda `isInvalidSpawnPosition()`: posição igual ao
  preview do multichar (±3 m) ou `(0,0)` cai no `defaultSpawn`;
- diagnóstico no F8:
  `[qbx_core] spawnAt: visible=... model=... coords=...`.

### 11.12 `SCRIPT ERROR ... playerskins` a cada carregamento de personagem

```text
[script:qbx_core] SCRIPT ERROR: @qbx_core/server/character.lua:38: qbx_core was unable to execute a query!
[script:qbx_core] Query: SELECT * FROM playerskins WHERE citizenid = ? AND active = 1
[script:qbx_core] Table 'qbox.playerskins' doesn't exist
```

O `qbx_core 1.24.1` consulta `playerskins` em
`server/storage/players.lua:141` (integração com `illenium-appearance` /
`qb-clothing`), mas **nenhuma migration do core cria a tabela**. Sem resource de
aparência, cada login/logout gera um `SCRIPT ERROR` com stack do `oxmysql`.

**Correção:** tabela vazia (o core só faz `SELECT`):

```bash
mariadb qbox < $HOME/FIVEM/scripts/migrations/001-qbx-playerskins.sql
mariadb qbox -e "SELECT COUNT(*) FROM playerskins;"   # 0
```

A migration é idempotente (`CREATE TABLE IF NOT EXISTS`) e está versionada em
`scripts/migrations/`. Backup do banco feito antes
(`/opt/fivem/backups/db/qbox-20261031-175333.sql.gz`). O aviso gêmeo
`npwd_marketplace_listings` aparece 1× e é inofensivo (sem `npwd` instalado).

### 11.13 Ped invisível de novo, multichar sem ped e gênero trocado

Três causas diferentes, todas na mesma sessão:

1. **O patch do §11.11 não estava valendo.** O `qbx_core` subiu às 17:22:19 e o
   `character.lua` foi editado às 18:10 — script de cliente só é entregue com
   `restart` do resource (ou do serviço). Confirmar com
   `journalctl -u fivem | grep "Started resource qbx_core"` antes de acusar o
   código. F8 do join antigo mostrava o print velho
   (`spawnAt: visible=... model=... coords=...`).
2. **Na escolha de personagem o ped não aparecia** (depois do *Play* aparecia).
   `SetPlayerModel()` troca a entidade do ped e o `cache.ped` do `ox_lib` só
   acompanha a cada 100 ms: `SetEntityCoords`/`SetEntityVisible` iam para a
   entidade antiga e o ped novo ficava fora do enquadramento da câmera.
   Correção: resolver `PlayerPedId()` depois do `previewPed()` (esperando
   `DoesEntityExist`) e usar essa referência; `unhidePed('preview')` antes da câmera.
3. **Personagem masculino com corpo/roupa feminina.** Sem resource de aparência
   ninguém grava `playerskins`; `getPreviewPedData` devolve `nil` e o preview cai
   em `randomPed()`, que **sorteia** o modelo. Correção: `setPedModelByGender()`
   (`mp_m_freemode_01`/`mp_f_freemode_01` por `charinfo.gender`) +
   `SetPedDefaultComponentVariation`, usado no preview e logo depois do
   `createCharacter`.

Diagnóstico (F8): `[qbx_core] spawnAt|preview|pedfix: vis= alpha= model= interior=
room= cam= switch= tut= dead=` e o comando `pedfix` para reaplicar sem relogar.
`cam=-1`/`cam=0` = câmera do jogo; valor > 0 = câmera de script ainda ativa.

> Quando entrar o `illenium-appearance` (F4b), ele passa a gravar `playerskins`
> e o fallback por gênero deixa de ser usado — fica só como rede de segurança.

---

## 12. Checklist da F4

- [x] MariaDB instalado, habilitado no boot, escutando **só** em `127.0.0.1`
- [x] tuning aplicado (`99-fivem.cnf`) e versionado em `templates/`
- [x] banco `qbox` + usuário `qbox@127.0.0.1` com senha aleatória
- [x] `mysql_connection_string` no `secrets.cfg` (`600`, fora do Git)
- [x] `qbx_core.sql` e `vehicles.sql` importados
- [x] 6 recursos baixados, com SHA-256 em `packages/SHA256SUMS`
- [x] `cfxlua-require` presente (`provide 'require'`)
- [x] ordem de `ensure` correta (ox_target antes de ox_inventory)
- [x] convars do inventário (`qbx`, 50 slots, 30 kg)
- [x] configs do `qbx_core` ajustadas (starter items, spawn, tabelas)
- [x] ACEs de `group.admin` no `cfg` (boot sem `Access denied`)
- [x] boot limpo, 13 resources, `Database server connection established!`
- [x] `fivem db` e `fivem db backup` no CLI
- [x] `templates/server.cfg` e `templates/mariadb-99-fivem.cnf` sincronizados
- [x] `spawnAt` corrigido (ped visível, sem `spawnmanager` legado — §11.11)
- [x] preview do multichar com ped na câmera e gênero respeitado (§11.13)
- [x] ped visível depois do *Play* (confirmado no cliente em 31/10 18:37)
- [x] inventário (`TAB`) + celular inicial conferidos (31/10 19:15: `players.inventory` dos 2 personagens tem `phone`)
- [x] migration `playerskins` aplicada (sem `SCRIPT ERROR` no login — §11.12)
- [ ] **join + criação de personagem no cliente** (§9.5)
- [ ] `qbx_idcard`/`qbx_licenses` (F4b, opcional) para `id_card`/CNH

---

## 13. Próximo passo

Com a F4 fechada, a ordem que faz sentido é:

1. **F4c (curta):** `qbx_idcard` + `qbx_licenses` para devolver
   `id_card`/`driver_license`; `qbx_spawn` se quisermos apartamento.
   (A F4b virou a aparência — `illenium-appearance`, ver `f4b-aparencia.md`.)
2. **F5:** backup automatizado (`restic` + `fivem db backup` + `txData`),
   hardening (fail2ban já ativo, revisar cgroup e `sv_` perigosas),
   monitoramento e auditoria de recursos de terceiros.
3. **F6:** revisão do tutorial e publicação.
4. **F3 (WAN):** só com aprovação explícita do dono — e lembrando que a F3 inclui
   metadados no **portal.cfx.re**, porque `sv_projectName`/`sv_projectDesc` não
   são mais lidos do `server.cfg`.

---

*Documento gerado a partir do host de teste. Comandos e saídas reais; nenhuma
credencial (license key, senha do banco, webhooks) aparece aqui de propósito.*
