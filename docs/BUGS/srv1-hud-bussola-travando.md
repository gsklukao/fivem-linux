# srv1_hud: bússola travando e HUD pesado (backdrop-filter)

Data: 07/11/2026 · `srv1_hud` 1.0.0 · cliente Windows (CEF)

## Sintoma

Faixa de bússola no topo (rumo + rua/bairro) “lenta”: movimento em degraus,
HUD no geral arrastando, principalmente em veículo (tick 100 ms).

## Causa

Duas coisas somadas, as duas na NUI:

1. `.compass__window` e `.compass__meta` (e `.voice`/`.pill`) usavam
   `backdrop-filter: blur(12px)`. No CEF o `backdrop-filter` recomputa o
   desfoque **a cada frame**, sobre o frame do jogo. Como a fita da bússola
   se move o tempo todo, a área desfocada era invalidada sem parar.
2. A fita só recebia `transform` novo a 10 Hz (tick de veículo) e sem
   transição: 2,6 px por grau × até ~90 °/s = saltos visíveis de dezenas de
   pixels entre um update e outro.

## Correção (`html/style.css` + `html/app.js`)

- `--blur: none` (desliga todos os vidros de uma vez) e `--panel` de
  `rgba(12,14,18,.72)` → `.86`, para os painéis seguirem legíveis sem o blur.
  O menu (`blur(4px)` literal) fica como está: abre raramente, é modal.
- `.compass__window` ganhou `contain: paint` (isola o repaint da fita).
- `.compass__strip`: `translate3d`, `backface-visibility: hidden` e
  `transition: transform 110ms linear` — o rumo continua chegando a 10 Hz,
  mas o movimento interpola entre os ticks.
- `setBearing()` passou a manter um acumulado em `[0,360)`: ao cruzar o
  norte a fita anda pelo caminho mais curto, e o salto de 360° (invisível,
  o padrão de ticks se repete) é aplicado com `transition: none` para não
  “chicotear” a barra.

## Como evitar

- Em HUD de FiveM, `backdrop-filter` é caro por natureza (o compositor
  redesenha o desfoque a cada frame). Prefira fundo `rgba()` mais opaco +
  borda de 1 px.
- Se voltar a usar blur, que seja só em painel estático/ocasional (menu).
- Medir antes de acusar o Lua: o tick e o `SendNUIMessage` já eram
  econômicos (1 msg/tick, só quando o payload muda; rua/bairro com cache de
  1 s; `json.encode` de ~200 bytes).
