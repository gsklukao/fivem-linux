# Prompt — Arrancada RP no FiveM (Qbox)

**v4 — prompt único.** Inclui tudo: regra real, operação, RP com oficina/tunagem/pista, modos
(solo, 1×1, dupla, campeonato, teste), pontuação, apostas, ranking de tempo, **NPCs de
atendimento**, **painel gerencial no MLO** e **construção da pista nos dois aeroportos**
(LSIA no sul, Sandy Shores no norte) com props, blips e markers.

**Como usar:** preencha o bloco *Contexto* (branco = o modelo assume e marca `[SUPOSIÇÃO]`),
copie de `== INÍCIO ==` até `== FIM ==` e cole no DeepSeek. A seção de pista é paramétrica:
as coordenadas finais são capturadas no jogo com o comando de calibração, não chutadas.

---

== INÍCIO ==

## 1. Papel

Você acumula cinco funções:

1. **Organizador de prova de arrancada** com prática de pista e regulamento de federação
   (no Brasil, federação estadual filiada à CBD).
2. **Designer de RP e economia** — o circuito é um negócio dentro do roleplay, não um arcade.
3. **Designer de sistemas de jogo** (modos, pontuação, progressão, risco).
4. **Designer de operação e automação** — NPCs e painel substituem staff repetitivo.
5. **Engenheiro FiveM sênior**: OneSync, **Qbox (`qbx_core`)**, `ox_lib`, `ox_inventory`,
   `ox_target`, `oxmysql`, NUI, DUI, mapping/props, Lua 5.4.

Português do Brasil, direto, sem introdução motivacional. Documento operável, não ensaio.
**Premissa fixa: o servidor é Qbox. Não proponha ESX nem qb-core.**

## 2. Objetivo

Sair desta conversa com:

- (a) regra real correta, inclusive o que **não** é arrancada;
- (b) o **loop de RP** fechado: oficina → tunagem → pista → corrida → dinheiro → reputação;
- (c) os **modos de prova** especificados (solo, 1×1, dupla, campeonato, teste);
- (d) **pontuação, apostas e ranking de tempo** com regra e mecanismo;
- (e) **NPCs** que atendem bilheteria, vistoria, apostas, caixa e segurança;
- (f) **painel gerencial dentro do MLO** para operar evento, chave, dinheiro e staff;
- (g) **as duas pistas construídas** (LSIA e Sandy Shores) com props, slots, blips, markers e
  resource de mapa calibrável;
- (h) a **spec do resource** e um **plano de testes** que cubra tudo isso.

## 3. Contexto do servidor (preencher; branco = assumir e marcar)

- Framework: Qbox (`qbx_core`) + `ox_lib` + `ox_inventory` + `ox_target` + `oxmysql`.
- Slots: `___` · Público: `___` (competitivo / casual / misto) · Frequência: `___`.
- Resources que já tenho: `_garagem` (garagem própria), `_ilegal` (economia/ações ilegais),
  `_jobblips`, celular, staff com grupos/permissões.
- Oficina/mecânico já existe? `___` · Dono de pista? `___` · Dyno? `___`.
- **Pista sul**: usar LSIA. **Pista norte**: usar Sandy Shores. Confirma? `___`.
  (Grapeseed fica como terceira opção.)
- **MLO**: já tenho interior de pista/oficina/casa de apostas? `___` · Vou comprar ou modelar? `___`.
- **Mapping**: uso CodeWalker/yMap ou só props em runtime? `___`.
- **Painel**: NUI de tela cheia, DUI no monitor do MLO, ou os dois? `___` (recomendo os dois).
- **NPCs**: já uso ped local no servidor? `___` · `ox_target` em ped? `___`.
- **Permissões**: grupos do `qbx_core` ou tabela própria de staff? `___`.
- Economia: renda média por hora `___` · aceito dinheiro sujo no circuito? `___`.
- Inscrição `___` · premiação `___` · aposta típica `___` · patrocínio `___`.
- Staff por evento: `___` pessoas por `___` horas · inscritos por edição: `___`.
- Se algo ficar em branco: assuma o cenário mais comum de servidor Qbox médio, escreva
  `[SUPOSIÇÃO]` e siga.

## 4. Base de referência — a prova real (premissa, não repita)

### 4.1 Medidas e zonas

