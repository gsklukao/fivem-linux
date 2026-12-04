// ─── cli.js ───────────────────────────────────────────────────────────
// fivemkb init | ingest | embed | search | ask | sources | status | mcp
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { openDb, ensureSchema, logIngest, status as dbStatus, misses } from './db.js';
import { ensureDirs, DB_PATH, DEFAULT_SCOPE, currentBuild, EMBED_MODEL, PROJECT_ROOT } from './paths.js';
import { ingestAll, SOURCES } from './ingest.js';
import { embedTexts, toBlob } from './embed.js';
import { search, formatResults, getDoc, listSources } from './search.js';
import { brief, idsView, digest, fullSize, estTokens } from './compact.js';

const argv = process.argv.slice(2);
const cmd = argv[0] || 'help';

function flag(name, fallback = null) {
  const i = argv.indexOf(`--${name}`);
  if (i < 0) return fallback;
  const v = argv[i + 1];
  if (v == null || v.startsWith('--')) return true;
  return v;
}
function has(name) {
  return argv.includes(`--${name}`);
}
function positional() {
  const out = [];
  for (let i = 1; i < argv.length; i++) {
    const a = argv[i];
    if (a.startsWith('--')) {
      const next = argv[i + 1];
      if (next != null && !next.startsWith('--')) i++;
      continue;
    }
    out.push(a);
  }
  return out;
}

const scope = String(flag('scope', DEFAULT_SCOPE)).toLowerCase();
const showJson = has('json');

function out(obj) {
  if (showJson) console.log(JSON.stringify(obj, null, 2));
  else console.log(typeof obj === 'string' ? obj : JSON.stringify(obj, null, 2));
}

function openWritable() {
  ensureDirs();
  const db = openDb();
  ensureSchema(db);
  return db;
}

async function cmdInit() {
  ensureDirs();
  const db = openWritable();
  const st = dbStatus(db);
  db.close();
  out({
    ok: true,
    db: DB_PATH,
    scope,
    build: currentBuild(),
    embedModel: EMBED_MODEL,
    ...st,
  });
}

async function cmdIngest() {
  const db = openWritable();
  const only = positional().flatMap((p) => p.split(',')).filter((p) => SOURCES.includes(p));
  const started = Date.now();
  const res = await ingestAll(db, { scope, only: only.length ? only : null, force: has('force') });
  const st = dbStatus(db);
  db.close();
  const secs = ((Date.now() - started) / 1000).toFixed(1);
  if (showJson) return out({ ok: true, scope, seconds: Number(secs), sources: res, status: st });
  console.log(`ingest ${scope} concluído em ${secs}s`);
  for (const [k, v] of Object.entries(res)) {
    const errs = v.errors?.length ? ` · ${v.errors.length} erro(s)` : '';
    console.log(`  ${k.padEnd(10)} +${v.added ?? 0} ~${v.updated ?? 0} =${v.same ?? 0}${errs}`);
    for (const e of (v.errors || []).slice(0, 5)) console.log(`      ! ${e}`);
  }
  console.log(`  docs abertos: ${st.open} · chunks: ${st.total} · embeddings: ${st.embeddings} · ${st.sizeMB} MB`);
}

