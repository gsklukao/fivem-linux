# F6g — Oficina: economia (v0.7.0)

## O que foi feito

- `srv1_shop_owners` (dono + caixa) e `srv1_shop_ledger` (extrato) — migration 016.
- **Compra da oficina**: jogador precisa estar a ≤ 45 m do ponto, paga o preço no banco e vira
  dono. Uma oficina por jogador.
- **Repasse**: 60% de cada reparo/upgrade vai para o caixa da oficina (`cut` no config).
  O resto é sink.
- **Saque**: dono presente no local transfere o caixa para o banco.
- Painel: dono, caixa, "Sua oficina", "Sacar" e "Comprar oficina" quando está à venda.

## Regras

- Preço LSIA R$ 250.000 / Sandy R$ 180.000.
- Compra e saque exigem presença no local.
- Extrato registra `purchase`, `sale` e `withdraw`.

## Verificação

- Boot v0.7.0 limpo; `[SELFTEST] 103/103 ok`.
- `luac -p` e `node --check` OK.
- Screenshot: `docs/img/panel-oficina.png`.
- Sem jogador online, compra/repasse/saque reais ainda não rodaram.

## Limitações

- Sem funcionários, aluguel, manutenção ou impostos.
- Taxa do mercado não vai para a oficina.
- Oficina comprada não tem "venda" de volta ainda.

## Próximo

QA final do vertical: testes de runtime, checklist de jogo e fechamento do objetivo.
