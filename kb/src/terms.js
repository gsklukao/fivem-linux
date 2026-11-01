// ─── terms.js ─────────────────────────────────────────────────────────
// Glossário determinístico PT → (inglês + identificador).
//
// O corpus é inglês (natives/docs) e o agente fala português. Sem isto,
// "coordenadas do ped" não encontra GET_ENTITY_COORDS: o AND estrito dá
// zero e o OR vira ruído. Cada conceito é um grupo — os termos do grupo
// são OR entre si, e os grupos são AND entre si (ver ftsExpanded).
//
// Regra: só entra aqui o que é verificado no acervo. Nada de LLM.

// conceito: [termos de busca em inglês/identificador, ...]
const CONCEPTS = {
  // ── entidade / posição ──
  coordenada: ['coordinates', 'coords', 'world position', 'entity coords'],
  coordenadas: ['coordinates', 'coords', 'world position', 'entity coords'],
  posicao: ['position', 'coords', 'coordinates'],
  rotacao: ['rotation', 'heading'],
  direcao: ['heading', 'direction'],
  distancia: ['distance', 'dist'],
  offset: ['offset'],
  area: ['radius', 'area', 'sphere'],
  // ── ped / jogador ──
  ped: ['ped', 'entity'],
  npc: ['ped', 'npc'],
  boneco: ['ped', 'entity'],
  jogador: ['player'],
  jogadores: ['player', 'players'],
  personagem: ['player', 'character'],
  vida: ['health'],
  vida_maxima: ['max health'],
  colete: ['armour', 'armor'],
  morte: ['dead', 'death', 'dead ped'],
  matar: ['kill', 'dead', 'set entity health'],
  sangue: ['blood'],
  // ── veículo ──
  veiculo: ['vehicle'],
  veiculos: ['vehicle', 'vehicles'],
  carro: ['vehicle', 'car'],
  moto: ['vehicle', 'motorcycle', 'bike'],
  bicicleta: ['vehicle', 'bicycle', 'bike'],
  barco: ['vehicle', 'boat'],
  heli: ['vehicle', 'helicopter'],
  helicoptero: ['vehicle', 'helicopter'],
  placa: ['plate', 'number plate'],
  motor: ['engine', 'vehicle engine'],
  porta: ['door', 'vehicle door'],
  roda: ['wheel', 'wheels'],
  combustivel: ['fuel', 'vehicle fuel'],
  freio: ['brake', 'brakes'],
  frear: ['brake', 'brakes', 'vehicle brake'],
  brecar: ['brake'],
  acelerar: ['throttle', 'accelerate'],
  estacionar: ['park', 'parking'],
  parar: ['stop', 'halt'],
  buzina: ['horn'],
  volante: ['steering'],
  velocidade: ['speed', 'velocity'],
  // ── dinheiro / banco ──
  dinheiro: ['money', 'cash', 'account money'],
  grana: ['money', 'cash'],
  cash: ['money', 'cash'],
  banco: ['bank', 'account', 'bank account'],
  conta: ['account', 'bank account'],
  saldo: ['balance', 'money'],
  pagar: ['pay', 'payment'],
  cobrar: ['charge', 'invoice'],
  multa: ['fine', 'fines'],
  salario: ['paycheck', 'salary'],
  // ── inventário / itens ──
  item: ['item', 'items'],
  itens: ['item', 'items'],
  inventario: ['inventory', 'items'],
  mochila: ['inventory'],
  arma: ['weapon', 'weapons'],
  armas: ['weapon', 'weapons'],
  municao: ['ammo', 'ammunition'],
  droga: ['drug', 'drugs'],
  comida: ['food', 'item'],
  agua: ['water', 'item'],
  peso: ['weight', 'max weight'],
  slot: ['slot', 'slots'],
  baú: ['stash', 'chest'],
  bau: ['stash', 'chest'],
  bau_: ['stash'],
  // ── spawn / ciclo de vida ──
  spawnar: ['spawn', 'create'],
  spawn: ['spawn'],
  nascer: ['spawn', 'respawn'],
  respawn: ['respawn', 'spawn'],
  sumir: ['delete', 'remove entity'],
  deletar: ['delete', 'remove entity'],
  remover: ['remove', 'delete'],
  criar: ['create'],
  adicionar: ['add'],
  dar: ['give', 'add'],
  pegar: ['get'],
  obter: ['get'],
  definir: ['set'],
  setar: ['set'],
  mudar: ['set', 'change'],
  travar: ['freeze', 'lock'],
  congelar: ['freeze'],
  // ── mundo / ambiente ──
  clima: ['weather'],
  tempo: ['weather', 'time'],
  hora: ['time', 'clock'],
  noite: ['night', 'time'],
  sol: ['sun', 'weather'],
  chuva: ['rain', 'weather'],
  // ── movimento / deslocamento ──
  andar: ['task go to coord', 'task go straight to coord', 'go to'],
  caminhar: ['task go to coord', 'walk'],
  correr: ['task go straight to coord', 'run'],
  ir: ['task go to coord', 'go to'],
  entrar: ['set ped into vehicle', 'into vehicle'],
  sair: ['set ped out of vehicle', 'exit vehicle'],
  teleportar: ['set entity coords', 'teleport'],
  // ── persistência ──
  salvar: ['save', 'persist', 'database'],
  carregar: ['load', 'fetch'],
  // ── UI / feedback ──
  notificacao: ['notification', 'notify'],
  aviso: ['notification', 'notify'],
  mensagem: ['message', 'notify'],
  texto: ['text', 'draw text'],
  mostrar: ['show', 'draw'],
  tela: ['screen', 'hud'],
  hud: ['hud'],
  marker: ['marker'],
  marcador: ['marker', 'blip'],
  blip: ['blip'],
  blips: ['blip', 'blips'],
  icone: ['icon', 'blip'],
  menu: ['menu'],
  barra: ['bar', 'progress'],
  progresso: ['progress', 'progressbar'],
  animacao: ['animation', 'anim'],
  // ── interação / alvo ──
  alvo: ['target', 'targeting'],
  target: ['target', 'targeting'],
  zona: ['zone', 'polyzone'],
  interagir: ['interact', 'target'],
  // ── emprego / permissão ──
  emprego: ['job', 'jobs'],
  trabalho: ['job', 'jobs'],
  servico: ['service', 'job'],
  cargo: ['grade', 'job grade'],
  permissao: ['permission', 'ace'],
  admin: ['admin', 'ace'],
  grupo: ['group', 'job'],
  chefe: ['boss', 'job'],
  // ── documentos / fases do projeto ──
  documento: ['document', 'id card'],
  documentos: ['document', 'id card'],
  identidade: ['identity', 'id card'],
  rg: ['rg', 'identity', 'id card'],
  cnh: ['driver license', 'licence', 'license'],
  carteira: ['license', 'card'],
  passaporte: ['passport'],
  foto: ['mugshot', 'photo'],
  // ── imóvel / garagem ──
  casa: ['house', 'property'],
  imovel: ['property', 'house'],
  garagem: ['garage', 'vehicle'],
  garagens: ['garage', 'garages'],
  aluguel: ['rent', 'rental'],
  chave: ['key', 'keys'],
  // ── telefone / comunicação ──
  telefone: ['phone', 'call'],
  celular: ['phone', 'mobile'],
  ligacao: ['call', 'phone call'],
  sms: ['message', 'sms'],
  // ── polícia ──
  policia: ['police', 'cop'],
  preso: ['jail', 'prison'],
  prisao: ['jail', 'prison'],
  cadeia: ['jail', 'prison'],
  prender: ['jail', 'arrest', 'cuff'],
  desarmar: ['remove all ped weapons', 'remove weapon', 'disarm'],
  bloquear: ['disable', 'block'],
  algema: ['handcuff', 'cuffed'],
  procurado: ['wanted'],
  mandado: ['warrant'],
  camera: ['camera'],
  // ── rede / script ──
  evento: ['event', 'trigger event', 'triggerevent'],
  eventos: ['event', 'events', 'triggerevent'],
  export: ['export', 'exports'],
  exportar: ['export', 'exports'],
  servidor: ['server'],
  cliente: ['client'],
  banco_de_dados: ['database', 'mysql'],
  tabela: ['table', 'database'],
  comando: ['command', 'register command'],
  permissao_: ['permission'],
  config: ['config', 'convar'],
  configuracao: ['config', 'convar'],
  recurso: ['resource'],
  script: ['script', 'resource'],
  erro: ['error', 'script error'],
  log: ['log', 'logs'],
};

