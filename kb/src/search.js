// ─── search.js ────────────────────────────────────────────────────────
// Busca híbrida: FTS5 (BM25) + embeddings (cosine), fundidos por RRF.
// Filtros obrigatórios: `scope` (isola fivem/shopee/infra) e tempo
// (`as_of` / `build` / `history`) para responder "o que valia na época".
import { openDb } from './db.js';
import { embedTexts, fromBlob, cosine } from './embed.js';
import { snippet } from './text.js';
import { DEFAULT_SCOPE } from './paths.js';

// unicode61 não indexa `_` como parte do token, então `sv_lan` vira `sv lan`.
// Reagrupamos identificadores em frases para recuperar o termo original.
function queryGroups(q) {
  const raw = String(q || '')
    .replace(/[^\p{L}\p{N}_\-./:@]+/gu, ' ')
    .trim();
  if (!raw) return [];
  const groups = [];
  for (const token of raw.split(/\s+/)) {
    const parts = token.split(/[_\-.]+/).filter((p) => p.length >= 2);
    if (!parts.length) continue;
    if (parts.length === 1) groups.push(`"${parts[0]}"`);
    else groups.push(`"${parts.join(' ')}"`);
  }
  return [...new Set(groups)];
}

function matchExpressions(q) {
  const groups = queryGroups(q);
  if (!groups.length) return [];
  const strict = groups.join(' AND ');
  const loose = groups.join(' OR ');
  return strict === loose ? [strict] : [strict, loose];
}

function temporalWhere({ asOf, history, version }) {
  const where = [];
  const params = [];
  if (!history) {
    where.push('d.valid_to IS NULL');
    if (version) {
      // Aceita doc sem versão (genérico) ou da versão pedida/mais nova.
      where.push('(d.version IS NULL OR d.version = ?)');
      params.push(String(version));
    }
  }
  if (asOf) {
    where.push('(d.valid_from IS NULL OR d.valid_from <= ?)');
    params.push(`${asOf}T23:59:59.999Z`);
    if (!history) {
      // já garantido por valid_to IS NULL; mantém a checagem explícita
      where.push('(d.valid_to IS NULL OR d.valid_to > ?)');
      params.push(`${asOf}T00:00:00.000Z`);
    }
  }
  return { sql: where.length ? ` AND ${where.join(' AND ')}` : '', params };
}

function lexicalOverlap(query, doc) {
  const terms = new Set(
    String(query || '')
      .toLowerCase()
      .split(/[^\p{L}\p{N}]+/u)
      .filter((t) => t.length >= 3),
  );
  if (!terms.size) return 0;
  const hay = `${doc.title}\n${doc.content}`.toLowerCase();
  let hits = 0;
  for (const t of terms) if (hay.includes(t)) hits++;
  return hits / terms.size;
}

function warningsFor(rows, { asOf, version }) {
  const warnings = [];
  const newest = rows
    .map((r) => r.valid_from)
    .filter(Boolean)
    .sort()
    .at(-1);
  if (asOf && newest && newest.slice(0, 10) > asOf) {
    warnings.push(`Há trechos posteriores a ${asOf} (o mais novo é de ${newest.slice(0, 10)}): confira antes de assumir que valia na época.`);
  }
  const versions = [...new Set(rows.map((r) => r.version).filter(Boolean))];
  if (version && versions.some((v) => v !== String(version))) {
    warnings.push(`Resultados incluem versões diferentes de ${version}: ${versions.join(', ')}.`);
  }
  return warnings;
}

/**
 * Busca híbrida escopada.
 * @param {object} opts
 * @param {string} opts.query
 * @param {string} [opts.scope]   default: DEFAULT_SCOPE (env KB_SCOPE)
 * @param {number} [opts.limit]
 * @param {string} [opts.asOf]    YYYY-MM-DD
 * @param {string} [opts.build]   versão/build alvo (ex.: 38055 ou 1.24.1)
 * @param {boolean} [opts.history] inclui versões fechadas
 * @param {boolean} [opts.vector] false = só FTS
 * @param {string[]} [opts.kinds]
 */
