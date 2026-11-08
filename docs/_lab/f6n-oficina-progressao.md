# F6n — Oficina: progressão (v0.13.0)

## O que foi feito

- `srv1_shop_owners.xp` e `level` (migration 020).
- XP por serviço: reparo +5, upgrade +25, dinamômetro +10, reposição +5.
- Níveis: Bronze (0), Prata (300), Ouro (1.000), Platina (2.500).
- Cada nível muda:
  - estoque máximo: 12 → 16 → 20 → 24;
  - repasse ao dono: 60% → 65% → 70% → 75%.
- Painel mostra nível, XP e barra de progresso no card da oficina.

## Verificação

- Boot v0.13.0 limpo; `[SELFTEST] 104/104 ok`.
- `luac -p` e `node --check` OK.
- Sem jogador online, a progressão real ainda não rodou.

## Limitações

- XP é só por serviço; não há meta diária/semanal.
- Sem mercado de peças entre jogadores, sem negociação e sem interior/MLO.
- Nível não destrava peças exclusivas ainda.

## Próximo

Mercado de peças entre jogadores e sala/interior do dono.
