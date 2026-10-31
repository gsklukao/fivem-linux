// ─── mcp.js ───────────────────────────────────────────────────────────
// Servidor MCP local via stdio (JSON-RPC 2.0, delimitado por newline).
// Expõe a busca escopada sem acoplar ao opencode: qualquer cliente MCP serve.
import readline from 'node:readline';
import { search } from './search.js';
import { openDb, status as dbStatus } from './db.js';
import { DEFAULT_SCOPE, currentBuild, EMBED_MODEL, DB_PATH } from './paths.js';

const PROTOCOL = '2024-11-05';
const SERVER = { name: 'fivem-kb', version: '0.1.0' };

const TOOLS = [
  {
    name: 'kb_search',
    description:
      'Busca no acervo local do FiveM (projeto, server.cfg, resources, natives, docs oficiais, changelogs). ' +
      'Sempre filtra por escopo e respeita metadados temporais (as_of/build/history). Use antes de responder sobre FiveM.',
    inputSchema: {
      type: 'object',
      properties: {
        query: { type: 'string', description: 'termos ou pergunta (ex.: "ped invisível no spawn", "sv_lan")' },
        scope: { type: 'string', description: `escopo isolado (default ${DEFAULT_SCOPE})` },
        limit: { type: 'number', description: 'máximo de trechos (default 8)' },
        as_of: { type: 'string', description: 'YYYY-MM-DD: o que valia nessa data' },
        build: { type: 'string', description: 'versão alvo (ex.: 38055, 1.24.1)' },
        history: { type: 'boolean', description: 'incluir chunks encerrados (versões antigas)' },
        kinds: { type: 'array', items: { type: 'string' }, description: 'doc, code, config, native, schema, changelog, history' },
      },
      required: ['query'],
      additionalProperties: false,
    },
  },
  {
    name: 'kb_get',
    description: 'Retorna o chunk completo (sem corte) pelo id devolvido em kb_search.',
    inputSchema: {
      type: 'object',
      properties: { id: { type: 'number' } },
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
    description: 'Estado da base: chunks abertos, total, embeddings, build atual e escopos.',
    inputSchema: { type: 'object', properties: {}, additionalProperties: false },
  },
];

function textResult(payload, isError = false) {
  return {
    content: [{ type: 'text', text: typeof payload === 'string' ? payload : JSON.stringify(payload, null, 2) }],
    isError,
  };
}

async function callTool(name, args = {}) {
  if (name === 'kb_search') {
    const payload = await search(String(args.query || ''), {
      scope: String(args.scope || DEFAULT_SCOPE).toLowerCase(),
      limit: Number(args.limit) || 8,
      asOf: args.as_of || null,
      build: args.build ? String(args.build) : null,
      history: Boolean(args.history),
      kinds: Array.isArray(args.kinds) && args.kinds.length ? args.kinds : null,
    });
    return textResult({
      query: payload.query,
      scope: payload.scope,
      build_now: currentBuild(),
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
      })),
    });
  }
  if (name === 'kb_get') {
    const { getDoc } = await import('./search.js');
    const doc = getDoc(args.id);
    if (!doc) return textResult(`doc ${args.id} não encontrado`, true);
    return textResult(doc);
  }
  if (name === 'kb_sources') {
    const { listSources } = await import('./search.js');
    return textResult(listSources({ scope: String(args.scope || DEFAULT_SCOPE).toLowerCase(), limit: Number(args.limit) || 200 }));
  }
  if (name === 'kb_status') {
    const db = openDb({ readonly: true });
    let st;
    try {
      st = dbStatus(db);
    } finally {
      db.close();
    }
    return textResult({ ...st, db: DB_PATH, build: currentBuild(), embedModel: EMBED_MODEL, defaultScope: DEFAULT_SCOPE });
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
          'Acervo FiveM local (servidor-de-teste). Sempre consulte kb_search antes de responder sobre FiveM; ' +
          'use scope para isolar projetos e as_of/build quando a pergunta for sobre outra época. ' +
          'Cite source/version/valid_from dos trechos usados.',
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

  process.stderr.write(`[fivem-kb] MCP stdio pronto (escopo ${DEFAULT_SCOPE}, build ${currentBuild() || '?'})\n`);
}
