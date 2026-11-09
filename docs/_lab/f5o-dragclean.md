# F5o — Drag Clean (Sandy): ymap, party peds e carros do show

Data: 08/11/2026. Resources: `srv1_dragclean` 0.1.0 · `srv1_arrancada` 0.10.0.

## Fonte

- Asset: https://www.gta5-mods.com/maps/drag-track-and-party-peds-sp
- Arquivo: `packages/paleto-drag/DragClean.rar`
- Conteúdo: `Drag_Clean_v1.0.ymap` (props) + `Drag_Peds-Vehicle.xml`
  (Menyoo: 77 peds, 39 veículos, 4 objetos).

> **Não é Paleto.** As coordenadas do asset são **Sandy Shores**
> (`1575,3221` → `1190,3122`; referência Menyoo `1747,3262`). O recurso foi
> nomeado `dragclean`/“Sandy — Drag Clean” para não mentir a localização.

## O que foi instalado

- `srv1_dragclean`: `this_is_a_map` + ymap em `stream/`; carros locais
  (`client/vehicles.lua`) por proximidade, congelados.
- `srv1_dragclean/config/vehicles.lua`: 39 carros gerados do XML.
- `srv1_arrancada/config/dragclean_npcs.lua`: 77 peds do XML como `crowd`,
  com cenário do Menyoo; entram na base de NPCs do painel `/arr painel` → NPCs.
- `srv1_arrancada_maps/config/tracks.lua` e a cópia local da arrancada:
  pista `dragclean` (origem 1575.85,3221.53; rumo 255.57; 398,26 m).
- `scripts/gen-dragclean.py`: regera peds/vehicles do XML.

## Instalação

```cfg
ensure srv1_dragclean
ensure srv1_arrancada_maps
ensure srv1_arrancada
```

A pista nasce como **preset** (`calibrated = false`). Se o ymap estiver
deslocado, calibrar em `/arr painel` → Mapa → Calibrar aqui.

## Teste em jogo

1. Ir a Sandy (`1575, 3221`); o ymap deve aparecer com o público e os carros.
2. `/arr painel` → **NPCs**: conferir `dragclean_ped_*` (77), mover/remover um.
3. Criar evento na pista `dragclean` e testar largada/chegada.
4. Conferir se o ymap não duplica barreiras (o builder deixa `gates/edges/`
   `extras` vazios de propósito).

## Pendente

- Calibrar a pista no jogo.
- Validar visualmente o ymap e os 39 carros (sem jogador online no restart).
