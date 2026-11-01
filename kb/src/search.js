// ─── search.js ────────────────────────────────────────────────────────
// Busca híbrida: FTS5 (BM25) + embeddings (cosine), fundidos por RRF.
// Filtros obrigatórios: `scope` (isola fivem/shopee/infra) e tempo
// (`as_of` / `build` / `history`) para responder "o que valia na época".
import { openDb } from './db.js';
import { embedTexts, fromBlob, cosine } from './embed.js';
import { snippet } from './text.js';
import { groupKey, capPerSource } from './compact.js';
import { DEFAULT_SCOPE } from './paths.js';

// unicode61 não indexa `_` como parte do token, então `sv_lan` vira `sv lan`.
// Reagrupamos identificadores em frases para recuperar o termo original.
// Palavras funcionais ficam fora do FTS (elas dominam o OR e trazem ruído);
// a busca vetorial continua usando a frase inteira.
//
// `nomic-embed-text` é centrado em inglês: pergunta em português recupera
// pouco. Glossário curto e determinístico (sem LLM) melhora o recall do
// canal vetorial sem tocar no FTS, que continua indexando o texto original.
const PT_EN = {
  coordenada: 'coordinates world position',
  coordenadas: 'coordinates world position',
  posicao: 'position coords',
  jogador: 'player',
  jogadores: 'players',
  ped: 'ped',
  veiculo: 'vehicle',
  veiculos: 'vehicles',
  arma: 'weapon',
  armas: 'weapons',
  dinheiro: 'money cash',
  banco: 'bank account',
  inventario: 'inventory items',
  item: 'item inventory',
  itens: 'items inventory',
  distancia: 'distance',
  notificacao: 'notification',
  mensagem: 'message',
  comando: 'command',
  permissao: 'permission ace',
  grupo: 'group job',
  emprego: 'job',
  servico: 'service job',
  garagem: 'garage vehicle',
  casa: 'house property',
  documento: 'document id card',
  documentos: 'documents id card',
  carteira: 'license card',
  identidade: 'identity id card',
  telefone: 'phone call',
  celular: 'phone mobile',
  abrir: 'open',
  fechar: 'close',
  pegar: 'get',
  obter: 'get',
  criar: 'create',
  remover: 'remove delete',
  adicionar: 'add',
  definir: 'set',
  verificar: 'check is',
  desenhar: 'draw',
  texto: 'text',
  tela: 'screen hud',
  animacao: 'animation',
  modelo: 'model',
  placa: 'plate',
  prefeitura: 'cityhall',
  policia: 'police',
  hospital: 'hospital',
  mecanico: 'mechanic',
};
const STOPWORDS = new Set([
  'a', 'o', 'as', 'os', 'um', 'uma', 'de', 'do', 'da', 'dos', 'das', 'em', 'no', 'na', 'nos', 'nas',
  'por', 'para', 'pra', 'com', 'sem', 'que', 'qual', 'quais', 'como', 'onde', 'quando', 'porque',
  'e', 'ou', 'mas', 'se', 'ja', 'nao', 'sim', 'ser', 'esta', 'estao', 'foi', 'era', 'tem',
  'ter', 'meu', 'minha', 'seu', 'sua', 'isso', 'este', 'esse', 'aquele', 'mais', 'menos', 'muito',
  'an', 'of', 'to', 'in', 'on', 'for', 'and', 'or', 'is', 'are', 'was', 'with', 'how',
  'what', 'when', 'where', 'why', 'do', 'does', 'it', 'this', 'that', 'from', 'by', 'at', 'be',
]);

function queryGroups(q) {
  const raw = String(q || '')
    .replace(/[^\p{L}\p{N}_\-./:@]+/gu, ' ')
    .trim();
  if (!raw) return [];
  const groups = [];
  for (const token of raw.split(/\s+/)) {
    if (token.length <= 2 && !/[_\-.\d]/.test(token)) continue;
    if (STOPWORDS.has(token.toLowerCase())) continue;
    const parts = token.split(/[_\-.]+/).filter((p) => p.length >= 2);
    if (!parts.length) continue;
    if (parts.length === 1) groups.push(`"${parts[0]}"`);
    else groups.push(`"${parts.join(' ')}"`);
  }
  const uniq = [...new Set(groups)];
  if (uniq.length) return uniq;
  // consulta inteira em stopwords: volta ao comportamento antigo
  const all = raw
    .split(/\s+/)
    .filter((t) => t.length >= 2)
    .map((t) => `"${t}"`);
  return [...new Set(all)];
}

