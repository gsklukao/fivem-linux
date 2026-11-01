// ─── compact.js ───────────────────────────────────────────────────────
// Economia de token: recorte DETERMINÍSTICO do que já foi recuperado.
// Aqui nada decide conteúdo: escolhe, deduplica, encurta e cita. Se o
// agente precisar do texto literal, pede `kb_get <id>`.
import { snippet } from './text.js';
import { vectorExpandedText } from './terms.js';

// ~3.8 chars/token em pt-BR técnico (mistura de prosa, código e caminhos).
export const CHARS_PER_TOKEN = 3.8;
export const estTokens = (chars) => Math.max(1, Math.round(Number(chars || 0) / CHARS_PER_TOKEN));

function queryTerms(q) {
  return [
    ...new Set(
      String(q || '')
        .toLowerCase()
        .split(/[^\p{L}\p{N}_]+/u)
        .filter((t) => t.length >= 3),
    ),
  ];
}

// ── seleção ───────────────────────────────────────────────────────────

// Depois do RRF a cauda é ruído: mantém o topo e corta quem está muito
// abaixo do primeiro (o 1º e o 2º sempre ficam, para não devolver vazio).
export function scoreRatioFilter(results, { ratio = 0.45, min = 2 } = {}) {
  if (results.length <= min) return results;
  const top = results[0].score || 0;
  return results.filter((r, i) => i < min || (top > 0 ? r.score >= top * ratio : true));
}

// Vários chunks do mesmo arquivo repetem o mesmo assunto: 2 por fonte bastam.
export function capPerSource(results, max = 2) {
  const seen = new Map();
  const out = [];
  for (const r of results) {
    const n = seen.get(r.source) || 0;
    if (n >= max) continue;
    seen.set(r.source, n + 1);
    out.push(r);
  }
  return out;
}

// Diversidade entre fontes irmãs: 6 natives do namespace PED não são 6
// respostas diferentes (mas 2 podem ser a resposta e o vizinho útil).
export function capPerGroup(results, max = 4) {
  const seen = new Map();
  const out = [];
  for (const r of results) {
    const k = groupKey(r.source);
    const n = seen.get(k) || 0;
    if (n >= max) continue;
    seen.set(k, n + 1);
    out.push(r);
  }
  return out;
}

