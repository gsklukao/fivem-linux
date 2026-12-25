# 6. Recursos de roleplay

**Ao final:** você sabe instalar qualquer resource com segurança e tem os blocos
principais de um servidor de RP.

Instale **um bloco por vez**, na ordem em que aparecem, e teste no jogo antes do
próximo. Se algo quebrar, você sabe quem foi.

Rode tudo como root (`sudo -i`).

## Antes de começar

### Carregue as funções de instalação

Cole no terminal. Elas valem só para a sessão atual; se abrir outro terminal, cole
de novo.

```bash
RES=/opt/fivem/server-data/resources
PKG=/opt/fivem/packages
PATCHES="$HOME/FIVEM/patches"

# uso interno: _colocar <pasta de origem> <nome> <[categoria]>
_colocar() {
  local origem="$1" destino="$RES/$3/$2"
  # alguns pacotes trazem o resource numa subpasta com o mesmo nome
  [ -f "$1/$2/fxmanifest.lua" ] && origem="$1/$2"
  if [ ! -f "$origem/fxmanifest.lua" ]; then echo "sem fxmanifest.lua: $2" >&2; return 1; fi
  if [ -e "$destino" ]; then echo "ja existe: $destino" >&2; return 1; fi
  mkdir -p "$RES/$3" && cp -r "$origem" "$destino" &&
    chown -R fivem:fivemadm "$RES/$3" && echo "instalado: $destino"
}

# instalar_release dono/repo "[categoria]"          -> ultima versao publicada
instalar_release() {
  local nome=${1##*/} tmp
  tmp=$(mktemp -d)
  curl -fsSL -o "$PKG/$nome.zip" \
    "https://github.com/$1/releases/latest/download/$nome.zip" || return 1
  sha256sum "$PKG/$nome.zip" | tee -a "$PKG/SHA256SUMS"
  unzip -qo "$PKG/$nome.zip" -d "$tmp" || return 1
  _colocar "$tmp" "$nome" "$2"
}

# instalar_ref dono/repo <tag|commit|branch> "[categoria]" -> versao escolhida
instalar_ref() {
  local nome=${1##*/} tmp
  tmp=$(mktemp -d)
  curl -fsSL -o "$PKG/$nome-$2.tar.gz" \
    "https://codeload.github.com/$1/tar.gz/$2" || return 1
  sha256sum "$PKG/$nome-$2.tar.gz" | tee -a "$PKG/SHA256SUMS"
  tar -xzf "$PKG/$nome-$2.tar.gz" -C "$tmp" --strip-components=1 || return 1
  _colocar "$tmp" "$nome" "$3"
}

# aplicar_patch "[categoria]/resource" nome-do-patch  -> testa antes de aplicar
aplicar_patch() {
  ( cd "$RES/$1" || exit 1
    patch -p1 --forward --dry-run < "$PATCHES/$2.patch" >/dev/null ||
      { echo "NAO aplica nesta versao: $2" >&2; exit 1; }
    patch -p1 --forward < "$PATCHES/$2.patch" && chown -R fivem:fivemadm . )
}
```

### O ciclo de cada bloco

1. Faça backup do banco: `fivem db backup`.
2. Instale e importe o SQL, se houver.
3. Acrescente as linhas `ensure` no fim do `server.cfg` (`fivem edit`), **na ordem
   mostrada**.
4. Reinicie e procure erros:

   ```bash
   fivem restart -y
   fivem log 300 | grep -E 'SCRIPT ERROR|Access denied|Couldn.t find'
   ```

   Nenhuma linha significa que subiu limpo.
5. Teste no jogo.

**Para desfazer:** comente os `ensure` do bloco e reinicie.

> Resource de terceiros roda com os poderes do seu servidor. Baixe só do
> repositório oficial e desconfie de pacotes "vazados".

## Aparência e roupas

Criação de personagem, lojas de roupa e barbearia.

```bash
instalar_ref iLLeniumStudios/illenium-appearance v5.7.0 "[standalone]"
mariadb qbox < "$HOME/FIVEM/scripts/migrations/002-illenium-appearance.sql"
```

```cfg
setr illenium-appearance:locale "pt-BR"
ensure illenium-appearance
```

**Teste:** crie um personagem novo, mude o cabelo numa barbearia, saia e volte. A
aparência deve continuar.

## Documentos e prefeitura

RG, passaporte e CNH.

