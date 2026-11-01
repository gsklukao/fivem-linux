// ─── mcp.js ───────────────────────────────────────────────────────────
// Servidor MCP local via stdio (JSON-RPC 2.0, delimitado por newline).
// Expõe a busca escopada sem acoplar ao opencode: qualquer cliente MCP serve.
//
// Orçamento de token: a resposta default é texto compacto (brief), não JSON
// indentado. `mode:"full"` devolve o payload bruto para quem precisa.
import readline from 'node:readline';
import { search } from './search.js';
import { openDb, status as dbStatus, logQuery } from './db.js';
import { brief, idsView, digest, fullSize, estTokens } from './compact.js';
import { DEFAULT_SCOPE, currentBuild, EMBED_MODEL, DB_PATH } from './paths.js';

const PROTOCOL = '2024-11-05';
const SERVER = { name: 'fivem-kb', version: '0.2.1' };

const TOOLS = [
  {
    name: 'kb_answer',
    description:
      'Resposta extrativa curta do acervo FiveM (bullets com citação, sem LLM). Use PRIMEIRO: '
      + 'custa ~1/4 de uma busca completa. Se precisar do texto literal, chame kb_get com o id citado.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'pergunta em linguagem natural' },
        scope: { type: 'string', description: `escopo isolado (default ${DEFAULT_SCOPE})` },
        as_of: { type: 'string', description: 'YYYY-MM-DD: o que valia nessa data' },
        build: { type: 'string', description: 'versão alvo (ex.: 38055, 1.24.1)' },
        history: { type: 'boolean', description: 'incluir trechos encerrados' },
        budget: { type: 'number', description: 'teto de caracteres da resposta (default 900)' },
      },
      required: ['query'],
      additionalProperties: false,
    },
  },
  {
    name: 'kb_search',
    description:
      'Busca no acervo local do FiveM (projeto, server.cfg, resources, natives, docs oficiais, changelogs). '
      + 'Sempre filtra por escopo e respeita metadados temporais (as_of/build/history). '
      + 'Default compacto (brief, 5 trechos, orçamento 2200 chars); use mode="full" só se precisar de tudo.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'termos ou pergunta (ex.: "ped invisível no spawn", "sv_lan")' },
        scope: { type: 'string', description: `escopo isolado (default ${DEFAULT_SCOPE})` },
        limit: { type: 'number', description: 'máximo de trechos (default 5)' },
        as_of: { type: 'string', description: 'YYYY-MM-DD: o que valia nessa data' },
        build: { type: 'string', description: 'versão alvo (ex.: 38055, 1.24.1)' },
        history: { type: 'boolean', description: 'incluir chunks encerrados (versões antigas)' },
        kinds: { type: 'array', items: { type: 'string' }, description: 'doc, code, config, native, schema, changelog, history' },
        mode: { type: 'string', enum: ['brief', 'ids', 'full'], description: 'brief (default), ids (só ponteiros), full (payload bruto)' },
        budget: { type: 'number', description: 'teto de caracteres (default 2200 brief / ignora em full)' },
        fresh: { type: 'boolean', description: 'ignora o cache de consultas repetidas (default false)' },
      },
      required: ['query'],
      additionalProperties: false,
    },
  },
  {
    name: 'kb_get',
    description: 'Retorna o chunk completo (sem corte) pelo id devolvido em kb_search/kb_answer. Use só quando o recorte não bastar.',
    inputSchema: {
      type: 'object',
      properties: {
        id: { type: 'number' },
        clip: { type: 'number', description: 'corta o texto em N chars (default 0 = inteiro)' },
      },
      required: ['id'],
      additionalProperties: false,
    },
  },
  {
    name: 'kb_sources',
    description: 'Lista o que está indexado no escopo: tipos, quantidade de chunks e fontes.',
    inputSchema: {
      type: 'object',
      properties: { scope: { type: 'string' }, limit: { type: 'number' } },
      additionalProperties: false,
    },
  },
  {
    name: 'kb_status',
    description: 'Estado da base: chunks abertos, total, embeddings, build atual, escopos e economia de token.',
    inputSchema: { type: 'object', properties: {}, additionalProperties: false },
  },
];

function textResult(payload, isError = false) {
  return {
    content: [{ type: 'text', text: typeof payload === 'string' ? payload : JSON.stringify(payload) }],
    isError,
  };
}

