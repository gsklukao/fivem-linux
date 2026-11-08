# F6a — Oficina: painel do carro (v0.1.0)

## O que foi feito

Resource novo `srv1_oficina` (independente da arrancada):

- `/oficina` lê o veículo atual, confere dono em `player_vehicles` e monta o painel.
- Dados: potência/peso **estimados** (config por modelo + nível de motor/turbo + injeção +
  desgaste), relação hp/t, ET e trap estimados, build, desgaste de motor/lataria, combustível.
- Curva de potência simulada em canvas.
- Sugestões por regra: pneu, turbo, peso, desgaste, combustível, mapa de injeção.
- Mapa de injeção (economia/normal/corrida) persistido em `srv1_shop_builds` (migration 011).
- Autorização: a placa precisa pertencer ao `citizenid` do jogador.

## Fórmulas (calibráveis)

- `power = base.power × (1 + 0,07·motor + 0,32·turbo + bônus_injeção) × (1 − 0,0025·desgaste)`
- `weight = base.weight × (1 − 0,04·redução)`
- `pwr = power / (weight/1000)`
- `ET ≈ 13,2 × (250/pwr)^0,45 / grip`
- `trap ≈ 100 + 0,28·pwr`

São estimativas para orientar o jogador; a calibração real vem dos traces da arrancada.

## Verificação

- Boot limpo: `[srv1_oficina] v0.1.0 carregado`, `[SELFTEST] 92/92 ok`.
- `luac -p` e `node --check` OK.
- Screenshot: `docs/img/panel-oficina.png`.

## Limitações

- Não aplica mods no veículo (só lê + salva injeção).
- Sem dinheiro, peças, desgaste por corrida, reparo, ponto físico ou mercado.
- Base de 11 modelos; fallback genérico.

## Próximo

Aplicar build no veículo com validação, peças/desgaste por corrida, economia da oficina e
ponto físico.
