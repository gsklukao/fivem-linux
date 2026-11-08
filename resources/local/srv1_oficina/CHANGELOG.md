# Changelog — srv1_oficina

## 0.3.0 — 2026-11-08

- Peças com desgaste por bateria (motor, turbo, câmbio, freio, suspensão, pneu).
- Reparo e upgrade pagos no banco, com registro em `srv1_shop_purchases`.
- Export `addWear(placa, runs)` chamado pela arrancada ao fim de cada corrida.
- Painel com tabela de peças, desgaste, custo de reparo/upgrade e saldo do banco.
- Migration 012 (`plate` em entries + purchases).

## 0.2.0 — 2026-11-08

- Ponto físico da oficina (NPC + blip) em LSIA e Sandy.
- Botão "Aplicar build no carro": motor, câmbio, freio, suspensão, turbo e multiplicador de
  potência da injeção.
- `srv1_oficina:apply` valida dono e devolve o build aplicável.

## 0.1.0 — 2026-11-08

- Painel `/oficina` com dados do veículo atual (potência/peso estimados, hp/t, ET, trap).
- Build, desgaste, combustível, curva de potência simulada e sugestões.
- Mapa de injeção (economia/normal/corrida) salvo em `srv1_shop_builds`.
- Migration 011.
