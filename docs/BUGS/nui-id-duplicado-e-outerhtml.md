# NUI trava o painel: `id` duplicado e `outerHTML` que apaga o próprio nó

- Data: 2026-11-08
- Fase/resource: F6 / `srv1_oficina` 0.16.1 → 0.16.2 · `srv1_arrancada` 0.9.5 → 0.9.6
- Sintomas (F8 no cliente):
  - `Uncaught (in promise) TypeError: canvas.getContext is not a function`
    (`@srv1_oficina/web/app.js:100`) — o painel abre, mas só metade dos dados
    do carro aparece (injeção, peças, estoque, tuning, reputação, histórico e
    sugestões ficam vazios).
  - `Uncaught TypeError: Cannot set properties of null (setting 'outerHTML')`
    (`@srv1_arrancada/web/app.js:155`) repetido a cada clique — o `/arr` abre
    na primeira tela e depois "congela": trocar de aba não muda nada.
  - Dinamômetro responde no chat/banco, mas nenhum overlay/animação aparece; a
    barra de progresso de reparo/upgrade também nunca aparece.
- Causas:
  1. `srv1_oficina/web/index.html` tinha **dois** `id="dyno"`: o overlay do
     dinamômetro (`<div id="dyno">`, linha 10) e o canvas da curva de potência
     (linha 71). `querySelector("#dyno")` devolve o primeiro — uma `div`, sem
     `getContext`. O `TypeError` estoura dentro de `render()` (`app.js:543`) e
     **aborta o restante do render**, que é sequencial.
  2. `srv1_arrancada/web/app.js:102-105` montava o pill via `outerHTML` numa
     string sem `id="pill"`. O primeiro `renderHead()` recria o elemento sem o
     id; do segundo em diante `$("#pill")` é `null` e o `renderHead()` estoura
     **antes** de `content.innerHTML` (linha 180) — o conteúdo nunca atualiza.
  3. O mesmo padrão na aba Análise (`app.js` `root.outerHTML =
     analysisHtml(...)`): a string de retorno não devolvia o
     `id="analysis-root"`, então o seletor de corrida do replay parava de
     responder depois da primeira troca.
  4. `srv1_oficina/web/app.js` só escutava `open` e `close` no
     `window.addEventListener("message")`. `client/dyno.lua` envia
     `dynoStart`/`dynoEnd` e `client/panel.lua` envia
     `serviceStart`/`serviceEnd` — as funções `showDyno`, `hideDyno`,
     `showService` e `hideService` existiam e nunca eram chamadas.
  5. Bônus: o server mandava a curva em `dyno` (array) e depois
     sobrescrevia com `dyno = { hp, rpm, at }` (`server/main.lua:322` vs `:559`).
     Ao corrigir o `getContext`, o próximo erro seria `dyno[0]` undefined.
- Correção:
  - canvas passou a `id="dyno-chart"` e `drawDyno()` usa esse id, com guarda
    para array vazio/curto;
  - server manda `dynoCurve` (pontos) e mantém `dyno` (`hp`/`rpm`/`at`) para os
    badges;
  - `setPill()` troca só `className`/`textContent` — nunca recria o nó;
  - `analysisHtml()` devolve o `id="analysis-root"`;
  - handlers de `dynoStart`/`dynoEnd`/`serviceStart`/`serviceEnd` ligados no
    `message` listener da oficina.
- Como evitar:
  - `id` é único por página: quando a mesma tela tem overlay + gráfico, sufixe
    (`dyno` / `dyno-chart`, `tree` / `tree-3d`).
  - Nunca troque `outerHTML` de um nó que você mesmo vai buscar de novo pelo
    id; ou mantenha o id na string, ou use `className`/`textContent`.
  - `render()` é sequencial: uma exceção no meio esconde os blocos seguintes.
    Ao ver "só metade do painel", procure o primeiro `TypeError` no F8, não o
    último campo vazio.
  - `SendNUIMessage` precisa de um `case` no JS; recurso novo de NUI só está
    pronto quando o par `type` (Lua) ↔ `data.type` (JS) existe. Smoke test
    offline: `node scripts/nui-smoke.js` (DOM falso, roda os dois `app.js` e
    dispara as mensagens).
- Fonte: `srv1_oficina/web/app.js`, `srv1_oficina/web/index.html`,
  `srv1_oficina/server/main.lua`, `srv1_arrancada/web/app.js`.
