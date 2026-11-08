# F6o — Oficina: ofertas/negociação no mercado (v0.14.0)

## O que foi feito

- `srv1_car_offers` (migration 021): uma oferta pendente por comprador/anúncio.
- **Ofertar**: comprador envia valor abaixo do preço; vendedor recebe notificação.
- **Vendedor**: aba Mercado → "Ofertas recebidas", com Aceitar/Recusar.
- Aceitar executa a venda no **valor da oferta** (mesmo fluxo de transferência do mercado),
  desde que comprador e vendedor estejam online e o comprador tenha saldo.
- Ofertas pendentes aparecem no painel do vendedor; as demais são recusadas ao aceitar uma.
- Refactor: `completeSale` centraliza a venda (usada por compra direta e por oferta).

## Verificação

- Boot v0.14.0 limpo; `[SELFTEST] 105/105 ok`.
- `luac -p` e `node --check` OK.
- Sem jogador online, oferta/aceite reais ainda não rodaram.

## Limitações

- Sem contra-oferta encadeada (o comprador pode reenviar outro valor, mas não há histórico de
  negociação).
- Comprador e vendedor precisam estar online no aceite.
- Sem sinal/entrada de garantia.

## Próximo

Sala/interior do dono e mercado de peças entre jogadores.