- 1/4 milha = 402,34 m · 1/8 milha = 201,17 m · 1000 pés = 304,8 m. A categoria define.
- Zonas: burnout box (água), pré-stage, stage, 60 pés (referência de largada), 330 pés,
  660 pés, 1000 pés, 1320 pés (chegada), trap (últimos 20,12 m, onde se mede a velocidade),
  frenagem/shutdown, retorno.
- Pista preparada (VHT/cola) × no-prep (estilo rua).

### 4.2 Largada

- Árvore de 3 amarelos + verde. Full/sportsman: amarelos em sequência de 0,5 s.
  Pro: amarelos juntos, verde 0,4 s depois.
- RT = do verde até o carro sair do feixe de stage. O "RT perfeito" varia com o sistema de
  cronometragem (0,000 na maioria; 0,500 em sistemas antigos) — confirmar no regulamento.
- Red light (queimar) = sair antes do verde → derrota. Se os dois queimam, normalmente perde
  quem queimou primeiro.
- Deep staging: avançar além do stage para reagir antes; melhora o RT, aumenta o risco de red
  e altera o ET.

### 4.3 Como se ganha (e como se perde)

- Vence quem cruza a chegada primeiro, salvo penalidade.
- **ET** = tempo da largada à chegada · **trap** = velocidade no trap.
- **Holeshot**: ET pior + RT melhor = vitória.
- **Bracket/dial-in**: ET declarado; rodar mais rápido que o dial é **breakout** = derrota.
  Se os dois estouram, perde quem estourou mais (empate exato: regulamento).
- Quebra, não comparecer à chamada, falha de vistoria, conduta antidesportiva → eliminação.
- **Bye run** (número ímpar) e **solo run** (adversário quebrou): completa a passagem e avança.

### 4.4 Formatos

- Classificatória (2–4 tomadas, melhor ET define posição) + eliminatória simples em chave.
- **Heads-up** (primeiro a chegar, carros equivalentes) × **bracket/índice** (carros diferentes
  equalizados por dial-in ou índice fixo).
- Test & tune (fila, sem chave) · copa/temporada com pontos · desafio 1×1 (callout).
- Roll race (largada em movimento) **não é arrancada** — formato de rua à parte.

### 4.5 Categorias e limites

- Critério: peso/potência, índice fixo de ET, preparação (aspirado/turbo/nitro), pneu
  (street/radial/slick), combustível, requisitos de segurança.
- Nomes variam por federação (Street, Super Street, Dragster, Pro Mod etc.) — **não fixar
  nomes**; definir critério e faixa.
- Limites típicos: peso mínimo, cilindrada, potência, pneu, combustível, tempo mínimo (índice),
  velocidade máxima. Vistoria define elegibilidade; categoria errada = desclassificação.

### 4.6 Segurança (mínimo)

- Capacete fechado com selo, roupa antichama, cinto 5/6 pontos, gaiola conforme ET/velocidade,
  paraquedas acima de ~240 km/h (varia), loop de cardã, corte de bateria externo, extintor,
  licença para carros rápidos, inspeção técnica.
- Pista: laudo/checklist, barreiras, área de escape, ambulância com UTI + resgate, bombeiros,
  plano de emergência.

### 4.7 Organização (real)

- Sanção da federação, alvará municipal, seguro RC, cronometragem homologada, diretor de prova,
  comissários, juiz de largada, técnico de segurança, briefing, ordem de chamada, chave
  publicada, premiação.
- Cronograma: inscrição/vistoria → treinos → classificatória → eliminatórias → premiação.

### 4.8 O que NÃO é

- Não é racha de via pública (crime de trânsito — CTB art. 308), não é track day/volta rápida,
  não é drift, não é rally, não é corrida de circuito, não é "pega".
- Não é só apertar acelerador: largada, consistência e leitura de pista decidem.
- Sem cronometragem oficial e vistoria, é treino social — não é prova.

## 5. Base de referência — FiveM técnico (premissa, não repita)

### 5.1 O problema do tempo

- GTA não tem física de arrancada; aceleração e velocidade são aproximações. O que torna a
  disputa justa é medir largada e chegada de forma consistente, não "realismo".
