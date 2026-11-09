# Changelog — srv1_arrancada

## 0.13.2 — 2026-11-09

- **Correção**: `server/quickrace.lua` chamava `GetDisplayNameFromVehicleModel`
  (native de client) ao montar o piloto, e o servidor estourava
  `attempt to call a nil value` — a corrida rápida respondia só "falhou".
  Agora `server/vehicle_info.lua` (`VehicleInfo.name/plate`) usa
  `exports.qbx_core:GetVehiclesByHash` e `GetVehicleNumberPlateText`.
- O mesmo bug latente em `server/main.lua` (inscrição manual) foi corrigido.
  A chamada antiga `exports.qbx_vehicles:GetPlate` nunca existiu (o resource
  não exporta `GetPlate`), então a placa sempre ia vazia.
- Teste novo: `lua tests/vehicle_info_spec.lua` (catalogo ausente, native
  ausente e `GetEntityModel` ausente não quebram).

## 0.13.1 — 2026-11-09

- Lista de carros da corrida rápida em `Arrancada.quick`: `vehicles = 'any'`
  (padrão, qualquer carro) ou `'list'` com `vehicleList` (modelos do
  `Recommended`/`NotRecommended` do repo `exemplo/vrp-racing`). A validação
  roda no servidor, em `entryFor`, antes de iniciar o `Timing`.
- `scripts/install-local.sh` sincronizou `srv1_hud` e `srv1_seatbelt` (drift
  só de `AGENTS.md`).

## 0.13.0 — 2026-11-09

- **Corrida rápida do jogador** (marker + `E`): `client/quickrace.lua` e
  `server/quickrace.lua`. Treino solo e duelo com tempo medido no servidor,
  recorde na classe `quick` e convite para o jogador mais próximo.
- **`client/marker_interact.lua`**: camada genérica de marker + `E`
  (`MarkerInteract.add/remove/clear`), reutilizável em outros pontos.
- **Faixas reais da dragclean** (coords do repo `exemplo/vrp-racing`):
  `lanes` A/B (l 0 e -9,61), `laneOffset` 9,61 e `finishLine` de 17,68 m.
  `Timing.begin` posiciona cada piloto na faixa e espera o ack
  (`srv1_arrancada:placed`) antes de amostrar.
- **Locais de interação** em `server/points.lua`: lista por pista, semeada do
  config (`seeded`), editável no painel e transmitida a todos
  (`srv1_arrancada:interactions`). Aba Pistas ganhou a seção de locais.
- `scripts/install-local.sh` passa a preservar `data/*.json` no deploy.

## 0.12.0 — 2026-11-08

- Presets do mundo (NPCs, postos, markers, blips, props e RaceWars) desligados
  por padrão; o staff cria tudo pelo painel.
- Editor de pontos da pista (largada/chegada/garagem/admin/interação e
  checkpoints) em `data/points.json`, com “usar minha posição”.
- Modo **teste de pista** no painel (`testStart`/`testStop`/`testSpawn`) com
  ET/RT sem gravar no banco; checkpoint só conta dentro do raio (d/l).
- Callback `srv1_arrancada:panel` passou a exigir ACE `srv1.arrancada`.

## 0.11.1 — 2026-11-08

- Aba **Mapa** ganhou o editor de **blips um a um**: cada pista tem um card com
  X/Y/Z, "Usar minha posição", nudge de 1 m e 10 m, teleporte até o blip e
  "Voltar para a pista". O blip agora é independente da largada e a posição
  fica em `data/blips.json` (aplicada na hora em todos os clientes).
- O blip deixa de seguir a calibração da pista quando tem posição própria; sem
  override, continua na origem da pista.

## 0.11.0 — 2026-11-08

- **Fusão**: `srv1_arrancada_maps` e `srv1_racewars` agora vivem aqui. Um
  resource, um painel (`/arr`) e um ACE (`srv1.arrancada`). As pastas antigas
  foram para `resources/_archive/` e o `server.cfg` só dá `ensure srv1_arrancada`.
- Pistas, calibração (`data/calibration.json`), props, peds, veículos, blips e
  textos 3D usam a API interna (`Tracks`, `Geometry`, `SaveTrackCalibration`);
  alguns exports (`getTrack`, `getPoint`) continuam para compatibilidade.
- Aba **Mapa**: editor numérico da largada (X/Y/Z/rumo), nudge de 1 m e 5°,
  “usar minha posição” e salvamento validado no servidor (`trackSave`).
- **Editor completo** de mapa (props, peds, veículos, blips, textos) abre dentro
  do painel num iframe da mesma NUI (`web/map`), com o mesmo ACE. `/racewars`,
  o keybind F6 e o ACE `racewars.admin` foram removidos.
- Pagamento de aposta passa a somar dinheiro + banco (`Pay.charge`), com split
  gravado em `srv1_drag_bets.cash_paid`/`bank_paid` (migração 024).
- Gestão completa no painel: finalizar evento, DQ com W.O., editar vencedor da
  bateria, inscrição manual e taxa/premiação (`entry_fee`/`prize_pool`).
  Taxa cobrada no join (dinheiro + banco) e estornada ao sair; prêmio 70/30 no
  encerramento, com claim no caixa para quem estiver offline (migração 026).
- NPCs: spawn só a 80 m com espera de colisão, ground snap
  (`GetGroundZFor3dCoord`) e descarte se ficar flutuando. RaceWars limita a 10
  entidades por tick, peds a 150 m e `Wait(60)` entre lotes.

## 0.9.6 — 2026-11-08

- Corrige `TypeError: Cannot set properties of null (setting 'outerHTML')`: o
  `statusPill()` recriava o `#pill` sem o `id`, então a partir do segundo render
  o `renderHead()` estourava antes do `content.innerHTML` e o painel congelava.
  Agora `setPill()` só troca `className`/`textContent`.
- `/arr` sem argumento: staff abre o painel completo (todas as abas, inclusive
  Mapa e Gestão) mesmo sem evento ativo; jogador continua no menu de contexto
  com inscrição, chave, ranking, recordes e aposta de carro. `/arr menu` força o
  menu e `/arr painel` segue restrito a staff.
- Aba Análise: o replay devolve o `id="analysis-root"`, que era perdido no
  `outerHTML` e travava a troca de corrida no seletor.
- Painel centralizado: `.shell` limita a 1400x880 com margem de jogo nas bordas;
  sidebar e conteúdo rolam separados. Rodapé com a versão certa (v0.9.6).

## 0.9.5 — 2026-11-08

- Aba **Mapa** no painel (staff): construir pistas, limpar props, preview na
  posição atual, **calibrar aqui** (grava origem/rumo no servidor) e teleportar.
- Calibração persistida em `srv1_arrancada_maps/data/calibration.json`; não
  precisa mais editar `config/tracks.lua` nem reiniciar.
- Corrige `SCRIPT ERROR: attempt to index a nil value (global 'ox_target')` em
  `client/npc.lua` e `client/control.lua` (API é `exports.ox_target`). Sem isso
  os NPCs e o monitor do posto não registravam alvo e o painel não abria.
- `panelSnapshot` passou a devolver `tracks` (id, label, distância, rumo e
  `calibrated`) para a aba Mapa.

## 0.9.4 — 2026-11-08

- NUI não cobre mais a tela: o fundo opaco saiu de `html, body` (que carrega no
  start do `ui_page`) e foi para `.app`, visível só com o painel aberto. Era a
  causa da tela preta no multichar/spawn, com o jogo rodando por baixo.
- Ver `docs/BUGS/nui-fundo-opaco-cobre-tela.md`.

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
