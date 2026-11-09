# A1 — RAG local do FiveM + Ollama como trabalhador de volume

> Anexo da F4. Não é fase de build: é ferramenta de desenvolvimento que passou
> a existir depois que o servidor ficou de pé. Roda 100% no servidor, sem
> container, sem dependência externa e sem nada publicado na rede.

## 1. Por que existe

Duas dores reais do projeto:

1. **Contexto perdido entre sessões.** O que o artefato 38055 mudou, o que o
   `qbx_core 1.24.1` exporta, qual era o `server.cfg` de ontem — tudo isso
   voltava a ser pesquisado do zero.
2. **Token queimado com volume.** Log de boot, dump do F8, página de docs:
   material que precisa ser lido em pedaços e resumido antes de virar decisão.

O RAG resolve (1); o modelo pequeno local resolve (2). Nenhum dos dois decide
nada: eles reduzem, o agente valida.

## 2. Arquitetura

```text
$HOME/FIVEM/kb
├── src/{paths,text,db,embed,ingest,search,cli,mcp}.js
├── data/fivemkb.sqlite      base única (WAL)
└── sources/                 cache de natives.json e HTML das docs

/usr/local/bin/fivemkb       CLI (init/ingest/embed/search/ask/get/sources/status/mcp)
/usr/local/bin/localai       Ollama local (expand/sum/triage/draft/check)
```

Sem LangChain, sem Docker, sem `npm install`: só `node:sqlite` (FTS5) + a API
HTTP do Ollama. Node 22, `--experimental-sqlite`.

## 3. Escopo e tempo (as duas exigências)

**Escopo.** A tabela `docs` tem coluna `scope` (`fivem`, `shopee`, `infra`).
Toda consulta filtra por escopo na *query* — documento de outro projeto não
aparece nem por acidente de ranking. No `$HOME/FIVEM` o default é `fivem`.

**Tempo.** Cada chunk carrega `version`, `published_at`, `valid_from`,
`valid_to`, `ingested_at`. Reingestão com conteúdo diferente **fecha** a versão
antiga (`valid_to`) em vez de sobrescrever.

| Consulta | Efeito |
|---|---|
| `--as-of 2026-10-30` | só o que valia naquela data |
| `--build 38055` | filtra versão alvo (artefato, resource, API) |
| `--history` | inclui chunks encerrados |

Quando o resultado vem de versão diferente da alvo, a busca devolve `warnings`
em vez de fingir que é da época.

## 4. Corpus da fase 1

| Origem | Chunks |
|---|---|
| projeto (`$HOME/FIVEM`: docs, README, templates, compactor) | 247 |
| servidor (`server.cfg`, unit systemd, `nftables.conf`, CLI `fivem`) | 72 |
| resources (`[ox]`, `[qbox]`, `[managers]`, `[system]`: código, config, README, SQL) | 743 |
| natives (catálogo Cfx.re, **só FTS**) | 6.416 |
| docs oficiais (docs.fivem.net, docs.qbox.re, overextended.dev) | 436 |
| snapshot do canal de artefatos | 1 |
| **total** | **7.707** |

O `ingest project` também cobre `resources/local/` (Lua novo entra como `code`,
`README`/docs como `doc`); `web/`, `data/`, `packages/` e `backups/` ficam
fora do índice (NUI e runtime são ruído).

Embeddings: 1.291 chunks (tudo menos natives) com `nomic-embed-text`
(768 dimensões). Natives ficam fora porque são lookup por nome exato — o FTS5
resolve e economiza minutos de GPU.

## 5. Busca híbrida

1. **FTS5/BM25** com `unicode61 remove_diacritics 2` (acento não atrapalha).
   Identificadores com `_`/`.` viram frase (`sv_lan` → `"sv lan"`), preservando
   o termo original.
2. **Vetorial**: embedding da consulta + cosine sobre os vetores salvos.
3. **Fusão RRF** (`k=60`) + bônus por sobreposição lexical.
4. Se o Ollama estiver fora, cai para FTS com aviso explícito.

Exemplo real:

```text
$ fivemkb search "sv_lan identifiers" --limit 2
[1] templates/server.cfg — sv_lan = nao listar no server browser / modo LAN.
    config · project:templates/server.cfg#3 · desde 2026-10-31
    score 0.0439 · cos 0.72 · bm25 -17.3711 · id 57
    # sv_lan = nao listar no server browser / modo LAN. # ATENCAO 1: com sv_lan true ...
```