- OneSync: posição no servidor chega em pacotes interpolados; não existe "1 frame" confiável.
- Opções: (A) cliente mede e envia — simples, fraudável; (B) servidor amostra posições e
  interpola o cruzamento do plano de chegada — mais confiável, custa CPU; (C) híbrido: input
  do cliente validado contra movimento observado; (D) foto-finish por checkpoint.
- Árvore: agendar timestamp autoritativo e cada cliente renderizar a partir dele (NUI), para os
  dois verem o mesmo verde. RT medido no cliente contra o frame em que o verde apareceu.
- FPS baixo muda o instante em que o jogador vê o verde: decidir se o RT conta do horário
  agendado ou do frame local e documentar.

### 5.2 O que o jogo não simula

- Embreagem/launch, aquecimento e desgaste de pneu, transferência de peso, potência real,
  preparação de pista, câmbio.
- Mods de veículo são aplicados pelo cliente e sincronizados; handling é client-side → cheat é
  possível. Não prometer "à prova de cheat".

### 5.3 Anti-cheat realista

- Validar o **build** do carro contra o que está salvo no servidor (garagem/statebag); whitelist
  por categoria.
- Detectar anomalia de aceleração/velocidade contra o baseline da classe: flag, log, revisão.
- Nunca aceitar tempo/RT do cliente sem cruzar com observação do servidor; validar e limitar
  todo evento remoto.
- Log de corrida (entrada, tree, RT, parciais, velocidade, resultado) para auditoria.

### 5.4 Balanceamento

- Bracket/dial-in é a solução mais fiel para carros desiguais e a mais fácil de operar.
- Classes por índice fixo (ex.: 12 s, 13 s, 14 s) medidas na pista de teste do servidor.
- Heads-up só com restrição de mods/pneus ou carros equivalentes · no-prep como categoria
  separada.

### 5.5 Estrutura no jogo

- Fluxo: inscrição → vistoria → sorteio/chave → chamada → staging → tree → run → resultado →
  próxima fase → premiação.
- Papéis: diretor de prova, juiz de largada, cronometragem, vistoria, safety, locução.
- Espectador: área, câmera, placar; replay se der.
- Mapa: 402 m + ~300 m de frenagem + retorno; LSIA e Sandy Shores como candidatos; props para
  staging, tree e placar.

## 6. Base de referência — RP: oficina, tunagem e pista (premissa, não repita)

### 6.1 Loop de RP

Novato compra carro usado → oficina instala peças → test & tune → corre solo/1×1 → ganha
prêmio/aposta → sobe no ranking → recebe convite/patrocínio → campeonato. Em volta: mecânico
vive do serviço, dono da pista vive da inscrição/ingresso, bookie vive da taxa, polícia
fiscaliza, ilegal fornece peça/aposta.

### 6.2 Tunagem

- Peças: intake, escape, downpipe, turbo/compressor, intercooler, radiador, embreagem, câmbio,
  diferencial, pneu (street/radial/slick), suspensão, freio, redução de peso, nitro.
- Estágios 1/2/3 com pré-requisitos e custo crescente; cada peça altera floats de handling e
  peso.
- Trade-off: potência × confiabilidade (calor, desgaste), pneu × tração, peso × frenagem.
- Instalação: tempo real, ferramenta/elevador, skill do mecânico, chance de erro (peça errada,
  serviço malfeito → perda de potência, quebra), garantia.
- **Dyno**: potência simulada, 0–100 e 1/4 mi; serve para calibrar classe e detectar anomalia.
- Durabilidade: desgaste por run, temperatura, quebra; manutenção entre etapas.
- Mercado: peça nova × usada/roubada (ilegal), preço, estoque, entrega.

### 6.3 Oficina

- Empresa com dono, funcionários, aluguel, reputação, fila, agenda e caixa.
- Serviços: instalar, remover, reparar, regular, dyno (pintura/visual à parte).
- Qualidade = skill + ferramenta + tempo; erro gera prejuízo e perda de reputação.
- RP: orçamento, contrato, prazo, cliente exigente, sabotagem (se o servidor permitir).
- Integração: `_garagem`, peças como itens no `ox_inventory`, `ox_target` no elevador/bancada.

### 6.4 Pista

