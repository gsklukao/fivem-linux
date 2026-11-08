# Changelog — srv1_arrancada

## 0.9.3 — 2026-11-08

- Aposta de carro (pink slip) em bateria 1x1: os dois pilotos colocam o carro na mesa.
- Consentimento duplo, trava antes da largada e transferência do carro do perdedor via
  `srv1_oficina:transferCar`.
- Aborto/cancelamento devolve a aposta sem transferir.

## 0.9.2 — 2026-11-08

- Ao fim da bateria, além do desgaste, envia vitória/ET para a reputação da oficina
  (`srv1_oficina:addResult`). Test & tune não conta.

## 0.9.1 — 2026-11-08

- Inscrição guarda a placa do veículo (`srv1_drag_entries.plate`).
- Ao fim de cada bateria, chama `srv1_oficina:addWear(placa, 1)` para desgastar as peças.

## 0.9.0 — 2026-11-08

- Telemetria por faixa: amostras de 25 ms gravadas em `srv1_drag_traces` (migration 010).
- Aba **Análise**: replay 2D, splits 60/330/660/1000 pés, ET/RT/trap e delta por distância.
- Callback `srv1_arrancada:analysis` com escopo por piloto/staff.
- Teste de runtime cobre o callback de análise; selftest cobre a nova tabela.

## 0.8.0 — 2026-11-08

- Teste de runtime do client (`tests/client_runtime_spec.lua`): menu, árvore, teleporte e
  callbacks NUI.
- Checklist de teste em jogo no README.
- Release de entrega do sistema (mapa, núcleo, painel, NPCs, apostas, campeonato, dupla).

## 0.7.0 — 2026-11-08

- `/arr diag` para staff: pistas, contagens, evento ativo, timing e campeonato.
- Diagnóstico automático no boot (pistas e eventos no banco).
- Teste de carga dos scripts de client com stubs (`tests/client_load_spec.lua`).

## 0.6.1 — 2026-11-08

- `server/state.lua` (log de versão) incluído no fxmanifest — corrige o warning de boot.
- Autoteste cobre `srv1_arrancada`, `srv1_arrancada_maps`, export `getTrack` e as 7 tabelas
  `srv1_drag_*` (89/89 no boot).

## 0.6.0 — 2026-11-08

- Semáforo gráfico na NUI (3 âmbares + verde + GO), dirigido pelo timestamp do servidor.
- Aborto da bateria esconde a árvore (`treeAbort`).
- Posto de controle por pista (mesa + monitor) com `ox_target` para abrir o painel.
- Preview `?tree=1` para testar a árvore fora do jogo.

## 0.5.0 — 2026-11-08

- Modo `dupla`: dupla eliminação (WB/LB) com grande final e reset.
- Baterias guardam `bracket` (`wb`/`lb`/`gf`/`gf_reset`) e `is_reset` (migration 009).
- Teste offline `tests/double_spec.lua` para 2–16 inscritos, incluindo reset da final.
- Painel marca WB/LB/FINAL em cada bateria e aceita criar evento `dupla`.

## 0.4.0 — 2026-11-08

- Campeonato por etapas: `srv1_drag_series`, `series_id`/`stage_no` no evento.
- `/arr serie criar|info|encerrar`; evento criado para a mesma pista/classe vira etapa.
- Aba **Campeonato** no painel com classificação e etapas.
- Migration `008-arrancada-series.sql`.

## 0.3.0 — 2026-11-08

- NPCs locais por pista: bilheteria, bookie, caixa e vistoria, com `ox_target`.
- Apostas 1x1 com escrow: dinheiro sai no ato, trava no verde, liquidação no resultado,
  estorno no cancelamento e retirada no caixa para quem estava offline.
- Migration `007-arrancada-bets.sql` (`srv1_drag_bets`).
- Aba **Apostas** do painel com pools e extrato.

## 0.2.0 — 2026-11-08

- Painel NUI com imagens (SVG): visão geral com banner da pista, inscritos, chave, ranking,
  recordes, apostas (placeholder) e gestão.
- Ações de staff pelo painel: criar, abrir, fechar, parear, chamar, iniciar e cancelar.
- `/arr painel` para staff; ponte NUI com callbacks `panel` e `panelAction`.
- Assets: track-lsia, track-sandy, flag, car, trophy.

## 0.1.0 — 2026-11-08

- Estrutura inicial: evento, inscrição, chave, bateria, pontos e recordes.
- Modos `solo`, `duel` e `test`.
- Medição autoritativa no servidor (amostragem 25 ms + interpolação de largada/chegada).
- RT, ET, trap, red light, DNF e vencedor por tempo de chegada.
- Comandos de staff `/arr criar|abrir|fechar|parear|chamar|iniciar|cancelar|chave`.
- Menu do piloto com inscrição, chave, ranking e recordes.
- Migration `006-arrancada-core.sql` com 5 tabelas.
