# AGENTS.md — srv1_arrancada_maps

## O que é
- Tipo: client + server, Qbox, sem NUI. Versão: 0.3.0.
- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_arrancada_maps`.
- Patch nosso: nenhum (resource próprio).

## Mapa
```text
srv1_arrancada_maps/
├── fxmanifest.lua
├── config/tracks.lua      origem, rumo, distância, markers, props
├── shared/geometry.lua    point/rotation (não duplicar conta em outro arquivo)
├── client/calibration.lua calibração persistida + exports do painel
├── client/builder.lua     cria/limpa props; exporta getTrack/getPoint/getRotation
├── client/blips.lua       blip das pistas
├── client/markers.lua     DrawMarker por proximidade
├── client/commands.lua    /pista origem|rumo|testar|salvar|gravar|tp
└── data/calibration.json  calibração salva em jogo (criado em runtime)
```

## Regras locais
- Coordenada nunca é chutada: origem + rumo + distância; calibração via `/pista`
  ou pela aba **Mapa** do painel da arrancada.
- Calibração salva em `data/calibration.json` (`/pista gravar <id>` ou botão
  "Calibrar aqui"). O arquivo vence o preset de `config/tracks.lua`; não editar
  à mão com o servidor rodando.
- Prop novo entra no config, não hardcoded no builder.
- Construção idempotente: sempre `Builder.clear` antes de reconstruir.
- Modelo inválido é ignorado com log; não pode derrubar o resource.
- Ao fechar mudança: subir `version` no fxmanifest e no CHANGELOG.

## Onde mais olhar
- `docs/_fontes/arrancada-prompt-deepseek.md` (spec completa do evento).
- `docs/_lab/f5-arrancada-maps.md` (nota desta fase).