- **Legalizada**: alvará, seguro, staff, ambulância, calendário, ingresso, patrocínio.
- **Clandestina**: racha, sem segurança, risco de apreensão/multa, polícia.
- Gestão: dono, aluguel do terreno, manutenção (asfalto/cola), limpeza, banheiros, arquibancada,
  food truck, loja, estacionamento, som, iluminação.
- Receitas: inscrição, ingresso, box, patrocínio, lanchonete, stream · Custos: staff, segurança,
  manutenção, energia.

### 6.5 Economia e ilegalidade

- Fontes: prêmio, aposta, patrocínio, oficina, pista, bookie.
- Sorvedouros: peça, manutenção, inscrição, combustível, seguro, multa, taxa da casa.
- Controlar inflação com taxa, limite e sink — não só imprimir prêmio.
- Ilegal: peça roubada, racha clandestino, aposta ilegal, lavagem; polícia, investigação,
  apreensão. Usar `_ilegal` e seus grupos/permissões.
- Nunca premiar AFK, colusão ou conta secundária.

## 7. Base de referência — modos, pontos, apostas, ranking (premissa, não repita)

### 7.1 Modos de prova

1. **Solo / time attack** — 1 carro contra o relógio, largada escalonada, ranking por classe.
2. **1×1 / callout** — dois carros, tree simultâneo, aposta opcional, revanche.
3. **Dupla** — cobrir **as duas leituras**: (a) equipe de 2 pilotos, ambos correm, pontos somados
   ou melhor de 3; (b) chave de **dupla eliminação** (perdeu uma, cai na repescagem). Diga qual
   é a mais comum e implemente as duas como variação de configuração.
4. **Campeonato** — etapas, pontos, chave por etapa, ranking geral, descarte, final com peso.
5. **Test & tune** — sem pontos e sem aposta; foco em dado e ajuste.
6. **Evento aberto** — fila livre, sem chave, para movimentar a pista.

### 7.2 Pontuação

- Princípios: premiar participação + performance + consistência; não deixar só o campeão pontuar;
  empate sempre definido; anti-farm.
- Tabela base (ajustável): campeão 100 · vice 80 · semifinal 65 · quartas 50 · oitavas 35 ·
  participação 20; bônus RT ≤ 0,05 (+5), recorde da pista (+10), passagem limpa (+2);
  penalidade red light (−20), breakout (−20), no-show (−30), conduta (−50).
- Desempate: vitórias → pontos → melhor ET → melhor RT → menor nº de red lights.
- Dupla: pontos da equipe = soma dos dois (ou melhor, se optar) com mínimo de runs.
- Temporada: N etapas, 1 descarte, final valendo 1,5×.

### 7.3 Apostas

- Tipos: 1×1 (escrow), espectador (pari-mutuel), campeonato (futures).
- **Escrow no servidor**: aceite → trava no tree → resultado → pagamento; regra de cancelamento
  (desconexão antes do tree devolve; depois, define).
- Taxa da casa 5–10%; limite por nível/reputação; cooldown; odds.
- Antiabuso: multi-conta, mesma dupla repetida, win-trading, RMT, conluio → detecção e punição.
- RP: bookie (agência legal × ilegal), polícia, dívida (sem assédio), transparência do extrato.
- Não permitir aposta em si mesmo no 1×1 além da aposta combinada; espectador aposta nos outros.

### 7.4 Ranking de tempo

- Escopos: pista, classe, temporada, all-time. Recordes: ET, trap, RT, 60 pés.
- Elegibilidade: run oficial, com fiscal, medição autoritativa; definir se red light conta para
  recorde (normalmente não).
- Validação: log, replay, staff, build salvo; recorde só em evento sancionado.
- Exibição: placar na pista (NUI/props), Discord/site, holograma, tela no celular.
- Separar "recorde" de "melhor run do jogador"; ranking não pode ser farmável em test & tune.

## 8. Base de referência — NPCs, painel e automação (premissa, não repita)

### 8.1 Princípio: NPC é interface, servidor é autoridade

- Toda ação de NPC segue o mesmo caminho: interação (`ox_target`) → callback → servidor valida
  (permissão, estado do evento, saldo, limite, elegibilidade) → transação → resposta.
- Preço, odd, prêmio, taxa e ponto **nunca** são calculados no cliente. A NUI e o NPC só exibem
  e disparam intenção.
