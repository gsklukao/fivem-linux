# AGENTS.md — srv1_arrancada_maps

## O que é
- Tipo: client + server, Qbox, sem NUI. Versão: 0.1.0.
- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_arrancada_maps`.
- Patch nosso: nenhum (resource próprio).

## Mapa
```text
srv1_arrancada_maps/
├── fxmanifest.lua
├── config/tracks.lua      origem, rumo, distância, markers, props
├── shared/geometry.lua    point/rotation (não duplicar conta em outro arquivo)
├── client/builder.lua     cria/limpa props; exporta getTrack/getPoint/getRotation
├── client/blips.lua       blip das pistas
├── client/markers.lua     DrawMarker por proximidade
└── client/commands.lua    /pista origem|rumo|testar|salvar|tp
```

## Regras locais
- Coordenada nunca é chutada: origem + rumo + distância; calibração via `/pista`.
- Prop novo entra no config, não hardcoded no builder.
- Construção idempotente: sempre `Builder.clear` antes de reconstruir.
- Modelo inválido é ignorado com log; não pode derrubar o resource.
- Ao fechar mudança: subir `version` no fxmanifest e no CHANGELOG.

## Onde mais olhar
- `docs/_fontes/arrancada-prompt-deepseek.md` (spec completa do evento).
- `docs/_lab/f5-arrancada-maps.md` (nota desta fase).