## 6. Consumo pelo agente (MCP + skill)

MCP registrado em `~/.config/opencode/opencode.jsonc`:

```jsonc
"mcp": { "servers": { "fivem-kb": {
  "type": "local",
  "command": ["node","--experimental-sqlite","--disable-warning=ExperimentalWarning",
              "$HOME/FIVEM/kb/src/cli.js","mcp"],
  "cwd": "$HOME/FIVEM",
  "environment": { "KB_SCOPE": "fivem" },
  "codemode": false
} } }
```

Tools: `kb_search`, `kb_get`, `kb_sources`, `kb_status` (`opencode mcp list` →
`✓ fivem-kb connected`). A skill `fivem-rag` define **quando** consultar e
**como** citar; a skill `ollama-local` define o que delegar ao modelo local.

## 7. Ollama local: o que ele faz e o que não faz

Hardware: 4 vCPU (só AVX), 15 GB RAM, **GPU de 4 GB**.
Modelo de chat: `qwen2.5-coder:3b` (2,4 GB, 100% na VRAM).

Medições reais (31/10):

| Tarefa | Prompt | Saída | Tempo | Veredito |
|---|---|---|---|---|
| expandir consulta | 91 tok | 48 tok (10,1 t/s) | 6 s | **bom** |
| resumir doc (1 trecho) | 473 tok | 169 tok (9 t/s) | 22 s | bom |
| triagem de log bruto (34 KB) | truncado | 260 tok | 82 s | **ruim** (inglês, formato ignorado) |
| triagem filtrada + JSON mode (60 linhas) | 5.232 tok | 118 tok (5,5 t/s) | 74 s | JSON válido, 1 erro de classificação |
| triagem filtrada/agrupada (boot atual) | 577 tok | 93 tok (9,1 t/s) | **14 s** | **bom** |

Regras que saíram disso:

- saída **sempre** em JSON (`format: "json"`) ou lista de marcadores — texto
  livre não obedece formato;
- prompt ≤2,5k tokens, saída ≤250 (acima disso o tempo explode);
- o ganho de token vem do **filtro determinístico antes do modelo**:
  `localai triage` reduz 1.832 linhas de boot a 7 grupos;
- toda citação do modelo é conferida contra o texto de entrada
  (`nao_verificados_no_log`), e resumo que "copia" o trecho cai em fallback
  extrativo.

## 8. O que já rendeu

- Encontrou o `SCRIPT ERROR` de `playerskins` que se repetia a cada login
  (§11.12 da F4) — invisível no resumo manual do boot.
- Mostrou que os 20 `Access denied for command add_ace` eram do boot antigo: o
  boot atual (17:22) já não tem nenhum.
- Serviu de teste de carga para a busca híbrida (natives, código do `qbx_core`,
  `spawnmanager.lua`).

## 9. Manutenção

```bash
fivemkb doctor                 # ativação verificável: base, escopo, MCP, Ollama, skill
fivemkb ingest                 # tudo (local + rede, ~10 s)
fivemkb ingest resources       # depois de mexer em resource
fivemkb embed                  # só o que falta vetorizar (~5-10 min na GPU)
fivemkb status                 # chunks, vetores, versões, tamanho + economia
fivemkb sources                # o que está indexado (natives agrupados por namespace)
fivemkb search "..." --build 38055 --as-of 2026-10-30
fivemkb bench                  # custo full/brief/answer/ids por consulta típica
localai check                  # modelo, VRAM, orçamento
localai triage --journal --since "17:22"
```

Ingestão e embeddings são jobs de manutenção — rodar em background, nunca no
meio de uma investigação interativa.

## 10. Limites conhecidos

- 3B é fraco em instrução complexa: erra classificação de subsistema e inventa
  nome de tabela/recurso. Usar `triage`/`expand`/`sum`, nunca como fonte final.
- Docs oficiais são snapshot: páginas mudam sem aviso. `fivemkb ingest docs
  --force` atualiza o cache (HTML em `kb/sources/`, validade 3 dias).
