// ─── db.js ────────────────────────────────────────────────────────────
// Schema versionado por tempo. `valid_from`/`valid_to` permitem perguntar
// "o que valia em tal data/build"; `scope` isola fivem/shopee/infra.
import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { DB_PATH, DATA_DIR } from './paths.js';
import { hashText } from './text.js';

export function openDb({ readonly = false } = {}) {
  fs.mkdirSync(path.dirname(DB_PATH), { recursive: true });
  const db = new DatabaseSync(DB_PATH, { readOnly: readonly });
  if (!readonly) {
    db.exec('PRAGMA journal_mode = WAL');
    db.exec('PRAGMA synchronous = NORMAL');
    ensureSchema(db);
  }
  return db;
}

export function ensureSchema(db) {
  db.exec(`
CREATE TABLE IF NOT EXISTS docs (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  scope        TEXT NOT NULL,
  source       TEXT NOT NULL,
  kind         TEXT NOT NULL,
  title        TEXT NOT NULL,
  version      TEXT,
  published_at TEXT,
  valid_from   TEXT,
  valid_to     TEXT,
  content      TEXT NOT NULL,
  hash         TEXT NOT NULL,
  ingested_at  TEXT NOT NULL,
  meta         TEXT
);
CREATE INDEX IF NOT EXISTS docs_scope_source_idx ON docs(scope, source);
CREATE INDEX IF NOT EXISTS docs_scope_valid_idx  ON docs(scope, valid_from, valid_to);
CREATE UNIQUE INDEX IF NOT EXISTS docs_scope_hash_idx ON docs(scope, source, hash);
CREATE VIRTUAL TABLE IF NOT EXISTS docs_fts USING fts5(
  title,
  content,
  tokenize='unicode61 remove_diacritics 2'
);
CREATE TABLE IF NOT EXISTS embeddings (
  doc_id INTEGER PRIMARY KEY,
  model  TEXT NOT NULL,
  dim    INTEGER NOT NULL,
  vec    BLOB NOT NULL
);
CREATE TABLE IF NOT EXISTS ingest_log (
  id      INTEGER PRIMARY KEY AUTOINCREMENT,
  ts      TEXT NOT NULL,
  scope   TEXT NOT NULL,
  kind    TEXT NOT NULL,
  added   INTEGER NOT NULL DEFAULT 0,
  updated INTEGER NOT NULL DEFAULT 0,
  same    INTEGER NOT NULL DEFAULT 0,
  errors  TEXT
);
CREATE TABLE IF NOT EXISTS ingests (
  key TEXT PRIMARY KEY,
  ts  TEXT NOT NULL
);
`);
}

function insertFts(db, id, title, content) {
  db.prepare('INSERT INTO docs_fts(rowid, title, content) VALUES (?, ?, ?)').run(id, title, content);
}

/**
 * Insere/versiona um documento.
 * - mesma hash da versão aberta  -> no-op
 * - hash diferente               -> fecha a versão antiga (valid_to=agora) e cria nova
 * @returns {{id:number,status:'added'|'updated'|'same'}}
 */
export function upsertDoc(db, d) {
  const now = new Date().toISOString();
  const hash = d.hash || hashText(d.content);
  const open = db
    .prepare('SELECT id, hash FROM docs WHERE scope = ? AND source = ? AND valid_to IS NULL ORDER BY id DESC LIMIT 1')
    .get(d.scope, d.source);

  if (open && open.hash === hash) return { id: Number(open.id), status: 'same' };

  const validFrom = d.valid_from || now;
  if (open) db.prepare('UPDATE docs SET valid_to = ? WHERE id = ?').run(validFrom, open.id);

  const r = db
    .prepare(
      `INSERT INTO docs (scope, source, kind, title, version, published_at, valid_from, valid_to, content, hash, ingested_at, meta)
       VALUES (?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)`,
    )
    .run(
      d.scope,
      d.source,
      d.kind,
      d.title || d.source,
      d.version ?? null,
      d.published_at ?? null,
      validFrom,
      d.content,
      hash,
      now,
      d.meta ? JSON.stringify(d.meta) : null,
    );
  const id = Number(r.lastInsertRowid);
  insertFts(db, id, d.title || d.source, d.content);
  return { id, status: open ? 'updated' : 'added' };
}

export function logIngest(db, { scope, kind, added = 0, updated = 0, same = 0, errors = [] }) {
  db.prepare('INSERT INTO ingest_log (ts, scope, kind, added, updated, same, errors) VALUES (?, ?, ?, ?, ?, ?, ?)').run(
    new Date().toISOString(),
    scope,
    kind,
    added,
    updated,
    same,
    errors.length ? errors.slice(0, 20).join('\n') : null,
  );
}

export function markIngest(db, key) {
  db.prepare('INSERT INTO ingests (key, ts) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET ts = excluded.ts').run(
    key,
    new Date().toISOString(),
  );
}

export function ingestAge(db, key) {
  const row = db.prepare('SELECT ts FROM ingests WHERE key = ?').get(key);
  return row ? row.ts : null;
}

export function status(db) {
  const q = (sql, ...args) => db.prepare(sql).get(...args);
  const total = q('SELECT COUNT(*) AS c FROM docs').c;
  const open = q('SELECT COUNT(*) AS c FROM docs WHERE valid_to IS NULL').c;
  const emb = q('SELECT COUNT(*) AS c FROM embeddings').c;
  const byScope = db.prepare('SELECT scope, COUNT(*) AS c FROM docs WHERE valid_to IS NULL GROUP BY scope ORDER BY c DESC').all();
  const byKind = db.prepare('SELECT kind, COUNT(*) AS c FROM docs WHERE valid_to IS NULL GROUP BY kind ORDER BY c DESC').all();
  const versions = db
    .prepare("SELECT version, COUNT(*) AS c FROM docs WHERE valid_to IS NULL AND version IS NOT NULL GROUP BY version ORDER BY c DESC LIMIT 10")
    .all();
  return {
    db: DB_PATH,
    total: Number(total),
    open: Number(open),
    embeddings: Number(emb),
    byScope: byScope.map((r) => ({ scope: r.scope, count: Number(r.c) })),
    byKind: byKind.map((r) => ({ kind: r.kind, count: Number(r.c) })),
    versions: versions.map((r) => ({ version: r.version, count: Number(r.c) })),
    sizeMB: fs.existsSync(DB_PATH) ? Number((fs.statSync(DB_PATH).size / 1048576).toFixed(2)) : 0,
  };
}

export function closeAll(db) {
  try {
    db.close();
  } catch {
    /* noop */
  }
}

export { DATA_DIR };
