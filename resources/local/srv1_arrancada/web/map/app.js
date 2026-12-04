'use strict';

const M = {
  static: null,
  state: null,
  status: null,
  tab: 'map',
  page: {},
  search: {},
  carGroup: 'all',
  carClass: 'all',
  modalSave: null,
  thumbs: {},
  propsView: 'grid',
};

const PAGE = 60;
const PROP_PAGE = 24;
const CAR_PAGE = 40;
let thumbToken = 0;

const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => Array.from(root.querySelectorAll(selector));

function esc(value) {
  return String(value == null ? '' : value).replace(/[&<>"']/g, (char) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  }[char]));
}

const fmt = (value) => Number(value == null ? 0 : value).toFixed(2);

async function api(name, body) {
  try {
    const response = await fetch(`https://srv1_arrancada/racewars:${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body || {}),
    });
    return await response.json();
  } catch (error) {
    return { ok: false, msg: 'Falha de comunicacao com o client.' };
  }
}

let toastTimer = null;
function toast(message, ok = true) {
  const element = $('#toast');
  element.textContent = message;
  element.className = `toast ${ok ? 'ok' : 'bad'}`;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { element.className = 'toast hidden'; }, 2600);
}

async function mutate(mutation) {
  const result = await api('mutate', { mutation });
  if (!result || !result.ok) {
    toast((result && result.msg) || 'Erro ao salvar.', false);
    return false;
  }
  if (result.state) M.state = result.state;
  render();
  toast('Salvo.', true);
  return true;
}

function closePanel() {
  thumbToken++;
  $('#app').classList.add('hidden');
  $('#toast').className = 'toast hidden';
  closeModal();
  api('close');
}

function openPanel(data) {
  M.static = data.static;
  M.state = data.state;
  $('#app').classList.remove('hidden');
  render();
}

window.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.action === 'open') {
    openPanel(data);
  } else if (data.action === 'state') {
    M.state = data.state;
    if (!$('#app').classList.contains('hidden')) render();
  } else if (data.action === 'status') {
    M.status = data.status;
    updateStatus();
  } else if (data.action === 'close') {
    thumbToken++;
    $('#app').classList.add('hidden');
    closeModal();
  }
});

function titles() {
  return {
    map: ['Mapa', 'RaceWars — LSIA · streaming, preload e ajustes'],
    props: ['Props', 'Todos os objetos do mapa, com posição e edição'],
    peds: ['NPCs', 'Peds do Map Editor e NPCs adicionados'],
    vehicles: ['Carros do show', 'Veículos estáticos do car show'],
    texts: ['Textos 3D', 'Rótulos flutuantes do evento'],
    blips: ['Blips', 'Pontos no mapa e na minimapa'],
    cars: ['Carros permitidos', 'Muscle + potentes homologados para a arrancada'],
  };
}

function render() {
  if (!M.static || !M.state) return;

  const [title, subtitle] = titles()[M.tab] || titles().map;
  $('#title').textContent = title;
  $('#subtitle').textContent = subtitle;
  $$('#nav button').forEach((button) => {
    button.classList.toggle('active', button.dataset.tab === M.tab);
  });

  const views = {
    map: renderMap,
    props: () => renderEntities('props'),
    peds: () => renderEntities('peds'),
    vehicles: () => renderEntities('vehicles'),
    texts: renderTexts,
    blips: renderBlips,
    cars: renderCars,
  };
  $('#view').innerHTML = views[M.tab] ? views[M.tab]() : '';
  updateStatus();
  if (M.tab === 'props') loadThumbsForVisible();
}

function updateStatus() {
  if (!M.static || !M.state) return;
  const counts = M.static.counts;
  const status = M.status || {};

  $('#status').textContent = [
    `props ${status.props ?? 0}/${status.totalProps ?? counts.props}`,
    `peds ${status.peds ?? 0}/${status.totalPeds ?? counts.peds}`,
    `carros ${status.vehicles ?? 0}/${status.totalVehicles ?? counts.vehicles}`,
    status.preload ? 'preload ON' : null,
  ].filter(Boolean).join(' · ');

  $('#side-counts').innerHTML =
    `${counts.props} props · ${counts.peds} NPCs · ${counts.vehicles} veículos<br>` +
    `${counts.cars} permitidos (${counts.muscle} muscle + ${counts.powerful} potentes)`;

  $('#nav-props').textContent = counts.props;
  $('#nav-peds').textContent = counts.peds;
  $('#nav-vehicles').textContent = counts.vehicles;
  $('#nav-texts').textContent = (M.state.texts || []).length;
  $('#nav-blips').textContent = (M.state.blips || []).length;
  $('#nav-cars').textContent = counts.cars;

  const loaded = {
    'load-props': status.props,
    'load-peds': status.peds,
    'load-vehicles': status.vehicles,
  };
  Object.entries(loaded).forEach(([id, value]) => {
    const element = document.getElementById(id);
    if (element && value != null) element.textContent = value;
  });

  const preload = document.getElementById('btn-preload');
  if (preload) preload.textContent = status.preload ? 'Desligar preload' : 'Precarregar tudo';
}

/* ------------------------------------------------------------------ mapa */

function renderMap() {
  const counts = M.static.counts;
  const settings = M.state.settings || {};
  const totalEntities = counts.props + counts.peds + counts.vehicles;

  const sw = (key, label) => `
    <label class="switch">
      <span>${label}</span>
      <input type="checkbox" data-setting="${key}" ${settings[key] !== false ? 'checked' : ''}>
    </label>`;

  return `
    <div class="cards">
      <div class="card accent">
        <div class="big"><span id="load-props">0</span><span class="muted"> / ${counts.props}</span></div>
        <div class="sub">props carregados</div>
      </div>
      <div class="card">
        <div class="big"><span id="load-peds">0</span><span class="muted"> / ${counts.peds}</span></div>
        <div class="sub">NPCs carregados</div>
      </div>
      <div class="card">
        <div class="big"><span id="load-vehicles">0</span><span class="muted"> / ${counts.vehicles}</span></div>
        <div class="sub">carros do show</div>
      </div>
      <div class="card">
        <div class="big">${counts.cars}</div>
        <div class="sub">carros permitidos · ${counts.muscle} muscle</div>
      </div>
    </div>

    <div class="grid2">
      <section class="card">
        <h3>Streaming</h3>
        ${sw('enabled', 'Mapa ativo')}
        ${sw('spawnProps', 'Props')}
        ${sw('spawnPeds', 'NPCs')}
        ${sw('spawnVehicles', 'Carros do show')}
        <div class="divider"></div>
        <div class="row"><label>Raio de spawn (m)</label><input id="set-stream" type="number" min="100" max="1500" step="10" value="${settings.streamRadius ?? 400}"></div>
        <div class="row"><label>Raio de descarga (m)</label><input id="set-unload" type="number" min="120" max="2000" step="10" value="${settings.unloadRadius ?? 460}"></div>
        <div class="row"><label>Entidades por tick</label><input id="set-budget" type="number" min="1" max="100" step="1" value="${settings.spawnBudget ?? 25}"></div>
        <div style="margin-top:12px"><button class="btn primary" data-act="settings-apply">Aplicar ajustes</button></div>
      </section>

      <section class="card">
        <h3>Ações rápidas</h3>
        <button class="btn" id="btn-preload" data-act="preload" style="width:100%;margin-bottom:8px">Precarregar tudo</button>
        <button class="btn" data-act="tp-center" style="width:100%;margin-bottom:8px">Teleportar para o centro</button>
        <button class="btn danger" data-act="reset" style="width:100%">Resetar estado do painel</button>
        <p class="hint">Preload cria as ${totalEntities} entidades de uma vez para conferir o mapa. Isso pode custar alguns segundos de FPS; desligue depois.</p>
      </section>
    </div>

    <section class="card">
      <h3>Como este mapa funciona</h3>
      <p class="hint">
        O arquivo original é um XML do Map Editor, não um <code>.ymap</code>. O resource converte os
        ${counts.props} props, ${counts.peds} peds e ${counts.vehicles} veículos em entidades locais,
        criadas por proximidade (raio de ${settings.streamRadius ?? 400} m). Assim o mapa não depende
        de conversão binária e os NPCs e carros do show também aparecem. O estado editado no painel
        fica em <code>data/state.json</code> e é aplicado em todos os clientes.
      </p>
    </section>`;
}

/* ------------------------------------------------------------- entidades */

function collectRows(kind) {
  const bucket = M.state[kind] || {};
  const overrides = bucket.overrides || {};
  const removed = bucket.removed || {};
  const rows = [];
  const base = M.static[kind] || [];

  for (const entry of base) {
    const id = entry[0];
    const override = overrides[id] || {};
    rows.push({
      scope: 'map',
      id,
      uid: (kind === 'peds' ? 'n' : kind === 'vehicles' ? 'v' : 'p') + id,
      model: override.model ?? entry[1],
      x: override.x ?? entry[2],
      y: override.y ?? entry[3],
      z: override.z ?? entry[4],
      heading: override.heading ?? (kind === 'peds' ? entry[5] : kind === 'vehicles' ? entry[5] : 0),
      scenario: kind === 'peds' ? (override.scenario ?? entry[6] ?? '') : '',
      removed: !!removed[id],
      edited: Object.keys(override).length > 0,
    });
  }

  const prefix = kind === 'peds' ? 'na' : kind === 'vehicles' ? 'va' : 'pa';
  (bucket.added || []).forEach((entry, index) => {
    rows.push({
      scope: 'added',
      id: index + 1,
      uid: prefix + (index + 1),
      model: entry.model,
      x: entry.x,
      y: entry.y,
      z: entry.z,
      heading: entry.heading ?? 0,
      scenario: entry.scenario ?? '',
      removed: false,
      edited: true,
    });
  });

  return rows;
}

function renderPropsGrid(rows, page, pages, slice) {
  const cards = slice.map((row) => {
    const status = row.scope === 'added'
      ? '<span class="badge orange">adicionado</span>'
      : row.removed
        ? '<span class="badge red">removido</span>'
        : row.edited
          ? '<span class="badge">editado</span>'
          : '<span class="badge green">mapa</span>';

    return `
      <article class="prop-card ${row.removed ? 'off' : ''}">
        <div class="prop-thumb">
          <img data-thumb="${esc(row.model)}" alt="">
          <span>${esc(row.model.slice(0, 3).toUpperCase())}</span>
        </div>
        <div class="prop-card-body">
          <div class="prop-model"><code>${esc(row.model)}</code></div>
          <div class="prop-meta">${row.scope === 'added' ? '+' : '#'}${row.id} · ${fmt(row.x)}, ${fmt(row.y)}, ${fmt(row.z)}</div>
          <div class="prop-badges">${status}</div>
          <div class="prop-actions">
            <button class="btn sm" data-act="tp" data-x="${row.x}" data-y="${row.y}" data-z="${row.z}">TP</button>
            <button class="btn sm" data-act="highlight" data-kind="props" data-uid="${row.uid}">Ver</button>
            <button class="btn sm" data-act="duplicate" data-model="${esc(row.model)}">Duplicar</button>
            <button class="btn sm" data-act="edit" data-kind="props" data-scope="${row.scope}" data-id="${row.id}">Editar</button>
            ${row.scope === 'added'
              ? `<button class="btn sm danger" data-act="delete" data-kind="props" data-id="${row.id}">Excluir</button>`
              : row.removed
                ? `<button class="btn sm" data-act="restore" data-kind="props" data-id="${row.id}">Restaurar</button>`
                : `<button class="btn sm danger" data-act="remove" data-kind="props" data-id="${row.id}">Remover</button>`}
          </div>
        </div>
      </article>`;
  }).join('');

  return `
    <div class="toolbar">
      <input id="ent-search" data-kind="props" type="search" placeholder="Buscar modelo, ID ou coordenada (Enter)" value="${esc(M.search.props || '')}">
      <button class="btn primary" data-act="add" data-kind="props">+ Adicionar prop</button>
      <div class="view-toggle">
        <button data-act="props-view" data-view="grid" class="${M.propsView === 'grid' ? 'active' : ''}">Galeria</button>
        <button data-act="props-view" data-view="table" class="${M.propsView === 'table' ? 'active' : ''}">Lista</button>
      </div>
      <span class="muted">${rows.length} itens · Duplicar = cópia móvel</span>
    </div>
    ${rows.length
      ? `<div class="prop-grid">${cards}</div>`
      : '<div class="empty">Nada encontrado.</div>'}
    <div class="pager">
      <span>${rows.length} itens · página ${page}/${pages}</span>
      <button class="btn sm" data-act="page" data-kind="props" data-dir="-1" ${page <= 1 ? 'disabled' : ''}>‹</button>
      <button class="btn sm" data-act="page" data-kind="props" data-dir="1" ${page >= pages ? 'disabled' : ''}>›</button>
    </div>`;
}

function renderEntities(kind) {
  const meta = {
    props: { label: 'prop', add: 'Adicionar prop' },
    peds: { label: 'NPC', add: 'Adicionar NPC' },
    vehicles: { label: 'carro', add: 'Adicionar carro' },
  }[kind];

  let rows = collectRows(kind);
  const query = (M.search[kind] || '').trim().toLowerCase();
  if (query) {
    rows = rows.filter((row) => (
      `${row.id} ${row.model} ${row.scenario} ${row.x} ${row.y} ${row.z}`.toLowerCase().includes(query)
    ));
  }

  const pageSize = kind === 'props' && M.propsView === 'grid' ? PROP_PAGE : PAGE;
  const pages = Math.max(1, Math.ceil(rows.length / pageSize));
  const page = Math.min(Math.max(1, M.page[kind] || 1), pages);
  const slice = rows.slice((page - 1) * pageSize, page * pageSize);

  if (kind === 'props' && M.propsView === 'grid') {
    return renderPropsGrid(rows, page, pages, slice);
  }

  const body = slice.map((row) => {
    const status = row.scope === 'added'
      ? '<span class="badge orange">adicionado</span>'
      : row.removed
        ? '<span class="badge red">removido</span>'
        : row.edited
          ? '<span class="badge">editado</span>'
          : '<span class="badge green">mapa</span>';

    const cells = [
      `<td>${row.scope === 'added' ? '+' + row.id : row.id}</td>`,
      `<td><code>${esc(row.model)}</code></td>`,
    ];
    if (kind === 'props') {
      cells.push(`<td class="thumb"><div class="thumb-box"><img data-thumb="${esc(row.model)}" alt=""><span>${esc(row.model.slice(0, 3).toUpperCase())}</span></div></td>`);
    }
    if (kind === 'peds') cells.push(`<td>${esc(row.scenario || '—')}</td>`);
    cells.push(`<td>${fmt(row.x)}</td><td>${fmt(row.y)}</td><td>${fmt(row.z)}</td>`);
    if (kind !== 'props') cells.push(`<td>${fmt(row.heading)}°</td>`);
    cells.push(`<td>${status}</td>`);
    cells.push(`<td><div class="actions">
      <button class="btn sm" data-act="tp" data-x="${row.x}" data-y="${row.y}" data-z="${row.z}">TP</button>
      <button class="btn sm" data-act="highlight" data-kind="${kind}" data-uid="${row.uid}">Ver</button>
      ${kind === 'props' ? `<button class="btn sm" data-act="duplicate" data-model="${esc(row.model)}">Duplicar</button>` : ''}
      <button class="btn sm" data-act="edit" data-kind="${kind}" data-scope="${row.scope}" data-id="${row.id}">Editar</button>
      ${row.scope === 'added'
        ? `<button class="btn sm danger" data-act="delete" data-kind="${kind}" data-id="${row.id}">Excluir</button>`
        : row.removed
          ? `<button class="btn sm" data-act="restore" data-kind="${kind}" data-id="${row.id}">Restaurar</button>`
          : `<button class="btn sm danger" data-act="remove" data-kind="${kind}" data-id="${row.id}">Remover</button>`}
    </div></td>`);

    return `<tr class="${row.removed ? 'off' : ''}">${cells.join('')}</tr>`;
  }).join('');

  const head = [
    '<th>#</th><th>Modelo</th>',
    kind === 'props' ? '<th>Imagem</th>' : '',
    kind === 'peds' ? '<th>Cenário</th>' : '',
    '<th>X</th><th>Y</th><th>Z</th>',
    kind !== 'props' ? '<th>Heading</th>' : '',
    '<th>Status</th><th>Ações</th>',
  ].join('');

  return `
    <div class="toolbar">
      <input id="ent-search" data-kind="${kind}" type="search" placeholder="Buscar modelo, ID ou coordenada (Enter)" value="${esc(M.search[kind] || '')}">
      <button class="btn primary" data-act="add" data-kind="${kind}">+ ${meta.add}</button>
      ${kind === 'props' ? '<span class="muted">Duplicar = copia movel; mire e confirme com Enter.</span>' : ''}
      <span class="muted">${rows.length} itens</span>
    </div>
    <div class="table-wrap">
      ${rows.length ? `<table class="table"><thead><tr>${head}</tr></thead><tbody>${body}</tbody></table>` : '<div class="empty">Nada encontrado.</div>'}
    </div>
    <div class="pager">
      <span>${rows.length} itens · página ${page}/${pages}</span>
      <button class="btn sm" data-act="page" data-kind="${kind}" data-dir="-1" ${page <= 1 ? 'disabled' : ''}>‹</button>
      <button class="btn sm" data-act="page" data-kind="${kind}" data-dir="1" ${page >= pages ? 'disabled' : ''}>›</button>
    </div>`;
}

function applyThumb(model) {
  const data = M.thumbs[model];
  document.querySelectorAll(`img[data-thumb="${model}"]`).forEach((img) => {
    if (data) {
      img.onerror = () => {
        img.removeAttribute('src');
        img.classList.add('off');
      };
      img.src = data;
      img.classList.remove('off');
    } else {
      img.removeAttribute('src');
      img.classList.add('off');
    }
  });
}

async function loadThumbsForVisible() {
  const token = ++thumbToken;
  const models = [...new Set(Array.from(document.querySelectorAll('img[data-thumb]')).map((img) => img.dataset.thumb))];

  for (const model of models) {
    if (token !== thumbToken) return;
    if (Object.prototype.hasOwnProperty.call(M.thumbs, model)) {
      applyThumb(model);
      continue;
    }

    const result = await api('thumb', { model });
    if (token !== thumbToken) return;
    M.thumbs[model] = result && result.ok && result.data ? result.data : '';
    applyThumb(model);
  }
}

/* --------------------------------------------------------------- textos */

function renderTexts() {
  const rows = M.state.texts || [];
  const body = rows.map((entry) => `
    <tr>
      <td>${esc(entry.text)}</td>
      <td>${fmt(entry.x)}, ${fmt(entry.y)}, ${fmt(entry.z)}</td>
      <td>${fmt(entry.range)} m</td>
      <td>${fmt(entry.size)}</td>
      <td><span class="badge" style="background:rgb(${entry.r},${entry.g},${entry.b});color:#081018;border-color:transparent">cor</span></td>
      <td>${entry.enabled !== false ? '<span class="badge green">ativo</span>' : '<span class="badge red">off</span>'}</td>
      <td><div class="actions">
        <button class="btn sm" data-act="text-edit" data-id="${entry.id}">Editar</button>
        <button class="btn sm" data-act="text-toggle" data-id="${entry.id}">${entry.enabled !== false ? 'Desligar' : 'Ligar'}</button>
        <button class="btn sm danger" data-act="text-del" data-id="${entry.id}">Excluir</button>
      </div></td>
    </tr>`).join('');

  return `
    <div class="toolbar">
      <button class="btn primary" data-act="text-add">+ Novo texto 3D</button>
      <span class="muted">${rows.length} textos · desenhados por proximidade</span>
    </div>
    <div class="table-wrap">
      ${rows.length ? `<table class="table"><thead><tr>
        <th>Texto</th><th>Posição</th><th>Alcance</th><th>Tam.</th><th>Cor</th><th>Status</th><th>Ações</th>
      </tr></thead><tbody>${body}</tbody></table>` : '<div class="empty">Nenhum texto. Use o botão acima para criar na sua posição.</div>'}
    </div>`;
}

/* ---------------------------------------------------------------- blips */

function renderBlips() {
  const rows = M.state.blips || [];
  const body = rows.map((entry) => `
    <tr>
      <td><code>${esc(entry.label)}</code></td>
      <td>${fmt(entry.x)}, ${fmt(entry.y)}, ${fmt(entry.z)}</td>
      <td>${entry.sprite}</td>
      <td>${entry.color}</td>
      <td>${fmt(entry.scale)}</td>
      <td>${entry.enabled !== false ? '<span class="badge green">ativo</span>' : '<span class="badge red">off</span>'}</td>
      <td><div class="actions">
        <button class="btn sm" data-act="blip-edit" data-id="${entry.id}">Editar</button>
        <button class="btn sm" data-act="blip-toggle" data-id="${entry.id}">${entry.enabled !== false ? 'Desligar' : 'Ligar'}</button>
        <button class="btn sm danger" data-act="blip-del" data-id="${entry.id}">Excluir</button>
      </div></td>
    </tr>`).join('');

  return `
    <div class="toolbar">
      <button class="btn primary" data-act="blip-add">+ Novo blip</button>
      <span class="muted">${rows.length} blips · sprite/color do GTA</span>
    </div>
    <div class="table-wrap">
      ${rows.length ? `<table class="table"><thead><tr>
        <th>Label</th><th>Posição</th><th>Sprite</th><th>Cor</th><th>Escala</th><th>Status</th><th>Ações</th>
      </tr></thead><tbody>${body}</tbody></table>` : '<div class="empty">Nenhum blip. Crie um na sua posição.</div>'}
    </div>`;
}

/* ---------------------------------------------------------------- carros */

function renderCars() {
  let rows = M.static.cars || [];
  if (M.carGroup !== 'all') rows = rows.filter((car) => car.group === M.carGroup);
  if (M.carClass !== 'all') rows = rows.filter((car) => car.class === M.carClass);
  const query = (M.search.cars || '').trim().toLowerCase();
  if (query) {
    rows = rows.filter((car) => `${car.model} ${car.label}`.toLowerCase().includes(query));
  }

  const pages = Math.max(1, Math.ceil(rows.length / CAR_PAGE));
  const page = Math.min(Math.max(1, M.page.cars || 1), pages);
  const slice = rows.slice((page - 1) * CAR_PAGE, page * CAR_PAGE);

  const body = slice.map((car) => `
    <tr>
      <td><code>${esc(car.model)}</code></td>
      <td>${esc(car.label)}</td>
      <td><span class="badge ${car.group === 'muscle' ? 'orange' : ''}">${car.group}</span></td>
      <td>${car.class}</td>
      <td>${car.power}</td>
      <td>${car.weight}</td>
      <td>${car.drive}</td>
      <td><button class="btn sm primary" data-act="car-spawn" data-model="${esc(car.model)}">Spawnar</button></td>
    </tr>`).join('');

  return `
    <div class="toolbar">
      <input id="car-search" type="search" placeholder="Buscar modelo ou nome (Enter)" value="${esc(M.search.cars || '')}">
      <select data-car-group>
        <option value="all" ${M.carGroup === 'all' ? 'selected' : ''}>Todos os grupos</option>
        <option value="muscle" ${M.carGroup === 'muscle' ? 'selected' : ''}>Muscle (${M.static.counts.muscle})</option>
        <option value="potente" ${M.carGroup === 'potente' ? 'selected' : ''}>Potentes (${M.static.counts.powerful})</option>
      </select>
      <select data-car-class>
        <option value="all" ${M.carClass === 'all' ? 'selected' : ''}>Street + Pro</option>
        <option value="street" ${M.carClass === 'street' ? 'selected' : ''}>Street</option>
        <option value="pro" ${M.carClass === 'pro' ? 'selected' : ''}>Pro</option>
      </select>
      <span class="muted">${rows.length} carros</span>
    </div>
    <div class="table-wrap">
      <table class="table"><thead><tr>
        <th>Modelo</th><th>Nome</th><th>Grupo</th><th>Classe</th><th>HP est.</th><th>Peso</th><th>Tração</th><th></th>
      </tr></thead><tbody>${body}</tbody></table>
    </div>
    <div class="pager">
      <span>${rows.length} carros · página ${page}/${pages}</span>
      <button class="btn sm" data-act="page" data-kind="cars" data-dir="-1" ${page <= 1 ? 'disabled' : ''}>‹</button>
      <button class="btn sm" data-act="page" data-kind="cars" data-dir="1" ${page >= pages ? 'disabled' : ''}>›</button>
    </div>`;
}

/* ----------------------------------------------------------------- modal */

function closeModal() {
  $('#modal').classList.add('hidden');
  M.modalSave = null;
}

function setField(key, value) {
  const input = $(`#modal-body [data-field="${key}"]`);
  if (input) input.value = value;
}

function openModal(title, fields, onSave, options = {}) {
  M.modalSave = onSave;
  $('#modal-title').textContent = title;
  $('#modal-body').innerHTML = fields.map((field) => `
    <div class="field">
      <label>${esc(field.label)}</label>
      <input data-field="${field.key}" type="${field.type || 'text'}"
        ${field.step ? `step="${field.step}"` : ''} value="${esc(field.value ?? '')}">
    </div>`).join('') + (options.note ? `<p class="hint">${esc(options.note)}</p>` : '');

  $('#modal-foot').innerHTML = `
    <button id="modal-cancel" class="btn ghost">Cancelar</button>
    ${options.here ? '<button id="modal-here" class="btn">Usar minha posição</button>' : ''}
    <button id="modal-save" class="btn primary">${options.saveLabel || 'Salvar'}</button>`;

  $('#modal').classList.remove('hidden');

  const cancel = $('#modal-cancel');
  if (cancel) cancel.onclick = closeModal;

  const here = $('#modal-here');
  if (here) {
    here.onclick = async () => {
      const position = await api('here');
      if (!position || !position.ok) return toast('Nao foi possivel ler sua posicao.', false);
      setField('x', fmt(position.x));
      setField('y', fmt(position.y));
      setField('z', fmt(position.z));
      setField('heading', fmt(position.heading));
    };
  }

  $('#modal-save').onclick = async () => {
    const data = {};
    $$('#modal-body [data-field]').forEach((input) => { data[input.dataset.field] = input.value; });
    const ok = await M.modalSave(data);
    if (ok) closeModal();
  };
}

function confirmAction(message, action) {
  openModal('Confirmar', [], async () => action(), { note: message, saveLabel: 'Confirmar' });
}

async function openEntityModal(kind, scope, id) {
  const row = collectRows(kind).find((entry) => entry.scope === scope && entry.id === id);
  if (!row) return toast('Item nao encontrado.', false);

  const fields = [
    { key: 'model', label: 'Modelo', value: row.model },
    { key: 'x', label: 'X', type: 'number', step: '0.01', value: row.x },
    { key: 'y', label: 'Y', type: 'number', step: '0.01', value: row.y },
    { key: 'z', label: 'Z', type: 'number', step: '0.01', value: row.z },
  ];
  if (kind === 'peds') {
    fields.push({ key: 'heading', label: 'Heading', type: 'number', step: '0.1', value: row.heading });
    fields.push({ key: 'scenario', label: 'Cenario (ex.: WORLD_HUMAN_SMOKING)', value: row.scenario });
  } else if (kind === 'vehicles') {
    fields.push({ key: 'heading', label: 'Heading', type: 'number', step: '0.1', value: row.heading });
  }

  openModal(`Editar ${kind} #${scope === 'added' ? '+' : ''}${id}`, fields, async (data) => {
    const patch = { model: data.model, x: Number(data.x), y: Number(data.y), z: Number(data.z) };
    if (kind === 'peds') {
      patch.heading = Number(data.heading);
      patch.scenario = data.scenario;
    } else if (kind === 'vehicles') {
      patch.heading = Number(data.heading);
    }
    return mutate({ action: 'edit', kind, scope, id, patch });
  }, { here: true });
}

async function openAddModal(kind) {
  const fields = [{ key: 'model', label: 'Modelo (spawn name)', value: '' }];
  if (kind === 'peds') fields.push({ key: 'scenario', label: 'Cenario (opcional)', value: '' });

  openModal(`Adicionar ${kind}`, fields, async (data) => {
    if (!data.model) {
      toast('Informe o modelo.', false);
      return false;
    }

    if (kind === 'props') {
      const result = await api('placeProp', { model: data.model });
      if (!result || !result.ok) {
        toast((result && result.msg) || 'Falha ao iniciar a colocacao.', false);
        return false;
      }
      return true;
    }

    const position = await api('here');
    if (!position || !position.ok) {
      toast('Nao foi possivel ler sua posicao.', false);
      return false;
    }
    const payload = {
      model: data.model,
      x: position.x,
      y: position.y,
      z: position.z,
      heading: position.heading,
    };
    if (kind === 'peds') payload.scenario = data.scenario || '';
    return mutate({ action: 'add', kind, data: payload });
  }, { note: kind === 'props'
    ? 'O prop entra em modo colocacao: mire no lugar, gire com Q/E e confirme com Enter.'
    : 'O item sera criado na sua posicao atual, com o seu heading.' });
}

/* ------------------------------------------------------------ textos/blips */

function hexToRgb(hex) {
  const clean = String(hex || '#ff8c28').replace('#', '');
  const value = parseInt(clean.length === 3 ? clean.split('').map((c) => c + c).join('') : clean, 16);
  return { r: (value >> 16) & 255, g: (value >> 8) & 255, b: value & 255 };
}

function rgbToHex(r, g, b) {
  return `#${[r, g, b].map((value) => Number(value || 0).toString(16).padStart(2, '0')).join('')}`;
}

async function openTextModal(entry) {
  const fields = [
    { key: 'text', label: 'Texto', value: entry ? entry.text : 'RACEWARS' },
    { key: 'range', label: 'Alcance (m)', type: 'number', step: '1', value: entry ? entry.range : 50 },
    { key: 'size', label: 'Tamanho', type: 'number', step: '0.05', value: entry ? entry.size : 0.55 },
    { key: 'color', label: 'Cor', type: 'color', value: rgbToHex(entry ? entry.r : 255, entry ? entry.g : 140, entry ? entry.b : 40) },
  ];
  if (entry) {
    fields.push({ key: 'x', label: 'X', type: 'number', step: '0.01', value: entry.x });
    fields.push({ key: 'y', label: 'Y', type: 'number', step: '0.01', value: entry.y });
    fields.push({ key: 'z', label: 'Z', type: 'number', step: '0.01', value: entry.z });
  }

  const onSave = async (data) => {
    const rgb = hexToRgb(data.color);
    const patch = {
      text: data.text,
      range: Number(data.range),
      size: Number(data.size),
      r: rgb.r, g: rgb.g, b: rgb.b, a: 255,
    };
    if (entry) {
      patch.x = Number(data.x);
      patch.y = Number(data.y);
      patch.z = Number(data.z);
      return mutate({ action: 'text.update', id: entry.id, patch });
    }
    const position = await api('here');
    if (!position || !position.ok) return false;
    return mutate({
      action: 'text.add',
      data: { ...patch, x: position.x, y: position.y, z: position.z + 2.0, enabled: true },
    });
  };

  openModal(entry ? 'Editar texto 3D' : 'Novo texto 3D', fields, onSave,
    entry ? { here: true } : { note: 'O texto sera criado na sua posicao, 2 m acima.' });
}

async function openBlipModal(entry) {
  const fields = [
    { key: 'label', label: 'Label', value: entry ? entry.label : 'RaceWars' },
    { key: 'sprite', label: 'Sprite', type: 'number', step: '1', value: entry ? entry.sprite : 315 },
    { key: 'color', label: 'Cor (0-90)', type: 'number', step: '1', value: entry ? entry.color : 1 },
    { key: 'scale', label: 'Escala', type: 'number', step: '0.05', value: entry ? entry.scale : 0.9 },
  ];
  if (entry) {
    fields.push({ key: 'x', label: 'X', type: 'number', step: '0.01', value: entry.x });
    fields.push({ key: 'y', label: 'Y', type: 'number', step: '0.01', value: entry.y });
    fields.push({ key: 'z', label: 'Z', type: 'number', step: '0.01', value: entry.z });
  }

  const onSave = async (data) => {
    const patch = {
      label: data.label,
      sprite: Number(data.sprite),
      color: Number(data.color),
      scale: Number(data.scale),
    };
    if (entry) {
      patch.x = Number(data.x);
      patch.y = Number(data.y);
      patch.z = Number(data.z);
      return mutate({ action: 'blip.update', id: entry.id, patch });
    }
    const position = await api('here');
    if (!position || !position.ok) return false;
    return mutate({
      action: 'blip.add',
      data: { ...patch, x: position.x, y: position.y, z: position.z, enabled: true },
    });
  };

  openModal(entry ? 'Editar blip' : 'Novo blip', fields, onSave,
    entry ? { here: true } : { note: 'O blip sera criado na sua posicao.' });
}

/* ------------------------------------------------------------------ ações */

async function handleAction(button) {
  const act = button.dataset.act;

  if (act === 'tp') {
    await api('teleport', { x: Number(button.dataset.x), y: Number(button.dataset.y), z: Number(button.dataset.z) });
    toast('Teleportado.', true);
  } else if (act === 'highlight') {
    const result = await api('highlight', { kind: button.dataset.kind, uid: button.dataset.uid });
    toast(result.ok ? 'Destaque por 15s.' : 'Item nao encontrado.', result.ok);
  } else if (act === 'duplicate') {
    const result = await api('placeProp', { model: button.dataset.model });
    if (!result || !result.ok) toast((result && result.msg) || 'Falha ao duplicar.', false);
  } else if (act === 'props-view') {
    M.propsView = button.dataset.view;
    M.page.props = 1;
    render();
  } else if (act === 'edit') {
    openEntityModal(button.dataset.kind, button.dataset.scope, Number(button.dataset.id));
  } else if (act === 'remove') {
    await mutate({ action: 'edit', kind: button.dataset.kind, scope: button.dataset.scope, id: Number(button.dataset.id), patch: { removed: true } });
  } else if (act === 'restore') {
    await mutate({ action: 'edit', kind: button.dataset.kind, scope: button.dataset.scope, id: Number(button.dataset.id), patch: { removed: false } });
  } else if (act === 'delete') {
    confirmAction('Excluir este item adicionado?', async () => {
      return mutate({ action: 'delete', kind: button.dataset.kind, id: Number(button.dataset.id) });
    });
  } else if (act === 'add') {
    openAddModal(button.dataset.kind);
  } else if (act === 'page') {
    const kind = button.dataset.kind;
    M.page[kind] = Math.max(1, (M.page[kind] || 1) + Number(button.dataset.dir));
    render();
  } else if (act === 'preload') {
    const on = !(M.status && M.status.preload);
    const result = await api('preload', { on });
    if (result.ok) {
      if (M.status) M.status.preload = result.preload;
      updateStatus();
      toast(result.preload ? 'Precarregando o mapa inteiro...' : 'Preload desligado.', true);
    }
  } else if (act === 'tp-center') {
    const center = M.static.venue.center;
    await api('teleport', { x: center.x, y: center.y, z: center.z });
    toast('Teleportado para o centro.', true);
  } else if (act === 'reset') {
    confirmAction('Resetar blips, textos, overrides e itens adicionados para o padrao?', async () => {
      await mutate({ action: 'reset' });
      M.tab = 'map';
      render();
      return true;
    });
  } else if (act === 'settings-apply') {
    await mutate({
      action: 'settings',
      patch: {
        streamRadius: Number($('#set-stream').value),
        unloadRadius: Number($('#set-unload').value),
        spawnBudget: Number($('#set-budget').value),
      },
    });
  } else if (act === 'text-add') {
    openTextModal(null);
  } else if (act === 'text-edit') {
    const entry = (M.state.texts || []).find((item) => item.id === Number(button.dataset.id));
    if (entry) openTextModal(entry);
  } else if (act === 'text-toggle') {
    const entry = (M.state.texts || []).find((item) => item.id === Number(button.dataset.id));
    if (entry) await mutate({ action: 'text.update', id: entry.id, patch: { enabled: entry.enabled === false } });
  } else if (act === 'text-del') {
    confirmAction('Excluir este texto?', async () => {
      return mutate({ action: 'text.remove', id: Number(button.dataset.id) });
    });
  } else if (act === 'blip-add') {
    openBlipModal(null);
  } else if (act === 'blip-edit') {
    const entry = (M.state.blips || []).find((item) => item.id === Number(button.dataset.id));
    if (entry) openBlipModal(entry);
  } else if (act === 'blip-toggle') {
    const entry = (M.state.blips || []).find((item) => item.id === Number(button.dataset.id));
    if (entry) await mutate({ action: 'blip.update', id: entry.id, patch: { enabled: entry.enabled === false } });
  } else if (act === 'blip-del') {
    confirmAction('Excluir este blip?', async () => {
      return mutate({ action: 'blip.remove', id: Number(button.dataset.id) });
    });
  } else if (act === 'car-spawn') {
    const result = await api('spawnCar', { model: button.dataset.model });
    toast(result.msg || (result.ok ? 'Carro criado.' : 'Falha ao criar.'), result.ok);
  }
}

/* ------------------------------------------------------------------- init */

function init() {
  $('#nav').addEventListener('click', (event) => {
    const button = event.target.closest('button[data-tab]');
    if (!button) return;
    M.tab = button.dataset.tab;
    render();
  });

  $('#btn-close').addEventListener('click', closePanel);
  $('#modal-x').addEventListener('click', closeModal);

  $('#view').addEventListener('click', (event) => {
    const button = event.target.closest('[data-act]');
    if (button && !button.disabled) handleAction(button);
  });

  $('#view').addEventListener('change', async (event) => {
    const target = event.target;
    if (target.matches('[data-setting]')) {
      await mutate({ action: 'settings', patch: { [target.dataset.setting]: target.checked } });
    } else if (target.id === 'ent-search') {
      M.search[target.dataset.kind] = target.value;
      M.page[target.dataset.kind] = 1;
      render();
    } else if (target.id === 'car-search') {
      M.search.cars = target.value;
      M.page.cars = 1;
      render();
    } else if (target.matches('[data-car-group]')) {
      M.carGroup = target.value;
      M.page.cars = 1;
      render();
    } else if (target.matches('[data-car-class]')) {
      M.carClass = target.value;
      M.page.cars = 1;
      render();
    }
  });

  window.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape') return;
    if (!$('#modal').classList.contains('hidden')) closeModal();
    else if (!$('#app').classList.contains('hidden')) closePanel();
  });
}

init();
api('loaded');
