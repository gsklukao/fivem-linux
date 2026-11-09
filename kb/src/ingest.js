// ─── ingest.js ────────────────────────────────────────────────────────
// Ingestão do corpus fase 1: projeto local, server-data, resources instalados,
// natives (FTS), docs oficiais e snapshot do canal de artefatos.
import fs from 'node:fs';
import path from 'node:path';
import { upsertDoc, logIngest, ingestAge, markIngest } from './db.js';
import { hashText, chunkText, chunkCode, htmlToText, pageTitle, pageDate } from './text.js';
import { PROJECT_ROOT, SERVER_DATA, SOURCES_DIR, currentBuild, ensureDirs } from './paths.js';

const SKIP_DIRS = new Set(['.git', 'node_modules', 'kb', 'sources', 'out', 'build', 'web', 'locales', '.cache', 'dist']);
const TEXT_EXT = new Set(['.md', '.txt', '.lua', '.cfg', '.sh', '.service', '.conf', '.cnf', '.sql', '.js', '.json']);

function walk(dir, { maxDepth = 6, maxSize = 400 * 1024 } = {}) {
  const out = [];
  if (!fs.existsSync(dir)) return out;
  const stack = [{ dir, depth: 0 }];
  while (stack.length) {
    const { dir: d, depth } = stack.pop();
    let entries;
    try {
      entries = fs.readdirSync(d, { withFileTypes: true });
    } catch {
      continue;
    }
    for (const e of entries) {
      const full = path.join(d, e.name);
      if (e.isDirectory()) {
        if (depth < maxDepth && !SKIP_DIRS.has(e.name)) stack.push({ dir: full, depth: depth + 1 });
        continue;
      }
      if (!e.isFile()) continue;
      const ext = path.extname(e.name).toLowerCase();
      if (!TEXT_EXT.has(ext)) continue;
      try {
        const st = fs.statSync(full);
        if (st.size > maxSize || st.size === 0) continue;
        out.push({ file: full, size: st.size, mtime: st.mtime });
      } catch {
        /* noop */
      }
    }
  }
  return out;
}

function dateOf(d) {
  return new Date(d).toISOString().slice(0, 10);
}

function chunkerFor(kind, file) {
  if (kind === 'code' || file.endsWith('.lua') || file.endsWith('.sh') || file.endsWith('.js')) return 'code';
  return 'text';
}

function addChunked(db, { scope, source, kind, title, text, version = null, published_at = null, valid_from = null, meta = {}, counters }) {
  const chunks = chunkerFor(kind, source) === 'code' ? chunkCode(text, { path: source }) : chunkText(text, { title });
  for (let i = 0; i < chunks.length; i++) {
    const c = chunks[i];
    const r = upsertDoc(db, {
      scope,
      source: `${source}#${i + 1}`,
      kind,
      title: title && !c.title.includes(title) ? `${title} — ${c.title}` : c.title || title || source,
      version,
      published_at,
      valid_from,
      content: c.content,
      hash: hashText(`${c.title}\n${c.content}`),
      meta: { ...meta, chunk: i + 1, chunks: chunks.length },
    });
    counters[r.status] = (counters[r.status] || 0) + 1;
  }
  return chunks.length;
}

// ── 1. Projeto local ($HOME/FIVEM) ───────────────────────────────────
export function ingestProject(db, { scope = 'fivem' } = {}) {
  const counters = { added: 0, updated: 0, same: 0 };
  const errors = [];
  const files = walk(PROJECT_ROOT, { maxDepth: 4 });
  for (const { file, mtime } of files) {
    const rel = path.relative(PROJECT_ROOT, file);
    if (rel.startsWith('kb/')) continue;
    if (/secret|senha|\.env/i.test(rel)) continue;

    let kind = 'doc';
    if (rel.startsWith('scripts/')) kind = 'code';
    else if (rel.startsWith('templates/')) kind = 'config';
    else if (rel === 'compactor') kind = 'history';
    else if (rel.startsWith('docs/')) kind = 'doc';
    else if (rel.startsWith('resources/')) kind = rel.endsWith('.lua') ? 'code' : 'doc';

    try {
      const text = fs.readFileSync(file, 'utf8');
      addChunked(db, {
        scope,
        source: `project:${rel}`,
        kind,
        title: rel,
        text,
        published_at: dateOf(mtime),
        valid_from: dateOf(mtime),
        meta: { origin: 'project', file, mtime: mtime.toISOString() },
        counters,
      });
    } catch (e) {
      errors.push(`${rel}: ${e.message}`);
    }
  }
  logIngest(db, { scope, kind: 'project', ...counters, errors });
  return { ...counters, files: files.length, errors };
}

