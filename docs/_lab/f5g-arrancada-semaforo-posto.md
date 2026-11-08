# F5g — Arrancada: semáforo gráfico e posto de controle (v0.6.0)

## Semáforo

- Overlay NUI `#tree` (fora do painel, sempre no DOM).
- `srv1_arrancada:tree` manda `{ delay }`; o JS acende 3 âmbares a cada 500 ms e o verde no
  instante agendado, com "GO!" e apagão em 900 ms.
- Âmbares apagam no verde (como na árvore real).
- `srv1_arrancada:treeAbort` (enviado no `Timing.cancel`) esconde a árvore na hora.
- Preview: `index.html?mock=1&tree=1` (usado no screenshot `docs/img/tree.png`).

## Posto de controle

- `config.panels` + `client/control.lua`.
- Spawna `prop_table_04` + `prop_monitor_01a` a < 100 m e remove a > 160 m.
- `ox_target` no monitor: "Abrir painel da arrancada" → `srv1_arrancada:panel`.
- É o painel físico até o MLO dedicado; quando o interior existir, troca-se o ponto e some o
  prop.

## Estado

- `luac -p`, `node --check` e `tests/double_spec.lua` OK.
- Instalado e **carregado em servidor** em 2026-11-08: boot limpo, `[SELFTEST] 89/89`.
- Falta teste com jogador (client/NUI/árvore/NPC).

## Próximo

- Teste em jogo (2 pilotos) e correções de runtime.
- MLO dedicado (sala de controle) e/ou DUI no monitor.
- Dupla em equipe (2 pilotos).