async function cmdEmbed() {
  const db = openWritable();
  const force = has('force');
  const limit = Number(flag('limit', 0)) || 0;
  const batch = Number(flag('batch', 24)) || 24;
  // Natives são lookups por nome exato (FTS resolve) e são 6k+ chunks curtos:
  // ficam fora dos vetores por padrão para poupar minutos de CPU.
  // Versões encerradas (valid_to) nunca entram: elas só aparecem com --history.
  const kindFilter = has('include-natives') ? '' : " AND d.kind <> 'native'";

  const rows = db
    .prepare(
      force
        ? `SELECT d.id, d.title, d.content FROM docs d WHERE d.scope = ? AND d.valid_to IS NULL${kindFilter} ORDER BY d.id`
        : `SELECT d.id, d.title, d.content FROM docs d LEFT JOIN embeddings e ON e.doc_id = d.id
            WHERE d.scope = ? AND d.valid_to IS NULL AND e.doc_id IS NULL${kindFilter} ORDER BY d.id`,
    )
    .all(scope);
  const todo = limit ? rows.slice(0, limit) : rows;
  if (!todo.length) {
    const st = dbStatus(db);
    db.close();
    return out({ ok: true, skipped: 'nada a indexar', embeddings: st.embeddings, docs: st.open });
  }

  console.log(`embeddings: ${todo.length} chunk(s) · modelo ${EMBED_MODEL} · escopo ${scope}`);
  const ins = db.prepare(
    'INSERT INTO embeddings (doc_id, model, dim, vec) VALUES (?, ?, ?, ?) ON CONFLICT(doc_id) DO UPDATE SET model = excluded.model, dim = excluded.dim, vec = excluded.vec',
  );
  const started = Date.now();
  let done = 0;
  let failed = 0;
  for (let i = 0; i < todo.length; i += batch) {
    const slice = todo.slice(i, i + batch);
    const inputs = slice.map((r) => `${r.title}\n\n${String(r.content).slice(0, 4000)}`);
    try {
      const vecs = await embedTexts(inputs, { batch });
      if (vecs.length !== slice.length) throw new Error(`esperava ${slice.length} vetores, recebeu ${vecs.length}`);
      db.exec('BEGIN');
      try {
        slice.forEach((r, k) => {
          const vec = vecs[k];
          ins.run(Number(r.id), EMBED_MODEL, vec.length, toBlob(vec));
        });
        db.exec('COMMIT');
      } catch (e) {
        db.exec('ROLLBACK');
        throw e;
      }
      done += slice.length;
    } catch (e) {
      failed += slice.length;
      console.error(`  ! lote ${i}-${i + slice.length}: ${e.message}`);
      if (/fetch failed|ECONNREFUSED|timed out/i.test(e.message)) {
        console.error('  Ollama parece fora do ar; abortando.');
        break;
      }
    }
    if (done % (batch * 8) === 0 || i + batch >= todo.length) {
      const pct = Math.round(((i + slice.length) / todo.length) * 100);
      console.log(`  ${String(i + slice.length).padStart(5)}/${todo.length} (${pct}%) ${((Date.now() - started) / 1000).toFixed(0)}s`);
    }
  }
  logIngest(db, { scope, kind: 'embeddings', added: done, errors: failed ? [`${failed} chunk(s) falharam`] : [] });
  const st = dbStatus(db);
  db.close();
  out({ ok: failed === 0, embedded: done, failed, seconds: Number(((Date.now() - started) / 1000).toFixed(1)), ...st });
}

async function cmdSearch() {
  const q = positional().join(' ').trim() || flag('q', '');
  if (!q) {
    console.error('uso: fivemkb search "pergunta" [--brief|--ids] [--budget 2200] [--scope fivem] [--limit 8] [--as-of 2026-10-31] [--build 38055] [--history]');
    process.exit(2);
  }
  const payload = await search(q, {
    scope,
    limit: Number(flag('limit', 8)) || 8,
    asOf: flag('as-of', null),
    build: flag('build', null),
    history: has('history'),
    vector: !has('no-vector'),
    kinds: flag('kinds', null) ? String(flag('kinds')).split(',') : null,
    llmExpand: !has('no-expand'),
  });
  if (showJson) return out(payload);
  const budget = Number(flag('budget', 2200)) || 2200;
  if (has('ids')) return console.log(idsView(payload, { limit: Number(flag('limit', 8)) || 8 }));
  if (has('brief')) return console.log(brief(payload, { budget, limit: Number(flag('limit', 5)) || 5 }));
  console.log(formatResults(payload));
}

async function cmdAnswer() {
  const q = positional().join(' ').trim() || flag('q', '');
  if (!q) {
    console.error('uso: fivemkb answer "pergunta" [--budget 900] [--build 38055] [--as-of YYYY-MM-DD]');
    process.exit(2);
  }
  const payload = await search(q, {
    scope,
    limit: Number(flag('limit', 6)) || 6,
    asOf: flag('as-of', null),
    build: flag('build', null),
    history: has('history'),
    llmExpand: !has('no-expand'),
  });
  if (showJson) return out(payload);
  console.log(digest(payload, { budget: Number(flag('budget', 900)) || 900 }));
}

