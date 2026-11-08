# F6j — Oficina: dinamômetro (v0.9.0)

## O que foi feito

- Sessão de dinamômetro pelo NPC da oficina ("Rodar dinamometro") ou `/oficina dyno`.
- Servidor valida dono, presença no local e saldo; cobra R$ 500 e repassa 60% ao caixa da
  oficina.
- Cliente trava o carro, sobe o RPM (1.000 → 7.500 → volta) e a NUI mostra conta-giros, barra
  e curva de potência; ~8 s de sessão.
- Resultado (`dyno_hp`, `dyno_rpm`, `dyno_at`) fica na build (migration 018) e aparece como
  badge no painel.
- Potência medida = potência calculada (build + ajuste fino + desgaste) com ±3% de variação e
  pico de RPM aleatório próximo de 4.250.

## Verificação

- Boot v0.9.0 limpo; `[SELFTEST] 103/103 ok`.
- `luac -p` e `node --check` OK.
- Sem jogador online, a sessão real (freeze/RPM/som) ainda não rodou.

## Limitações

- Sem props de rolo/elevador ainda; a sessão usa o carro no chão.
- Curva é simulada a partir da potência, não medida de verdade.
- Sem desgaste extra por sessão de dyno.

## Próximo

Props e animações da oficina, interior por jogador, mercado de peças/estoque e progressão.
