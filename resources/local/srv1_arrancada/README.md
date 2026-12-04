# srv1_arrancada

Núcleo da arrancada para Qbox: evento, inscrição, chave, árvore, medição de tempo, pontos e
recordes — **e também o mapa do evento** (pistas, props, peds, veículos, blips e textos 3D).
Versão **0.11.0**.

Os antigos `srv1_arrancada_maps` e `srv1_racewars` foram fundidos aqui: um resource, um
painel (`/arr`) e um ACE (`srv1.arrancada`).

## Instalação

```bash
scripts/install-local.sh srv1_arrancada
```

No `server.cfg`:

```cfg
ensure srv1_arrancada
```

Depende de `ox_lib`, `oxmysql`, `qbx_core`.

## Fluxo

```text
/arr criar lsia duel livre   (staff)
/arr abrir
/arr entrar                  (piloto, pelo menu /arr)
/arr fechar
/arr parear
/arr chamar                  (teleporta o par para o staging)
/arr iniciar                 (árvore + medição)
... resultado automático ...
```

## Comandos

| Comando | Quem | O que faz |
|---|---|---|
| `/arr` | staff → painel completo · piloto → menu | staff abre o painel NUI (todas as abas, inclusive Mapa/Gestão); piloto recebe o menu de contexto |
| `/arr menu` | todos | força o menu de contexto |
| `/arr painel` | staff | abre o painel NUI |
| `/arr info` | todos | estado do evento |
| `/arr criar <pista> <modo> [classe]` | staff | cria evento |
| `/arr abrir` / `fechar` | staff | controla inscrição |
| `/arr parear` | staff | sorteia a chave |
| `/arr chamar` | staff | leva o par ao staging |
| `/arr iniciar` | staff | dispara a bateria |
| `/arr cancelar` | staff | aborta e devolve a bateria para a fila |
| `/arr finalizar` | staff | encerra o evento e paga a premiação |
| `/arr dq <id\|citizenid>` | staff | desclassifica e aplica W.O. nas pendentes |
| `/arr resultado <bateria> <a\|b\|0> [etA] [etB]` | staff | corrige o resultado |
| `/arr inscrever <id\|citizenid>` | staff | inscrição manual (sem taxa) |
| `/arr taxa <inscricao> [premio]` | staff | define taxa e premiação |
| `/arr chave` | staff | lista as baterias |
| `/arr ranking` | todos | pontuação geral |
| `/arr recordes [pista] [classe]` | todos | melhores tempos |
| `/arr diag` | staff | pistas, contagens do banco, evento ativo, timing e série |

Permissão de staff: `add_ace group.admin srv1.arrancada allow`.

## Painel (NUI)

`/arr painel` (staff) abre o painel com imagens:

- **Visão geral** — banner da pista, distância, inscritos, baterias, recorde, próxima bateria e top 3.
- **Inscritos** — piloto, veículo e status.
- **Chave** — rodadas em colunas, vencedor destacado e ET de cada faixa.
- **Ranking** e **Recordes** — pontos e melhores tempos.
- **Apostas** — placeholder da próxima versão.
- **Gestão** — criar evento, abrir/fechar inscrições, sortear, chamar, iniciar,
  cancelar, finalizar (paga o prêmio) e definir taxa de inscrição/premiação.
- **Inscritos** — staff vê DQ por piloto e inscrição manual (ID ou citizenid).
- **Chave** — staff corrige o vencedor de qualquer bateria (A/B/anular).
- **Mapa** (staff) — **blips um a um**: cada pista tem um card com X/Y/Z, "usar
  minha posição", nudge de 1 m / 10 m, teleporte até o blip e "voltar para a
  pista" (posição em `data/blips.json`, aplicada na hora em todos). Abaixo, o
  editor numérico da **largada** (X/Y/Z e rumo, nudge de 1 m / 5°) e a
  calibração em `data/calibration.json`; o **editor completo** (props, peds,
  veículos, blips extras e textos) abre num iframe e persiste em
  `data/racewars.json`.
- **NPCs** (staff) — lista os NPCs de operação, adiciona na posição atual, edita
  modelo/label/função, move para a posição do staff, remove/restaura e exclui
  adicionados. O estado fica em `data/npcs.json` e vale para todos os clientes.

Prévia das telas: `docs/img/panel-dashboard.png`, `panel-staff.png`, `panel-bracket.png`,
`panel-ranking.png`.

## Campeonato

- `/arr serie criar <nome> <pista> <classe>` abre um campeonato.
- Eventos criados para a mesma pista/classe entram como etapas (`stage_no`).
- `/arr serie info` mostra o campeonato; `/arr serie encerrar` fecha.
- A aba **Campeonato** do painel mostra classificação e etapas.
- Os pontos são os mesmos do evento (`srv1_drag_points`), somados por série.

## NPCs

Cada pista tem quatro NPCs locais, posicionados em relação ao eixo da pista (`config.npcs`):

| NPC | O que faz |
|---|---|
| Bilheteria | abre o menu de inscrição (`/arr`) |
| Apostas (bookie) | aposta na bateria 1x1 aberta |
| Caixa | paga prêmio/estorno de quem estava offline |
| Vistoria | mostra veículo, evento e classe |

Se o modelo não existir, o NPC é ignorado com log. NPC é interface: toda ação é validada no
servidor.

## Apostas (escrow)

