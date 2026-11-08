# F5i — Arrancada: diagnóstico e teste de carga do client (v0.7.0)

## Diagnóstico

- `/arr diag` (staff): imprime pistas (distância/rumo/calibração), contagens do banco, evento
  ativo, timing e campeonato.
- `server/state.lua` imprime o mesmo resumo no boot, sem depender de jogador.

Saída real do boot (2026-11-08):

```text
[srv1_arrancada] v0.7.0 carregado — modos solo/duel/dupla/test, painel NUI
[srv1_arrancada] pista lsia: 402.34 m | rumo 30.0 | calibrada NAO
[srv1_arrancada] pista sandy: 201.16 m | rumo 330.0 | calibrada NAO
[srv1_arrancada] eventos no banco: 0
```

## Teste de carga do client

`tests/client_load_spec.lua` define stubs de FiveM (`CreateThread`, `RegisterNetEvent`,
`RegisterNUICallback`, `TriggerEvent`…) e carrega `client/main.lua`, `panel.lua`, `npc.lua` e
`control.lua`. Pega erro de topo/global faltando sem precisar de jogo.

```text
OK — client carregado (main, panel, npc, control)
```

## Estado

- `luac -p`, `node --check`, `double_spec`, `client_load_spec` OK.
- Boot limpo; selftest 89/89 com os checks da arrancada.
- Falta o teste com 2 jogadores (client/NUI/árvore/NPC) e a calibração das pistas.
