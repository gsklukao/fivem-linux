#!/usr/bin/env node
// ─── localai.mjs ──────────────────────────────────────────────────────
// Trabalho "de volume" no Ollama local: reduzir, classificar, expandir.
// Regra do projeto: o local NUNCA decide — ele reduz; o agente valida.
//
//   localai expand "pergunta"        termos técnicos para busca     ~6 s
//   localai sum [arquivo|-]          resumo + termos de busca       ~20 s
//   localai triage [--journal] [f]   filtra erros + classifica      ~75 s
//   localai draft <tipo>             boilerplate marcado [local]    ~40 s
//   localai check                    modelo, VRAM e orçamento
//
// Sem dependências; fala direto com http://127.0.0.1:11434.
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';

const API = process.env.LOCALAI_API || 'http://127.0.0.1:11434';
const MODEL = process.env.LOCALAI_MODEL || 'qwen2.5-coder:3b';

const TAXONOMY = {
  txadmin: 'painel txAdmin, login, CFG, bans, allowlist',
  mariadb: 'MySQL/MariaDB, tabelas, migrations, queries oxmysql/qbx',
  lua: 'erro de script Lua, nil index, attempt to index, syntax',
  native: 'native inexistente, argumento errado, hash de native',
  rede: 'porta, nftables, NAT, DNS, conexão recusada, timeout de rede',
  artefato: 'versão do FXServer, artefato, txAdmin, download, crash de boot',
  recurso: 'fxmanifest, dependência de resource, ensure/start falhou',
};

const MODEL_NOTE = `[local:${MODEL}]`;

function flag(name, fallback = null) {
  const i = process.argv.indexOf(`--${name}`);
  if (i < 0) return fallback;
  const v = process.argv[i + 1];
  return v == null || v.startsWith('--') ? true : v;
}
const has = (n) => process.argv.includes(`--${n}`);

function die(msg, code = 2) {
  console.error(msg);
  process.exit(code);
}

function readInput() {
  // posicional após o subcomando, ignorando flags
  const args = process.argv.slice(3);
  const positional = [];
  for (let i = 0; i < args.length; i++) {
    if (args[i].startsWith('--')) {
      const next = args[i + 1];
      if (next != null && !next.startsWith('--')) i++;
      continue;
    }
    positional.push(args[i]);
  }
  const file = positional[0];
  if (file && file !== '-') {
    if (!fs.existsSync(file)) die(`arquivo não encontrado: ${file}`);
    return fs.readFileSync(file, 'utf8');
  }
  if (!process.stdin.isTTY) return fs.readFileSync(0, 'utf8');
  return '';
}

// Remove CSI (\x1b[...m) E OSC (\x1b]0;titulo\x07) — o txAdmin reescreve o
// título do terminal e isso virava "lixo" em cada linha do journal.
const stripAnsi = (s) =>
  String(s)
    .replace(/\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)/g, '')
    .replace(/\x1b\[[0-9;?]*[ -/]*[@-~]/g, '')
    .replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, '');

async function call(prompt, { system, json = false, numPredict = 400, numCtx = 8192, temperature = 0.1, timeoutMs = 300_000 } = {}) {
  const body = {
    model: MODEL,
    prompt,
    stream: false,
    keep_alive: '30m',
    options: { num_predict: numPredict, temperature, num_ctx: numCtx, top_p: 0.9, repeat_penalty: 1.05 },
  };
  if (system) body.system = system;
  if (json) body.format = 'json';

  const t0 = Date.now();
  let res;
  try {
    res = await fetch(`${API}/api/generate`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(timeoutMs),
    });
  } catch (e) {
    const why = e.name === 'TimeoutError' ? `timeout de ${Math.round(timeoutMs / 1000)}s` : e.message;
    die(`[local] falha ao falar com Ollama em ${API}: ${why}\n[dica] systemctl status ollama`, 3);
  }
  if (!res.ok) die(`[local] Ollama HTTP ${res.status}: ${(await res.text()).slice(0, 200)}`, 3);
  const j = await res.json();
  const stats = {
    wall: Number(((Date.now() - t0) / 1000).toFixed(1)),
    load: Number(((j.load_duration || 0) / 1e9).toFixed(1)),
    promptTok: j.prompt_eval_count || 0,
    outTok: j.eval_count || 0,
    tokS: Number((j.eval_count / ((j.eval_duration || 1) / 1e9)).toFixed(1)),
  };
  return { text: (j.response || '').trim(), stats };
}