```bash
instalar_ref BaziForYou/MugShotBase64 main "[standalone]"
instalar_ref Qbox-project/qbx_idcard 6462f33 "[qbox]"
instalar_ref Qbox-project/qbx_cityhall main "[qbox]"

aplicar_patch "[qbox]/qbx_idcard"   qbx_idcard-f4c
aplicar_patch "[qbox]/qbx_cityhall" qbx_cityhall-f4c
aplicar_patch "[qbox]/qbx_cityhall" qbx_cityhall-f4c1-cnh
aplicar_patch "[ox]/ox_inventory"   ox_inventory-f4c-itens

"$HOME/FIVEM/scripts/install-local.sh" srv1_documentos
```

O `qbx_idcard` usa um commit fixo porque o patch foi feito para ele.

Devolva os documentos aos itens iniciais. O primeiro comando recupera o arquivo que
você guardou no capítulo 5:

```bash
cp -a "$RES/[qbox]/qbx_core/config/shared.lua.orig" "$RES/[qbox]/qbx_core/config/shared.lua"
aplicar_patch "[qbox]/qbx_core" qbx_core-f4f-starteritems
aplicar_patch "[qbox]/qbx_core" qbx_core-f4c1-nasce-sem-cnh
```

```cfg
ensure srv1_documentos
ensure MugShotBase64
ensure qbx_idcard
ensure qbx_cityhall
```

**Teste:** um personagem novo nasce com RG e passaporte. Na prefeitura, peça a CNH
e use o item para ver a carteira.

## Banco

```bash
instalar_release Renewed-Scripts/Renewed-Banking "[standalone]"
aplicar_patch "[standalone]/Renewed-Banking" Renewed-Banking-f4e-locale
mariadb qbox < "$RES/[standalone]/Renewed-Banking/Renewed-Banking.sql"
```

Não renomeie a pasta: a interface depende do nome. Crie as contas das corporações,
senão multas e serviços não são depositados:

```bash
mariadb qbox <<'SQL'
INSERT IGNORE INTO bank_accounts_new (id, amount, transactions, auth, isFrozen, creator) VALUES
  ('police',    0, '[]', '[]', 0, NULL),
  ('ambulance', 0, '[]', '[]', 0, NULL),
  ('mechanic',  0, '[]', '[]', 0, NULL),
  ('cardealer', 0, '[]', '[]', 0, NULL);
SQL
```

```cfg
ensure Renewed-Banking
```

**Teste:** abra um caixa eletrônico, saque e deposite.

## Veículos: chaves, loja e garagem

```bash
instalar_release Qbox-project/qbx_vehiclekeys "[qbox]"
instalar_ref     Qbox-project/qbx_vehicleshop main "[qbox]"
instalar_release Qbox-project/qbx_garages "[qbox]"
mariadb qbox < "$RES/[qbox]/qbx_vehicleshop/vehshop.sql"
```

Não importe o `migrate.sql` da loja: ele é só para quem vem de uma versão antiga.

```cfg
ensure qbx_vehiclekeys
ensure qbx_vehicleshop
ensure qbx_garages
```

**Teste:** compre um carro, tranque com `L`, guarde numa garagem e retire.

## Spawn e casas

```bash
instalar_release Qbox-project/qbx_spawn "[qbox]"
aplicar_patch "[qbox]/qbx_spawn" qbx_spawn-f4g-locale
instalar_ref Qbox-project/qbx_properties main "[qbox]"

for sql in property property_garages decorations; do
  mariadb qbox < "$RES/[qbox]/qbx_properties/$sql.sql"
done
```

```cfg
ensure qbx_spawn
ensure qbx_properties
```

Mantenha `startingApartment = false`: o `qbx_apartments` foi descontinuado.

**Teste:** ao escolher o personagem, aparece a tela de spawn. Como admin, crie uma
casa com `/createproperty`.

## HUD, cinto e menu radial

```bash
"$HOME/FIVEM/scripts/install-local.sh" srv1_hud srv1_seatbelt
instalar_ref Qbox-project/qbx_radialmenu main "[qbox]"
aplicar_patch "[qbox]/qbx_radialmenu" qbx_radialmenu-f4h-locale
aplicar_patch "[qbox]/qbx_radialmenu" qbx_radialmenu-f4p-cinto
```

Use a branch `main` do menu radial. O release `v0.1.0` não funciona com o
`qbx_core` atual.

```cfg
ensure srv1_hud
ensure srv1_seatbelt
ensure qbx_radialmenu
```

**Teste:** `I` abre o menu do HUD, `Z` abre o radial e `B` põe o cinto no carro.

## Saúde e hospital