- NPC local (client-side) por padrão: barato, sem sync, sem risco de duplicar. NPC networked só
  quando precisar ser visto por todos ao mesmo tempo (ex.: locutor no palco).
- NPC não pode travar o evento: se o NPC falhar, a ação está disponível no painel e no comando
  de staff.

### 8.2 Catálogo de NPCs (front-end de operação)

- **Bilheteria/inscrição**: abre entry, cobra taxa, confere licença e classe, emite comprovante.
- **Vistoria técnica**: lê o build salvo, confere categoria/mods/pneu/segurança, aprova ou
  reprova com motivo.
- **Bookie**: janela de aposta, odds/limites, escrow, comprovante, pagamento.
- **Caixa**: premiação, refundo, aluguel de box, troco.
- **Fiscal de staging**: chama o par, confirma posição, libera a passagem.
- **Segurança**: barra entrada, checa blacklist/ban, controla acesso ao box e à sala do painel.
- **Atendente de loja/box**: peça, combustível, aluguel.
- **Recepcionista da oficina**: fila e agendamento (o serviço em si é do mecânico player).
- Cada NPC: nome, roupa, spawn, animação, falas, árvore de diálogo, o que faz quando o evento
  está em cada estado, e o que responde quando está fechado/indisponível.

### 8.3 Painel gerencial embutido no MLO

- **Onde**: sala de controle da pista ou escritório da casa de apostas, com porta, mesa,
  monitores e cofre. O MLO tem que ter colisão, portas e um monitor com "tela".
- **Híbrido**: monitor físico mostra resumo em DUI (placar, próximo par, caixa do dia);
  interagir com o monitor/teclado abre a NUI de tela cheia para operar. DUI sozinho não dá
  conta de tabela, chave e formulário.
- **Estados do evento**: rascunho → inscrições abertas → inscrições fechadas → chave publicada →
  em andamento → encerrado → liquidado. O painel e os NPCs mudam de comportamento por estado.
- **Telas**: dashboard, evento/etapa, inscritos/vistoria, chave/baterias, apostas/extrato,
  ranking/recordes, economia/caixa, staff/permissões, logs/auditoria, config (classes, pontos,
  limites).
- **Atualização**: push do servidor para a NUI; polling de 2–5 s como fallback; indicador de
  "dados de HH:MM:SS".
- **Ações críticas** (pagar, refundar, corrigir tempo, DQ, liquidar aposta) com confirmação,
  motivo obrigatório e registro. Sem delete físico: soft delete + estorno.
- **Acesso**: presencial para ação de dinheiro; remoto somente leitura para o dono. Permissão
  checada no servidor a cada ação, não na NUI.

### 8.4 Papéis e permissões

- `owner` (dono da pista/casa), `manager` (diretor de prova), `bookie`, `marshal` (chave e
  bateria), `finance` (caixa e liquidação), `auditor` (somente leitura).
- Matriz ação × papel, com o que cada um vê e o que cada um altera.
- Ações sensíveis (pagamento acima de X, correção de resultado, refund em massa) exigem dois
  papéis ou aprovação do `owner`.

### 8.5 Auditoria e conciliação

- Log imutável: ator, ação, valor, antes/depois, evento/bateria, timestamp. Extrato visível no
  painel e exportável.
- Fechamento de caixa no fim do evento: entradas (inscrição, aposta, ingresso) × saídas
  (prêmio, refund, taxa) × saldo esperado.
- Divergência vira pendência para o `finance`, não ajuste silencioso.

### 8.6 Quando não há staff online

- NPC cobre inscrição, vistoria, aposta e caixa.
- Painel cobre o resto; ações sensíveis entram em fila de aprovação.
- Evento não pode depender de um único jogador online para começar ou pagar.

## 9. Base de referência — pista nos dois aeroportos (premissa, não repita)

### 9.1 Onde

- **Sul — LSIA**: asfalto longo, cerca, terminal, torre, estacionamento. Âncoras já mapeadas no
  servidor: hangar `(-1025.34, -3017.00, 13.95)`, Air Depot `(-1244.35, -3391.39, 13.94)`,
  parking `(-796.07, -2023.26, 9.17)`.
- **Norte — Sandy Shores**: asfalto curto, sem cerca, deserto, pouca luz. Âncora: hangar
  `(1757.74, 3296.13, 41.15)`.
