# F6c — Oficina: peças, desgaste e reparo (v0.3.0)

## O que foi feito

- Seis peças: motor, turbo, câmbio, freio, suspensão e pneu (`config.parts`).
- Desgaste por bateria (`config.wearPerRun`) multiplicado pelo mapa de injeção:
  economia ×0,80 · normal ×1,00 · corrida ×1,25.
- **Reparo**: `desgaste% × repair` no banco, zera a peça.
- **Upgrade**: `base + step × nível` no banco, sobe um nível (motor 4, turbo 1, câmbio 3,
  freio 3, suspensão 3). Pneu só repara.
- Compras registradas em `srv1_shop_purchases`.
- Painel: tabela de peças, barra de desgaste, custo de reparo/upgrade e saldo do banco.

## Integração com a arrancada

- `srv1_drag_entries.plate` (migration 012) guarda a placa na inscrição.
- Ao fim de cada bateria, a arrancada chama `exports.srv1_oficina:addWear(placa, 1)`.
- Desgaste afeta o cálculo: motor perde potência, pneu perde grip, câmbio penaliza ET.

## Verificação

- Boot v0.3.0 limpo; `[SELFTEST] 94/94 ok` (inclui purchases e o export `addWear`).
- `luac -p` e `node --check` OK.
- Screenshot: `docs/img/panel-oficina.png`.

## Limitações

- Desgaste só sobe por corrida (não por uso livre).
- Não há quebra de peça nem limite de durabilidade crítica ainda.
- Reparo/upgrade cobram só do banco; sem economia de oficina (dono/aluguel/funcionários).
- Pneu não altera handling real, só o cálculo.

## Próximo

Economia da oficina (dono, caixa, funcionários), mercado de carros e aposta de carro.
