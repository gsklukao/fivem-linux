# 5. Banco de dados e Qbox

**Ao final:** o servidor tem banco de dados, criação de personagem, inventário e
interação com o mapa.

Rode tudo como root (`sudo -i`).

## Passo 1: instale o MariaDB

```bash
apt install -y mariadb-server
mariadb --version
```

O Qbox exige MariaDB **10.9 ou mais novo**. O Ubuntu 24.04 já atende. MySQL não é
suportado.

```bash
install -m 644 "$HOME/FIVEM/templates/mariadb-99-fivem.cnf" /etc/mysql/mariadb.conf.d/99-fivem.cnf
systemctl restart mariadb
ss -lnt | grep 3306
```

A saída deve mostrar `127.0.0.1:3306`, nunca `0.0.0.0:3306`.

> O arquivo reserva 512 MB de memória para o banco
> (`innodb_buffer_pool_size`). Em VPS de 4 GB, troque para `256M`.

## Passo 2: crie o banco e o usuário

O bloco gera uma senha aleatória, cria o usuário e grava a conexão no
`secrets.cfg` sem mostrar a senha na tela:

```bash
SENHA=$(openssl rand -hex 24)

mariadb <<SQL
CREATE DATABASE qbox CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'qbox'@'127.0.0.1' IDENTIFIED BY '$SENHA';
CREATE USER 'qbox'@'localhost' IDENTIFIED BY '$SENHA';
GRANT ALL PRIVILEGES ON qbox.* TO 'qbox'@'127.0.0.1', 'qbox'@'localhost';
SQL

sed -i "s|^set mysql_connection_string .*|set mysql_connection_string \"mysql://qbox:$SENHA@127.0.0.1/qbox?charset=utf8mb4\"|" \
  /opt/fivem/server-data/secrets.cfg
```

Teste a conexão com o usuário novo:

```bash
MYSQL_PWD="$SENHA" mariadb -h 127.0.0.1 -u qbox qbox -e 'SELECT CURRENT_USER();'
unset SENHA
ls -l /opt/fivem/server-data/secrets.cfg
```

O `SELECT` deve responder `qbox@127.0.0.1` (ou `qbox@localhost`), e o arquivo deve
continuar `-rw-------` com dono `fivem`.

## Passo 3: baixe os resources

```bash
cd /opt/fivem/packages
for repo in Qbox-project/qbx_core Qbox-project/qbx_vehicles \
            overextended/ox_lib overextended/oxmysql \
            overextended/ox_inventory overextended/ox_target; do
  nome=${repo##*/}
  curl -fsSL -o "$nome.zip" \
    "https://github.com/$repo/releases/latest/download/$nome.zip" \
    && echo "ok    $nome" || echo "FALHA $nome"
done
sha256sum ./*.zip | tee -a SHA256SUMS
```

As seis linhas devem começar com `ok`.

## Passo 4: extraia

```bash
cd /opt/fivem/server-data/resources
mkdir -p "[ox]" "[qbox]"
for nome in ox_lib oxmysql ox_inventory ox_target; do
  unzip -qo "/opt/fivem/packages/$nome.zip" -d "[ox]"
done
for nome in qbx_core qbx_vehicles; do
  unzip -qo "/opt/fivem/packages/$nome.zip" -d "[qbox]"
done
chown -R fivem:fivemadm "[ox]" "[qbox]"
ls "[ox]" "[qbox]"
```

A pasta `[ox]` deve ter também o `cfxlua-require`. Ele vem dentro do zip do
`ox_lib` e é obrigatório.

## Passo 5: crie as tabelas

```bash
R=/opt/fivem/server-data/resources
mariadb qbox < "$R/[qbox]/qbx_core/qbx_core.sql"
mariadb qbox < "$R/[qbox]/qbx_vehicles/vehicles.sql"
mariadb qbox < "$HOME/FIVEM/scripts/migrations/001-qbx-playerskins.sql"
mariadb qbox -e 'SHOW TABLES;'
```

Devem aparecer `bans`, `player_groups`, `player_vehicles`, `players` e
`playerskins`. As tabelas `users` e `ox_inventory` são criadas no primeiro boot.

> Não rode `fivem db migrate` agora. Ele aplica todas as migrations do repositório,
> e várias dependem de resources que você ainda não instalou.

## Passo 6: ajuste o `qbx_core`

O padrão do `qbx_core` conta com resources que só entram no capítulo 6. Faça três
ajustes.