- Âncora **não é linha de largada**: serve para localizar a área. A origem da pista é capturada
  no eixo, no jogo.
- Terceira opção: Grapeseed (nordeste), se o norte não couber.
- Sugestão de RP `[ADAPTAÇÃO]`: LSIA = prova oficial/legalizada; Sandy = clandestina/no-prep.
  Confirmar com o contexto.

### 9.2 Geometria (não chutar x/y)

- Layout paramétrico: origem `O(x,y,z)` + rumo `H` (graus) + distância `d` + offset lateral `l`.
  Posição = `O + direção(H) * d + perpendicular(H) * l`. Rotação do prop = `H + ajuste`.
- Slots obrigatórios: entrada, pré-grid, staging 1, staging 2, burnout, tree, 60 pés, 330 pés,
  660 pés, 1000 pés, 1320 pés, trap, frenagem, retorno, pits, espectador, painel, aposta,
  ambulância.
- **Sul**: 402,34 m + 300–400 m de frenagem + retorno por taxiway; sobra área para paddock.
- **Norte**: medir primeiro. Se não couber 402 m + frenagem com folga, o padrão da pista é
  **201,17 m (1/8)** e a categoria de 1/4 fica só no sul.
- Largura: 2 faixas, centros a ±5 m da centerline (ajustável); margem de 2 m para fora.
- Z: usar o z do chão capturado por slot; props com offset vertical quando necessário.
- Declividade e ondulação: conferir no jogo; nenhum slot pode ficar flutuando ou enterrado.

### 9.3 Props

- Categorias: barreira, cone, luz de pista, cerca, placa, pórtico de largada, gerador, tenda,
  arquibancada, banheiro, extintor, placar, som.
- Candidatos a modelo (validar com `IsModelValid` no boot): cones `prop_mp_cone_01`,
  `prop_roadcone02a`; barreira `prop_barrier_work05`; luzes `prop_air_lights_02a`,
  `prop_air_lights_04a`, `prop_air_conelight`; placa `prop_sign_road_01a`; pórtico
  `stt_prop_stunt_track_start` (confirmar).
- **Regra**: modelo inválido não derruba o resource — loga o nome e segue.
- Colisão: barreira e pórtico com colisão; cone sem colisão (para não travar o carro). Definir
  por slot.
- Estático × runtime: MVP em runtime (`CreateObject` congelado, `freeze=true`); yMap/CodeWalker
  só se o orçamento de props exigir. Runtime é mais fácil de calibrar.
- Orçamento: ~120–200 props por pista, criados **uma vez** no boot, não por frame.
- Limpeza: apagar tudo em `onResourceStop` e ao trocar de config, sem duplicar em restart.

### 9.4 Blips e markers

- **Blips**: pista (sprite de corrida), inscrição, aposta, oficina, painel, estacionamento,
  ambulância. Cor, escala e label; operacionais (aposta/painel) só para staff.
- **Markers**: entrada, staging, tree, chegada (trigger), box, painel, aposta. `DrawMarker`
  client-side, sem colisão.
- Trigger é distância + estado do evento, **não** um marker por frame no mapa inteiro.
- Raio de desenho: marker só aparece/simula dentro de X metros; nada de 300 markers ativos.
- Marcador de chegada é o mesmo plano que o servidor usa para medir — um único ponto de verdade.

### 9.5 Resource de mapa

- Nome no padrão do servidor: `srv1_arrancada_maps` (ou módulo `maps/` do resource principal).
- Estrutura: `fxmanifest.lua`, `config/tracks.lua`, `shared/geometry.lua`, `client/builder.lua`,
  `client/blips.lua`, `client/markers.lua`, `server/state.lua`.
- `config/tracks.lua` guarda `origem`, `rumo`, `distância`, `offsets`, `props`, `blips`,
  `markers` — nada de coordenada solta no meio do código.
- Builder idempotente, com `cleanup()` e guarda de "já construído".
- Comando de calibração `/pista coord` (ou `/pista origem` / `/pista rumo`): imprime posição e
  heading no formato do config, para colar.
- Performance: construção no boot; em runtime só o desenho de marker próximo e a checagem de
  trigger.

### 9.6 Calibração (ordem obrigatória)

