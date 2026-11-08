# F6h — Oficina: QA final do vertical (v0.7.1)

## Evidências

- Boot do servidor: `[srv1_oficina] v0.7.1 carregado`, `[SELFTEST] 103/103 ok`.
- `luac -p` em todos os Lua da oficina e da arrancada.
- `node --check` no painel (oficina + mercado).
- `tests/oficina_load_spec.lua`: carrega `client/main.lua`, `panel.lua` e `shop.lua` com stubs.
- `tests/client_load_spec.lua` e `client_runtime_spec.lua` da arrancada continuam OK.
- `tests/double_spec.lua` OK.
- Smoke test SQL em transação revertida: `player_vehicles`, entries com placa, run, wager,
  market, owners e ledger — todos os `JOIN`s responderam.
- Screenshots: `docs/img/panel-oficina.png`, `panel-mercado.png`.

## Correção desta rodada

- Compra de oficina: bloqueia jogador que já tem outra, valida presença antes de cobrar e
  estorna o banco se o `INSERT` do dono falhar.

## Cobertura do objetivo

| Item | Estado |
|---|---|
| Painel da oficina com dados/sugestões | pronto |
| Injeção/tuning validado no servidor | pronto |
| Desgaste/reparo de peças | pronto |
| Economia da oficina (dono/caixa/repasse) | pronto |
| Mercado de carros com reputação/histórico | pronto |
| Aposta de carro com transferência | pronto |
| Versionado | tags `oficina-painel-v0.1.0` … `oficina-economia-v0.7.0` |
| Instalado | resource no ar, selftest 103/103 |

## Pendências operacionais (jogador)

- Teste com 2 jogadores: comprar/reparar/upgrade, anúncio/compra, aposta de carro e saque.
- Validar modelos/props e o ponto físico da oficina no mapa.
- Calibrar preços de peças/oficina com a economia real do servidor.

## Limitações conhecidas

- Sem funcionários, aluguel ou manutenção da oficina.
- Vendedor precisa estar online para a compra do carro.
- Pneu não altera handling real; grip só no cálculo.
- Build aplicado ao veículo depende do Qbox salvar os mods na garagem.
