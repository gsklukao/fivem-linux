# F5f — Arrancada: dupla eliminação (v0.5.0)

## O que foi feito

- Modo `dupla` com chave de **dupla eliminação**:
  - WB (winners bracket) para quem ainda não perdeu.
  - LB (losers bracket) para quem perdeu uma vez.
  - Grande final WB × LB; se a LB vencer, há **reset** (segunda final), porque o campeão da WB
    ainda teria uma derrota para dar.
- O estado da chave fica em `ev.double` (WB, LB, perdas, lote atual); as baterias vão para o
  banco com `bracket` = `wb`/`lb`/`gf`/`gf_reset` e `is_reset`.
- Byes são resolvidos por lote (quem sobra não corre e continua na chave).
- `cmdPair` monta a chave; `onRunDone` delega para `Double.onRunDone`; o campeão é notificado e o
  evento encerra.
- Painel mostra `WB`/`LB`/`FINAL` em cada bateria e o seletor de modo aceita `dupla`.

## Teste

`tests/double_spec.lua` roda sem FiveM (`lua tests/double_spec.lua`):

- 2 a 16 inscritos → sempre há campeão, nenhuma faixa vazia, baterias entre `2N−2` e `2N−1`.
- Caminho de reset forçado (LB vence o GF): 4 inscritos → 7 baterias, campeão da LB.

Resultado: `OK — 15 tamanhos de chave` + reset.

## Banco

Migration `009-arrancada-double.sql`: `bracket` e `is_reset` em `srv1_drag_runs`.

## Limitações

- `dupla` em **equipe de 2 pilotos** ainda não; só a chave de dupla eliminação.
- Estado da chave é de memória: restart no meio de um evento `dupla` perde a LB/WB (as baterias
  ficam no banco, mas o fluxo não é retomado).

## Próximo

- Dupla em equipe (2 pilotos).
- Semáforo gráfico e painel no monitor do MLO.