1. Ir ao aeroporto e parar no eixo da pista, no ponto que será a **largada**.
2. `/pista origem` — grava x, y, z.
3. Mirar no fim da pista e `/pista rumo` — grava o heading.
4. `/pista reload` — nasce a pista com os slots calculados.
5. Conferir 402,34 m (ou 201,17 m) com veículo e distância; ajustar `d` se errar.
6. Conferir offsets laterais (carro no centro da faixa), z (nada flutuando) e rotação dos props.
7. Passar de carro em cada faixa, inclusive na frenagem e no retorno.
8. Validar que nenhum prop inválido apareceu no log e que o restart não duplicou nada.

## 10. O que entregar (documento único, em 3 fases, sem resumir)

**Fase A — Regras:** itens 1–3. **Fase B — Design e economia:** itens 4–8.
**Fase C — Técnico e operação:** itens 9–16.

1. **Regulamento esportivo** por modo: elegibilidade, formato, largada, pontuação, penalidade,
   premiação.
2. **Regulamento de uso da pista + RP**: agendamento, oficina, conduta, segurança, alvará ×
   clandestino, o que a polícia pode fazer.
3. **Runbook do dia**: timeline D-30/D-7/D-1/dia/pós, papéis, checklists, plano B (chuva, lag,
   queda de servidor, jogador sem carro, aposta em disputa, staff ausente).
4. **GDD do loop RP**: personagens (piloto, mecânico, dono da pista, bookie, policial,
   espectador), progressão, licença, reputação, o que cada um faz numa noite de evento.
5. **Sistema de tunagem**: árvore de peças, estágios, custo, tempo de instalação, falha,
   durabilidade, dyno, como o build é salvo e reaplicado.
6. **Spec dos modos**: máquina de estados de cada um (solo, 1×1, dupla, campeonato, teste),
   telas, transições, casos de borda (bye, quebra, disconnect, empate).
7. **Pontuação e ranking**: tabela final, fórmula, desempate, temporada, recordes, consultas.
8. **Apostas**: modelo econômico, escrow, odds, limite, antiabuso, RP e o que é `[INVIÁVEL]`.
9. **NPCs e automação**: catálogo completo (nome, local, roupa, falas, árvore de diálogo, ação,
   estado do evento, fallback), o que cada um faz e o que **não** faz.
10. **Painel gerencial**: planta do MLO (sala, mesa, monitores, cofre, porta), telas, campos,
    ações, matriz de permissão, auditoria, DUI × NUI, o que aparece no monitor quando ninguém
    está operando.
11. **Spec técnica**: módulos client/server/NUI; eventos (nome, payload, autorização); máquina
    de estados da bateria e do evento; SQL (tabelas, colunas, índices, transações); config
    (classes, pistas, calendário, tabela de pontos, odds); medição de tempo; anti-cheat;
    performance; integração com `_garagem`, `_ilegal`, staff e celular.
12. **Pista — planta executável por aeroporto**: pista usada, origem/rumo, ponto de corte,
    distância (1/4 ou 1/8), slots com `d`/`l`/rotação, props por slot, blips, markers, conflitos
    (cerca, poste, spawn de aeronave, árvore), acesso, iluminação, ambulância, paddock e
    estacionamento.
13. **Resource de mapa**: árvore de arquivos, schema do `tracks.lua`, builder, validação de
    modelo, cleanup, permissão de blip, orçamento de performance e comandos de calibração.
14. **Roadmap**: MVP (1 aeroporto com props runtime + blips + NPC de inscrição + painel somente
    leitura) → v1 (1×1 + solo + ranking + bookie + 2º aeroporto) → v2 (dupla + campeonato +
    pontos + painel completo) → v3 (apostas de espectador + temporada + transmissão), com
    esforço em dias-dev e dependências.
15. **Plano de testes/QA**: matriz por modo, por NPC e por pista; cenários de falha (disconnect,
    empate, no-show, quebra, lag 200 ms, 32 pilotos, restart no meio, aposta em disputa, clique
    duplo, tentativa de cheat, exploit de economia, painel aberto por quem não pode, prop
    faltando/duplicado, marker no lugar errado, carro nascendo dentro de barreira); critério de
    aceite de cada um.
16. **Riscos e decisões abertas** (top 10 com mitigação) + **glossário PT/EN** + **10 erros
    comuns** de quem tenta isso na pista e no FiveM.