// Compara o custo de cada formato nas perguntas típicas de manutenção.
// Casos difíceis: pergunta solta em PT → o que TEM que aparecer no topo.
// Serve de regressão para o glossário e para a quebra de CamelCase.
const HARD_CASES = [
  { q: 'como pegar as coordenadas de um ped', expect: /coords|coordinates/i },
  { q: 'dar dinheiro pro jogador', expect: /money|cash/i },
  { q: 'spawnar um boneco', expect: /create.*ped|ped.*create/i },
  { q: 'tirar item do inventario', expect: /inventory|item/i },
  { q: 'frear o carro', expect: /brake/i },
  { q: 'notificacao na tela', expect: /notif|text|draw/i },
  { q: 'getEntityCoords', expect: /get_entity_coords/i },
  { q: 'placa do veiculo', expect: /plate/i },
  { q: 'salvar no banco de dados o inventario', expect: /database|mysql/i },
  { q: 'colocar o ped dentro do carro', expect: /set_ped_into_vehicle|into_vehicle/i },
  { q: 'bloquear a arma do sujeito', expect: /remove_all_ped_weapons|remove_weapon/i },
  { q: 'fazer o ped andar ate um ponto', expect: /task_go|go_to_coord/i },
  { q: 'tirar o jogador da cadeia', expect: /qbx_police|unjail/i },
  { q: 'quando o player morre chamar evento', expect: /onplayerdied|deathevents/i },
];

async function cmdBench() {
  const onlyHard = has('hard');
  const queries = positional().length
    ? [positional().join(' ')]
    : onlyHard
      ? []
      : [
          'ped invisível no spawn',
          'sv_lan server.cfg',
          'ox_inventory export stash',
          'qbx_core starterItems',
          'artifact 38055 changelog',
        ];
  const rows = [];
  for (const q of queries) {
    const payload = await search(q, { scope, limit: 8 });
    const full = fullSize(payload);
    const b = brief(payload, { budget: 2200, limit: 5 }).length;
    const a = digest(payload, { budget: 900 }).length;
    const i = idsView(payload, { limit: 8 }).length;
    rows.push({ q, results: payload.results.length, full, brief: b, answer: a, ids: i });
  }
  const pad = (s, n) => String(s).padEnd(n);
  if (showJson) return out({ scope, rows, charsPerToken: 3.8 });
  if (rows.length) {
    console.log(`${pad('consulta', 30)} ${pad('full', 7)} ${pad('brief', 7)} ${pad('answer', 7)} ${pad('ids', 6)} economia(brief)`);
    for (const r of rows) {
      const pct = r.full ? `${(100 * (1 - r.brief / r.full)).toFixed(0)}%` : '-';
      console.log(`${pad(r.q.slice(0, 29), 30)} ${pad(r.full, 7)} ${pad(r.brief, 7)} ${pad(r.answer, 7)} ${pad(r.ids, 6)} ${pct} · ~${estTokens(r.full - r.brief)} tok`);
    }
  }
  if (rows.length && !onlyHard) console.log('');
  console.log('casos difíceis (PT solto → termo técnico)');
  let ok = 0;
  for (const c of HARD_CASES) {
    const payload = await search(c.q, { scope, limit: 5 });
    const top = payload.results[0];
    const title = top ? `${top.title}` : '(nada)';
    const pass = Boolean(top) && c.expect.test(`${title} ${top.source} ${top.content.slice(0, 200)}`);
    if (pass) ok++;
    const how = payload.expandedBy ? ` [${payload.expandedBy}]` : '';
    console.log(`${pass ? '✓' : '✗'} ${pad(c.q.slice(0, 34), 35)} ${title.slice(0, 46)}${how}`);
  }
  console.log(`\n${ok}/${HARD_CASES.length} acertos`);
  if (ok < HARD_CASES.length) process.exitCode = 1;
}

// Consultas que não acharam nada: fila de curadoria do glossário.
function cmdMisses() {
  const db = openDb({ readonly: true });
  let rows;
  let cache = { n: 0 };
  try {
    rows = misses(db, { days: Number(flag('days', 7)) || 7, limit: Number(flag('limit', 25)) || 25 });
    cache = db.prepare('SELECT COUNT(*) AS n FROM term_cache').get() || cache;
  } finally {
    db.close();
  }
  if (showJson) return out({ misses: rows, termCache: Number(cache.n || 0) });
  if (!rows.length) {
    console.log(`nenhuma consulta sem resultado nos últimos ${flag('days', 7)} dias`);
  } else {
    console.log(`sem resultado nos últimos ${flag('days', 7)} dias (${rows.length}):`);
    for (const r of rows) console.log(`  ${String(r.n).padStart(3)}x  ${r.query}   (${String(r.last).slice(0, 16)})`);
    console.log('\ncuradoria: adicione o conceito em kb/src/terms.js e rode fivemkb bench --hard');
  }
  console.log(`termos já aprendidos (term_cache): ${Number(cache.n || 0)}`);
}

