# F4j — Celular e voz (`npwd` + `screenshot-basic` + `pma-voice`)

Status: **concluída em bancada em 01/11/2026**. Ponte QBX inicializada, schema
importado e `players.phone_number` conferido. Falta teste em jogo (abrir com
`F1`/`/phone`, contatos, SMS, chamada).

## Ficha

| Item | Valor |
|---|---|
| Celular | `project-error/npwd` **3.16.0** (release `npwd.zip`, já vem buildado) |
| Foto | `project-error/screenshot-basic` **1.0.1** |
| Voz | `AvarianKnight/pma-voice` **7.0.1** (`main`) |
| Pacotes | `/opt/fivem/packages/npwd.zip`, `screenshot-basic.zip`, `pma-voice-main.zip` |
| Pastas | `[standalone]/npwd`, `[standalone]/screenshot-basic`, `[standalone]/pma-voice` |
| Tabelas | 17 tabelas `npwd_*` (`import.sql`) + `players.phone_number` |
| Patch | `patches/npwd-f4j-config.patch` |

## Ordem e dependências

O `fxmanifest.lua` do npwd declara `dependency({ 'screenshot-basic',
'pma-voice' })` — se qualquer um faltar, o npwd **não inicia**. Por isso:

```
ensure screenshot-basic
ensure pma-voice
ensure npwd
```

O npwd também usa o `qbx_core` (export `qb-core` → `GetCoreObject` e os eventos
`QBCore:Server:PlayerLoaded` / `QBCore:Server:OnPlayerUnload`), então o bloco
fica depois do `ensure qbx_core`.

## Ponte de framework: use `qbx`, não `qbcore`

```
set npwd:framework qbx
```

O npwd 3.16.0 tem ponte própria para QBX (`dist/game/server/server.js`,
classe `QBXFramework`). Ela é quem ajusta o banco em runtime:

```
playerTable = players
identifierColumn = citizenid
identifierType = license
phoneNumberColumn = phone_number
```

Por isso o `config.json` **não** precisa (nem deve) ser editado no bloco
`database` — com `qbcore` a ponte também funcionaria, mas `qbx` é a específica
do Qbox. Evidência no boot (log em `info` durante o teste):

```
[NPWD] [info]: Loading QBX bridge....
[NPWD] [info]: QBX bridge initialized
[NPWD] [info]: Successfully started
[DBInterface] SELECT COUNT(*) ... table_name = ? ["qbox","players"]
```

## Banco

`import.sql` cria as tabelas `npwd_*` (mensagens, contatos, twitter, match,
marketplace, galeria, chamadas, darkchat, notas). Idempotente
(`CREATE TABLE IF NOT EXISTS`). A coluna `players.phone_number varchar(20)` já
existia no schema do Qbox; o número em si vem de `charinfo.phone`
(`qbx_core/server/player.lua:646`, 10 dígitos).

## config.json (patch)

| Chave | Antes | Depois | Por quê |
|---|---|---|---|
| `general.defaultLanguage` | `en` | `pt` | a NUI (`ko.languages` do bundle 3.15.1) só aceita `pt`; `ptbr` não está na lista (só no mapa de traduções) e derrubava a NUI inteira |
| `debug.sentryEnabled` | `true` | `false` | servidor LAN-only; sem telemetria saindo para a Sentry |
| `debug.level` | `error` | `error` | deixado em `error` (em `info` loga cada query) |

`images`/`voiceMessage` continuam apontando para a Fivemanage: **câmera e
mensagem de voz só funcionam com token** (`set SCREENSHOT_BASIC_TOKEN ...` /
`set NPWD_AUDIO_TOKEN ...`). Sem token o resto do celular funciona; só o
upload falha. Não há token cadastrado — é a única pendência real do celular.

## phone como item

`PhoneAsItem.enabled` segue **`false`**: o celular abre por `F1`/`/phone`
independente do inventário. O item `phone` continua existindo (o `qbx_core`
dá 1 no `starterItems`), mas hoje é decorativo. Para gatear de verdade:
apontar `PhoneAsItem.exportResource`/`exportFunction` para um export que
conte `phone` no `ox_inventory` — e, antes disso, garantir que todo personagem
já existente tenha o item, senão ninguém abre o celular.

## Voz

`pma-voice` sobe com os defaults (áudio 3D nativo desligado). Ajustes ficam em
convars (`voice_useNativeAudio`, `voice_useSendingRangeOnly`,
`voice_defaultVolume`, ...) quando você for calibrar com jogador.

## Ajustes do projeto na NUI (07/11/2026)

Três coisas que o release não traz e foram feitas sem recompilar o front
(`patches/npwd-f4j1-icones-e-escala.patch`):

| Item | Como |
|---|---|
| Ícones de marca | `dist/html/srv1-brand.css`: tile `#/twitter` = X (preto, X branco). O bundle só tem glifo `lucide` (`bird`). O app Browser foi **removido** (ver auditoria) e o Instagram entrou como app novo |
| Tamanho | `dist/html/srv1-fit.js` limita a escala da `.Phone` a 86% da altura da tela (em 720p o padrão de 90% tomava a tela inteira). O zoom escolhido no app Ajustes continua valendo abaixo desse teto |
| Zoom padrão | uma linha no bundle: `zoom` `90%` → `70%` |
| 1º `F1` | `dist/game/client/srv1_preload.lua` aquece `prop_amb_phone` no start |

## App Instagram (F4j2)

`patches/npwd-f4j3-instagram.patch` + `resources/local/srv1_instagram`:
tile na home, feed, post com foto, curtida, comentário, perfil e apagar o
próprio post. Server-only, tabelas `srv1_ig_*`. Detalhes em
`docs/_lab/f4j2-instagram.md`.

## Auditoria do celular (F4j3)

O que é necessário, o que saía para a internet e o que foi removido
(app Browser) está em `docs/_lab/f4j3-auditoria-celular.md`. Resumo: sobrou
só o Fivemanage como destino externo (upload/exibição de foto).

## Pendência: foto e mensagem de voz

A câmera responde **“No upload token found!”** porque o `photo.service` do npwd
exige `set SCREENSHOT_BASIC_TOKEN` (Fivemanage) e a mensagem de voz exige
`set NPWD_AUDIO_TOKEN`. Sem token o resto do celular funciona.

Caminhos possíveis:

1. **Fivemanage** (oficial do npwd): conta grátis → API key → `SCREENSHOT_BASIC_TOKEN`.
   As imagens viram URL `https://` e passam pelo filtro `imageSafety` sem ajuste.
2. **Servidor local**: o npwd aceita qualquer `images.url` (multipart → JSON
   `{url}`), mas a NUI roda em `https://cfx-nui-npwd`, então uma URL `http://`
   do LAN é bloqueada por *mixed content* no CEF. Só valeria com TLS de verdade.

## Verificação

```
Started resource screenshot-basic
Started resource pma-voice
Started resource npwd
[SELFTEST] OK    recurso npwd
[SELFTEST] OK    banco: tabela npwd_messages
[SELFTEST] OK    banco: players.phone_number (npwd)
[SELFTEST] resumo: 68/68 ok
```