function matchExpressions(q) {
  const groups = queryGroups(q);
  if (!groups.length) return [];
  const strict = groups.join(' AND ');
  const loose = groups.join(' OR ');
  return strict === loose ? [strict] : [strict, loose];
}

function expandForVector(q) {
  const terms = String(q || '')
    .toLowerCase()
    .split(/[^\p{L}\p{N}_]+/u)
    .filter((t) => t.length >= 3 && !STOPWORDS.has(t));
  const extra = new Set(terms);
  for (const t of terms) {
    for (const key of [t, t.replace(/s$/, '')]) {
      const mapped = PT_EN[key];
      if (mapped) for (const w of mapped.split(/\s+/)) if (!extra.has(w)) extra.add(w);
    }
  }
  if (!terms.length) return q;
  return extra.size > terms.length ? [...extra].join(' ') : terms.join(' ');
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
      const [qvec] = await embedTexts([expandForVector(q)]);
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

  const scored = ids
    .map((id) => {
      const d = byId.get(id);
      if (!d) return null;
      return { id, d, base: merged.get(id) || 0, overlap: lexicalOverlap(q, d) };
    })
    .filter(Boolean);
  // Se algum resultado cobre bem os termos da consulta, quem não cobre
  // nenhum deles é ruído de embedding e cai para o fim.
  const maxOverlap = scored.reduce((m, r) => Math.max(m, r.overlap), 0);

  const results = scored
    .map(({ id, d, base, overlap }) => {
      const fts = ftsScores.get(id);
      const vec = vecScores.get(id);
      let score = base * (1 + 0.6 * overlap);
      if (maxOverlap >= 0.5 && overlap === 0) score *= 0.55;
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
    .sort((a, b) => b.score - a.score)
    .slice(0, limit);

  // ── Atalho exato: nome de native/hash pedido literalmente ──────────
  // O JSON da Cfx.re usa UPPER_SNAKE ("GET_ENTITY_COORDS"); o Lua usa
  // CamelCase ("GetEntityCoords"). Normalizamos para os dois lados.
  let exact = null;
  if (/^[\w.:]{4,}$/.test(q) && !/\s/.test(q)) {
    const norm = q.replace(/[_\s]/g, '');
    const hit = db
      .prepare(
        `SELECT id FROM docs
          WHERE scope = ? AND valid_to IS NULL AND kind = 'native'
            AND (title = ? COLLATE NOCASE
                 OR title LIKE ?
                 OR REPLACE(title, '_', '') LIKE ?)
          LIMIT 1`,
      )
      .get(scope, q, `${q} %`, `${norm} (%`);
    if (hit) {
      exact = Number(hit.id);
      const at = results.findIndex((r) => r.id === exact);
      if (at >= 0) {
        if (at > 0) results.unshift(...results.splice(at, 1));
      } else {
        const d = db
          .prepare(
            `SELECT id, scope, source, kind, title, version, published_at, valid_from, valid_to, content
               FROM docs WHERE id = ?`,
          )
          .get(exact);
        if (d) {
          results.unshift({
            id: Number(d.id),
            score: 1,
            scope: d.scope,
            source: d.source,
            kind: d.kind,
            title: d.title,
            version: d.version,
            published_at: d.published_at,
            valid_from: d.valid_from,
            valid_to: d.valid_to,
            closed: d.valid_to != null,
            bm25: null,
            cosine: null,
            snippet: snippet(d.content, q, 480),
            content: d.content,
          });
        } else {
          exact = null;
        }
      }
    }
  }

  warnings.push(...warningsFor(results, { asOf, version: build }));
  if (!ftsScores.size) warnings.push('Sem correspondência lexical (FTS): resultado veio da busca semântica.');
  if (vector && !vecScores.size) warnings.push('Sem correspondência semântica: resultado veio do FTS.');

  db.close();
  return { query: q, scope, asOf, build, history, exact, results, warnings };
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
          WHERE scope = ? AND valid_to IS NULL GROUP BY source`,
      )
      .all(scope);
    // 6k natives em linhas separadas não informam nada: agrupa por namespace.
    const grouped = new Map();
    for (const r of prefixes) {
      const key = groupKey(r.source);
      grouped.set(key, (grouped.get(key) || 0) + Number(r.chunks));
    }
    return {
      scope,
      kinds: rows.map((r) => ({ kind: r.kind, chunks: Number(r.chunks), first: r.first, last: r.last })),
      sources: [...grouped.entries()]
        .map(([source, chunks]) => ({ source, chunks }))
        .sort((a, b) => b.chunks - a.chunks)
        .slice(0, limit),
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
