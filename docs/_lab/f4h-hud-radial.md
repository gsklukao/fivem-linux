# F4h — HUD e menu radial (`qbx_hud` + `qbx_radialmenu`)

Status: **concluída em bancada em 01/11/2026** (boot limpo, 61/61 no
selftest). Falta olhar a HUD em jogo e abrir o radial.

## Ficha

| Item | Valor |
|---|---|
| `qbx_hud` | `Qbox-project/qbx_hud` **v0.1.0** (release zip) |
| `qbx_radialmenu` | `Qbox-project/qbx_radialmenu` **main** (pós-`v0.1.0`) |
| Pacotes | `/opt/fivem/packages/qbx_hud.zip`, `qbx_radialmenu-main.zip` (SHA em `SHA256SUMS`) |
| Pastas | `[qbox]/qbx_hud`, `[qbox]/qbx_radialmenu` |
| Depende | `qbx_core` (`modules/lib.lua`, `playerdata.lua`), `ox_lib` |
| Patches | `patches/qbx_radialmenu-f4h-locale.patch` (`locales/pt-br.json`) |
| Atalhos | HUD: `I` (`config/client.lua`, `menuKey`) · Radial: `Z` (keybind do `ox_lib`) |

## O release do radialmenu não serve

`qbx_radialmenu` **v0.1.0** (release) é de antes do refactor de locale e do
`modules/lib.lua`. Com o `qbx_core` 1.24.1 ele sobe mas estoura no load:

```
[qbx_radialmenu] [WARN] This resource is still using the deprecated qbx_core utils!
SCRIPT ERROR: @qbx_core/modules/utils.lua:10: nil
    no file '@qbx_radialmenu/modules/lib.lua'
```

Causa: o manifest antigo carrega `@qbx_core/shared/locale.lua` +
`locales/*.lua` e o `modules/utils.lua` (deprecado) faz
`require 'modules.lib'` esperando um `modules/lib.lua` **do próprio
resource** — que só passou a existir no `main`. O resource volta a subir sem
erro, mas o menu fica sem as funções do lib (é o tipo de erro que passa
desapercebido porque "Started resource" continua aparecendo).

Solução: instalar o **`main`**, que trocou o formato antigo por
`ox_lib 'locale'` + `@qbx_core/modules/lib.lua` (mesmo padrão do `qbx_hud`,
`qbx_properties`). O zip `qbx_radialmenu.zip` (v0.1.0) fica arquivado em
`/opt/fivem/packages` só como histórico.

## qbx_hud

- NUI em `html/`, `ui_page 'html/index.html'`; config em `config/client.lua`
  (`menuKey = 'I'`) e `config/shared.lua` (quais elementos aparecem: stress,
  combustível, fome/sede, oxigênio, bússola, FPS...).
- Já vem com `locales/pt-br.json`; nada a traduzir.
- Usa `lib.addKeybind` (ox_lib) para o menu — sem comando no chat.

## Radial

- Menu é do `ox_lib` (`lib.addRadialItem`); o `ox_lib` registra a keybind
  `ox_lib-radial` (**Z**) e o resource só empilha itens.
- Mantém os exports legados `qb-radialmenu` (`AddOption`/`RemoveOption`) via
  `__cfx_export_qb-radialmenu_*`, então script de terceiro que chame
  `exports['qb-radialmenu']:AddOption` continua funcionando.
- `client/clothing.lua` registra comandos de roupa a partir de
  `config/client.lua` (`clothingCommands`).
- Virar veículo agora delega para `qbx_smallresources`
  (`FlipVehicle`). **Não temos o `qbx_smallresources` instalado**, então a
  opção de desvirar simplesmente não responde — o event legado
  `radialmenu:flipVehicle` continua existindo para quando ele entrar.

## Locale

`qbx_radialmenu` main usa `locales/*.json` com `ox_lib locale`. O upstream
tem `en` + vários, e até um `pt.json` (pt-PT, **incompleto**: 16 das 40
chaves). Patch `qbx_radialmenu-f4h-locale.patch` cria `pt-br.json` com todas
as chaves do `en.json` **mais** `error.not_in_vehicle`, que o
`client/main.lua` usa (`exports.qbx_core:Notify`) mas não existe no
`en.json` — sem ela, quem roda em inglês vê a chave crua na tela.

## Verificação

```
Started resource qbx_hud
Started resource qbx_radialmenu          (sem WARN de deprecated utils)
[SELFTEST] resumo: 61/61 ok
```

Selftest ganhou `recurso qbx_hud` e `recurso qbx_radialmenu`.

## srv1_hud — HUD própria (07/11/2026)

O `qbx_hud` foi substituído pelo `srv1_hud` (`resources/local/srv1_hud`).
Motivos: o `qbx_hud` carrega **Vue 3 + Quasar + jQuery + FontAwesome por CDN**
(4 requisições externas, HUD pisca/some sem rede) e o menu dele não cobre o
que queríamos mostrar.

| Item | Valor |
|---|---|
| `srv1_hud` | 1.0.0, MIT, `/opt/fivem/server-data/resources/[local]/srv1_hud` |
| Blocos | vida, colete, fome, sede, veículo, voz, bússola/rua, minimapa |
| NUI | vanilla (sem framework), fontes `.woff2` locais, SVG inline |
| Menu | keybind `I` (`lib.addKeybind`) + `/hud`; KVP `srv1_hud:settings` |
| Minimapa | `.ytd` copiados do `qbx_hud` (MIT) em `stream/` |
| Patch | `patches/qbx_core-f4h-metabolismo-carencia.patch` |

### Metabolismo (4h / carência 40 min / dano a cada 4 min)

- `qbx_core/config/server.lua`: `hungerRate`/`thirstRate` de `4.2`/`3.8`
  para **`2.0833`** → 100 → 0 em **4h** (`updateInterval = 5` min).
- `qbx_core/config/client.lua`: `statusGraceSeconds = 2400` (40 min com
  fome/sede zerada antes de doer), `statusDamageIntervalSeconds = 240`
  (dano a cada 4 min, 10–20 HP).
- `qbx_core/client/loops.lua`: o loop antigo tirava 5–10 HP **a cada 5 s**
  assim que a fome zerava. Agora marca o instante em que cada stat zerou,
  espera a carência e só então aplica o dano no intervalo configurado.

### Verificação

```
Started resource srv1_hud          (sem erro/WARN no boot)
[SELFTEST] OK    recurso srv1_hud
[SELFTEST] resumo: 74/74 ok
```

Falta o teste visual do jogador: pills acima do minimapa, painel do veículo,
bússola, menu `I` e troca quadrado/redondo.

### Layout (revisado no F4p)

- inferior esquerdo: minimapa (jogo);
- inferior direito: cluster `[velocímetro com ponteiro] [4 vitais compactos]`
  + marcha, combustível, motor e ícone de cinto (só dentro do carro);
- superior esquerdo: voz (só barras, sem texto de modo);
- superior centro: bússola + rua/bairro.

Detalhes da revisão (ponteiro, cinto, dinheiro oculto) em
`docs/_lab/f4p-hud-cinto-tela-cheia.md`.