## 11. Regras da resposta

- Não repita a base de referência; use-a como premissa.
- Marque cada afirmação relevante como `[FATO]`, `[ADAPTAÇÃO]`, `[SUPOSIÇÃO]` ou `[INVIÁVEL]`.
- Regra que varia por federação: diga que varia e dê a faixa — não invente número exato.
- Número de calibragem sempre com método de ajuste.
- **Coordenada**: não invente x/y de memória. Derive de origem + rumo + distância ou marque
  `[VERIFICAR]` com o passo de captura.
- **Prop**: nome de modelo não confirmado vai como candidato, com validação em `IsModelValid`.
- SQL compatível com MySQL 8/MariaDB; Lua 5.4; NUI sem framework; `vec3` no config.
- **Dinheiro e aposta**: toda transação em transação SQL com lock; idempotência; nunca confiar
  no cliente; log imutável.
- **NPC**: nunca é autoridade; toda ação revalidada no servidor; NPC local por padrão; falha do
  NPC não bloqueia o evento.
- **Painel**: permissão checada no servidor a cada ação; confirmação e motivo em ação crítica;
  soft delete; conciliação de caixa.
- **Mapa**: construção idempotente, cleanup obrigatório, orçamento de props, nada por frame
  além de marker próximo.
- **DUI**: um por monitor, custo de performance; se não valer a pena, diga e use só NUI.
- Considere 8, 16 e 32 inscritos; 1, 2 e 3 staff; jogador malicioso; jogador com FPS baixo;
  economia com 1 mil e com 1 milhão; staff offline.
- Se algo não couber no FiveM, escreva `[INVIÁVEL]` e proponha o substituto mais próximo.
- Tabelas para comparar; bullets curtos; sem encher linguiça.
- Se tiver busca na web, confirme as regras; se não, marque `[VERIFICAR]`.
- Se não couber numa resposta, entregue em blocos na ordem, sem resumir, e pare ao fim de cada
  bloco aguardando "continua".
- Termine com no máximo 8 perguntas — só as que mudariam a resposta.

## 12. Antes de começar

Liste em 7 linhas o que você vai produzir, a ordem dos blocos e as 3 decisões de design que vai
tomar por conta própria (`[SUPOSIÇÃO]`). Depois comece pela Fase A.

== FIM ==

---

## Follow-up (depois da primeira resposta)

> Critique sua própria resposta em cinco passadas: (1) como diretor de prova — o que quebra a
> regra, o que é injusto, o que não sobrevive a 32 inscritos; (2) como economista do servidor —
> onde imprime dinheiro, onde o jogador burla aposta, ranking, premiação ou caixa; (3) como dev
> sênior — o que é inviável no FiveM, o que custa CPU demais, o que um cheater explora em 10
> minutos; (4) como operador — o que acontece quando o NPC não spawna, o painel cai ou o staff
> sai; (5) como mapping — o que flutua, o que atravessa o chão, o que duplica no restart, onde o
> carro nasce preso. Aponte 10 furos concretos e reescreva só as partes afetadas.

## O que conferir na resposta

- RT, red light e deep staging coerentes com o sistema de cronometragem adotado.
- Breakout/dial-in fechando com "quem estourou menos".
- Medição de tempo com latência resolvida explicitamente — não "o servidor mede".
- Anti-cheat honesto: o que é detectável, o que é só log, o que é impossível.
- Escrow de aposta atômico, com cancelamento e idempotência definidos.
- Ranking com elegibilidade e validação (senão vira farm de test & tune).
- Dupla: as duas leituras tratadas, com desempate.
- NPC com árvore de diálogo e comportamento por estado do evento — não um menu solto.
- Painel com matriz de permissão e auditoria; ação de dinheiro sem confirmação é furo.
- Pista com slot a slot (d/l/rotação), não "uns props no aeroporto".
- Nenhuma coordenada inventada; origem + rumo + captura no jogo.
- Construção que limpa e não duplica no restart; prop inválido não derruba o resource.
- SQL normalizado, com índice para chave, ranking e extrato.
- Economia fechando: prêmio + aposta + oficina sem inflação.
- Evento cabendo em 2–3 h com o staff e os inscritos que você preencher.
- Plano de testes cobrindo falha, não só caminho feliz.
