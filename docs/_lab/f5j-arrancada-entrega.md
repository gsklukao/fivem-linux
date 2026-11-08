# F5j — Arrancada: entrega (v0.8.0)

## O que foi entregue

| Bloco | Estado |
|---|---|
| Pista LSIA (1/4) e Sandy (1/8) com props, blips e markers | pronto (presets a calibrar) |
| Núcleo: evento, inscrição, chave, timing autoritativo, pontos, recordes | pronto |
| Painel NUI com imagens e gestão | pronto |
| NPCs: bilheteria, bookie, caixa, vistoria | pronto |
| Apostas com escrow, taxa e caixa | pronto |
| Campeonato por etapas | pronto |
| Dupla eliminação (WB/LB + reset) | pronto |
| Semáforo gráfico e posto de controle | pronto |

## Evidências

- Boot do servidor (2026-11-08): `srv1_arrancada v0.8.0`, pistas lidas do mapa, `SELFTEST 89/89`.
- `luac -p` em todos os `.lua`; `node --check` no NUI.
- `tests/double_spec.lua`: 2–16 inscritos + reset.
- `tests/client_load_spec.lua`: carrega main/panel/npc/control com stubs.
- `tests/client_runtime_spec.lua`: menu, árvore, teleporte e callbacks NUI.
- Smoke tests SQL (evento/pontos/recorde e campeonato) em transação revertida.
- Screenshots: `docs/img/panel-*.png` e `tree.png`.

## Tags

`arrancada-maps-v0.1.0`, `arrancada-core-v0.1.0`, `arrancada-panel-v0.2.0`,
`arrancada-npc-bets-v0.3.0`, `arrancada-series-v0.4.0`, `arrancada-dupla-v0.5.0`,
`arrancada-tree-v0.6.0`, `arrancada-qa-v0.6.1`, `arrancada-diag-v0.7.0`,
`arrancada-v0.8.0`.

## Pendências operacionais (jogador)

- Calibrar as duas pistas (`/pista origem|rumo|salvar`).
- Teste com 2 jogadores: inscrição → chave → árvore → tempo → aposta → campeonato.
- Ajustar modelos de prop/NPC se algum não existir no build (o resource loga e ignora).
- `dupla` em equipe (2 pilotos por equipe) não entrou; só a chave de dupla eliminação.
- MLO dedicado não entrou; o painel abre pelo posto (mesa + monitor).

## Comandos de operação

```text
/arr criar|abrir|fechar|parear|chamar|iniciar|cancelar
/arr serie criar|info|encerrar
/arr ranking|recordes|chave|diag
/pista info|origem|rumo|testar|salvar|tp
```
