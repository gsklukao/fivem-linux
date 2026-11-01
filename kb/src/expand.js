// ─── expand.js ────────────────────────────────────────────────────────
// Expansão de consulta pelo modelo local — SÓ como último recurso.
//
// Regra do projeto (ver ollama-local): o modelo local não decide nada; ele
// reduz/reescreve. Aqui ele só propõe termos de busca; quem responde é o
// acervo. Custo ~10 s, por isso roda apenas quando literal + glossário
// devolvem zero, e o resultado fica em `term_cache` para as próximas vezes.
import { openDb } from './db.js';

const API = (process.env.KB_OLLAMA || 'http://127.0.0.1:11434').replace(/\/$/, '');
const MODEL = process.env.KB_EXPAND_MODEL || 'qwen2.5-coder:3b';
const TIMEOUT_MS = Number(process.env.KB_EXPAND_TIMEOUT || 25000);

const PROMPT = (q) => `Você traduz perguntas de FiveM (português) em termos técnicos de busca.
Responda SOMENTE com 6 identificadores separados por vírgula, em inglês, sem explicação.
Prefira nomes de natives ou de recursos quando existirem.
Pergunta: ${q}
Termos:`;

function parseTerms(text) {
  return String(text || '')
    .replace(/[\n;]/g, ',')
    .split(',')
    .map((t) => t.trim().replace(/^[-*"'`]+|["'`.,]+$/g, ''))
    .filter((t) => /^[\w.:#-]{3,40}$/.test(t))
    .slice(0, 8);
}

export function cachedTerms(query) {
  try {
    const db = openDb({ readonly: true });
    try {
      const row = db.prepare('SELECT terms, source, ts FROM term_cache WHERE query = ?').get(String(query).slice(0, 500));
      if (!row) return null;
      return { terms: JSON.parse(row.terms), source: `${row.source} (cache)`, cached: true };
    } finally {
      db.close();
    }
  } catch {
    return null;
  }
}

function saveTerms(query, terms, source) {
  try {
    const db = openDb();
    try {
      db.prepare(
        `INSERT INTO term_cache (query, terms, source, ts) VALUES (?, ?, ?, ?)
         ON CONFLICT(query) DO UPDATE SET terms = excluded.terms, source = excluded.source, ts = excluded.ts`,
      ).run(String(query).slice(0, 500), JSON.stringify(terms), source, new Date().toISOString());
    } finally {
      db.close();
    }
  } catch {
    /* cache é otimização, não requisito */
  }
}

/**
 * @returns {Promise<{terms:string[], source:'llm'|'llm (cache)'|'off'}>}
 */
export async function llmExpandTerms(query, { scope = 'fivem' } = {}) {
  const hit = cachedTerms(query);
  if (hit) return hit;

  try {
    const res = await fetch(`${API}/api/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: MODEL,
        prompt: PROMPT(query),
        stream: false,
        keep_alive: '10m',
        options: { temperature: 0.1, num_predict: 60, num_ctx: 2048, top_p: 0.9 },
      }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!res.ok) return { terms: [], source: 'off' };
    const json = await res.json();
    const terms = parseTerms(json.response);
    if (terms.length) saveTerms(query, terms, `llm:${MODEL}`);
    return { terms, source: `llm:${MODEL}` };
  } catch {
    // Ollama fora/ocupado: não é erro da busca, só perde o fallback
    return { terms: [], source: 'off' };
  }
}
