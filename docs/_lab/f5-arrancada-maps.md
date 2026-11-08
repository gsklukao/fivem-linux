# F5 — Arrancada: mapa das pistas (v0.1.0)

## O que foi feito

Resource `srv1_arrancada_maps` com as duas pistas em layout paramétrico (origem + rumo +
distância), sem coordenada chutada no código:

- **LSIA (sul)**: 1/4 milha (402,34 m), preset ancorado no Air Depot.
- **Sandy Shores (norte)**: 1/8 milha (201,17 m), preset ancorado no hangar.

Props locais (cones, barreiras, luzes de pista, placa), blips e markers de
entrada/staging/largada/chegada/frenagem. Modelo inválido é ignorado com log.

## Estrutura

```text
resources/local/srv1_arrancada_maps/
├── fxmanifest.lua          v0.1.0, depende de ox_lib
├── config/tracks.lua       origem, rumo, distância, markers, props
├── shared/geometry.lua     point/rotation
├── client/builder.lua      cria/limpa props; exports getTrack/getPoint/getRotation
├── client/blips.lua        blip das pistas
├── client/markers.lua      DrawMarker por proximidade
├── client/commands.lua     /pista origem|rumo|testar|salvar|tp
└── server/state.lua        log de boot + callback de permissão
```

## Comandos

`/pista info`, `/pista origem`, `/pista rumo`, `/pista testar`, `/pista limpar`,
`/pista construir`, `/pista salvar` (bloco para colar no config), `/pista tp <id>` (ACE
`srv1.pista`).

## Estado

- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_arrancada_maps`.
- `ensure srv1_arrancada_maps` adicionado ao `server.cfg` (backup ao lado).
- **Restart pendente**: o servidor roda em modo txAdmin monitor; o FIFO
  `/run/fivem/stdin` não entrega comando ao servidor de jogo. O resource sobe no próximo
  restart (painel txAdmin ou scheduled restart).
- Presets **não calibrados**: rodar `/pista origem` + `/pista rumo` + `/pista salvar` no
  local e colar em `config/tracks.lua`.

## Próximo

`srv1_arrancada`: schema SQL, eventos, motor de bateria/tree/tempo, classes e painel NUI.