- Fase 2 (fórum Cfx.re, issues Qbox/ox, erros próprios) ainda não entrou; é lá
  que o acervo fica realmente útil para depurar erro de terceiro.
- Sem `as_of` preenchido para as docs oficiais, o filtro temporal só usa
  `valid_from` da coleta — suficiente para "o que eu sabia em tal data", não
  para "o que a Cfx.re dizia em 2024".
- `nomic-embed-text` é inglês-cêntrico: a pergunta conceitual em português erra
  o alvo no canal vetorial. A v0.2.1 (§11.5) compensa com CamelCase, glossário
  PT→EN e frases. `[qbox]` e `[system]` (baseevents) entraram no índice em
  01/11 — antes `qbx_police` estava com 0 chunks. O resíduo agora é
  **lacuna de corpus**: `qbx_prison` (citado pelo `qbx_police`) não está
  instalado no host e o fórum Cfx.re/issues ainda não foram ingeridos.

## 11. Economia de token (v0.2)

A v0.1 devolvia `JSON.stringify(payload, null, 2)` com 8 trechos de 480 chars:
~5–6 mil caracteres por consulta (~1,4k tokens), quase metade em chaves
repetidas (`"id"`, `"source"`, `"snippet"`...) e `null`s. A v0.2 ataca o
consumo sem mexer no corpus.

### 11.1 O que mudou

| Mudança | Efeito |
|---|---|
| `kb_answer` (novo) | digest extrativo de 3–6 bullets com citação; **não** usa LLM (zero alucinação, ~0 s extra) |
| `mode: brief` default | texto compacto: 1 linha por trecho + recorte de 300 chars |
| `mode: ids` | só `[id] título` — ponteiro para `kb_get` |
| `budget` (2200 brief / 900 answer) | teto de chars; corta por prioridade, não no meio da frase |
| `limit` 8 → 5 + corte por score relativo (45%) | cauda de baixo score não vira contexto |
| 2 chunks por fonte + dedupe Jaccard 0,72 | vizinhos com overlap de chunking não repetem texto |
| cache de consulta repetida (15 min, 40 entradas) | repetir a pergunta devolve `repetido: ids ...` (~130 chars) |
| `kb_get` só sob demanda | o agente abre o chunk inteiro quando o recorte não basta |
| atalho exato de native (`GetEntityCoords`) | 1 resultado certo em vez de 5 parecidos |
| telemetria `query_log` | `fivemkb status` mostra a economia real em 7 dias |

`kb_answer` é **extrativo**: escolhe frases/linhas que contêm os termos da
consulta, na ordem do ranking, e cita o `id`. Nada é reescrito — o modelo local
continua sendo só para `localai` (resumo/triagem), nunca para responder.

### 11.2 Medição (`fivemkb bench`, 01/11)

```text
consulta                       full    brief   answer  ids    economia(brief)
ped invisível no spawn         6187    1567    1046    364    75%
sv_lan server.cfg              4310    1429     981    300    67%
ox_inventory export stash      6323    1264     934    304    80%
qbx_core starterItems          5899    1717     948    313    71%
artifact 38055 changelog       5217    1009     758    400    81%
```

~66–85% menos caracteres por consulta no default; ~85% com `kb_answer`. Numa
sessão de 20 consultas isso é ~15–25k tokens que deixam de ser lidos. O `full`
acima é o payload JSON da v0.1 (8 trechos), medido na mesma base.

### 11.3 Correções de corpus que vieram junto

- **Natives sem nome.** O `natives.json` é chaveado por hash e o ingestor usava
  a chave como título: 6.416 chunks `APP:0xE8E3...`, nenhum `GetEntityCoords`.
  Agora o título é `NOME (NS)` e a assinatura usa `results` (antes lia
  `return_type`, que não existe → toda native aparecia como `void`).
- **Stopwords no FTS.** `para`, `como`, `que`, `de`... dominavam o OR e traziam
  README do projeto para pergunta técnica; agora ficam fora do FTS (a busca
  vetorial continua com a frase inteira).
- **Penalidade de ruído semântico.** Resultado com zero sobreposição lexical
  quando algum outro cobre ≥50% dos termos cai 45%.
- **Vetores para natives** (`fivemkb embed --include-natives`): pergunta em
  português ("coordenadas do ped") passa a alcançar `GET_ENTITY_COORDS`, que só
  existe em inglês no catálogo. Versões encerradas ficam fora do embedding.
