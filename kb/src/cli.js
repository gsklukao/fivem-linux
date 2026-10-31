// ─── cli.js ───────────────────────────────────────────────────────────
// fivemkb init | ingest | embed | search | ask | sources | status | mcp
import fs from 'node:fs';
import path from 'node:path';
import { openDb, ensureSchema, logIngest, status as dbStatus } from './db.js';
import { ensureDirs, DB_PATH, DEFAULT_SCOPE, currentBuild, EMBED_MODEL } from './paths.js';
import { ingestAll, SOURCES } from './ingest.js';
import { embedTexts, toBlob } from './embed.js';
import { search, formatResults, getDoc, listSources } from './search.js';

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
  const kindFilter = has('include-natives') ? '' : " AND d.kind <> 'native'";

  const rows = db
    .prepare(
      force
        ? `SELECT d.id, d.title, d.content FROM docs d WHERE d.scope = ?${kindFilter} ORDER BY d.id`
        : `SELECT d.id, d.title, d.content FROM docs d LEFT JOIN embeddings e ON e.doc_id = d.id
            WHERE d.scope = ? AND e.doc_id IS NULL${kindFilter} ORDER BY d.id`,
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
    console.error('uso: fivemkb search "pergunta" [--scope fivem] [--limit 8] [--as-of 2026-10-31] [--build 38055] [--history]');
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
  });
  if (showJson) return out(payload);
  console.log(formatResults(payload));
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
  fivemkb search "termo" [flags]        busca híbrida com citações
  fivemkb ask "pergunta" [flags]        trechos em formato pronto p/ agente
  fivemkb get <id>                      documento/chunk completo
  fivemkb sources                       o que está indexado
  fivemkb status                        estado da base
  fivemkb mcp                           servidor MCP (stdio, JSON-RPC)

Flags de consulta:
  --scope fivem|shopee|infra   default ${DEFAULT_SCOPE} (env KB_SCOPE)
  --limit N                    default 8
  --as-of YYYY-MM-DD           o que valia naquela data
  --build 38055|1.24.1         filtra versão alvo
  --history                    inclui versões encerradas
  --kinds doc,code,native      filtra tipos
  --no-vector                  só FTS (sem Ollama)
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
    case 'ask':
      return cmdAsk();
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