// Formas que aparecem na fala mas não valem como conceito próprio:
// plural/sinônimo PT coloquial → chave do glossário.
const ALIASES = {
  carros: 'carro',
  motos: 'moto',
  casas: 'casa',
  armas_: 'armas',
  grana_: 'grana',
  dinheiros: 'dinheiro',
  notificacoes: 'notificacao',
  mensagens: 'mensagem',
  permissoes: 'permissao',
  empregos: 'emprego',
  trabalhos: 'trabalho',
  garagem_: 'garagem',
  telefones: 'telefone',
  documentos_: 'documentos',
  coordenadas_: 'coordenadas',
  bonecos: 'boneco',
  jogador_: 'jogador',
  posicoes: 'posicao',
  veiculos_: 'veiculos',
  distancias: 'distancia',
  animacoes: 'animacao',
  zonas: 'zona',
  blip_: 'blips',
  itens_: 'itens',
  valores: 'saldo',
  // flexões que aparecem na fala (o corpus é inglês; aqui só normalizamos PT)
  morre: 'morte',
  morreu: 'morte',
  morrer: 'morte',
  morrendo: 'morte',
  morrido: 'morte',
  morto: 'morte',
  anda: 'andar',
  andou: 'andar',
  andando: 'andar',
  caminha: 'caminhar',
  caminhando: 'caminhar',
  corre: 'correr',
  correndo: 'correr',
  entra: 'entrar',
  entrou: 'entrar',
  entrando: 'entrar',
  sai: 'sair',
  saiu: 'sair',
  salvando: 'salvar',
  salvou: 'salvar',
  prendeu: 'prender',
  prendendo: 'prender',
  desarma: 'desarmar',
  desarmado: 'desarmar',
  bloqueia: 'bloquear',
  bloqueado: 'bloquear',
  mostro: 'mostrar',
  mostra: 'mostrar',
  mostrar: 'mostrar',
};