- **Glossário PT→EN na consulta vetorial.** ~50 termos de domínio (`coordenadas`
  → `coordinates world position`, `garagem` → `garage vehicle`) e stopwords fora
  também do vetor: a frase que vai ao Ollama é só conteúdo + tradução.
- **Diversidade de fonte.** No máximo 2 chunks do mesmo arquivo e 4 do mesmo
  namespace (`native:PED`), para 6 natives irmãs não ocuparem a resposta.

### 11.4 Como o agente deve usar

1. `kb_answer "pergunta"` — é o default barato.
2. `kb_search mode=brief` — quando precisa ver os trechos e decidir.
3. `kb_get <id>` — só para o texto literal (código, cfg, assinatura).
4. `fivemkb doctor` quando a resposta vier vazia: quase sempre é escopo/base,
   não falta de conteúdo.

### 11.5 Pergunta em português solto (v0.2.1)

O furo que sobrou na v0.2 era conceitual: o agente fala português, o corpus é
inglês. Quatro camadas, da mais barata para a mais cara — só a primeira é
obrigatória:

| Camada | O que faz | Custo |
|---|---|---|
| **L1 CamelCase** | `getEntityCoords` → `get entity coords` antes do FTS (o tokenizador não separa camelCase, então virava um token único que nunca casava) | 0 ms |
| **L2 glossário PT→EN** | `terms.js`: ~180 conceitos + ~35 flexões (`morre/morreu` → `morte`) + frases de 2+ palavras (`banco de dados` → `database`, não `bank`) | 0 ms |
| **L3 fallback local** | quando literal e glossário dão zero, o Ollama (`qwen2.5-coder:3b`) **só propõe termos de busca**; a resposta continua extrativa | ~7 s, raro |
| **L4 modelo multilíngue** | `bge-m3` no lugar de `nomic-embed-text` + re-embed de 9,4k chunks | 1 vez, ~40 min GPU |

Regras que fazem o L2 não virar ruído:

- **Verbos genéricos são "soft"** (`pegar`, `dar`, `definir`, `criar`...): entram
  no canal vetorial, nunca no AND do FTS — exigir `get` no AND mataria a consulta.
- **Literal + glossário somam** (corpus bilíngue: doc de projeto em PT, native
  em EN), com peso **1,6** para o glossário na fusão RRF.
- **Overlap lexical é medido contra consulta + glossário**; senão o doc em PT
  ganha sempre da native em inglês que era o alvo.
- **Frase consome os tokens**: `banco de dados` casa a frase e apaga o texto
  antes dos tokens soltos, senão `banco` dispara `bank/account` de novo.

Verificação: `fivemkb bench --hard` → **14/14** em PT solto (inclui `salvar no
banco de dados o inventario` → `database`, `colocar o ped dentro do carro` →
`SET_PED_INTO_VEHICLE`, `bloquear a arma` → `REMOVE_ALL_PED_WEAPONS`, `tirar o
jogador da cadeia` → `/unjail` do `qbx_police`). Falha do L3 com consulta
inválida (`xyzabc qqq zzz`) é segura: avisa que o acervo não cobre, em vez de
inventar. `fivemkb misses` lista as consultas que ninguém resolveu — é a fila
natural do L2.

Custo: nada mudou no `brief`/`answer` (a expansão é de termos, não de saída).
Duas correções de corpus entraram junto:

- **Recursos fora do índice.** `[qbox]/qbx_police` tinha 0 chunks (o ingest só
  tinha rodado antes da instalação) e `[system]/baseevents` existia sem os
  identificadores no vocabulário. `fivemkb ingest resources` trouxe +199 docs;
  `onPlayerDied`/`deathevents`/`unjail` passaram a ser alcançáveis.
- **Recorte do digest no termo certo.** O `kb_answer` recortava 240 chars a
  partir dos termos da **consulta em PT**; como o chunk é em inglês, o trecho
  caía sempre no começo (mostrava `clearcasings` quando a resposta era
  `/unjail`). Agora o recorte usa os termos expandidos: mesma faixa de tamanho
  (ficou até menor: `answer` 1046 → 964 chars no caso de teste) e o bullet
  mostra a linha que interessa.