```bash
cd "/opt/fivem/server-data/resources/[qbox]/qbx_core/config"
cp -a shared.lua shared.lua.orig
cp -a server.lua server.lua.orig
```

**a) Apartamento inicial.** Desligue:

```bash
sed -i 's/startingApartment = true/startingApartment = false/' client.lua
grep -n startingApartment client.lua
```

**b) Itens iniciais.** Abra `nano shared.lua` e troque o bloco `starterItems`
inteiro por:

```lua
    starterItems = {
        { name = 'phone', amount = 1 },
    },
```

Os documentos do bloco original exigem o `qbx_idcard`. Sem ele, criar personagem
dá erro.

**c) Tabelas do personagem.** Abra `nano server.lua` e troque o bloco
`characterDataTables` inteiro por:

```lua
    characterDataTables = {
        {'playerskins', 'citizenid'},
        {'player_vehicles', 'citizenid'},
        {'player_groups', 'citizenid'},
        {'players', 'citizenid'},
    },
```

Essa lista diz o que apagar junto com um personagem. Só pode ter tabelas que
existem.

## Passo 7: troque o `server.cfg`

```bash
install -m 640 -o fivem -g fivemadm \
  "$HOME/FIVEM/templates/server-base.cfg" /opt/fivem/server-data/server.cfg
chown -R fivem:fivemadm "/opt/fivem/server-data/resources/[qbox]"
fivem restart -y
fivem log 150 | grep -E 'Started resource|connection established|SCRIPT ERROR|Access denied'
```

O log deve ter `Database server connection established!`, `Started resource
qbx_core` e nenhum `SCRIPT ERROR`.

A ordem dos `ensure` importa. Mantenha a do arquivo:

| Regra | Motivo |
|---|---|
| `oxmysql` e `ox_lib` primeiro | os outros dependem deles |
| `cfxlua-require` antes do `ox_lib` | o `ox_lib` exige |
| `ox_target` antes do `ox_inventory` | o inventário procura o target ao subir |
| `ox_inventory` antes do `qbx_core` | o core confere a versão do inventário |
| `qbx_core` antes de qualquer `qbx_*` | todos usam o core |

## Passo 8: vire administrador

1. Entre no servidor uma vez.
2. No txAdmin, abra **Players**, clique no seu nome e veja a aba de identificadores.
3. Copie o número que vem depois de `fivem:`.
4. Rode `fivem edit`, tire o `#` da linha abaixo e coloque o seu número:

   ```cfg
   add_principal identifier.fivem:<SEU_ID_FIVEM> group.admin
   ```

5. Rode `fivem restart`.
6. No jogo, digite `/optin` para entrar em modo admin. Depois teste `/car sultan`.

## Passo 9: teste no jogo

- [ ] A tela de criação de personagem abre
- [ ] O personagem nasce e aparece na tela
- [ ] `TAB` abre o inventário com um celular
- [ ] Depois de sair e voltar, o personagem continua lá

Confira no banco:

```bash
mariadb qbox -e 'SELECT citizenid, name FROM players;'
```

## Problemas comuns

| Mensagem ou sintoma | Correção |
|---|---|
| `inventory:framework must be set to "qbx"` | mantenha `setr inventory:framework "qbx"` antes dos `ensure` |
| `qbx_vehicles v1.2.0 or higher is required` | instale o `qbx_vehicles` e dê `ensure` depois do `qbx_core` |
| `Table '<nome>' does not exist in database` | tire essa tabela de `characterDataTables` (passo 6c) |
| `Table 'qbox.playerskins' doesn't exist` | rode a migration `001` (passo 5) |
| `qbx_idcard resource not found` | refaça o passo 6b |
| `Access denied for command add_ace` | mantenha as linhas `add_ace group.admin` do `server.cfg` |
| `You are not opted in for admin duty` | digite `/optin` no jogo; não funciona pelo console do txAdmin |
| `Access denied for user 'qbox'` | a senha do `secrets.cfg` não é a do banco: rode `ALTER USER` com senha nova para os dois usuários e atualize o arquivo |
| Personagem invisível | instale a aparência ([capítulo 6](06-recursos.md#aparência-e-roupas)); se continuar, veja [`f4-qbox-mariadb.md`](_lab/f4-qbox-mariadb.md), seções 11.11 e 11.13 |

**Próximo:** [6. Recursos de roleplay](06-recursos.md)