// "Ativação" verificável: sem isso, o agente acha que tem RAG e não tem.
async function cmdDoctor() {
  const checks = [];
  const add = (ok, name, detail, fix) => checks.push({ ok, name, detail, fix });
  const nodeMajor = Number(process.versions.node.split('.')[0]);
  add(nodeMajor >= 22, 'node >= 22', `v${process.versions.node}`, 'instalar Node 22+');

  let st = null;
  try {
    const db = openDb({ readonly: true });
    try {
      st = dbStatus(db);
    } finally {
      db.close();
    }
    add(true, 'base sqlite', `${DB_PATH} (${st.sizeMB} MB)`, '');
  } catch (e) {
    add(false, 'base sqlite', e.message.slice(0, 80), 'fivemkb init && fivemkb ingest');
  }
  if (st) {
    const scoped = st.byScope.find((s) => s.scope === scope);
    add(Boolean(scoped), `escopo ${scope}`, `${scoped?.count ?? 0} chunks abertos`, `fivemkb ingest --scope ${scope}`);
    add(st.embeddings > 0, 'embeddings', `${st.embeddings} com vetor (${EMBED_MODEL})`, 'fivemkb embed');
  }

  // MCP registrado no opencode?
  const cfg = path.join(os.homedir(), '.config/opencode/opencode.jsonc');
  let mcpOk = false;
  try {
    const txt = fs.readFileSync(cfg, 'utf8');
    mcpOk = txt.includes('"fivem-kb"') && txt.includes(path.join(PROJECT_ROOT, 'kb/src/cli.js'));
  } catch {
    /* sem config */
  }
  add(mcpOk, 'MCP no opencode', mcpOk ? cfg : 'não registrado', 'adicionar "fivem-kb" em mcp.servers');

  const { ollamaAlive } = await import('./embed.js');
  const alive = await ollamaAlive();
  add(alive, 'ollama', alive ? 'respondendo (embeddings vetoriais)' : 'fora do ar', 'systemctl start ollama');

  add(
    fs.existsSync(path.join(os.homedir(), '.config/opencode/skills/fivem-rag/SKILL.md')),
    'skill fivem-rag',
    fs.existsSync(path.join(os.homedir(), '.config/opencode/skills/fivem-rag/SKILL.md')) ? 'instalada' : 'ausente',
    'criar ~/.config/opencode/skills/fivem-rag/SKILL.md',
  );

  if (showJson) return out({ scope, checks });
  for (const c of checks) {
    console.log(`${c.ok ? '✓' : '✗'} ${c.name.padEnd(18)} ${c.detail}${c.ok ? '' : `\n    → ${c.fix}`}`);
  }
  const failed = checks.filter((c) => !c.ok).length;
  console.log(failed ? `\n${failed} pendência(s)` : '\nfivemkb pronto (MCP + busca + vetores + Ollama)');
  if (failed) process.exitCode = 1;
}


async function cmdAsk() {
  const q = positional().join(' ').trim() || flag('q', '');
  if (!q) {
    console.error('uso: fivemkb ask "pergunta"');
    process.exit(2);
  }
  const payload = await search(q, {
    scope,
    limit: Number(flag('limit', 6)) || 6,
    asOf: flag('as-of', null),
    build: flag('build', null),
    history: has('history'),
  });
  if (showJson) return out(payload);
  // Formato "pronto para o agente": trechos com citação, sem inventar resposta.
  console.log(`# Contexto recuperado — ${payload.query}`);
  console.log(`# escopo ${payload.scope} · build atual ${currentBuild() || '?'} · ${new Date().toISOString().slice(0, 10)}`);
  console.log('');
  payload.results.forEach((r, i) => {
    console.log(`## [${i + 1}] ${r.title}`);
    const meta = [r.kind, r.source, r.version && `versão ${r.version}`, r.valid_from && `vigente desde ${String(r.valid_from).slice(0, 10)}`, r.closed && `ENCERRADO em ${String(r.valid_to).slice(0, 10)}`]
      .filter(Boolean)
      .join(' · ');
    console.log(`_${meta}_`);
    console.log('');
    console.log(r.content.trim());
    console.log('');
  });
  if (payload.warnings.length) {
    console.log('## Avisos');
    for (const w of payload.warnings) console.log(`- ${w}`);
  }
}

