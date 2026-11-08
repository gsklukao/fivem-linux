# F5b — Arrancada: núcleo (v0.1.0)

## O que foi feito

Resource `srv1_arrancada`: evento, inscrição, chave, árvore, medição de tempo, pontos e
recordes. A pista continua no `srv1_arrancada_maps`, consultada por export.

## Medição (autoridade no servidor)

- Servidor agenda o verde (`pre 2500 ms + 3 âmbares de 500 ms`).
- Amostra a posição do piloto a cada 25 ms e **interpola** o cruzamento da largada e da
  chegada — não usa tempo nem RT enviado pelo cliente.
- Calcula RT, ET, trap (km/h), red light e DNF.
- Vencedor = primeiro a cruzar a chegada; em caso de queima, quem queimou perde.

## Fluxo

`/arr criar` → `/arr abrir` → `/arr entrar` → `/arr fechar` → `/arr parear` → `/arr chamar` →
`/arr iniciar` → resultado automático → próxima rodada (duel) ou fim (solo).

## Banco (migration 006)

`srv1_drag_events`, `srv1_drag_entries`, `srv1_drag_runs`, `srv1_drag_points`,
`srv1_drag_records` — aplicada no `qbox`.

## Estado

- Código com `luac -p` OK.
- Instalado em `/opt/fivem/server-data/resources/[local]/srv1_arrancada`.
- `ensure srv1_arrancada` no `server.cfg`, depois do mapa.
- **Restart pendente** (mesmo motivo do mapa: modo txAdmin monitor).
- Sem teste em jogo ainda: primeiro teste precisa de 2 jogadores e da pista calibrada.

## Limitações / próximo

- Sem NUI (árvore é texto), sem NPC, sem aposta, sem dupla/campeonato.
- Próxima etapa: painel NUI com imagens, semáforo gráfico e NPC de bilheteria.