// Frases de duas ou mais palavras: o token isolado engana ("banco" vira
// bank/account quando o cara quer "banco de dados"). Casadas ANTES dos
// tokens, e o texto casado é consumido — senão o token solto dispara de novo.
const PHRASES = [
  // mais específicas primeiro: a frase consome o texto, então ordem importa
  { re: /\bbanco de dados\b/, key: 'banco_de_dados', terms: ['database', 'mysql', 'table'] },
  { re: /\b(base de dados|base de dado)\b/, key: 'banco_de_dados', terms: ['database', 'mysql'] },
  { re: /\b(tirar|soltar|liberar) (o )?(jogador|ped|cara) d[ao] cadeia\b/, key: 'soltar_cadeia', terms: ['unjail', 'jail'] },
  { re: /\bdentro d[oa] (carro|veiculo|viatura)\b/, key: 'entrar_no_veiculo', terms: ['set ped into vehicle', 'into vehicle'] },
  { re: /\b(entrar|pular|colocar) (o (jogador|ped|cara) )?(no|dentro d[oa]) (carro|veiculo)\b/, key: 'entrar_no_veiculo', terms: ['set ped into vehicle', 'into vehicle'] },
  { re: /\b(notificacao|aviso|mensagem) (na|pra|para a|pro) tela\b/, key: 'notificacao_tela', terms: ['thefeed', 'notification'] },
  { re: /\bmostrar (uma )?(notificacao|mensagem|aviso)\b/, key: 'notificacao_tela', terms: ['thefeed', 'notification'] },
  { re: /\bandar (ate|para|pra)\b/, key: 'andar_ate', terms: ['task go to coord', 'task go straight to coord'] },
  { re: /\b(quando|se) (o )?(player|jogador|ped|cara) (morre|morreu|morrer|morrendo)\b/, key: 'morte_evento', terms: ['onplayerdied', 'deathevents', 'died'] },
  { re: /\b(bloquear|tirar|remover|desarmar) (a |as )?(arma|armas)\b/, key: 'desarmar', terms: ['remove all ped weapons', 'remove weapon'] },
  { re: /\b(d[ao]|na|para a|pra) cadeia\b/, key: 'cadeia', terms: ['jail', 'prison', 'unjail'] },
];

// Verbos genéricos ("get", "set", "add") aparecem em toda parte: exigir
// eles no AND mata a consulta. Contam só para o canal vetorial.
const SOFT = new Set([
  'pegar', 'obter', 'dar', 'definir', 'setar', 'mudar', 'adicionar', 'remover',
  'deletar', 'verificar', 'abrir', 'fechar', 'criar', 'usar', 'travar', 'congelar',
  'mostrar',
]);