// ── cache de consulta repetida ────────────────────────────────────────
// O servidor MCP vive a sessão inteira: a mesma pergunta em 15 min já está
// no contexto do agente e não precisa ser reenviada.
const CACHE_TTL_MS = 15 * 60 * 1000;
const CACHE_MAX = 40;
const cache = new Map();

function cacheKey(args) {
  const norm = { ...args };
  delete norm.fresh;
  return JSON.stringify(Object.keys(norm).sort().map((k) => [k, norm[k]]));
}

function cacheGet(key) {
  const hit = cache.get(key);
  if (!hit) return null;
  if (Date.now() - hit.at > CACHE_TTL_MS) {
    cache.delete(key);
    return null;
  }
  return hit;
}

function cacheSet(key, value) {
  if (cache.size >= CACHE_MAX) cache.delete(cache.keys().next().value);
  cache.set(key, { at: Date.now(), ...value });
}

async function callTool(name, args = {}) {
  const started = Date.now();
  const scope = String(args.scope || DEFAULT_SCOPE).toLowerCase();
  const query = String(args.query || '').trim();

  if (name === 'kb_search' || name === 'kb_answer') {
    const mode = name === 'kb_answer' ? 'answer' : String(args.mode || 'brief').toLowerCase();
    const budget = Number(args.budget) || (mode === 'answer' ? 900 : 2200);
    const key = cacheKey({ tool: name, scope, query, mode, ...(mode === 'full' ? {} : { budget }) });

    if (mode !== 'full' && !args.fresh) {
      const hit = cacheGet(key);
      if (hit) {
        const mins = Math.max(1, Math.round((Date.now() - hit.at) / 60000));
        return textResult(
          `repetido (${mins} min atrás): ids ${hit.ids.join(',')} · ${hit.results} trechos · sem reenvio\n`
            + 'Use kb_get <id> se precisar do texto literal.',
        );
      }
    }

    const payload = await search(query, {
      scope,
      limit: Number(args.limit) || (mode === 'answer' ? 6 : 8),
      asOf: args.as_of || null,
      build: args.build ? String(args.build) : null,
      history: Boolean(args.history),
      kinds: Array.isArray(args.kinds) && args.kinds.length ? args.kinds : null,
    });

    if (!payload.results.length) {
      logQuery({ tool: name, scope, query, mode, results: 0, chars: 0, fullChars: 0, ms: Date.now() - started });
      const warn = payload.warnings[0] || 'nada encontrado';
      return textResult(`acervo ${scope}: 0 trechos. ${warn}\nSugestão: termos isolados ("spawn", "ox_inventory", "sv_lan") ou fivemkb sources.`);
    }

    let text;
    if (mode === 'full') {
      text = JSON.stringify({
        query: payload.query,
        scope: payload.scope,
        build_now: currentBuild(),
        exact: payload.exact,
        warnings: payload.warnings,
        results: payload.results.map((r) => ({
          id: r.id,
          title: r.title,
          kind: r.kind,
          source: r.source,
          version: r.version,
          valid_from: r.valid_from,
          valid_to: r.valid_to,
          score: r.score,
          snippet: r.snippet,
          content: r.content,
        })),
      });
    } else if (mode === 'ids') {
      text = idsView(payload, { limit: Number(args.limit) || 8 });
    } else if (mode === 'answer') {
      text = digest(payload, { budget });
    } else {
      text = brief(payload, { budget, limit: Number(args.limit) || 5, snippetLen: 300 });
    }

    cacheSet(key, { ids: payload.results.map((r) => r.id).slice(0, 8), results: payload.results.length });
    logQuery({
      tool: name,
      scope,
      query,
      mode,
      results: payload.results.length,
      chars: text.length,
      fullChars: fullSize(payload),
      ms: Date.now() - started,
    });
    return textResult(text);
  }
  if (name === 'kb_get') {
    const { getDoc } = await import('./search.js');
    const doc = getDoc(args.id);
    if (!doc) return textResult(`doc ${args.id} não encontrado`, true);
    const clip = Number(args.clip) || 0;
    const body = clip && doc.content.length > clip ? `${doc.content.slice(0, clip)}\n… (cortado; ${doc.content.length} chars no total)` : doc.content;
    return textResult(
      `[${doc.id}] ${doc.kind} · ${doc.source}${doc.version ? ` · v${doc.version}` : ''}\n`
        + `${doc.title}\n${body}`,
    );
  }
  if (name === 'kb_sources') {
    const { listSources } = await import('./search.js');
    const s = listSources({ scope, limit: Number(args.limit) || 200 });
    const lines = [`escopo ${s.scope}`];
    lines.push(s.kinds.map((k) => `${k.kind}=${k.chunks}`).join(' '));
    lines.push(...s.sources.slice(0, 25).map((r) => `${String(r.chunks).padStart(5)} ${r.source}`));
    return textResult(lines.join('\n'));
  }
  if (name === 'kb_status') {
    const db = openDb({ readonly: true });
    let st;
    try {
      st = dbStatus(db);
    } finally {
      db.close();
    }
    const saved = st.queryStats
      ? ` · ${st.queryStats.calls} consultas, ${st.queryStats.savedPct}% de economia (${st.queryStats.days}d)`
      : '';
    return textResult(
      `escopo ${DEFAULT_SCOPE} · build ${currentBuild() || '?'} · ${EMBED_MODEL}\n`
        + `chunks ${st.open} abertos / ${st.total} · ${st.embeddings} com vetor · ${st.sizeMB} MB\n`
        + `tipos ${st.byKind.map((k) => `${k.kind}=${k.count}`).join(' ')}\n`
        + `escopos ${st.byScope.map((s) => `${s.scope}=${s.count}`).join(' ')}${saved}`,
    );
  }
  return textResult(`ferramenta desconhecida: ${name}`, true);
}

