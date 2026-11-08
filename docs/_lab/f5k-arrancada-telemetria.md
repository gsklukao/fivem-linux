# F5k — Arrancada: telemetria e replay (v0.9.0)

## O que foi feito

- `Timing.sample` grava um ponto a cada 25 ms: `{ t (ms desde o verde), d (metros no eixo), v (km/h) }`.
- No fim da bateria, `DB.saveTrace` grava um JSON por faixa em `srv1_drag_traces`
  (migration 010).
- Callback `srv1_arrancada:analysis`:
  - piloto vê as próprias corridas;
  - staff vê qualquer corrida;
  - devolve run, pista (distância real), traces e lista das últimas 10 corridas.
- Aba **Análise** no painel:
  - replay 2D da pista com as duas faixas, play/pause, slider e velocidade;
  - ET, RT e trap;
  - splits de 60/330/660/1000 pés e chegada;
  - delta por trecho (verde = ganhou, vermelho = perdeu);
  - gráfico de delta por distância.

## Decisões

- Replay 2D no painel, não 3D no mundo: é o que mostra “onde ganhou/perdeu” com custo baixo.
- Trace guarda só `t/d/v` (não x/y/z): a pista é reta e a distância no eixo é a informação útil.
- Chegada usa o ET autoritativo do run, não o último sample (evita 0,1 m de arredondamento).
- Sem adversário, a análise mostra só a faixa A e os splits.

## Verificação

- Boot v0.9.0 limpo; `[SELFTEST] 90/90 ok` (inclui `srv1_drag_traces`).
- `luac -p`, `node --check`, `double_spec`, `client_load_spec`, `client_runtime_spec` OK.
- Screenshot: `docs/img/panel-analysis.png` (mock com ET/RT coerentes).

## Limitações

- Ainda não houve corrida real com jogador; o trace em produção será validado no primeiro teste.
- Sem poda automática de traces antigos (definir retenção depois).
- Replay 3D/ghost no mundo não entrou.

## Próximo

Painel da oficina, injeção/tuning, economia de peças/desgaste, mercado e aposta de carro.
