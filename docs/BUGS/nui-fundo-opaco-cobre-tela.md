# Tela preta no multichar/spawn: NUI pinta fundo opaco no `html, body`

- Data: 2026-11-08
- Fase/resource: F5/F6 / `srv1_arrancada` 0.9.3 → 0.9.4 · `srv1_oficina` 0.15.0 → 0.16.0
- Sintoma: desde o boot do servidor a tela fica preta (quase opaca) e o jogo
  continua vivo por baixo: o menu de escolha de personagem é clicável, o painel
  admin mostra o jogador no mundo e o F8 não acusa erro. Passa a impressão de
  "NUI travada assim que o resource inicializa". Acontece no multichar, no
  seletor de spawn e depois de entrar no mapa.
- Causa: os dois resources têm `ui_page` (`srv1_arrancada/fxmanifest.lua:10`,
  `srv1_oficina/fxmanifest.lua:11`) e pintavam o fundo do painel em
  `html, body` (`srv1_arrancada/web/style.css:18-27` com
  `rgba(4, 6, 10, .96)`; `srv1_oficina/web/style.css:17-25` com
  `rgba(4, 6, 10, .97)`). O `ui_page` carrega **no start do resource**, não no
  primeiro `SendNUIMessage`; `#app`/`#tree`/`#modal` estão `hidden`
  (`display: none !important`), mas o `background` do `body` não depende de
  classe e cobre a tela inteira. Como os dois são ensured no fim do
  `server.cfg` (234/235), as páginas ficam por cima das NUIs do
  `qbx_core`/`qbx_spawn`/`npwd` — o foco continua com o multichar (por isso
  clica), mas o que se vê é o fundo dos painéis. Nada chama `SetNuiFocus` no
  boot: em `srv1_arrancada/client/panel.lua:5-9` e
  `srv1_oficina/client/panel.lua:11,84` o foco só é pedido quando o painel
  abre (`/arr painel`, monitor do posto, `/oficina`).
- Correção:
  - `html, body { background: transparent; }` nos dois `web/style.css`;
  - o gradiente foi movido para `.app` (que já é `100vh` e fica `hidden`
    quando o painel está fechado);
  - `srv1_oficina` 0.16.0 (workshop do dono) instalado junto — o repo estava
    à frente do `/opt` e a versão não tinha subido no fxmanifest/CHANGELOG.
- Como evitar:
  - Em resource com `ui_page`, `html`/`body` **sempre** `background:
    transparent`; fundo opaco só em um container que exista apenas com o
    painel aberto (`.app`, `.modal`, `.hud`).
  - Comparar com os NUIs que estão certos: `srv1_hud/html/style.css:54` e
    `srv1_deathscreen/html/style.css:48` usam `background: transparent`.
  - Diagnóstico rápido: tela preta + jogo vivo + NUI clicável = procurar
    `background` em `html, body` de todo resource com `ui_page`; não é
    `SetNuiFocus` (o foco só muda quando um painel abre).
- Fonte: `srv1_arrancada/web/style.css`, `srv1_oficina/web/style.css`,
  `docs/_lab/f5c-arrancada-painel.md`, `docs/_lab/f6a-oficina-painel.md`.