- 1x1, odds fixas 2.00, taxa da casa 10% sobre o prêmio, mínimo/máximo em `config.bets`.
- O pagamento soma **dinheiro na mão + banco**: debita o que tem em espécie e completa no
  banco; o escrow guarda o split (`cash_paid`/`bank_paid`) para estornar na mesma fonte.
- Piloto não aposta na própria bateria; uma aposta por piloto por bateria.
- Vitória paga `valor × odds × (1 − taxa)`; cancelamento estorna; quem está offline recebe no
  caixa.
- Extrato e pools aparecem na aba **Apostas** do painel.

## Modos

- `solo` — cada inscrito corre sozinho; ranking por ET.
- `duel` — eliminatória 1×1; vencedor avança, bye automático.
- `dupla` — dupla eliminação: a primeira derrota cai na LB, a segunda elimina; a final tem
  reset se o campeão da LB vencer.
- `test` — test & tune; sem pontos e sem recorde.
- Campeonato — `/arr serie ...`, várias etapas somando pontos.

## Aposta de carro

Em uma bateria 1x1, cada piloto pode colocar o carro na mesa pelo menu `/arr`. Os dois precisam
aceitar; no verde a aposta trava. Quem vence leva o carro do perdedor (transferência de dono).
Aborto cancela sem transferir.

## Análise e replay

Cada bateria grava um trace por faixa (posição a cada 25 ms) em `srv1_drag_traces`.
A aba **Análise** do painel mostra:

- replay 2D da pista com as duas faixas, slider, play/pause e velocidade;
- ET, RT e trap de cada piloto;
- splits de 60/330/660/1000 pés e chegada;
- delta por trecho e gráfico de delta por distância (onde ganhou/perdeu).

O piloto vê as próprias corridas; staff vê todas. Sem adversário, mostra só a faixa A.

## Semáforo e posto de controle

- A árvore de largada é desenhada na NUI: 3 âmbares (500 ms cada) e verde, com "GO!".
  O servidor agenda o verde; o cliente só anima.
- Cada pista tem um **posto de controle** (mesa + monitor) na entrada, com alvo
  "Abrir painel da arrancada" (`ox_target`). É o painel físico até o MLO dedicado.
- Abortar a bateria esconde a árvore na hora.

## Como o tempo é medido

O servidor é a autoridade:

1. Agenda o verde (`pre + âmbar × 3`).
2. Amostra a posição do piloto a cada 25 ms.
3. Interpola o instante em que o carro cruza a linha de largada e a de chegada.
4. Calcula **RT** (verde → saída), **ET** (saída → chegada) e **trap** (km/h no trecho final).
5. Saída antes do verde = **red light**; não cruzar a chegada = **DNF**; quem chega primeiro vence.

A inscrição guarda a placa; ao fim da bateria a arrancada chama o desgaste da oficina
(`srv1_oficina:addWear`). O cliente só desenha a contagem e o "GO". Ele não informa tempo nem reação.

No boot, o resource imprime um diagnóstico: versão, distância/rumo/calibração de cada pista e
quantos eventos existem no banco.

## Taxa e premiação

- A taxa é cobrada na inscrição com `Pay.charge` (dinheiro na mão + banco) e
  estornada na mesma fonte se o piloto sair antes do fechamento.
- O prêmio é pago no encerramento: 70% campeão, 30% vice (100% se não houver vice).
  Quem estiver offline fica com o valor no caixa do NPC (claim).
- Tabelas: `srv1_drag_events.entry_fee/prize_pool` e `srv1_drag_prizes`
  (migração 026).

## Banco (migrations 006–010)

| Tabela | Uso |
|---|---|
| `srv1_drag_events` | evento (pista, modo, classe, status) |
| `srv1_drag_entries` | inscritos |
| `srv1_drag_runs` | baterias (ET, RT, trap, vencedor) |
| `srv1_drag_points` | pontos por evento |
| `srv1_drag_records` | recorde por pista/classe |
| `srv1_drag_bets` | apostas, status e payout |
| `srv1_drag_series` | campeonato e etapas |
| `srv1_drag_traces` | telemetria por faixa (replay/análise) |

Aplicar em ordem: `mariadb qbox < scripts/migrations/006-arrancada-core.sql` … `010-arrancada-traces.sql`.

## Limitações desta versão

- `dupla` em **equipe de 2 pilotos** ainda não; a dupla eliminação está pronta.
- O editor completo de mapa roda num iframe da mesma NUI (web/map).
- O painel abre por comando e pelo monitor do posto; o MLO dedicado ainda não existe.
- Categorias são só rótulo (`livre`, `street`, `pro`), sem vistoria de build.

## Teste em jogo (2 pilotos)

1. Calibrar a pista: `/pista` → `origem`, `rumo`, `testar`, `salvar`; restart.
2. `/arr criar lsia duel livre` → `/arr abrir` → pilotos entram pelo `/arr`.
3. `/arr fechar` → `/arr parear` → `/arr chamar` → `/arr iniciar`.
4. Conferir árvore, ET/RT no chat, pontos e recorde no painel (`/arr painel`).
5. Apostar no NPC bookie antes do verde; conferir pool e extrato no painel.
6. Campeonato: `/arr serie criar Copa LSIA lsia livre` e repetir os eventos.
7. Dupla: `/arr criar lsia dupla livre` e conferir WB/LB/FINAL.
8. `/arr diag` a qualquer momento para ver o estado.

## Próximo

- Semáforo gráfico e abertura do painel pelo monitor do MLO.
- Dupla em equipe (2 pilotos por equipe).
- Vistoria real por build/classe.
