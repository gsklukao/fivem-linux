# Changelog — srv1_arrancada_maps

## 0.2.0 — 2026-11-08

- Calibração persistida: `data/calibration.json` (escrita pelo servidor com ACE
  `srv1.pista`), aplicada no boot antes de construir e replicada a todos os
  clientes na hora (`calibrationChanged`).
- `/pista gravar <id>`: grava a origem/rumo atuais (ou capturados por
  `/pista origem|rumo`) sem editar `config/tracks.lua` nem reiniciar.
- Exports para o painel da arrancada: `buildAll`, `clearProps`, `previewAt`,
  `previewHere`, `calibrateHere`, `teleportTo`.
- Builder espera a calibração carregar (deadline 5 s) antes do primeiro build.

## 0.1.1 — 2026-11-08

- Export server-side `getTrack`/`getPoint` para o resource de corrida.
- Exports devolvem tabela simples (`{x,y,z}`), não vector3, para atravessar o limite entre
  resources.

## 0.1.0 — 2026-11-08

- Resource inicial: pistas LSIA (1/4) e Sandy Shores (1/8) em layout paramétrico.
- `config/tracks.lua` com origem, rumo, distância, markers, gates, edges e extras.
- Builder com props locais, congelados, colisão por slot e validação de modelo.
- Blips das duas pistas e markers de entrada/staging/largada/chegada/frenagem.
- Comandos `/pista info|origem|rumo|testar|limpar|construir|salvar|tp`.
- Exports `getTrack`, `getPoint`, `getRotation` para o resource de corrida.
- Cleanup em `onResourceStop` e build idempotente.
