// ─── embed.js ─────────────────────────────────────────────────────────
// Embeddings locais via Ollama (endpoint OpenAI-compatível /v1/embeddings).
import { EMBED_BASE, EMBED_MODEL } from './paths.js';

export async function embedTexts(inputs, { model = EMBED_MODEL, batch = 16 } = {}) {
  const list = (Array.isArray(inputs) ? inputs : [inputs]).map((s) => String(s ?? '').trim()).filter(Boolean);
  if (!list.length) return [];

  const out = [];
  for (let i = 0; i < list.length; i += batch) {
    const slice = list.slice(i, i + batch);
    const res = await fetch(`${EMBED_BASE}/embeddings`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ model, input: slice }),
      signal: AbortSignal.timeout(180_000),
    });
    if (!res.ok) {
      const body = (await res.text()).slice(0, 200);
      throw new Error(`embeddings HTTP ${res.status}: ${body}`);
    }
    const json = await res.json();
    const data = Array.isArray(json.data) ? json.data : [];
    for (const item of data) {
      if (Array.isArray(item.embedding) && item.embedding.length) out.push(item.embedding);
    }
  }
  return out;
}

export function toBlob(vec) {
  const f = Float32Array.from(vec);
  return Buffer.from(f.buffer, f.byteOffset, f.byteLength);
}

export function fromBlob(blob) {
  return new Float32Array(blob.buffer, blob.byteOffset, Math.floor(blob.byteLength / 4));
}

export function cosine(a, b) {
  let dot = 0;
  let na = 0;
  let nb = 0;
  const n = Math.min(a.length, b.length);
  for (let i = 0; i < n; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  if (!na || !nb) return 0;
  return dot / (Math.sqrt(na) * Math.sqrt(nb));
}

export async function ollamaAlive() {
  try {
    const res = await fetch(`${EMBED_BASE.replace(/\/v1$/, '')}/api/tags`, { signal: AbortSignal.timeout(3000) });
    return res.ok;
  } catch {
    return false;
  }
}
