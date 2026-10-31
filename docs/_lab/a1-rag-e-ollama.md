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
fivemkb ingest                 # tudo (local + rede, ~10 s)
fivemkb ingest resources       # depois de mexer em resource
fivemkb embed                  # só o que falta vetorizar (~5-10 min na GPU)
fivemkb status                 # chunks, vetores, versões, tamanho
fivemkb sources                # o que está indexado
fivemkb search "..." --build 38055 --as-of 2026-10-30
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
