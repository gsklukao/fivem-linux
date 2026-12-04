# srv1_dragclean — Sandy Drag Clean

Resource do asset **Drag Clean** (Drag Track and Party Peds SP), com o ymap
`Drag_Clean_v1.0.ymap` streamado e os 39 carros do show do Menyoo spawnados
localmente.

**Coordenadas reais:** Sandy Shores / aeroporto (`1575,3221` → `1190,3122`),
não Paleto. O XML do asset usa referência `1747,3262` (Sandy).

## O que tem

- `stream/Drag_Clean_v1.0.ymap` — props do circuito (ymap binário original).
- `config/vehicles.lua` — 39 carros do Menyoo gerados por
  `scripts/gen-dragclean.py`.
- `client/vehicles.lua` — spawn local dos carros por proximidade, congelados.
- Os 77 peds do Menyoo entram na base de NPCs da `srv1_arrancada`
  (`config/dragclean_npcs.lua`, gerado), com função `crowd`; podem ser
  adicionados/removidos/movidos pelo painel `/arr painel` → **NPCs**.

## Instalação

```cfg
ensure srv1_dragclean
ensure srv1_arrancada_maps
ensure srv1_arrancada
```

A pista `dragclean` está em `srv1_arrancada_maps/config/tracks.lua` com
origem/rumo derivados do asset. Se a pista estiver deslocada, calibre em
`/arr painel` → **Mapa** → **Calibrar aqui**.

## Fonte

- Asset: https://www.gta5-mods.com/maps/drag-track-and-party-peds-sp
- Arquivo: `packages/paleto-drag/DragClean.rar`
- O ymap é do autor do asset; os configs derivados são gerados por
  `scripts/gen-dragclean.py`.