function statsLine(s) {
  return `[local:${MODEL}] ${s.wall}s · prompt ${s.promptTok} tok · saída ${s.outTok} tok (${s.tokS} tok/s)`;
}

// ── validação anti-alucinação ────────────────────────────────────────
const norm = (s) =>
  String(s)
    .toLowerCase()
    .replace(/[`'"]/g, '')
    .replace(/\s+/g, ' ')
    .trim();

function notInSource(item, source) {
  const src = norm(source);
  const probe = norm(item).slice(0, 60);
  if (probe.length < 8) return false;
  return !src.includes(probe);
}

// ── comandos ─────────────────────────────────────────────────────────
async function cmdExpand() {
  const q = process.argv.slice(3).filter((a) => !a.startsWith('--')).join(' ').trim();
  if (!q) die('uso: localai expand "pergunta"');
  const { text, stats } = await call(
    `Pergunta sobre FiveM: "${q}"\n\nListe 12 termos que apareceriam no código ou na documentação: nomes de natives, funções, arquivos ou campos. Um por linha, sem numeração, sem explicação.`,
    {
      system: 'Você expande buscas técnicas. Responda apenas os termos, em uma lista simples. Não explique.',
      numPredict: 120,
      temperature: 0.2,
      timeoutMs: 60_000,
    },
  );
  const terms = text
    .split('\n')
    .map((l) => l.replace(/^[\s\d.\-*#]+/, '').trim())
    .filter((l) => l.length >= 2 && l.length <= 60);
  if (has('json')) return console.log(JSON.stringify({ query: q, terms, stats }, null, 2));
  console.log(statsLine(stats));
  for (const t of terms) console.log(t);
}

function chunkText(text, size = 2600) {
  const parts = [];
  let rest = text;
  while (rest.length > size) {
    let cut = rest.lastIndexOf('\n\n', size);
    if (cut < size * 0.4) cut = rest.lastIndexOf('\n', size);
    if (cut < size * 0.4) cut = size;
    parts.push(rest.slice(0, cut).trim());
    rest = rest.slice(cut).trim();
  }
  if (rest) parts.push(rest);
  return parts;
}

// O 3B às vezes "resume" copiando o trecho (inclusive blocos de código).
// Detecta e cai num resumo extrativo determinístico.
function looksLikeEcho(out, part) {
  if (out.length > part.length * 0.8) return true;
  if (/```/.test(out)) return true;
  if (/^#{1,4}\s/m.test(out)) return true;
  const lines = part
    .split('\n')
    .map((l) => l.trim())
    .filter((l) => l.length > 25);
  if (!lines.length) return false;
  const hay = norm(out);
  let hits = 0;
  for (const l of lines) if (hay.includes(norm(l))) hits++;
  return hits / lines.length > 0.35;
}

function extractive(text, maxLines = 6) {
  return text
    .split('\n')
    .map((l) => l.trim())
    .filter((l) => l.length > 20)
    .slice(0, maxLines)
    .map((l) => `- ${l.slice(0, 180)}`)
    .join('\n');
}

async function cmdSum() {
  const raw = readInput();
  if (!raw.trim()) die('uso: localai sum arquivo.txt  (ou cat x | localai sum -)');
  const text = stripAnsi(raw);
  const chunks = chunkText(text, Number(flag('chunk', 2600)) || 2600);
  const maxChunks = Number(flag('max-chunks', 6)) || 6;
  const chosen = chunks.slice(0, maxChunks);

  const partials = [];
  const echos = [];
  for (const [i, part] of chosen.entries()) {
    process.stderr.write(`[local] resumindo trecho ${i + 1}/${chosen.length} (${part.length} chars)\n`);
    const { text: out } = await call(
      `Resuma o trecho abaixo em no máximo 5 marcadores "- ", em português. Preserve nomes de arquivos, comandos, campos e números exatos. NÃO copie o trecho, não use blocos de código, não use títulos. Se houver código, descreva o que ele faz. Não invente nada.\n\nTRECHO:\n${part}`,
      {
        system: 'Você resume documentação e logs técnicos de FiveM sem inventar APIs ou caminhos. Sua saída é sempre uma lista curta de marcadores.',
        numPredict: 160,
        temperature: 0.1,
        timeoutMs: 180_000,
      },
    );
    if (looksLikeEcho(out, part)) {
      echos.push(i + 1);
      partials.push(`(resumo extrativo)\n${extractive(part)}`);
    } else {
      partials.push(out);
    }
  }

  let final = partials[0] || '';
  if (partials.length > 2) {
    const { text: merged } = await call(
      `Junte os resumos abaixo em no máximo 10 marcadores "- ", em português, sem repetir e sem copiar o texto original. Ao final, na linha "TERMOS:" liste até 6 termos de busca separados por vírgula.\n\n${partials.map((p, i) => `--- ${i + 1} ---\n${p}`).join('\n\n')}`,
      { system: 'Você consolida resumos técnicos. Não adiciona informação nova.', numPredict: 300, timeoutMs: 180_000 },
    );
    final = looksLikeEcho(merged, partials.join('\n')) ? partials.join('\n') : merged;
  } else if (partials.length > 1) {
    final = partials.join('\n');
  }

  if (has('json')) return console.log(JSON.stringify({ model: MODEL, chunks: chosen.length, totalChunks: chunks.length, echoFallback: echos, summary: final }, null, 2));
  console.log(MODEL_NOTE);
  console.log(final);
  if (echos.length) console.log(`\n! trecho(s) ${echos.join(', ')}: o modelo só copiou; usei resumo extrativo.`);
  if (chunks.length > chosen.length) console.log(`\n! resumidos ${chosen.length} de ${chunks.length} trechos (use --max-chunks N)`);
}

const ERROR_RE = /error|failed|failure|exception|fatal|panic|segfault|core dump|doesn'?t exist|cannot|can't|could not|unable to|mismatch|warn|denied|refused|timeout|stack traceback|nil value/i;

function signature(line) {
  return line
    .replace(/^\[[^\]]{0,48}\]\s*/, '')
    .replace(/\d+(?:\.\d+)+/g, 'N')
    .replace(/\d+/g, 'N')
    .replace(/\s+/g, ' ')
    .trim()
    .toLowerCase()
    .slice(0, 140);
}