// ── 2. server-data e arquivos de operação ────────────────────────────
export function ingestServer(db, { scope = 'fivem' } = {}) {
  const counters = { added: 0, updated: 0, same: 0 };
  const errors = [];
  const version = currentBuild();
  const targets = [
    { file: `${SERVER_DATA}/server.cfg`, kind: 'config' },
    { file: `${SERVER_DATA}/txData/default/config.json`, kind: 'config' },
    { file: '/etc/systemd/system/fivem.service', kind: 'config' },
    { file: '/etc/mysql/mariadb.conf.d/99-fivem.cnf', kind: 'config' },
    { file: '/etc/nftables.conf', kind: 'config' },
    { file: '/usr/local/bin/fivem', kind: 'code' },
    { file: '/usr/local/bin/fivem-console', kind: 'code' },
    { file: '/usr/local/bin/fivem-send', kind: 'code' },
    { file: '/usr/local/sbin/fivem-preflight', kind: 'code' },
  ];
  for (const t of targets) {
    if (!fs.existsSync(t.file)) continue;
    try {
      const text = fs.readFileSync(t.file, 'utf8');
      const st = fs.statSync(t.file);
      addChunked(db, {
        scope,
        source: `server:${t.file}`,
        kind: t.kind,
        title: t.file,
        text,
        version,
        published_at: dateOf(st.mtime),
        valid_from: dateOf(st.mtime),
        meta: { origin: 'server', file: t.file, artifact: version },
        counters,
      });
    } catch (e) {
      errors.push(`${t.file}: ${e.message}`);
    }
  }
  logIngest(db, { scope, kind: 'server', ...counters, errors });
  return { ...counters, errors };
}

// ── 3. Resources instalados ──────────────────────────────────────────
function resourceVersion(dir) {
  const fx = path.join(dir, 'fxmanifest.lua');
  try {
    const txt = fs.readFileSync(fx, 'utf8');
    const m = /(?:^|\n)\s*version\s+['"]([^'"]+)['"]/.exec(txt);
    if (m) return m[1];
  } catch {
    /* noop */
  }
  try {
    const pkg = JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8'));
    if (pkg.version) return pkg.version;
  } catch {
    /* noop */
  }
  return null;
}

