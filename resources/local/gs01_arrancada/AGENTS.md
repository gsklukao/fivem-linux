# AGENTS.md — srv1_arrancada

## O que é
- Tipo: client + server (Qbox), com NUI (painel). Versão: 0.13.2.
- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_arrancada`.
- Depende de `ox_lib`, `oxmysql`, `ox_target` e `qbx_core` (pistas e mapa do evento sao internos).

## Mapa
```text
srv1_arrancada/
├── config.lua            modos, árvore, timing, pontos, permissão
├── config/tracks.lua     pistas (origem, rumo, distância, lanes)
├── shared/geometry.lua   trackPoint/rotation
├── config/racewars_*.lua venue, props, peds, veículos, carros e limites do mapa
├── server/maps.lua       calibração persistida (data/calibration.json) + SaveTrackCalibration
├── server/racewars_*     estado do mapa (data/racewars.json) e callbacks do editor
├── client/calibration.lua / builder.lua / blips.lua / markers.lua
├── client/racewars_*.lua thumbs, placement, map, extras, panel do editor
├── server/npcs.lua       NPCs editáveis (config + data/npcs.json)
├── server/db.lua         SQL (oxmysql); nenhuma regra de negócio
├── server/timing.lua     amostragem + interpolação (autoridade do tempo)
├── server/quickrace.lua  corrida rápida do jogador (solo/duelo, classe quick)
├── client/marker_interact.lua  marker + E genérico (MarkerInteract.add/remove)
├── client/quickrace.lua  markers treino/disputa/registro + linhas da pista
├── server/bets.lua       escrow, liquidação e caixa
├── server/bracket.lua    pareamento
├── server/double.lua     dupla eliminação (WB/LB + final com reset)
├── server/main.lua       ciclo do evento, comandos, callbacks (inclui análise)
├── client/main.lua       menu /arr, árvore visual, teleporte
├── client/panel.lua      ponte NUI (load/action/close)
├── client/npc.lua        NPCs locais (bilheteria, bookie, caixa, vistoria)
├── client/control.lua    posto (mesa + monitor) que abre o painel
├── web/                  painel NUI (index, style, app, assets/svg)
└── web/map/              editor completo de mapa (iframe da mesma NUI)
```

## Regras locais
- Tempo, vencedor, pontos e recorde são decididos no server; o client só desenha.
- Não confiar em RT/ET enviado pelo cliente.
- Toda escrita de dinheiro/ponto em transação SQL (quando entrarem apostas).
- Migration nova = arquivo novo em `scripts/migrations/`; nunca editar migration aplicada.
- Ao fechar mudança: subir `version` no fxmanifest e no CHANGELOG.
- Teste offline do motor de chave: `lua tests/double_spec.lua`.
- Teste de carga do client: `lua tests/client_load_spec.lua`.
- Teste de runtime do client: `lua tests/client_runtime_spec.lua`.
- Teste dos callbacks da corrida rápida: `lua tests/quickrace_spec.lua`.
- Teste do nome/placa no server: `lua tests/vehicle_info_spec.lua`.
- Native de client (ex.: `GetDisplayNameFromVehicleModel`) **não existe** no
  server: use `VehicleInfo.name/plate` (`server/vehicle_info.lua`).
- A aba **Mapa** edita **blips um a um** (`SaveBlipPosition`/`ResetBlipPosition`
  em `server/maps.lua`, posição em `data/blips.json`, broadcast
  `srv1_arrancada:blips`). O blip é independente da largada.
- A aba **Mapa** usa `Builder`/`Calibration` locais (sem export de outro resource).
  A posição da pista é salva por `SaveTrackCalibration` (server/maps.lua), que valida
  coordenadas e rumo antes de gravar. O editor completo abre `web/map/index.html`
  num iframe e conversa com o cliente pelos callbacks `racewars:*`.
- `Racewars.defaults.adminAce` é `srv1.arrancada`: o mesmo ACE do painel libera o mapa.
- Não voltar a criar `/racewars` nem um segundo ACE — um comando (`/arr`) e um ACE.
- A aba **NPCs** usa `server/npcs.lua`: config é a base, overrides/removidos/
  adicionados ficam em `data/npcs.json` (runtime, ignorado pelo git). Posição
  final é validada no server; o cliente só recebe a lista efetiva.
- **Corrida rápida**: `server/quickrace.lua` (solo/duelo) usa `Timing.begin`
  com `track.lanes`; o servidor posiciona cada piloto na faixa e só amostra
  depois do ack `srv1_arrancada:placed`. Sem evento, sem aposta; recorde em
  `srv1_drag_records` com `class = 'quick'`.
- **Locais de interação** (`interactions`) ficam em `data/points.json`, são
  semeados uma vez do `config/tracks.lua` (`seeded: true`) e editados na aba
  Pistas (`interactionSave`/`interactionDelete`). Broadcast público
  `srv1_arrancada:interactions`; marker novo = `MarkerInteract.add`.
- NPC novo é criado na posição do staff; “Mover aqui” regrava x/y/z/heading.
  O modelo e a função são validados (`ticket`, `bookie`, `cashier`,
  `inspector`, `crowd`).
- NUI: fundo opaco só em `.app`, **nunca** em `html, body` — o `ui_page` carrega
  no start do resource e cobre o jogo mesmo com `#app hidden`. Ver
  `docs/BUGS/nui-fundo-opaco-cobre-tela.md`.

## Onde mais olhar
- `docs/_lab/f5b-arrancada-core.md`
- `docs/_fontes/arrancada-prompt-deepseek.md` (spec completa)