// Filtro determinístico: só linhas de erro + agrupamento por assinatura.
// Isso é o que realmente economiza tokens (1.800 linhas → ~20 grupos).
function filterErrors(text, maxGroups) {
  const lines = stripAnsi(text)
    .split('\n')
    .map((l) => l.trim())
    .filter((l) => l && ERROR_RE.test(l));

  const map = new Map();
  for (const line of lines) {
    const key = signature(line);
    const cur = map.get(key);
    if (cur) {
      cur.count++;
      cur.last = line;
    } else {
      map.set(key, { count: 1, sample: line });
    }
  }
  const groups = [...map.values()].sort((a, b) => b.count - a.count);
  return { totalLines: lines.length, totalGroups: groups.length, groups: groups.slice(0, maxGroups) };
}

const clip = (s, n) => (s.length > n ? `${s.slice(0, n - 1)}…` : s);

async function cmdTriage() {
  let source = '';
  if (has('journal')) {
    const since = flag('since', null);
    const unit = process.env.LOCALAI_UNIT || 'fivem';
    const args = ['-u', unit, '-b', '--no-pager', '-o', 'cat'];
    if (since && since !== true) args.push('--since', String(since));
    try {
      source = execFileSync('journalctl', args, { encoding: 'utf8', maxBuffer: 32 << 20 });
    } catch (e) {
      die(`falha no journalctl: ${e.message}`, 3);
    }
  } else {
    source = readInput();
  }
  const clean = stripAnsi(source);
  if (!clean.trim()) die('uso: localai triage arquivo.log  |  localai triage --journal [--since 17:22]');

  const maxGroups = Number(flag('groups', 24)) || 24;
  const { totalLines, totalGroups, groups } = filterErrors(clean, maxGroups);
  const allLines = clean.split('\n').filter(Boolean).length;

  if (!groups.length) {
    const out = { status: 'ok', subsistema: null, erros: [], suspeita: 'nenhuma linha de erro encontrada no filtro', recursos: [], evidencias: [] };
    return has('json') ? console.log(JSON.stringify({ ...out, model: MODEL }, null, 2)) : console.log(`${MODEL_NOTE}\nSTATUS ok — ${allLines} linhas lidas, 0 linhas de erro.`);
  }

  const digest = groups.map((g) => `x${g.count} ${clip(g.sample, 220)}`).join('\n');
  const tax = Object.entries(TAXONOMY).map(([k, v]) => `- ${k}: ${v}`).join('\n');

  const { text, stats } = await call(
    `Classifique o log de erro abaixo. Responda SOMENTE JSON válido, em português, usando exclusivamente o que está no log.

Formato exato:
{"status":"ok|erro|critico","subsistema":"txadmin|mariadb|lua|native|rede|artefato|recurso","erros":["mensagem literal do log"],"suspeita":"uma frase","recursos":["recurso citado no log"]}

Taxonomia:
${tax}

Regras: "erros" = até 3 mensagens copiadas literalmente; se a mensagem contém tabela/consulta/banco use subsistema mariadb; se contém native/hash use native; não cite nada fora do log.

LOG (${totalGroups} grupos distintos, ${totalLines} linhas de erro de ${allLines}):
${digest.slice(0, 7000)}`,
    {
      system: 'Você é um triador de logs FXServer. Nunca invente nomes de recurso, tabela ou arquivo. Saída: JSON.',
      json: true,
      numPredict: 220,
      numCtx: 8192,
      timeoutMs: 300_000,
    },
  );

  let parsed = null;
  try {
    parsed = JSON.parse(text);
  } catch {
    parsed = null;
  }

  const evidence = groups.slice(0, 8).map((g) => `x${g.count}  ${clip(g.sample, 200)}`);
  if (!parsed) {
    const fallback = { model: MODEL, status: 'indefinido', erro_parse: true, raw: text.slice(0, 800), evidencias: evidence, stats };
    return has('json') ? console.log(JSON.stringify(fallback, null, 2)) : console.log(`${MODEL_NOTE}\n! JSON inválido do modelo; devolvendo linhas cruas.\n\n${evidence.join('\n')}`);
  }

  // Guarda-corpo: o que o modelo cita precisa existir no log filtrado.
  const naoVerificados = [];
  for (const item of parsed.erros || []) if (notInSource(item, digest)) naoVerificados.push(item);
  for (const item of parsed.recursos || []) if (notInSource(item, digest)) naoVerificados.push(item);

  const payload = {
    model: MODEL,
    status: parsed.status,
    subsistema: parsed.subsistema,
    erros: parsed.erros,
    suspeita: parsed.suspeita,
    recursos: parsed.recursos,
    nao_verificados_no_log: naoVerificados,
    evidencias: evidence,
    grupos: groups.map((g) => ({ vezes: g.count, linha: clip(g.sample, 200) })),
    linhas_de_erro: totalLines,
    linhas_totais: allLines,
    stats,
  };

  if (has('json')) return console.log(JSON.stringify(payload, null, 2));

  console.log(statsLine(stats));
  console.log(`STATUS      ${payload.status}`);
  console.log(`SUBSISTEMA  ${payload.subsistema}`);
  for (const e of parsed.erros || []) console.log(`ERRO        ${e}`);
  console.log(`SUSPEITA    ${payload.suspeita}`);
  console.log(`RECURSOS    ${(parsed.recursos || []).join(', ') || '-'}`);
  console.log(`AMOSTRA     ${totalLines} linhas de erro em ${totalGroups} grupos (de ${allLines} linhas)`);
  if (naoVerificados.length) console.log(`! NÃO CONFEREM no log (possível alucinação): ${naoVerificados.join(' | ')}`);
  console.log('\n-- grupos por frequência --');
  for (const g of groups.slice(0, 12)) console.log(`  x${String(g.count).padEnd(3)} ${clip(g.sample, 150)}`);
}