async function handle(msg) {
  const { id, method, params } = msg;
  const isNotification = id === undefined || id === null;

  if (method === 'initialize') {
    return {
      jsonrpc: '2.0',
      id,
      result: {
        protocolVersion: params?.protocolVersion && /^2024|^2025/.test(params.protocolVersion) ? params.protocolVersion : PROTOCOL,
        capabilities: { tools: { listChanged: false } },
        serverInfo: SERVER,
        instructions:
          'Acervo FiveM local (servidor-de-teste). Comece por kb_answer (resposta extrativa curta) e só abra kb_get quando precisar do texto literal; '
          + 'kb_search mode=brief devolve trechos com orçamento de chars. '
          + 'Sempre isole o projeto (scope) e use as_of/build quando a pergunta for sobre outra época. '
          + 'Cite source/version/valid_from dos trechos usados e marque o que vier de fora do acervo.',
      },
    };
  }
  if (method === 'notifications/initialized' || isNotification) return null;
  if (method === 'ping') return { jsonrpc: '2.0', id, result: {} };
  if (method === 'tools/list') return { jsonrpc: '2.0', id, result: { tools: TOOLS } };
  if (method === 'tools/call') {
    const name = params?.name;
    const args = params?.arguments || {};
    try {
      return { jsonrpc: '2.0', id, result: await callTool(name, args) };
    } catch (e) {
      return { jsonrpc: '2.0', id, result: textResult(`erro em ${name}: ${e.message}`, true) };
    }
  }
  if (method === 'resources/list') return { jsonrpc: '2.0', id, result: { resources: [] } };
  if (method === 'prompts/list') return { jsonrpc: '2.0', id, result: { prompts: [] } };
  return { jsonrpc: '2.0', id, error: { code: -32601, message: `método não suportado: ${method}` } };
}

export function runMcp({ scope = DEFAULT_SCOPE } = {}) {
  process.env.KB_SCOPE = scope;
  const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
  let chain = Promise.resolve();

  const send = (obj) => {
    if (obj) process.stdout.write(`${JSON.stringify(obj)}\n`);
  };

  rl.on('line', (line) => {
    const trimmed = line.trim();
    if (!trimmed) return;
    let msg;
    try {
      msg = JSON.parse(trimmed);
    } catch {
      process.stderr.write(`[fivem-kb] JSON inválido: ${trimmed.slice(0, 120)}\n`);
      return;
    }
    chain = chain
      .then(() => handle(msg))
      .then(send)
      .catch((e) => {
        process.stderr.write(`[fivem-kb] erro: ${e.stack || e.message}\n`);
        if (msg?.id != null) {
          send({ jsonrpc: '2.0', id: msg.id, error: { code: -32603, message: e.message } });
        }
      });
  });

  rl.on('close', () => {
    chain.finally(() => process.exit(0));
  });

  process.stderr.write(`[fivem-kb] MCP stdio pronto (escopo ${DEFAULT_SCOPE}, build ${currentBuild() || '?'}, ~${estTokens(0)} tok base)\n`);
}