const TERMS = new Map();
for (const [key, list] of Object.entries(CONCEPTS)) {
  for (const t of list) if (!TERMS.has(t)) TERMS.set(t, key);
}

const STOP = new Set([
  'a', 'o', 'as', 'os', 'um', 'uma', 'de', 'do', 'da', 'dos', 'das', 'em', 'no', 'na', 'nos', 'nas',
  'por', 'para', 'pra', 'com', 'sem', 'que', 'qual', 'quais', 'como', 'onde', 'quando', 'porque',
  'e', 'ou', 'mas', 'se', 'ja', 'nao', 'sim', 'ser', 'esta', 'estao', 'foi', 'era', 'tem',
  'ter', 'meu', 'minha', 'seu', 'sua', 'isso', 'este', 'esse', 'aquele', 'mais', 'menos', 'muito',
  'an', 'of', 'to', 'in', 'on', 'for', 'and', 'or', 'is', 'are', 'was', 'with', 'how',
  'what', 'when', 'where', 'why', 'do', 'does', 'it', 'this', 'that', 'from', 'by', 'at', 'be',
  'quero', 'queria', 'preciso', 'fazer', 'faz', 'usar', 'usa', 'tem', 'tipo',
]);

function normalize(q) {
  return String(q || '')
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '');
}

export function contentTokens(q) {
  return normalize(q)
    .split(/[^\p{L}\p{N}_]+/u)
    .filter((t) => t.length >= 3 && !STOP.has(t));
}

function conceptOf(token) {
  const t = token.replace(/s$/, '');
  const key = ALIASES[token] || ALIASES[t] || (CONCEPTS[token] ? token : CONCEPTS[t] ? t : null);
  if (!key) return null;
  return { key, terms: CONCEPTS[key] || [] };
}

/**
 * Grupos de conceito encontrados na consulta.
 * Frases (PHRASES) têm prioridade e consomem o texto casado; os tokens
 * restantes viram grupos soltos. Grupos sem termos são descartados.
 * @returns {Array<{key:string, pt:string, terms:string[]}>}
 */
export function conceptGroups(q) {
  const out = [];
  const seen = new Set();
  let rest = normalize(q);

  for (const p of PHRASES) {
    const m = rest.match(new RegExp(p.re.source));
    if (!m) continue;
    rest = rest.replace(new RegExp(p.re.source, 'g'), ' ');
    if (seen.has(p.key)) continue;
    seen.add(p.key);
    out.push({ key: p.key, pt: m[0].trim(), terms: p.terms, soft: false });
  }

  for (const token of rest.split(/[^\p{L}\p{N}_]+/u)) {
    if (token.length < 3 || STOP.has(token)) continue;
    const c = conceptOf(token);
    if (!c || !c.terms.length || seen.has(c.key)) continue;
    seen.add(c.key);
    out.push({ key: c.key, pt: token, terms: c.terms, soft: SOFT.has(c.key) || SOFT.has(token) });
  }
  return out;
}

/** Expressão FTS: grupos em AND, termos do grupo em OR. */
export function ftsExpandedExpr(q) {
  const all = conceptGroups(q);
  if (!all.length) return null;
  // âncoras (substantivos/identificadores) primeiro; verbos genéricos só se
  // não houver âncora nenhuma.
  const anchors = all.filter((g) => !g.soft);
  const groups = anchors.length ? anchors : all;
  return groups
    .map((g) => `(${g.terms.filter((t) => !t.includes(' ')).map((t) => `"${t}"`).join(' OR ') || `"${g.terms[0]}"`})`)
    .join(' AND ');
}

/** Texto livre para o canal vetorial (conceitos + termos originais). */
export function vectorExpandedText(q) {
  const groups = conceptGroups(q);
  const extra = groups.flatMap((g) => g.terms);
  if (!extra.length) return q;
  const base = contentTokens(q).join(' ');
  return `${base} ${extra.join(' ')}`;
}

/** Lista curta para transparência na resposta: ["coordenadas→coordinates", ...]. */
export function expansionNotes(q) {
  return conceptGroups(q).map((g) => `${g.pt}→${g.terms.slice(0, 2).join('/')}`);
}