const DRAFTS = {
  fxmanifest: `Crie um fxmanifest.lua mínimo e válido para FiveM (lua54), com fx_version 'cerulean', game 'gta5', author, description, version, e blocos client_scripts e server_scripts. Comente cada seção em português.`,
  servercfg: `Crie um server.cfg mínimo de FXServer (endpoint_add_tcp/udp, sv_hostname, sv_maxclients, onesync, ensure de qbx_core, oxmysql e ox_lib, setr locale), SEM placeholder de licença e SEM senha. Comente em português.`,
  readme: `Escreva um README.md curto para um resource FiveM chamado "recon_vehicles": o que faz, dependências (ox_lib, oxmysql), instalação, eventos e exports. Apenas o que é padrão de mercado; não invente API específica deste resource.`,
  migration: `Escreva uma migration SQL (MariaDB) idempotente que cria a tabela playerskins (citizenid VARCHAR(50) PK, skin LONGTEXT, active TINYINT default 1, updated_at TIMESTAMP default CURRENT_TIMESTAMP on update CURRENT_TIMESTAMP) com IF NOT EXISTS.`,
};

async function cmdDraft() {
  const kind = process.argv[3] && !process.argv[3].startsWith('--') ? process.argv[3] : null;
  const extra = process.argv.slice(kind ? 4 : 3).filter((a) => !a.startsWith('--')).join(' ');
  const key = kind && DRAFTS[kind] ? kind : null;
  const prompt = key ? DRAFTS[key] : kind ? `Gere o arquivo ${kind}. ${extra}`.trim() : `Gere: ${extra}`;
  if (!prompt) die(`uso: localai draft <${Object.keys(DRAFTS).join('|')}> [detalhe]`);

  const { text, stats } = await call(prompt, {
    system: 'Você gera arquivos de configuração para FiveM. Não invente comandos: se não tiver certeza, use o padrão documentado e comente a dúvida.',
    numPredict: Number(flag('tokens', 500)) || 500,
    temperature: 0.2,
    timeoutMs: 240_000,
  });
  if (has('json')) return console.log(JSON.stringify({ model: MODEL, kind: key, draft: text, stats }, null, 2));
  console.log(`# RASCUNHO ${MODEL_NOTE} — revisar antes de aplicar`);
  console.log(text);
  console.log('\n# fim do rascunho (não aplicado)');
}

