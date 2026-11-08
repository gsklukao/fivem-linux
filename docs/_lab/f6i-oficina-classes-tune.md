# F6i — Oficina: classes, whitelist e ajuste fino (v0.8.0)

## O que foi feito

- **Whitelist**: só os 11 modelos de `config.vehicles` abrem o painel; qualquer outro recebe
  "modelo nao homologado para a arrancada". Acabou o `fallback` silencioso.
- **Classes**: Street e Pro, com faixa de ET alvo em `config.classTargets`
  (Street 12,5–14,5 s · Pro 10,5–12,5 s).
- **Ajuste fino** (`srv1_shop_builds.tune`, migration 017): 10 atributos −3…+3 e orçamento de
  **8 pontos**:
  ignição, mistura, boost (exige turbo), aero dianteira, aero traseira, altura, cambagem,
  pressão de pneu, relação de câmbio e diferencial.
- Efeitos no cálculo: potência, grip, arrasto, ET e trap. O servidor valida faixa, orçamento e
  turbo; o painel desabilita o que estouraria.
- `/oficina carros` lista os modelos homologados por classe.
- Painel mostra "Alvo Street 12,5–14,5 s" e o orçamento de ajuste.

## Verificação

- Boot v0.8.0 limpo; `[SELFTEST] 103/103 ok`.
- `luac -p` e `node --check` OK.
- Screenshot: `docs/img/panel-oficina.png`.

## Limitações

- Ajuste fino ainda é cálculo, não handling real no veículo.
- Sem animação/props/interior de oficina, sem mercado de peças, sem negociação.
- O boost só vale com turbo comprado (nível 1).

## Próximo

Props/animações da oficina, sessão de dinamômetro e interior por jogador.
