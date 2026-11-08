# F5e — Arrancada: campeonato por etapas (v0.4.0)

## O que foi feito

- Tabela `srv1_drag_series` e colunas `series_id` / `stage_no` em `srv1_drag_events`
  (migration 008).
- `/arr serie criar <nome> <pista> <classe>` — um campeonato aberto por vez.
- Evento criado para a mesma pista/classe entra automaticamente como etapa
  (`stage_no = MAX + 1`).
- `/arr serie info` e `/arr serie encerrar`.
- Aba **Campeonato** no painel: classificação (pontos somados por série), etapas e status.
- Standings usam `srv1_drag_points` com `JOIN` no evento da série; sem tabela de pontos
  duplicada.

## Regra

- Pontos são os do evento (`participação`, `vitória`, `derrota`, `recorde`).
- Etapas são eventos normais; a chave e o resultado não mudam.
- Campeonato encerrado não recebe novas etapas; pode abrir outro depois.

## Verificação

- Smoke test SQL com série + etapa + pontos em transação revertida: classificação soma
  corretamente.
- `luac -p` e `node --check` OK.
- Instalado; **restart pendente**.

## Próximo

- Dupla (equipe de 2 e dupla eliminação).
- Semáforo gráfico e painel no monitor do MLO.