export function ingestResources(db, { scope = 'fivem' } = {}) {
  const counters = { added: 0, updated: 0, same: 0 };
  const errors = [];
  const roots = ['[ox]', '[qbox]', '[managers]', '[system]'].map((r) => path.join(SERVER_DATA, 'resources', r));
  let files = 0;

  for (const root of roots) {
    if (!fs.existsSync(root)) continue;
    for (const entry of fs.readdirSync(root, { withFileTypes: true })) {
      if (!entry.isDirectory()) continue;
      const resDir = path.join(root, entry.name);
      const version = resourceVersion(resDir);
      const candidates = walk(resDir, { maxDepth: 5 }).filter(({ file }) => {
        const rel = path.relative(resDir, file);
        const base = path.basename(rel).toLowerCase();
        // Código-fonte .lua (client/server/shared/modules) entra inteiro: é o que
        // responde "como o qbx_core exporta X" e "que evento o ox_lib dispara".
        if (base.endsWith('.lua')) return !/(^|\/)(web|locales|node_modules|dist|data)\//.test(rel);
        if (base.startsWith('readme')) return true;
        if (base.endsWith('.sql')) return true;
        if (/^(config|configs)\//.test(rel)) return true;
        if (/^docs\//.test(rel)) return true;
        return false;
      });
      for (const { file, mtime } of candidates) {
        const rel = path.relative(SERVER_DATA, file);
        try {
          const text = fs.readFileSync(file, 'utf8');
          addChunked(db, {
            scope,
            source: `resource:${rel}`,
            kind: file.endsWith('.sql') ? 'schema' : file.endsWith('.lua') ? 'code' : 'doc',
            title: rel,
            text,
            version,
            published_at: dateOf(mtime),
            valid_from: dateOf(mtime),
            meta: { origin: 'resource', resource: entry.name, version },
            counters,
          });
          files++;
        } catch (e) {
          errors.push(`${rel}: ${e.message}`);
        }
      }
    }
  }
  logIngest(db, { scope, kind: 'resources', ...counters, errors });
  return { ...counters, files, errors };
}

// ── 4. Natives (catálogo Cfx.re) ─────────────────────────────────────
export async function fetchNatives({ force = false } = {}) {
  ensureDirs();
  const cache = path.join(SOURCES_DIR, 'natives.json');
  const url = 'https://runtime.fivem.net/doc/natives.json';
  const age = fs.existsSync(cache) ? Date.now() - fs.statSync(cache).mtimeMs : Infinity;
  if (!force && age < 7 * 86400e3) return { file: cache, json: JSON.parse(fs.readFileSync(cache, 'utf8')), cached: true };

  const res = await fetch(url, { signal: AbortSignal.timeout(60_000) });
  if (!res.ok) throw new Error(`natives HTTP ${res.status}`);
  const buf = Buffer.from(await res.arrayBuffer());
  fs.writeFileSync(cache, buf);
  return { file: cache, json: JSON.parse(buf.toString('utf8')), cached: false };
}

export async function ingestNatives(db, { scope = 'fivem', force = false } = {}) {
  const { json } = await fetchNatives({ force });
  const counters = { added: 0, updated: 0, same: 0 };
  const snapshot = new Date().toISOString().slice(0, 10);
  const now = new Date().toISOString();
  let total = 0;

  db.exec('BEGIN');
  try {
    for (const [ns, natives] of Object.entries(json)) {
      for (const [hashKey, info] of Object.entries(natives)) {
        // O JSON é chaveado por hash; o nome legível está em info.name.
        // A `source` continua no hash (chave estável) — o título é o nome,
        // senão "GetEntityCoords" não encontra nada.
        const name = info.name || hashKey;
        const params = (info.params || [])
          .map((p) => {
            const t = p.type ?? 'any';
            const n = p.name ?? '';
            return `${t} ${n}`.trim();
          })
          .join(', ');
        const ret = info.results || info.return_type || 'void';
        const desc = info.description || '';
        const paramDocs = (info.params || [])
          .filter((p) => p.description)
          .map((p) => `- ${p.name}: ${p.description}`)
          .join('\n');
        const content = [
          `Native: ${ns}:${name}`,
          `Assinatura: ${ret} ${name}(${params})`,
          info.hash ? `Hash: ${info.hash}` : null,
          desc ? `\n${desc}` : null,
          paramDocs ? `\nParâmetros:\n${paramDocs}` : null,
        ]
          .filter(Boolean)
          .join('\n');
        if (content.length < 40) continue;

        const r = upsertDoc(db, {
          scope,
          source: `native:${ns}:${hashKey}`,
          kind: 'native',
          title: `${name} (${ns})`,
          content,
          valid_from: null,
          published_at: null,
          meta: { namespace: ns, name, hash: info.hash ?? hashKey, snapshot },
        });
        counters[r.status] = (counters[r.status] || 0) + 1;
        total++;
      }
    }
    db.exec('COMMIT');
  } catch (e) {
    db.exec('ROLLBACK');
    throw e;
  }
  markIngest(db, 'natives');
  logIngest(db, { scope, kind: 'natives', ...counters });
  return { ...counters, total, snapshot };
}

// ── 5. Documentação oficial ──────────────────────────────────────────
const DOC_URLS = [
  'https://docs.fivem.net/docs/server-manual/setting-up-a-server-vanilla/',
  'https://docs.fivem.net/docs/server-manual/setting-up-a-server-txadmin/',
  'https://docs.fivem.net/docs/server-manual/server-commands/',
  'https://docs.fivem.net/docs/server-manual/end-of-support-end-of-life/',
  'https://docs.fivem.net/docs/server-manual/frameworks/',
  'https://docs.fivem.net/docs/scripting-reference/resource-manifest/resource-manifest/',
  'https://docs.fivem.net/docs/scripting-reference/events/list/',
  'https://docs.fivem.net/docs/scripting-reference/runtimes/lua/functions/',
  'https://docs.fivem.net/docs/scripting-manual/introduction/',
  'https://docs.fivem.net/docs/scripting-manual/introduction/about-native-functions/',
  'https://docs.fivem.net/docs/scripting-manual/introduction/introduction-to-resources/',
  'https://docs.fivem.net/docs/scripting-manual/networking/',
  'https://docs.fivem.net/docs/scripting-manual/networking/state-bags/',
  'https://docs.fivem.net/docs/scripting-manual/networking/ids/',
  'https://docs.qbox.re/installation',
  'https://docs.qbox.re/developers',
  'https://docs.qbox.re/faq',
  'https://docs.qbox.re/migrating',
  'https://docs.qbox.re/release',
  'https://docs.qbox.re/resources/qbx_core/convars',
  'https://docs.qbox.re/resources/qbx_core/exports/client',
  'https://docs.qbox.re/resources/qbx_core/events/client',
  'https://docs.qbox.re/resources/qbx_core/commands',
  'https://docs.qbox.re/resources/qbx_core/multichar',
  'https://overextended.dev/ox_lib',
  'https://overextended.dev/ox_inventory',
  'https://overextended.dev/ox_target',
  'https://overextended.dev/oxmysql',
];

async function fetchPage(url, { force = false } = {}) {
  ensureDirs();
  const key = hashText(url);
  const cache = path.join(SOURCES_DIR, `${key}.html`);
  const age = fs.existsSync(cache) ? Date.now() - fs.statSync(cache).mtimeMs : Infinity;
  if (!force && age < 3 * 86400e3) return { html: fs.readFileSync(cache, 'utf8'), cached: true };
  const res = await fetch(url, {
    signal: AbortSignal.timeout(30_000),
    headers: { 'user-agent': 'fivemkb/0.1 (local RAG; servidor-de-teste)' },
  });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const html = await res.text();
  fs.writeFileSync(cache, html);
  return { html, cached: false };
}

export async function ingestDocs(db, { scope = 'fivem', force = false, urls = DOC_URLS } = {}) {
  const counters = { added: 0, updated: 0, same: 0 };
  const errors = [];
  const snapshot = new Date().toISOString().slice(0, 10);
  let pages = 0;

  for (const url of urls) {
    try {
      const { html } = await fetchPage(url, { force });
      const title = pageTitle(html, url);
      const text = htmlToText(html);
      if (text.length < 300) {
        errors.push(`${url}: conteúdo curto (${text.length} chars) — provável SPA`);
        continue;
      }
      const published = pageDate(text);
      addChunked(db, {
        scope,
        source: `web:${url}`,
        kind: 'doc',
        title,
        text,
        published_at: published,
        valid_from: published || null,
        meta: { origin: 'official-docs', url, snapshot },
        counters,
      });
      pages++;
    } catch (e) {
      errors.push(`${url}: ${e.message}`);
    }
  }
  logIngest(db, { scope, kind: 'docs', ...counters, errors });
  return { ...counters, pages, errors };
}

// ── 6. Snapshot do canal de artefatos 𐄂───────────────────────────────
export async function ingestArtifacts(db, { scope = 'fivem', force = false } = {}) {
  const counters = { added: 0, updated: 0, same: 0 };
  const errors = [];
  const key = 'artifacts-channel';
  const age = ingestAge(db, key);
  if (!force && age && Date.now() - new Date(age).valueOf() < 6 * 3600e3) {
    return { ...counters, skipped: 'recente', last: age };
  }
  try {
    const res = await fetch('https://changelogs-live.fivem.net/api/changelog/versions/linux/server', {
      signal: AbortSignal.timeout(20_000),
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const json = await res.json();
    const text = [
      'Canal de artefatos Cfx.re (linux/server) em ' + new Date().toISOString().slice(0, 10),
      `critical: ${json.critical}`,
      `recommended: ${json.recommended}`,
      `optional: ${json.optional}`,
      `latest: ${json.latest}`,
      `critical_txadmin: ${json.critical_txadmin}`,
      `recommended_txadmin: ${json.recommended_txadmin}`,
      `latest_txadmin: ${json.latest_txadmin}`,
      `latest_download: ${json.latest_download}`,
      '',
      'No servidor-de-teste o artefato em produção no momento da coleta: ' + (currentBuild() || 'desconhecido'),
    ].join('\n');
    upsertDoc(db, {
      scope,
      source: 'artifact:channel',
      kind: 'changelog',
      title: 'Canal de artefatos (linux/server)',
      content: text,
      version: String(json.latest),
      published_at: null,
      valid_from: null,
      meta: { snapshot: new Date().toISOString(), raw: json },
    });
    counters.added++;
    markIngest(db, key);
  } catch (e) {
    errors.push(`artifacts: ${e.message}`);
  }
  logIngest(db, { scope, kind: 'changelog', ...counters, errors });
  return { ...counters, errors };
}

export const SOURCES = ['project', 'server', 'resources', 'natives', 'docs', 'artifacts'];

export async function ingestAll(db, { scope = 'fivem', only = null, force = false } = {}) {
  const want = only ? new Set(only) : new Set(SOURCES);
  const out = {};
  if (want.has('project')) out.project = ingestProject(db, { scope });
  if (want.has('server')) out.server = ingestServer(db, { scope });
  if (want.has('resources')) out.resources = ingestResources(db, { scope });
  if (want.has('natives')) out.natives = await ingestNatives(db, { scope, force });
  if (want.has('docs')) out.docs = await ingestDocs(db, { scope, force });
  if (want.has('artifacts')) out.artifacts = await ingestArtifacts(db, { scope, force });
  return out;
}