export async function search(query, opts = {}) {
  const {
    scope = DEFAULT_SCOPE,
    limit = 8,
    asOf = null,
    build = null,
    history = false,
    vector = true,
    kinds = null,
  } = opts;

  const db = openDb();
  const warnings = [];
  const q = String(query || '').trim();
  if (!q) {
    db.close();
    return { query: q, scope, results: [], warnings: ['Consulta vazia.'] };
  }

  const scopeDocs = Number(db.prepare('SELECT COUNT(*) AS c FROM docs WHERE scope = ? AND valid_to IS NULL').get(scope).c);
  if (!scopeDocs) {
    db.close();
    return {
      query: q,
      scope,
      results: [],
      warnings: [`Escopo '${scope}' está vazio — rode: fivemkb ingest`],
    };
  }

  const { sql: twSql, params: twParams } = temporalWhere({ asOf, history, version: build });
  const kindSql = kinds && kinds.length ? ` AND d.kind IN (${kinds.map(() => '?').join(',')})` : '';
  const kindParams = kinds && kinds.length ? kinds : [];

  // ── FTS ────────────────────────────────────────────────────────────
  const ftsScores = new Map();
  for (const match of matchExpressions(q)) {
    try {
      const rows = db
        .prepare(
          `SELECT d.id, bm25(docs_fts) AS bm
             FROM docs_fts
             JOIN docs d ON d.id = docs_fts.rowid
            WHERE docs_fts MATCH ? AND d.scope = ?${twSql}${kindSql}
            ORDER BY bm LIMIT ?`,
        )
        .all(match, scope, ...twParams, ...kindParams, Math.max(limit * 8, 40));
      rows.forEach((r, i) => ftsScores.set(Number(r.id), { rank: i + 1, bm: Number(r.bm) }));
      if (ftsScores.size >= limit) break;
    } catch {
      // match malformado: tenta o próximo (loose)
    }
  }

  // ── Vetorial ───────────────────────────────────────────────────────
  const vecScores = new Map();
  if (vector) {
    try {
      const [qvec] = await embedTexts([q]);
      if (qvec && qvec.length) {
        const rows = db
          .prepare(
            `SELECT e.doc_id, e.vec, d.title, d.content
               FROM embeddings e
               JOIN docs d ON d.id = e.doc_id
              WHERE d.scope = ?${twSql}${kindSql}`,
          )
          .all(scope, ...twParams, ...kindParams);
        const scored = [];
        for (const r of rows) {
          const s = cosine(qvec, fromBlob(r.vec));
          if (s > 0.2) scored.push({ id: Number(r.doc_id), s });
        }
        scored.sort((a, b) => b.s - a.s);
        scored.slice(0, Math.max(limit * 8, 40)).forEach((r, i) => vecScores.set(r.id, { rank: i + 1, s: r.s }));
      } else {
        warnings.push('Embedding da consulta vazio; usando só FTS.');
      }
    } catch (e) {
      warnings.push(`Ollama indisponível para embeddings (${e.message.slice(0, 80)}); usando só FTS.`);
    }
  }

  // ── Fusão RRF ──────────────────────────────────────────────────────
  const K = 60;
  const merged = new Map();
  for (const [id, { rank }] of ftsScores) merged.set(id, (merged.get(id) || 0) + 1 / (K + rank));
  for (const [id, { rank }] of vecScores) merged.set(id, (merged.get(id) || 0) + 1 / (K + rank));

  const ids = [...merged.entries()].sort((a, b) => b[1] - a[1]).slice(0, limit * 3).map(([id]) => id);
  if (!ids.length) {
    db.close();
    return { query: q, scope, results: [], warnings: [...warnings, 'Nenhum trecho encontrado para esses termos.'] };
  }

  const placeholders = ids.map(() => '?').join(',');
  const docs = db
    .prepare(
      `SELECT id, scope, source, kind, title, version, published_at, valid_from, valid_to, content, meta
         FROM docs WHERE id IN (${placeholders})`,
    )
    .all(...ids);
  const byId = new Map(docs.map((d) => [Number(d.id), d]));

  const results = ids
    .map((id) => {
      const d = byId.get(id);
      if (!d) return null;
      const base = merged.get(id) || 0;
      const overlap = lexicalOverlap(q, d);
      const fts = ftsScores.get(id);
      const vec = vecScores.get(id);
      const score = base * (1 + 0.35 * overlap);
      return {
        id,
        score: Number(score.toFixed(5)),
        scope: d.scope,
        source: d.source,
        kind: d.kind,
        title: d.title,
        version: d.version,
        published_at: d.published_at,
        valid_from: d.valid_from,
        valid_to: d.valid_to,
        closed: d.valid_to != null,
        bm25: fts ? Number(fts.bm.toFixed(4)) : null,
        cosine: vec ? Number(vec.s.toFixed(4)) : null,
        snippet: snippet(d.content, q, 480),
        content: d.content,
      };
    })
    .filter(Boolean)
    .sort((a, b) => b.score - a.score)
    .slice(0, limit);

  warnings.push(...warningsFor(results, { asOf, version: build }));
  if (!ftsScores.size) warnings.push('Sem correspondência lexical (FTS): resultado veio da busca semântica.');
  if (vector && !vecScores.size) warnings.push('Sem correspondência semântica: resultado veio do FTS.');

  db.close();
  return { query: q, scope, asOf, build, history, results, warnings };
}

