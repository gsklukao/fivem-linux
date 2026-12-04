// ─── paths.js ─────────────────────────────────────────────────────────
// Caminhos e defaults do KB. Tudo local ao host servidor-de-teste; nada de rede.
import path from 'node:path';
import fs from 'node:fs';

const here = new URL('.', import.meta.url).pathname;
export const KB_ROOT = path.resolve(here, '..');
export const SRC_DIR = path.join(KB_ROOT, 'src');
export const DATA_DIR = process.env.KB_DATA_DIR || path.join(KB_ROOT, 'data');
export const SOURCES_DIR = process.env.KB_SOURCES_DIR || path.join(KB_ROOT, 'sources');
export const DB_PATH = process.env.KB_DB || path.join(DATA_DIR, 'fivemkb.sqlite');

// Escopo default: cada projeto pode exportar KB_SCOPE no shell/skill.
export const DEFAULT_SCOPE = (process.env.KB_SCOPE || 'fivem').trim().toLowerCase();

export const PROJECT_ROOT = process.env.KB_PROJECT_ROOT || path.resolve(KB_ROOT, '..');
export const SERVER_DATA = '/opt/fivem/server-data';
export const ARTIFACTS_DIR = '/opt/fivem/artifacts';

export const EMBED_BASE = (process.env.KB_EMBED_BASE || 'http://127.0.0.1:11434/v1').replace(/\/$/, '');
export const EMBED_MODEL = process.env.KB_EMBED_MODEL || 'nomic-embed-text';

export function ensureDirs() {
  for (const dir of [DATA_DIR, SOURCES_DIR]) fs.mkdirSync(dir, { recursive: true });
}

// Build em produção: env KB_BUILD > MANIFEST (status=atual) > symlink current.
export function currentBuild() {
  if (process.env.KB_BUILD) return String(process.env.KB_BUILD).trim();
  try {
    const manifest = fs.readFileSync(path.join(ARTIFACTS_DIR, 'MANIFEST'), 'utf8');
    let build = null;
    let current = null;
    for (const line of manifest.split('\n')) {
      const block = /^\[(\d+)\]/.exec(line.trim());
      if (block) {
        build = block[1];
        continue;
      }
      if (/^status\s*=.*\batual\b/i.test(line.trim()) && build) current = build;
    }
    if (current) return current;
  } catch {
    /* MANIFEST ausente */
  }
  try {
    const target = fs.readlinkSync(path.join(ARTIFACTS_DIR, 'current'));
    return path.basename(target).trim();
  } catch {
    return null;
  }
}