```bash
instalar_ref Qbox-project/qbx_medical main "[qbox]"
instalar_ref Qbox-project/qbx_ambulancejob main "[qbox]"
aplicar_patch "[qbox]/qbx_ambulancejob" qbx_ambulancejob-f4m-fix-load
aplicar_patch "[ox]/ox_inventory" ox_inventory-f4m-itens-medicos
"$HOME/FIVEM/scripts/install-local.sh" srv1_hospital_ipl
```

O patch do inventário depende do bloco **Documentos**; aplique aquele antes.

```cfg
ensure qbx_medical
ensure srv1_hospital_ipl
ensure qbx_ambulancejob
```

Instale os dois juntos: só com o `qbx_medical`, quem morre não renasce.

**Teste:** morra e renasça. Com outro jogador, use `/revive <id>` como admin.

## Polícia

Exige os blocos **Documentos** (CNH) e **Banco** (destino das multas).

```bash
instalar_ref Qbox-project/qbx_police main "[qbox]"
for p in f4d-multas f4d-licenca f4d-locale f4f-helicam f4f-servico; do
  aplicar_patch "[qbox]/qbx_police" "qbx_police-$p"
done
"$HOME/FIVEM/scripts/install-local.sh" srv1_jobblips srv1_duty
```

```cfg
ensure qbx_police
ensure srv1_jobblips
ensure srv1_duty
```

**Teste:** use `/optin` e `/setjob <id> police 4`, bata o ponto na delegacia e
teste `/cuff` e `/fine` em outro jogador.

Prisão e portas trancadas (`qbx_prison` e `ox_doorlock`) pedem ajustes extras. Veja
[`f4d-police.md`](_lab/f4d-police.md), seções 9 a 11.

## Celular e voz

```bash
instalar_release project-error/screenshot-basic "[standalone]"
instalar_ref     AvarianKnight/pma-voice main "[standalone]"
instalar_release project-error/npwd "[standalone]"
aplicar_patch "[standalone]/npwd" npwd-f4j-config
mariadb qbox < "$RES/[standalone]/npwd/import.sql"
```

```cfg
set npwd:framework qbx
setr voice_enableCalls 1
ensure screenshot-basic
ensure pma-voice
ensure npwd
```

A câmera precisa de um token da [Fivemanage](https://fivemanage.com). Coloque no
`secrets.cfg`:

```cfg
set SCREENSHOT_BASIC_TOKEN "<SEU_TOKEN>"
```

Sem o token, o resto do celular funciona normalmente.

**Teste:** `F1` abre o celular. Com dois jogadores, troque mensagem, ligue e
converse por voz de perto.

## Depois de instalar um bloco com tabelas

Volte em `qbx_core/config/server.lua` e acrescente em `characterDataTables` as
tabelas do bloco, **antes** da linha `players`:

| Bloco | Linhas |
|---|---|
| Aparência | `{'player_outfits', 'citizenid'},` |
| Banco | `{'bank_accounts_new', 'id'},` |
| Casas | `{'properties', 'owner'},` |
| Celular | as linhas `npwd_*` do arquivo `server.lua.orig` |

Assim, apagar um personagem apaga também os dados dele.

## Outros recursos do repositório

- [`resources/local/`](../resources/local/) tem os resources próprios (`srv1_*`).
  Instale com `scripts/install-local.sh <nome>`.
- [`patches/`](../patches/README.md) explica cada ajuste nos resources de terceiros.
- [`templates/server.cfg`](../templates/server.cfg) é um exemplo completo, com tudo
  ligado. Use para consultar a ordem dos `ensure`, não como ponto de partida.
- [`GUIA-RECURSOS.md`](GUIA-RECURSOS.md) lista teclas e comandos.

### Patches que não servem nas versões atuais

`aplicar_patch` testa antes e não altera nada se o patch não servir. Na última
conferência (dezembro de 2026), estes falharam nas versões atuais:

- `qbx_medical-f4n-parada-cemiterio`, do qual `f4o` e `f4p` dependem. Sem ele, não
  aplique `qbx_ambulancejob-f4n-cemiterio` nem instale o `srv1_deathscreen`.
- `ox_inventory-f4d-prison-itens`.

## Problemas comuns

| Sintoma | Correção |
|---|---|
| `Couldn't find resource <nome>` | confira o nome da pasta e se há um `fxmanifest.lua` direto nela |
| `No such export GetCoreObject in resource qb-core` | o `ensure` está antes do `qbx_core` |
| Textos em inglês ou chaves cruas | confira `setr ox:locale "pt-br"` e se o resource tem `locales/pt-br.json` |
| `Illegal mix of collations` | rode `fivem db backup` e depois `fivem db collate` |

**Próximo:** [7. Publicar o servidor](07-publicar.md)