function cmdSources() {
  const payload = listSources({ scope, limit: Number(flag('limit', 200)) || 200 });
  if (showJson) return out(payload);
  console.log(`escopo ${payload.scope}`);
  console.log('por tipo:');
  for (const k of payload.kinds) console.log(`  ${k.kind.padEnd(12)} ${String(k.chunks).padStart(6)} chunks · ${String(k.first || '?').slice(0, 10)} → ${String(k.last || '?').slice(0, 10)}`);
  console.log('fontes (top):');
  for (const s of payload.sources.slice(0, 40)) console.log(`  ${String(s.chunks).padStart(5)}  ${s.source}`);
}

function cmdStatus() {
  const db = openWritable();
  const st = dbStatus(db);
  db.close();
  if (showJson) return out({ ...st, scope, build: currentBuild(), embedModel: EMBED_MODEL });
  console.log(`db          ${st.db} (${st.sizeMB} MB)`);
  console.log(`escopo      ${scope} · build ${currentBuild() || '?'} · embeddings ${EMBED_MODEL}`);
  console.log(`chunks      ${st.open} abertos / ${st.total} no total · ${st.embeddings} com vetor`);
  console.log('por escopo  ' + st.byScope.map((s) => `${s.scope}=${s.count}`).join('  '));
  console.log('por tipo    ' + st.byKind.map((k) => `${k.kind}=${k.count}`).join('  '));
  if (st.versions.length) console.log('versões     ' + st.versions.map((v) => `${v.version}=${v.count}`).join('  '));
}

async function cmdGet() {
  const id = positional()[0];
  const doc = getDoc(id);
  if (!doc) {
    console.error(`doc ${id} não encontrado`);
    process.exit(1);
  }
  if (showJson) return out(doc);
  console.log(`${doc.title} (id ${doc.id})`);
  console.log(`${doc.kind} · ${doc.source}${doc.version ? ` · versão ${doc.version}` : ''}`);
  console.log('');
  console.log(doc.content);
}

const HELP = `fivemkb — RAG local escopado do FiveM (FTS5 + Ollama)

  fivemkb init                          cria data/ e o schema
  fivemkb ingest [fonte...] [--force]   fontes: ${SOURCES.join(', ')}
  fivemkb embed [--force] [--limit N]   gera vetores (nomic-embed-text)
  fivemkb answer "pergunta" [flags]     digest curto com citações (economiza token)
  fivemkb search "termo" [flags]        busca híbrida com citações
  fivemkb ask "pergunta" [flags]        trechos inteiros em formato p/ agente
  fivemkb bench [--hard] [pergunta...]  compara custo full/brief/answer/ids
  fivemkb misses [--days 7]             consultas sem resultado (curadoria do glossário)
  fivemkb get <id>                      documento/chunk completo
  fivemkb sources                       o que está indexado
  fivemkb status                        estado da base (+ economia de token)
  fivemkb doctor                        checa base, escopo, MCP, Ollama e skill
  fivemkb mcp                           servidor MCP (stdio, JSON-RPC)

Flags de consulta:
  --scope fivem|shopee|infra   default ${DEFAULT_SCOPE} (env KB_SCOPE)
  --limit N                    default 8 (brief usa 5)
  --budget N                   teto de chars (brief 2200 · answer 900)
  --brief | --ids              resposta compacta (ponteiros) em vez do texto todo
  --as-of YYYY-MM-DD           o que valia naquela data
  --build 38055|1.24.1         filtra versão alvo
  --history                    inclui versões encerradas
  --kinds doc,code,native      filtra tipos
  --no-vector                  só FTS (sem Ollama)
  --no-expand                  desliga o fallback de expansão por LLM local
  --json                       saída JSON
`;

async function main() {
  switch (cmd) {
    case 'init':
      return cmdInit();
    case 'ingest':
      return cmdIngest();
    case 'embed':
      return cmdEmbed();
    case 'search':
      return cmdSearch();
    case 'answer':
      return cmdAnswer();
    case 'ask':
      return cmdAsk();
    case 'bench':
      return cmdBench();
    case 'misses':
      return cmdMisses();
    case 'doctor':
      return cmdDoctor();
    case 'get':
      return cmdGet();
    case 'sources':
      return cmdSources();
    case 'status':
    case 'stats':
      return cmdStatus();
    case 'mcp': {
      const { runMcp } = await import('./mcp.js');
      return runMcp({ scope });
    }
    case 'help':
    case '--help':
    case '-h':
      console.log(HELP);
      return;
    default:
      console.error(`comando desconhecido: ${cmd}`);
      console.log(HELP);
      process.exit(2);
  }
}

main().catch((e) => {
  console.error(`erro: ${e.stack || e.message}`);
  process.exit(1);
});