// Chave de diversidade: 6 natives do namespace PED não são 6 respostas.
export function groupKey(source) {
  const s = String(source || '');
  if (s.startsWith('native:')) return `native:${s.split(':')[1] || ''}`;
  const m = /^(\w[\w-]*):(.+)$/.exec(s);
  if (!m) return s;
  if (m[1] === 'resource') {
    const rest = m[2].replace(/^resources\//, '').replace(/^\[[^\]]+\]\//, '');
    return `resource:${rest.split('/')[0]}`;
  }
  return s; // project/web/docs: a unidade é o arquivo
}

function shingles(text, n = 4) {
  const words = String(text || '')
    .toLowerCase()
    .replace(/[^\p{L}\p{N}_]+/gu, ' ')
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (words.length <= n) return new Set([words.join(' ')]);
  const set = new Set();
  for (let i = 0; i + n <= words.length; i++) set.add(words.slice(i, i + n).join(' '));
  return set;
}

export function jaccard(a, b) {
  if (!a.size || !b.size) return 0;
  let inter = 0;
  for (const x of a) if (b.has(x)) inter++;
  return inter / (a.size + b.size - inter);
}

// Chunks vizinhos com sobreposição (chunking com 160 chars de overlap)
// devolvem quase o mesmo texto: fica só o de maior score.
export function dedupeSnippets(results, { threshold = 0.72 } = {}) {
  const kept = [];
  const sets = [];
  for (const r of results) {
    const s = shingles(r.snippet || r.content);
    if (sets.some((k) => jaccard(k, s) >= threshold)) continue;
    kept.push(r);
    sets.push(s);
  }
  return kept;
}

// ── extração ──────────────────────────────────────────────────────────

function splitUnits(text) {
  const raw = String(text || '').replace(/\r\n/g, '\n');
  const units = [];
  for (const block of raw.split(/\n{2,}/)) {
    // código/tabela: cada linha é uma unidade (quebrar no meio estraga)
    const lines = block.split('\n');
    const isCode = lines.some((l) => /^\s{2,}|^\s*[\w.]+\s*[=(]|^\s*<|^\s*--|\{\s*$/.test(l));
    if (isCode) {
      for (const l of lines) if (l.trim()) units.push(l.trim());
      continue;
    }
    for (const sentence of block.split(/(?<=[.!?;:])\s+/)) {
      const s = sentence.replace(/\s+/g, ' ').trim();
      if (s.length > 24) units.push(s);
    }
  }
  return units;
}

function unitScore(unit, terms, index) {
  const hay = unit.toLowerCase();
  let hits = 0;
  for (const t of terms) if (hay.includes(t)) hits++;
  const lexical = terms.length ? hits / terms.length : 0;
  // linha de código assinatura/definição vale mais que prosa solta
  const shape = /\b(function|exports?|RegisterNetEvent|AddEventHandler|CreateThread|local\s+\w+\s*=)\b/.test(unit) ? 0.35 : 0;
  const position = index < 3 ? 0.25 - index * 0.07 : 0;
  return lexical + shape + position;
}

// Melhor trecho contíguo (até `max` chars) em volta das unidades mais
// relevantes para a consulta. Nunca inventa: só recorta o conteúdo.
export function bestExcerpt(content, query, { max = 280 } = {}) {
  const text = String(content || '');
  if (text.length <= max) return text.replace(/\s+/g, ' ').trim();
  const terms = queryTerms(query);
  const units = splitUnits(text);
  if (!units.length) return snippet(text, query, max);

  const ranked = units
    .map((u, i) => ({ i, s: unitScore(u, terms, i) }))
    .sort((a, b) => b.s - a.s);
  const startIdx = ranked[0].i;

  let out = '';
  const order = [startIdx, startIdx + 1, startIdx - 1, startIdx + 2];
  for (const idx of order) {
    const u = units[idx];
    if (!u) continue;
    const next = out ? `${out}\n${u}` : u;
    if (next.length > max) {
      if (!out) out = u.length > max ? `${u.slice(0, max - 1)}…` : u;
      break;
    }
    out = next;
  }
  return out;
}

// ── apresentação ──────────────────────────────────────────────────────

export function shortSource(source) {
  const s = String(source || '');
  const m = /^(\w[\w-]*):(.*)$/.exec(s);
  const prefix = m ? m[1] : '';
  let rest = m ? m[2] : s;

  if (prefix === 'resource') {
    // resource:resources/[cat]/pasta/arquivo.lua#3 -> resource:pasta/arquivo.lua#3
    const i = rest.indexOf('/resources/');
    if (i >= 0) rest = rest.slice(i + '/resources/'.length);
    rest = rest.replace(/^resources\//, '').replace(/^\[[^\]]+\]\//, '');
    const parts = rest.split('/');
    if (parts.length > 2) rest = `${parts[0]}/…/${parts.at(-1)}`;
  } else if (prefix === 'project') {
    // project:docs/_lab/a1-rag-e-ollama.md#9 -> project:_lab/a1-rag-e-ollama.md#9
    const parts = rest.split('/').filter(Boolean);
    rest = parts.length > 2 ? `…/${parts.slice(-2).join('/')}` : rest;
  } else if (prefix === 'native') {
    // native:APP:0x... -> native:APP (o título já traz o nome)
    rest = rest.split(':')[0] || rest;
  } else if (/^https?:\/\//.test(rest) || prefix === 'web' || prefix === 'docs') {
    const bare = rest.replace(/^https?:\/\//, '');
    const parts = bare.split('/').filter(Boolean);
    rest = parts.length > 1 ? `${parts[0]}/…/${parts.at(-1)}` : bare;
  }

  if (rest.length > 46) rest = `${rest.slice(0, 22)}…${rest.slice(-20)}`;
  return prefix ? `${prefix}:${rest}` : rest;
}

function whenOf(r) {
  const bits = [];
  if (r.version) bits.push(`v${r.version}`);
  if (r.valid_from) bits.push(String(r.valid_from).slice(0, 10));
  if (r.closed) bits.push(`ENCERRADO ${String(r.valid_to).slice(0, 10)}`);
  return bits.join(' · ');
}

function headerLine(payload, kept, total, chars, extra = '') {
  const bits = [`escopo ${payload.scope}`];
  if (payload.build) bits.push(`build ${payload.build}`);
  if (payload.asOf) bits.push(`as-of ${payload.asOf}`);
  if (payload.history) bits.push('histórico');
  bits.push(`${kept}/${total} trechos`);
  bits.push(`${chars} chars ~${estTokens(chars)} tok`);
  if (extra) bits.push(extra);
  return bits.join(' · ');
}

function shortTitle(title, max = 64) {
  let t = String(title || '')
    .replace(/\s+/g, ' ')
    .trim();
  if (t.includes('/')) t = t.split('/').filter(Boolean).at(-1);
  return t.length > max ? `${t.slice(0, max - 1)}…` : t;
}

// Título só entra se disser algo que o `source` não diz. Em chunk de código
// o útil é a faixa de linhas; em native é o nome da função.
function titleTail(r) {
  const t = String(r.title || '').replace(/\s+/g, ' ').trim();
  if (!t) return '';
  if (r.kind === 'code') {
    const m = /\(linhas (\d+-\d+)\)/.exec(t);
    return m ? `linhas ${m[1]}` : '';
  }
  if (r.kind === 'native') return shortTitle(t, 56);
  return shortTitle(t, 80);
}

/**
 * Visão "brief": 1 linha de cabeçalho por trecho + recorte curto.
 * É o formato default do MCP — o agente lê o suficiente para decidir
 * se precisa de `kb_get`.
 */
export function brief(payload, { budget = 2200, limit = 5, snippetLen = 300, maxPerSource = 2, ratio = 0.45 } = {}) {
  const all = payload.results || [];
  let kept = scoreRatioFilter(all, { ratio });
  kept = capPerSource(capPerGroup(kept, 4), maxPerSource);
  kept = dedupeSnippets(kept).slice(0, limit);

  const blocks = [];
  let used = 0;
  for (const r of kept) {
    const room = budget - used - 90;
    if (room < 80) break;
    const raw = bestExcerpt(r.content || r.snippet, payload.query, { max: snippetLen });
    const body = bodyOf(raw, room);
    const when = whenOf(r);
    const tail = titleTail(r);
    const head = `[${r.id}] ${r.kind} · ${shortSource(r.source)}${tail ? ` · ${tail}` : ''}${when ? ` · ${when}` : ''}`;
    const block = `${head}\n  ${body.split('\n').join('\n  ')}`;
    blocks.push(block);
    used += block.length + 1;
  }
  const omitted = all.length - blocks.length;
  const head = headerLine(payload, blocks.length, all.length, used, omitted > 0 ? `+${omitted} omitidos` : '');
  const warnings = (payload.warnings || []).slice(0, 3);
  const out = [head, ...blocks].join('\n');
  const expanded = noteExpansion(payload);
  const tail = [...warnings.map((w) => `! ${w}`), ...(expanded ? [expanded] : [])];
  return tail.length ? `${out}\n${tail.join('\n')}` : out;
}

// Transparência: o agente precisa saber que a busca traduziu/reescreveu.
export function noteExpansion(payload) {
  if (!payload.expandedBy) return '';
  const list = (payload.expanded || []).slice(0, 4).join(', ');
  if (!list) return '';
  return `» consulta expandida (${payload.expandedBy}): ${list}`;
}

function bodyOf(raw, room) {
  const text = String(raw || '');
  if (text.length <= room) return text;
  return `${text.slice(0, Math.max(60, room - 1))}…`;
}

// Visão mínima: só ponteiros, para quando o agente já conhece a fonte.
export function idsView(payload, { limit = 8 } = {}) {
  const rows = (payload.results || []).slice(0, limit);
  const line = rows.map((r) => `[${r.id}] ${shortTitle(r.title, 44)}`).join(' | ');
  const head = `escopo ${payload.scope} · ${rows.length}/${(payload.results || []).length} ponteiros · ${line.length} chars`;
  return [head, line].filter(Boolean).join('\n');
}

/**
 * Digest extrativo: bullets com citação, sem modelo de linguagem.
 * Serve quando a pergunta é "o que o acervo diz" e o agente não precisa
 * do texto literal — custa ~1/4 de um brief de 5 trechos.
 */
export function digest(payload, { budget = 900, sources = 3, perSource = 2 } = {}) {
  const results = dedupeSnippets(capPerSource(capPerGroup(scoreRatioFilter(payload.results || []), 4), perSource));
  const picked = results.slice(0, sources * perSource);
  // O recorte procura os termos que existem NO TEXTO (inglês/identificador).
  // Usar a consulta crua em PT faria o trecho cair sempre no começo do chunk.
  const excerptQuery = payload.query ? vectorExpandedText(payload.query) : '';
  const bullets = [];
  let used = 0;
  for (const r of picked) {
    const room = budget - used - 70;
    if (room < 110) break;
    // uma linha por achado: newline dentro do bullet quebra a leitura
    const excerpt = bodyOf(bestExcerpt(r.content || r.snippet, excerptQuery, { max: Math.min(room, 240) }), room)
      .replace(/\s*\n\s*/g, ' ; ')
      .replace(/\s{2,}/g, ' ');
    const bullet = `- ${excerpt} [${r.id} · ${shortSource(r.source)}${r.version ? ` v${r.version}` : ''}]`;
    bullets.push(bullet);
    used += bullet.length + 1;
  }
  const head = `acervo ${payload.scope}${payload.build ? ` · build ${payload.build}` : ''} · ${bullets.length} achado(s) · ${used} chars ~${estTokens(used)} tok`;
  const tail = results.length > bullets.length ? `+${results.length - bullets.length} trechos fora do orçamento (kb_search mode=brief)` : '';
  const warnings = (payload.warnings || []).slice(0, 2);
  const expanded = noteExpansion(payload);
  return [head, ...bullets, tail, ...warnings.map((w) => `! ${w}`), expanded].filter(Boolean).join('\n');
}

// Tamanho que a resposta "cheia" custaria — base do relatório de economia.
// Reproduz o payload JSON indentado da v0.1 (snippet 480, sem `content`),
// para a comparação ser honesta.
export function fullSize(payload) {
  return JSON.stringify(
    {
      query: payload.query,
      scope: payload.scope,
      warnings: payload.warnings,
      results: (payload.results || []).map((r) => ({
        id: r.id,
        title: r.title,
        kind: r.kind,
        source: r.source,
        version: r.version,
        valid_from: r.valid_from,
        valid_to: r.valid_to,
        score: r.score,
        snippet: r.snippet,
      })),
    },
    null,
    2,
  ).length;
}