async function cmdCheck() {
  const tags = await fetch(`${API}/api/tags`).then((r) => r.json()).catch(() => null);
  if (!tags) die(`[local] Ollama fora do ar em ${API}`, 3);
  const ps = await fetch(`${API}/api/ps`).then((r) => r.json()).catch(() => ({ models: [] }));
  const models = tags.models || [];
  const loaded = ps.models || [];
  const hasModel = models.some((m) => m.name === MODEL || m.name.startsWith(`${MODEL}:`));
  const payload = {
    api: API,
    model: MODEL,
    model_presente: hasModel,
    modelos: models.map((m) => ({ nome: m.name, tamanhoGB: Number((m.size / 1e9).toFixed(2)) })),
    carregados: loaded.map((m) => ({
      nome: m.name,
      vramGB: Number((m.size_vram / 1e9).toFixed(2)),
      totalGB: Number((m.size / 1e9).toFixed(2)),
      offloadCPU: m.size > m.size_vram,
    })),
    orcamento: { promptMaxTok: 2500, saidaMaxTok: 250, tokSPrevisto: 8 },
  };
  if (has('json')) return console.log(JSON.stringify(payload, null, 2));
  console.log(`api          ${API}`);
  console.log(`modelo       ${MODEL} ${hasModel ? 'presente' : 'AUSENTE — rode: ollama pull ' + MODEL}`);
  for (const m of payload.carregados) {
    console.log(`carregado    ${m.nome} · ${m.vramGB} GB VRAM / ${m.totalGB} GB${m.offloadCPU ? ' · COM offload p/ CPU (lento)' : ' · 100% GPU'}`);
  }
  if (!payload.carregados.length) console.log('carregado    (nenhum; primeira chamada leva ~30 s)');
  console.log(`orçamento    prompt ≤${payload.orcamento.promptMaxTok} tok · saída ≤${payload.orcamento.saidaMaxTok} tok · ~${payload.orcamento.tokSPrevisto} tok/s`);
}

const HELP = `localai — trabalho de volume no Ollama local (${MODEL})

  localai expand "pergunta"          termos técnicos para busca        ~6 s
  localai sum <arquivo|->            resumo em trechos + consolidação  ~20 s
  localai triage <arquivo|--journal> filtra/agrupa erros e classifica    ~40 s
  localai draft <tipo> [detalhe]     rascunho de arquivo (não aplicado) ~40 s
  localai check                      modelo, VRAM, orçamento

Tipos de draft: ${Object.keys(DRAFTS).join(', ')}

Flags: --json · --since HH:MM|'2 hours ago' (triage) · --groups N · --max-chunks N (sum) · --chunk N
Env:   LOCALAI_MODEL · LOCALAI_API · LOCALAI_UNIT

Regra: a saída é insumo, não decisão. Valide antes de aplicar.
`;

const cmd = process.argv[2] || 'help';
try {
  switch (cmd) {
    case 'expand':
      await cmdExpand();
      break;
    case 'sum':
    case 'summarize':
      await cmdSum();
      break;
    case 'triage':
      await cmdTriage();
      break;
    case 'draft':
      await cmdDraft();
      break;
    case 'check':
    case 'status':
      await cmdCheck();
      break;
    default:
      console.log(HELP);
  }
} catch (e) {
  die(`[local] erro: ${e.stack || e.message}`, 1);
}
