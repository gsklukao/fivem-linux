# F6e — Oficina: mercado de carros (v0.5.0)

## O que foi feito

- Tabela `srv1_car_market` (migration 014): anúncio, status, comprador.
- Aba **Mercado** no painel da oficina:
  - anúncios ativos com carro, vendedor, preço e reputação (vitórias/recordes);
  - "Anunciar carro atual" (preço + descrição);
  - "Meus anúncios" com cancelamento;
  - botão Comprar.
- **Compra** (`srv1_oficina:marketBuy`):
  - valida anúncio ativo, comprador ≠ vendedor, vendedor online e saldo;
  - cobra o banco do comprador;
  - transfere `player_vehicles.citizenid` (com rollback/estorno se a transferência falhar);
  - transfere o build, incrementa `owners` em `srv1_car_stats`;
  - fecha o anúncio como `sold`;
  - registra `sale` no histórico;
  - paga o vendedor com 5% de taxa.
- Preços e saldo formatados em BRL no painel.

## Regras

- Vendedor precisa estar online na compra (evita dinheiro órfão).
- Taxa de 5% é sink (não vai para a oficina ainda).
- Reputação e histórico acompanham a placa.

## Verificação

- Boot v0.5.0 limpo; `[SELFTEST] 99/99 ok` (inclui `srv1_car_market`).
- `luac -p` e `node --check` OK.
- Screenshot: `docs/img/panel-mercado.png`.
- Sem jogador online, compra/venda real ainda não rodou.

## Limitações

- Sem leilão, sem destaque, sem taxa para a oficina.
- Sem pagamento offline para vendedor.
- Garagem do carro não muda na transferência (comprador herda o campo `garage`).

## Próximo

Aposta de carro com transferência (pink slip) e economia da oficina.
