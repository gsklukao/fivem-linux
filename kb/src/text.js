// ─── text.js ──────────────────────────────────────────────────────────
// Hash, limpeza de HTML e chunking (markdown, código, texto puro).
import crypto from 'node:crypto';

export function hashText(text) {
  return crypto.createHash('sha256').update(String(text)).digest('hex').slice(0, 32);
}

export function hashBuffer(buf) {
  return crypto.createHash('sha256').update(buf).digest('hex');
}

// Extrai texto legível de HTML (sem dependências). Docusaurus/GitBook/VitePress
// entregam o conteúdo no HTML servido, então o resultado fica bom.
export function htmlToText(html) {
  let s = String(html)
    .replace(/<!--[\s\S]*?-->/g, ' ')
    .replace(/<(script|style|noscript|svg|template)[\s\S]*?<\/\1>/gi, ' ')
    .replace(/<(br|hr)\s*\/?>/gi, '\n')
    .replace(/<\/(p|div|section|article|li|tr|h[1-6]|pre|blockquote|table)>/gi, '\n')
    .replace(/<(h[1-6])[^>]*>/gi, '\n\n')
    .replace(/<li[^>]*>/gi, '\n- ')
    .replace(/<td[^>]*>/gi, ' | ')
    .replace(/<[^>]+>/g, ' ');

  s = s
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;|&apos;/gi, "'")
    .replace(/&#x27;/gi, "'")
    .replace(/&mdash;/gi, '-')
    .replace(/&ndash;/gi, '-')
    .replace(/&hellip;/gi, '...')
    .replace(/&#(\d+);/g, (_, n) => String.fromCharCode(Number(n)));

  return s
    .replace(/[ \t]+/g, ' ')
    .replace(/ *\n */g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

export function pageTitle(html, fallback) {
  const m = /<title[^>]*>([\s\S]*?)<\/title>/i.exec(String(html));
  if (!m) return fallback;
  return htmlToText(m[1]).replace(/\s*[|·—-]\s*.*$/, '').trim() || fallback;
}

// Data de publicação/atualização, quando a página declara.
export function pageDate(text) {
  const iso = /(?:last\s+updated|updated|atualizado|modified)[^\n\d]{0,40}(\d{4}-\d{2}-\d{2})/i.exec(text);
  if (iso) return iso[1];
  const us = /(?:last\s+updated|updated|atualizado|modified)[^\n\d]{0,40}([A-Z][a-z]{2,8}\s+\d{1,2},?\s+\d{4})/i.exec(text);
  if (us) {
    const d = new Date(us[1]);
    if (!Number.isNaN(d.valueOf())) return d.toISOString().slice(0, 10);
  }
  return null;
}

const MAX_CHARS = 1500;
const OVERLAP = 160;

function splitLong(paragraph, max) {
  const out = [];
  let rest = paragraph;
  while (rest.length > max) {
    let cut = rest.lastIndexOf('\n', max);
    if (cut < max * 0.5) cut = rest.lastIndexOf('. ', max) + 1;
    if (cut < max * 0.5) cut = max;
    out.push(rest.slice(0, cut).trim());
    rest = rest.slice(Math.max(0, cut - OVERLAP)).trim();
  }
  if (rest.trim()) out.push(rest.trim());
  return out;
}

// Markdown/texto: quebra por cabeçalho (## / ###) e agrupa em blocos <= MAX_CHARS.
export function chunkText(text, { title = '', max = MAX_CHARS } = {}) {
  const clean = String(text).replace(/\r\n/g, '\n').trim();
  if (!clean) return [];

  const lines = clean.split('\n');
  const sections = [];
  let current = { heading: title || '', lines: [] };
  for (const line of lines) {
    const m = /^(#{1,4})\s+(.+)$/.exec(line);
    if (m && current.lines.join('\n').trim().length > 120) {
      sections.push(current);
      current = { heading: m[2].trim(), lines: [line] };
    } else {
      if (m && !current.heading) current.heading = m[2].trim();
      current.lines.push(line);
    }
  }
  sections.push(current);

  const chunks = [];
  for (const section of sections) {
    const body = section.lines.join('\n').trim();
    if (!body) continue;
    const heading = section.heading || title || '';
    if (body.length <= max) {
      chunks.push({ title: heading, content: body });
      continue;
    }
    let buf = '';
    for (const para of body.split(/\n{2,}/)) {
      const candidate = buf ? `${buf}\n\n${para}` : para;
      if (candidate.length > max && buf) {
        chunks.push({ title: heading, content: buf.trim() });
        buf = para;
      } else {
        buf = candidate;
      }
      if (buf.length > max) {
        for (const piece of splitLong(buf, max)) chunks.push({ title: heading, content: piece });
        buf = '';
      }
    }
    if (buf.trim()) chunks.push({ title: heading, content: buf.trim() });
  }
  return chunks.filter((c) => c.content.length > 30);
}

// Código: blocos de N linhas com sobreposição, título = caminho + 1ª linha útil.
export function chunkCode(text, { path = '', lines = 90, overlap = 12 } = {}) {
  const arr = String(text).replace(/\r\n/g, '\n').split('\n');
  if (arr.length <= lines) {
    const content = arr.join('\n').trim();
    return content ? [{ title: path, content }] : [];
  }
  const chunks = [];
  for (let i = 0; i < arr.length; i += lines - overlap) {
    const slice = arr.slice(i, i + lines).join('\n').trim();
    if (slice.length > 60) chunks.push({ title: `${path} (linhas ${i + 1}-${Math.min(i + lines, arr.length)})`, content: slice });
    if (i + lines >= arr.length) break;
  }
  return chunks;
}

export function snippet(content, query, len = 420) {
  const text = String(content).replace(/\s+/g, ' ').trim();
  if (text.length <= len) return text;
  const terms = String(query || '')
    .toLowerCase()
    .split(/[^\p{L}\p{N}_]+/u)
    .filter((t) => t.length >= 3);
  let at = -1;
  for (const term of terms) {
    const i = text.toLowerCase().indexOf(term);
    if (i >= 0 && (at < 0 || i < at)) at = i;
  }
  if (at < 0) return text.slice(0, len) + '…';
  const start = Math.max(0, at - Math.floor(len * 0.35));
  return (start > 0 ? '…' : '') + text.slice(start, start + len) + (start + len < text.length ? '…' : '');
}