export function getDoc(id) {
  const db = openDb({ readonly: true });
  try {
    const row = db
      .prepare('SELECT id, scope, source, kind, title, version, published_at, valid_from, valid_to, content, meta, ingested_at FROM docs WHERE id = ?')
      .get(Number(id));
    if (!row) return null;
    return { ...row, meta: row.meta ? JSON.parse(row.meta) : null };
  } finally {
    db.close();
  }
}

export function listSources({ scope = DEFAULT_SCOPE, limit = 200 } = {}) {
  const db = openDb({ readonly: true });
  try {
    const rows = db
      .prepare(
        `SELECT kind, COUNT(*) AS chunks, MIN(valid_from) AS first, MAX(valid_from) AS last
           FROM docs WHERE scope = ? AND valid_to IS NULL
          GROUP BY kind ORDER BY chunks DESC LIMIT ?`,
      )
      .all(scope, limit);
    const prefixes = db
      .prepare(
        `SELECT source, COUNT(*) AS chunks FROM docs
          WHERE scope = ? AND valid_to IS NULL GROUP BY source ORDER BY chunks DESC LIMIT ?`,
      )
      .all(scope, limit);
    return {
      scope,
      kinds: rows.map((r) => ({ kind: r.kind, chunks: Number(r.chunks), first: r.first, last: r.last })),
      sources: prefixes.map((r) => ({ source: r.source, chunks: Number(r.chunks) })),
    };
  } finally {
    db.close();
  }
}

export function formatResults(payload) {
  const lines = [];
  lines.push(`escopo: ${payload.scope}${payload.asOf ? ` · as-of ${payload.asOf}` : ''}${payload.build ? ` · build ${payload.build}` : ''}${payload.history ? ' · histórico' : ''}`);
  if (!payload.results.length) lines.push('(sem resultados)');
  payload.results.forEach((r, i) => {
    const when = [r.version && `v${r.version}`, r.published_at && `pub ${r.published_at}`, r.valid_from && `desde ${String(r.valid_from).slice(0, 10)}`, r.closed && `ENCERRADO ${String(r.valid_to).slice(0, 10)}`]
      .filter(Boolean)
      .join(' · ');
    lines.push('');
    lines.push(`[${i + 1}] ${r.title}`);
    lines.push(`    ${r.kind} · ${r.source}`);
    if (when) lines.push(`    ${when}`);
    lines.push(
      `    score ${r.score}${r.cosine != null ? ` · cos ${r.cosine}` : ''}${r.bm25 != null ? ` · bm25 ${r.bm25}` : ''} · id ${r.id}`,
    );
    for (const line of r.snippet.split('\n')) lines.push(`    ${line}`);
  });
  if (payload.warnings.length) {
    lines.push('');
    for (const w of payload.warnings) lines.push(`! ${w}`);
  }
  return lines.join('\n');
}
