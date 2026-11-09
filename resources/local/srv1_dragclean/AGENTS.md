# AGENTS.md — srv1_dragclean

## O que é
- Tipo: mapa (ymap) + client (carros locais). Versão: 0.1.0.
- Fonte: `packages/paleto-drag/DragClean.rar` — `Drag_Clean_v1.0.ymap` e
  `Drag_Peds-Vehicle.xml`.
- Coordenadas reais: **Sandy Shores** (não Paleto).

## Mapa
```text
srv1_dragclean/
├── stream/Drag_Clean_v1.0.ymap  props do asset (não editar)
├── config/vehicles.lua          GERADO: 39 carros do Menyoo
├── client/vehicles.lua          spawn local por proximidade
└── fxmanifest.lua               this_is_a_map + client
```

## Regras locais
- O ymap é a fonte dos props; não converter para Map Editor.
- Carros são locais (`CreateVehicle` com `isNetwork=false`), congelados e
  criados por proximidade; não gastar entity id do servidor.
- Peds do asset ficam na `srv1_arrancada` (config gerada), geridos pela aba
  **NPCs**; não duplicar spawn aqui.
- Regerar configs com `python3 scripts/gen-dragclean.py`.
- A pista `dragclean` é cadastrada em `srv1_arrancada_maps/config/tracks.lua`;
  calibrar pelo painel se necessário.
