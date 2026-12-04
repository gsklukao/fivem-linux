/* srv1_arrancada — painel NUI (vanilla, sem build). */

const $ = (sel) => document.querySelector(sel);
const content = $("#content");

let state = null;
let tab = "dashboard";
let actionLog = [];

const STATUS_LABEL = {
  draft: "rascunho",
  entries_open: "inscrições abertas",
  entries_closed: "inscrições fechadas",
  running: "em andamento",
  finished: "encerrado",
};

const MODE_LABEL = { solo: "Solo", duel: "1x1", dupla: "Dupla elim.", test: "Test & tune" };
const CLASS_LABEL = { livre: "Livre", street: "Street", pro: "Pro" };
const RUN_LABEL = {
  scheduled: "pendente",
  running: "em andamento",
  finished: "encerrada",
  aborted: "cancelada",
};
const BRACKET_LABEL = { wb: "WB", lb: "LB", gf: "FINAL", gf_reset: "FINAL 2" };
const BET_LABEL = {
  pending: "pendente",
  won: "ganhou",
  lost: "perdeu",
  claim: "a receber",
  paid: "pago",
  refunded: "estornada",
};

const ICONS = {
  grid: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/></svg>',
  users: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5"/><path d="M16 4.5a3 3 0 0 1 0 6"/><path d="M18 14.5c2 .6 3 2.2 3 4.5"/></svg>',
  tree: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M5 4v16"/><path d="M5 6h6l2 2h6"/><path d="M5 12h6l2 2h6"/><path d="M5 18h6l2 2h6"/></svg>',
  trophy: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 5H5v2a3 3 0 0 0 3 3"/><path d="M16 5h3v2a3 3 0 0 1-3 3"/><path d="M12 13v4"/><path d="M8 20h8"/></svg>',
  clock: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2"/><path d="M9 2h6"/></svg>',
  chip: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="6" y="6" width="12" height="12" rx="2"/><path d="M9 2v3M15 2v3M9 19v3M15 19v3M2 9h3M2 15h3M19 9h3M19 15h3"/></svg>',
  shield: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M12 3l7 3v6c0 4.2-3 7.4-7 9-4-1.6-7-4.8-7-9V6z"/><path d="M9 12l2 2 4-4"/></svg>',
  calendar: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M8 3v4M16 3v4M3 10h18"/><path d="M8 14h2M14 14h2M8 18h2M14 18h2"/></svg>',
  chart: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M4 20V10"/><path d="M10 20V4"/><path d="M16 20v-7"/><path d="M22 20H2"/></svg>',
  map: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2z"/><path d="M9 4v14M15 6v14"/></svg>',
};

const TABS = [
  { id: "dashboard", label: "Visão geral", icon: "grid" },
  { id: "entries", label: "Inscritos", icon: "users", count: (s) => s.entries.length },
  { id: "bracket", label: "Chave", icon: "tree", count: (s) => s.runs.length },
  { id: "analysis", label: "Análise", icon: "chart" },
  { id: "ranking", label: "Ranking", icon: "trophy" },
  { id: "series", label: "Campeonato", icon: "calendar" },
  { id: "records", label: "Recordes", icon: "clock" },
  { id: "bets", label: "Apostas", icon: "chip" },
  { id: "tracks", label: "Pistas", icon: "map", staff: true },
  { id: "npcs", label: "NPCs", icon: "users", staff: true, count: (s) => (s.npcs || []).length },
  { id: "staff", label: "Gestão", icon: "shield", staff: true },
];

/* ---------------------------------------------------------------- utils */

function esc(v) {
  return String(v == null ? "" : v).replace(/[&<>"']/g, (c) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  }[c]));
}

function nui(name, data) {
  return fetch(`https://srv1_arrancada/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data || {}),
  }).then((r) => r.json()).catch(() => null);
}

/* Editor completo do mapa do evento (props/peds/veiculos/blips).
   Roda num iframe da mesma NUI; o cliente abre o painel do RaceWars e as
   mensagens do jogo são encaminhadas para o iframe aqui. */
function openMapFrame() {
  const holder = $("#map-frame");
  if (holder) holder.classList.remove("hidden");
  nui("racewarsOpen", {});
}

function closeMapFrame(notifyClient) {
  const holder = $("#map-frame");
  if (holder) holder.classList.add("hidden");
  if (notifyClient !== false) nui("racewarsClose", {});
}

function toast(text, kind) {
  const el = document.createElement("div");
  el.className = `toast ${kind === "ok" ? "ok" : kind === "err" ? "err" : ""}`;
  el.textContent = text;
  $("#toasts").appendChild(el);
  setTimeout(() => el.remove(), 4200);
}

function brl(v) { return "R$ " + (Number(v) || 0).toLocaleString("pt-BR"); }
function t3(v) { return v == null || v === "" ? "—" : Number(v).toFixed(3); }
function t2(v) { return v == null || v === "" ? "—" : Number(v).toFixed(2); }
function dateOnly(v) { return v ? String(v).slice(0, 10) : "—"; }

function trackLabel(id) {
  if (!id) return "—";
  if (state && state.track && state.track.label) return state.track.label;
  return id === "lsia" ? "LSIA — Sul" : id === "sandy" ? "Sandy Shores — Norte" : id === "dragclean" ? "Sandy — Drag Clean" : id;
}

function trackDistance() {
  if (state && state.track && state.track.distance) return Number(state.track.distance).toFixed(2).replace(".", ",");
  return state && state.event && state.event.track === "sandy" ? "201,17" : "402,34";
}

function setPill(st) {
  const el = $("#pill");
  if (!el) return;

  el.className = st ? `pill ${st}` : "pill";
  el.textContent = st ? (STATUS_LABEL[st] || st) : "sem evento";
}

/* ---------------------------------------------------------------- nav + head */

function renderNav() {
  const nav = $("#nav");
  nav.innerHTML = TABS.map((t) => {
    if (t.staff && state && !state.isStaff) return "";
    const count = t.count && state ? t.count(state) : null;
    return `
      <button class="nav-item ${tab === t.id ? "active" : ""} ${t.soon ? "soon" : ""}" data-tab="${t.id}">
        ${ICONS[t.icon]}
        <span>${t.label}</span>
        ${count != null ? `<span class="count">${count}</span>` : t.soon ? '<span class="count">breve</span>' : ""}
      </button>`;
  }).join("");

  nav.querySelectorAll("[data-tab]").forEach((btn) => {
    btn.addEventListener("click", () => {
      tab = btn.dataset.tab;
      render();
    });
  });
}

function renderHead() {
  const titles = {
    dashboard: "Visão geral",
    entries: "Inscritos",
    bracket: "Chave",
    analysis: "Análise da corrida",
    ranking: "Ranking",
    series: "Campeonato",
    records: "Recordes",
    bets: "Apostas",
    tracks: "Pistas e testes",
    npcs: "NPCs do evento",
    staff: "Gestão do evento",
  };

  $("#head-title").textContent = titles[tab] || "Painel";

  if (!state || !state.event) {
    $("#head-sub").textContent = "Nenhum evento ativo";
    setPill(null);
    $("#foot-track").textContent = "—";
    return;
  }

  const e = state.event;
  $("#head-sub").textContent = `Evento #${e.id} · ${trackLabel(e.track)} · ${MODE_LABEL[e.mode] || e.mode} · ${CLASS_LABEL[e.class] || e.class}`;
  setPill(e.status);
  $("#foot-track").textContent = trackLabel(e.track);
}

/* ---------------------------------------------------------------- render */

function render() {
  if (!state) return;
  stopAnalysis();
  renderNav();
  renderHead();

  const views = {
    dashboard: renderDashboard,
    entries: renderEntries,
    bracket: renderBracket,
    analysis: renderAnalysis,
    ranking: renderRanking,
    series: renderSeries,
    records: renderRecords,
    bets: renderBets,
    tracks: renderTracks,
    npcs: renderNpcs,
    staff: renderStaff,
  };

  content.innerHTML = (views[tab] || renderDashboard)();
}

/* ---------------------------------------------------------------- dashboard */

function renderDashboard() {
  const e = state.event;

  if (!e) {
    return `
      <div class="empty">
        <img src="assets/flag.svg" alt="">
        <h3>Nenhum evento ativo</h3>
        <p>Abra a aba <b>Gestão</b> e crie um evento para começar. A pista precisa estar
        calibrada no resource do mapa.</p>
        ${state.isStaff ? '<button class="btn primary" data-act="goto-staff">Criar evento</button>' : ""}
      </div>`;
  }

  const next = (state.runs || []).find((r) => r.status === "scheduled");
  const top = (state.ranking || []).slice(0, 3);
  const rec = (state.records || [])[0];

  const nextHtml = next
    ? `<div class="next-run"><span class="name">${esc(next.a || "bye")}</span>
         <span class="vs">VS</span>
         <span class="name">${esc(next.b || "bye")}</span></div>
       <div class="sub">Rodada ${next.round} · bateria #${next.id}</div>`
    : `<div class="big">—</div><div class="sub">chave ainda não sorteada</div>`;

  const topHtml = top.length
    ? top.map((r, i) => `
        <div class="rank-line">
          <span class="pos g${i + 1}">${i + 1}</span>
          <span class="nm">${esc(r.name || r.citizenid)}</span>
          <span class="pt">${Number(r.points) || 0} pts</span>
        </div>`).join("")
    : `<div class="sub">sem pontos ainda</div>`;

  const recHtml = rec
    ? `<div class="big mono">${t3(rec.et)}s</div>
       <div class="sub">${esc(rec.name)} · ${t2(rec.trap)} km/h</div>`
    : `<div class="big">—</div><div class="sub">sem recorde ainda</div>`;

  const actions = state.isStaff
    ? `<div class="card" style="margin-top:14px">
         <h3>Ações rápidas</h3>
         <div class="actions">
           <button class="btn" data-act="open" ${e.status === "draft" ? "" : "disabled"}>Abrir inscrições</button>
           <button class="btn" data-act="close" ${e.status === "entries_open" ? "" : "disabled"}>Fechar</button>
           <button class="btn" data-act="pair" ${e.status === "entries_closed" ? "" : "disabled"}>Sortear chave</button>
           <button class="btn primary" data-act="start" ${e.status === "running" ? "" : "disabled"}>Iniciar bateria</button>
         </div>
       </div>`
    : "";

  return `
    <div class="hero">
      <img src="assets/track-${e.track === "sandy" ? "sandy" : "lsia"}.svg" alt="Pista">
      <div class="hero-overlay">
        <div class="hero-stats">
          <div><b>${trackDistance()} m</b><span>distância</span></div>
          <div><b>${state.entries.length}</b><span>inscritos</span></div>
          <div><b>${state.runs.length}</b><span>baterias</span></div>
          <div><b>${rec ? t3(rec.et) + "s" : "—"}</b><span>recorde</span></div>
        </div>
      </div>
    </div>

    <div class="grid-3">
      <div class="card"><h3>Próxima bateria</h3>${nextHtml}</div>
      <div class="card"><h3>Top 3</h3>${topHtml}</div>
      <div class="card"><h3>Último recorde</h3>${recHtml}</div>
    </div>

    ${actions}
  `;
}

/* ---------------------------------------------------------------- entries */

function renderEntries() {
  const list = state.entries || [];
  if (!list.length) {
    return `<div class="empty"><img src="assets/car.svg" alt="">
      <h3>Ninguém inscrito</h3>
      <p>Abra as inscrições e peça para os pilotos entrarem pelo <b>/arr</b>.</p></div>`;
  }

  const rows = list.map((e, i) => `
    <tr>
      <td class="mono">${i + 1}</td>
      <td><img class="car-icon" src="assets/car.svg" alt="">${esc(e.name)}</td>
      <td>${esc(e.vehicle || "—")}</td>
      <td><span class="tag ${e.status === "confirmed" ? "ok" : "warn"}">${esc(e.status)}</span></td>
      <td>${state.isStaff
        ? `<button class="btn ghost" data-act="entry-dq" data-id="${e.id}">DQ</button>`
        : ""}</td>
    </tr>`).join("");

  const manual = state.isStaff
    ? `<div class="card" style="margin-top:14px">
        <h3>Inscrição manual</h3>
        <div class="form-row">
          <label class="field">ID do jogador ou citizenid
            <input id="f-entry" type="text" placeholder="12 ou ABC123">
          </label>
          <label class="field">&nbsp;
            <button class="btn" data-act="entry-manual">Inscrever</button>
          </label>
        </div>
        <p class="sub">A inscrição manual não cobra a taxa do evento.</p>
      </div>`
    : "";

  return `<div class="card">
    <h3>${list.length} inscrito(s)</h3>
    <table>
      <thead><tr><th>#</th><th>Piloto</th><th>Veículo</th><th>Status</th><th></th></tr></thead>
      <tbody>${rows}</tbody>
    </table>
  </div>${manual}`;
}

/* ---------------------------------------------------------------- bracket */

function renderBracket() {
  const runs = state.runs || [];
  if (!runs.length) {
    return `<div class="empty"><img src="assets/flag.svg" alt="">
      <h3>Chave vazia</h3>
      <p>Feche as inscrições e use <b>Sortear chave</b> na aba Gestão.</p></div>`;
  }

  const rounds = {};
  runs.forEach((r) => {
    rounds[r.round] = rounds[r.round] || [];
    rounds[r.round].push(r);
  });

  const cols = Object.keys(rounds).sort((a, b) => a - b).map((round) => {
    const cards = rounds[round].map((r) => {
      const winA = r.winner && r.aId === r.winner;
      const winB = r.winner && r.bId === r.winner;
      return `
        <div class="run">
          <div class="head-run"><span>Bateria #${r.id} · ${esc(BRACKET_LABEL[r.bracket] || "WB")}</span><span>${esc(RUN_LABEL[r.status] || r.status)}</span></div>
          <div class="lane ${winA ? "win" : winB ? "lose" : ""}">
            <span>${esc(r.a || "bye")}</span><span class="t mono">${t3(r.etA)}</span>
          </div>
          <div class="lane ${winB ? "win" : winA ? "lose" : ""}">
            <span>${esc(r.b || "bye")}</span><span class="t mono">${t3(r.etB)}</span>
          </div>
          ${state.isStaff ? `<div class="actions" style="margin-top:6px">
            <button class="btn ghost" data-act="run-winner" data-run="${r.id}" data-side="a" ${r.a ? "" : "disabled"}>Venceu A</button>
            <button class="btn ghost" data-act="run-winner" data-run="${r.id}" data-side="b" ${r.b ? "" : "disabled"}>Venceu B</button>
            <button class="btn ghost" data-act="run-winner" data-run="${r.id}" data-side="0">Anular</button>
          </div>` : ""}
        </div>`;
    }).join("");

    return `<div class="round"><h4>Rodada ${round}</h4>${cards}</div>`;
  }).join("");

  return `<div class="card"><h3>Chave — ${esc(trackLabel(state.event && state.event.track))}</h3>
    <div class="rounds">${cols}</div></div>`;
}

/* ---------------------------------------------------------------- ranking */

function renderRanking() {
  const rows = state.ranking || [];
  if (!rows.length) {
    return `<div class="empty"><img src="assets/trophy.svg" alt="">
      <h3>Ranking vazio</h3><p>Os pontos entram quando o primeiro evento for encerrado.</p></div>`;
  }

  const html = rows.map((r, i) => `
    <tr>
      <td><span class="pos g${i + 1}">${i + 1}</span></td>
      <td>${esc(r.name || r.citizenid)}</td>
      <td class="mono">${Number(r.points) || 0}</td>
      <td class="mono">${Number(r.events) || 0}</td>
    </tr>`).join("");

  return `<div class="card">
    <h3>Ranking geral</h3>
    <table>
      <thead><tr><th>#</th><th>Piloto</th><th>Pontos</th><th>Eventos</th></tr></thead>
      <tbody>${html}</tbody>
    </table>
  </div>`;
}

/* ---------------------------------------------------------------- series */

function renderSeries() {
  const s = state.series;
  if (!s) {
    return `<div class="empty"><img src="assets/trophy.svg" alt="">
      <h3>Nenhum campeonato</h3>
      <p>Crie com <b>/arr serie criar &lt;nome&gt; &lt;pista&gt; &lt;classe&gt;</b> e os eventos
      criados para a mesma pista/classe entram como etapas automaticamente.</p></div>`;
  }

  const stages = (s.stages || []).map((st) => `
    <tr>
      <td class="mono">${st.stage_no}</td>
      <td class="mono">#${st.id}</td>
      <td><span class="tag ${st.status === "finished" ? "" : "warn"}">${esc(STATUS_LABEL[st.status] || st.status)}</span></td>
      <td>${esc(dateOnly(st.created_at))}</td>
    </tr>`).join("");

  const standings = (s.standings || []).map((r, i) => `
    <tr>
      <td><span class="pos g${i + 1}">${i + 1}</span></td>
      <td>${esc(r.name || r.citizenid)}</td>
      <td class="mono">${Number(r.points) || 0}</td>
      <td class="mono">${Number(r.events) || 0}</td>
    </tr>`).join("");

  return `<div class="card">
      <h3>${esc(s.name)} — ${esc(trackLabel(s.track))} / ${esc(CLASS_LABEL[s.class] || s.class)}</h3>
      <div class="actions" style="margin-bottom:12px">
        <span class="tag ${s.status === "open" ? "ok" : ""}">${s.status === "open" ? "aberto" : "encerrado"}</span>
        <span class="tag">${(s.stages || []).length} etapa(s)</span>
      </div>
      <table>
        <thead><tr><th>#</th><th>Piloto</th><th>Pontos</th><th>Etapas</th></tr></thead>
        <tbody>${standings || '<tr><td colspan="4" class="sub">sem pontos ainda</td></tr>'}</tbody>
      </table>
    </div>
    <div class="card" style="margin-top:14px">
      <h3>Etapas</h3>
      <table>
        <thead><tr><th>Etapa</th><th>Evento</th><th>Status</th><th>Data</th></tr></thead>
        <tbody>${stages || '<tr><td colspan="4" class="sub">nenhuma etapa</td></tr>'}</tbody>
      </table>
    </div>`;
}


/* ---------------------------------------------------------------- analysis */

let analysisToken = 0;
let analysisSelected = null;
let analysisRaf = null;

function stopAnalysis() {
  if (analysisRaf) cancelAnimationFrame(analysisRaf);
  analysisRaf = null;
}

function renderAnalysis() {
  const token = ++analysisToken;
  stopAnalysis();
  setTimeout(() => {
    if (token === analysisToken) loadAnalysis(analysisSelected);
  }, 0);
  return `<div class="card" id="analysis-root"><div class="sub">Carregando análise…</div></div>`;
}

function deltaText(a, b) {
  if (a == null || b == null) return "—";
  const d = a - b;
  return `${d > 0 ? "+" : ""}${d.toFixed(3)} s`;
}

function traceAt(trace, ms) {
  if (!trace || !trace.length) return null;
  if (ms <= trace[0].t) return trace[0].d;
  if (ms >= trace[trace.length - 1].t) return trace[trace.length - 1].d;

  let lo = 0;
  let hi = trace.length - 1;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    if (trace[mid].t < ms) lo = mid + 1;
    else hi = mid;
  }

  const b = trace[lo];
  const a = trace[lo - 1] || b;
  const span = b.t - a.t;
  if (span <= 0) return b.d;
  return a.d + (b.d - a.d) * ((ms - a.t) / span);
}

function splitAt(trace, distance) {
  if (!trace || !trace.length) return null;

  for (let i = 1; i < trace.length; i++) {
    const a = trace[i - 1];
    const b = trace[i];
    if (b.d >= distance) {
      const span = b.d - a.d;
      const f = span > 0 ? (distance - a.d) / span : 0;
      return (a.t + (b.t - a.t) * f) / 1000;
    }
  }

  const last = trace[trace.length - 1];
  if (last && last.d >= distance - 1.0) return last.t / 1000;
  return null;
}

function drawCar(ctx, x, y, color, label, d) {
  ctx.save();
  ctx.shadowColor = color;
  ctx.shadowBlur = 14;
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.arc(x, y, 7, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();

  ctx.fillStyle = "#e8ecf4";
  ctx.font = "11px Segoe UI";
  ctx.fillText(label, x - 10, y - 14);

  ctx.fillStyle = "#8b93a7";
  ctx.fillText(`${Math.round(d || 0)} m`, x - 12, y + 22);
}

function drawReplay(canvas, data, tSec) {
  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const m = 56;
  const x0 = m;
  const x1 = W - m;
  const dist = Number(data.track.distance) || 402.34;

  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = "#07090d";
  ctx.fillRect(0, 0, W, H);

  const top = H * 0.22;
  const h = H * 0.56;

  const grad = ctx.createLinearGradient(0, top, 0, top + h);
  grad.addColorStop(0, "#2b303b");
  grad.addColorStop(1, "#181d26");
  ctx.fillStyle = grad;
  ctx.fillRect(x0, top, x1 - x0, h);

  ctx.strokeStyle = "rgba(232,232,232,.28)";
  ctx.setLineDash([10, 10]);
  ctx.beginPath();
  ctx.moveTo(x0, top + h / 2);
  ctx.lineTo(x1, top + h / 2);
  ctx.stroke();
  ctx.setLineDash([]);

  ctx.fillStyle = "#8b93a7";
  ctx.font = "11px Segoe UI";
  const step = dist > 300 ? 50 : 25;
  for (let d = 0; d <= dist; d += step) {
    const x = x0 + (d / dist) * (x1 - x0);
    ctx.fillRect(x, top - 6, 1, 6);
    ctx.fillText(`${d}m`, x - 10, top - 10);
  }

  ctx.fillStyle = "#2ecc71";
  ctx.fillRect(x0 - 2, top, 4, h);
  ctx.fillStyle = "#ff3b30";
  ctx.fillRect(x1 - 2, top, 4, h);

  const ms = tSec * 1000;
  const dA = traceAt(data.traces.a, ms);
  const dB = traceAt(data.traces.b, ms);

  drawCar(
    ctx,
    x0 + ((dA || 0) / dist) * (x1 - x0),
    top + h * 0.30,
    "#ff3b30",
    (data.run.a && data.run.a.name) || "A",
    dA
  );

  if (data.traces.b && data.run.b) {
    drawCar(
      ctx,
      x0 + ((dB || 0) / dist) * (x1 - x0),
      top + h * 0.72,
      "#4aa3ff",
      data.run.b.name || "B",
      dB
    );
  }

  ctx.fillStyle = "#e8ecf4";
  ctx.font = "13px Segoe UI";
  ctx.fillText(`${tSec.toFixed(2)} s`, x1 - 64, top - 18);
}

function drawDelta(canvas, data) {
  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const m = 40;

  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = "#07090d";
  ctx.fillRect(0, 0, W, H);

  if (!data.traces.a || !data.traces.b) {
    ctx.fillStyle = "#8b93a7";
    ctx.font = "13px Segoe UI";
    ctx.fillText("Sem adversário para comparar.", m, H / 2);
    return;
  }

  const dist = Number(data.track.distance) || 402.34;
  const pts = [];

  for (let d = 0; d <= dist; d += 2) {
    const ta = splitAt(data.traces.a, d);
    const tb = splitAt(data.traces.b, d);
    if (ta != null && tb != null) pts.push({ d, v: ta - tb });
  }

  if (!pts.length) return;

  const maxAbs = Math.max(0.05, ...pts.map((p) => Math.abs(p.v)));
  const zero = H / 2;
  const xOf = (d) => m + (d / dist) * (W - m * 2);
  const yOf = (v) => zero - (v / maxAbs) * (H / 2 - 18);

  ctx.strokeStyle = "#2a3242";
  ctx.beginPath();
  ctx.moveTo(m, zero);
  ctx.lineTo(W - m, zero);
  ctx.stroke();

  ctx.beginPath();
  ctx.moveTo(xOf(pts[0].d), zero);
  pts.forEach((p) => ctx.lineTo(xOf(p.d), yOf(p.v)));
  ctx.lineTo(xOf(pts[pts.length - 1].d), zero);
  ctx.closePath();
  ctx.fillStyle = "rgba(74,163,255,.12)";
  ctx.fill();

  ctx.beginPath();
  pts.forEach((p, i) => {
    const x = xOf(p.d);
    const y = yOf(p.v);
    if (i === 0) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  });
  ctx.strokeStyle = "#ffb020";
  ctx.lineWidth = 2;
  ctx.stroke();
  ctx.lineWidth = 1;

  ctx.fillStyle = "#8b93a7";
  ctx.font = "11px Segoe UI";
  ctx.fillText("A atrás", m, 14);
  ctx.fillText("A na frente", m, H - 6);
  ctx.fillText(`${maxAbs.toFixed(2)} s`, W - 70, 14);
}

function analysisSplits(data) {
  const dist = Number(data.track.distance) || 402.34;
  const marks = [
    [18.288, "60 pés"],
    [100.584, "330 pés"],
    [201.168, "660 pés"],
    [304.8, "1000 pés"],
    [dist, "Chegada"],
  ].filter(([d]) => d <= dist + 0.01);

  const seen = new Set();
  const unique = marks.filter(([d]) => {
    const key = d.toFixed(2);
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });

  const rtA = Number(data.run.rtA) || 0;
  const rtB = Number(data.run.rtB) || 0;

  return unique.map(([d, label]) => {
    const finish = Math.abs(d - dist) < 0.01;

    let a;
    let b;

    if (finish) {
      a = Number(data.run.etA) || null;
      b = Number(data.run.etB) || null;
    } else {
      a = splitAt(data.traces.a, d);
      b = splitAt(data.traces.b, d);
      if (a != null) a -= rtA;
      if (b != null) b -= rtB;
    }

    return { label, a, b, delta: a != null && b != null ? a - b : null };
  });
}

function analysisHtml(data) {
  const run = data.run;
  const nameA = run.a ? run.a.name : "—";
  const nameB = run.b ? run.b.name : "—";
  const dist = Number(data.track.distance) || 402.34;

  const options = (data.runs || []).map((r) =>
    `<option value="${r.id}" ${r.id === run.id ? "selected" : ""}>${esc(r.label)}</option>`
  ).join("");

  const splits = analysisSplits(data).map((s) => {
    const cls = s.delta == null ? "" : s.delta < 0 ? "win" : "lose";
    return `<tr>
      <td>${esc(s.label)}</td>
      <td class="mono">${t3(s.a)}</td>
      <td class="mono">${t3(s.b)}</td>
      <td class="mono ${cls}">${deltaText(s.a, s.b)}</td>
    </tr>`;
  }).join("");

  return `<div class="card" id="analysis-root">
      <div class="row-between">
        <h3>Replay — corrida #${run.id} · ${esc(data.track.label)}</h3>
        <select id="an-run">${options}</select>
      </div>
      <canvas id="an-canvas" class="analysis-canvas" width="1100" height="240"></canvas>
      <div class="an-controls">
        <button class="btn sm" id="an-play">Reproduzir</button>
        <input type="range" id="an-seek" min="0" max="1000" value="0">
        <span class="an-time mono" id="an-time">0.00 s</span>
        <select id="an-speed">
          <option value="0.5">0.5×</option>
          <option value="1" selected>1×</option>
          <option value="2">2×</option>
        </select>
      </div>
      <div class="legend" style="margin-top:10px">
        <span><i style="background:#ff3b30"></i>${esc(nameA)}</span>
        <span><i style="background:#4aa3ff"></i>${esc(nameB)}</span>
        <span>${dist.toFixed(2)} m · ${esc(data.track.id)}</span>
      </div>
    </div>

    <div class="grid-3" style="margin-top:14px">
      <div class="card"><h3>${esc(nameA)}</h3>
        <div class="big mono">${t3(run.etA)}s</div>
        <div class="sub">RT ${t3(run.rtA)} · trap ${t2(run.trapA)} km/h</div></div>
      <div class="card"><h3>${esc(nameB)}</h3>
        <div class="big mono">${t3(run.etB)}s</div>
        <div class="sub">RT ${t3(run.rtB)} · trap ${t2(run.trapB)} km/h</div></div>
      <div class="card"><h3>Delta final</h3>
        <div class="big mono">${deltaText(run.etA, run.etB)}</div>
        <div class="sub">negativo = faixa A na frente</div></div>
    </div>

    <div class="card" style="margin-top:14px">
      <h3>Onde ganhou / perdeu</h3>
      <table>
        <thead><tr><th>Trecho</th><th>${esc(nameA)}</th><th>${esc(nameB)}</th><th>Delta</th></tr></thead>
        <tbody>${splits}</tbody>
      </table>
    </div>

    <div class="card" style="margin-top:14px">
      <h3>Delta por distância</h3>
      <canvas id="an-delta" class="analysis-canvas" width="1100" height="150"></canvas>
    </div>`;
}

function bindAnalysis(data) {
  const canvas = $("#an-canvas");
  if (!canvas) return;

  let maxT = 1;
  ["a", "b"].forEach((k) => {
    const tr = data.traces[k];
    if (tr && tr.length) maxT = Math.max(maxT, tr[tr.length - 1].t / 1000);
  });

  let t = Number(data.__startT) || 0;
  let playing = false;
  let speed = 1;
  let last = 0;

  const seek = $("#an-seek");
  const timeEl = $("#an-time");
  const playBtn = $("#an-play");
  const deltaCanvas = $("#an-delta");

  const renderAt = () => {
    drawReplay(canvas, data, t);
    if (deltaCanvas) drawDelta(deltaCanvas, data);
    if (seek) seek.value = String(Math.round((t / maxT) * 1000));
    if (timeEl) timeEl.textContent = `${t.toFixed(2)} s`;
  };

  const loop = (ts) => {
    if (!last) last = ts;
    const dt = Math.min(0.05, (ts - last) / 1000);
    last = ts;

    if (playing) {
      t += dt * speed;
      if (t >= maxT) {
        t = maxT;
        playing = false;
        if (playBtn) playBtn.textContent = "Replay";
      }
      renderAt();
    }

    analysisRaf = requestAnimationFrame(loop);
  };

  if (playBtn) {
    playBtn.onclick = () => {
      if (t >= maxT - 0.001) t = 0;
      playing = !playing;
      playBtn.textContent = playing ? "Pausar" : "Reproduzir";
    };
  }

  if (seek) {
    seek.oninput = () => {
      t = (Number(seek.value) / 1000) * maxT;
      renderAt();
    };
  }

  const speedSel = $("#an-speed");
  if (speedSel) speedSel.onchange = (e) => { speed = Number(e.target.value) || 1; };

  const runSel = $("#an-run");
  if (runSel) {
    runSel.onchange = (e) => {
      analysisSelected = Number(e.target.value);
      loadAnalysis(analysisSelected);
    };
  }

  renderAt();
  analysisRaf = requestAnimationFrame(loop);
}

async function loadAnalysis(runId) {
  const root = $("#analysis-root");

  let data;
  if (location.search.includes("mock") && window.__MOCK_ANALYSIS__) {
    data = window.__MOCK_ANALYSIS__;
  } else {
    data = await nui("analysis", { runId: runId || null });
  }

  if (!data || data.ok === false) {
    if (root) {
      root.innerHTML = `<div class="empty">
        <img src="assets/flag.svg" alt="">
        <h3>Sem corrida para analisar</h3>
        <p>${esc((data && data.msg) || "Rode uma bateria e volte aqui.")}</p>
      </div>`;
    }
    return;
  }

  analysisSelected = data.run.id;
  stopAnalysis();

  if (root) {
    root.outerHTML = analysisHtml(data);
    bindAnalysis(data);
  }
}

/* ---------------------------------------------------------------- records */

function renderRecords() {
  const rows = state.records || [];
  if (!rows.length) {
    return `<div class="empty"><img src="assets/clock.svg" alt="">
      <h3>Sem recorde</h3>
      <p>O primeiro tempo limpo da pista vira recorde automaticamente.</p></div>`;
  }

  const html = rows.map((r, i) => `
    <tr>
      <td class="mono">${i + 1}</td>
      <td>${esc(r.name)}</td>
      <td class="mono">${t3(r.et)}s</td>
      <td class="mono">${t2(r.trap)} km/h</td>
      <td class="mono">${t3(r.rt)}s</td>
      <td>${esc(dateOnly(r.created_at))}</td>
    </tr>`).join("");

  const track = state.event ? state.event.track : "lsia";
  const klass = state.event ? state.event.class : "livre";

  return `<div class="card">
    <h3>Recordes — ${esc(trackLabel(track))} / ${esc(CLASS_LABEL[klass] || klass)}</h3>
    <table>
      <thead><tr><th>#</th><th>Piloto</th><th>ET</th><th>Trap</th><th>RT</th><th>Data</th></tr></thead>
      <tbody>${html}</tbody>
    </table>
  </div>`;
}

/* ---------------------------------------------------------------- bets */

function renderBets() {
  const b = state.bets;
  if (!b || !b.list || !b.list.length) {
    return `<div class="empty">
      <img src="assets/chip.svg" alt="">
      <h3>Sem apostas nesta bateria</h3>
      <p>Abra uma bateria 1x1 e aposte pelo NPC de apostas. O dinheiro fica em escrow no
      servidor até o resultado; ninguém aposta na própria bateria.</p>
    </div>`;
  }

  const poolA = Number(b.pool.a) || 0;
  const poolB = Number(b.pool.b) || 0;

  const rows = b.list.map((x) => {
    const cls = x.status === "won" || x.status === "paid" ? "ok"
      : x.status === "lost" ? "bad"
      : x.status === "refunded" ? "" : "warn";
    return `<tr>
      <td>${esc(x.name)}</td>
      <td><span class="tag">${esc((x.lane || "").toUpperCase())}</span></td>
      <td class="mono">${brl(x.amount)}</td>
      <td><span class="tag ${cls}">${esc(BET_LABEL[x.status] || x.status)}</span></td>
      <td class="mono">${x.payout ? brl(x.payout) : "—"}</td>
    </tr>`;
  }).join("");

  return `<div class="grid-3">
      <div class="card"><h3>Pool faixa A</h3><div class="big mono">${brl(poolA)}</div>
        <div class="sub">${esc(b.a || "—")}</div></div>
      <div class="card"><h3>Pool faixa B</h3><div class="big mono">${brl(poolB)}</div>
        <div class="sub">${esc(b.b || "—")}</div></div>
      <div class="card"><h3>Apostas</h3><div class="big mono">${b.pool.count || 0}</div>
        <div class="sub">taxa da casa ${Math.round((state.bets.rake || 0.10) * 100)}%</div></div>
    </div>
    <div class="card" style="margin-top:14px">
      <h3>Extrato da bateria</h3>
      <table>
        <thead><tr><th>Piloto</th><th>Faixa</th><th>Valor</th><th>Status</th><th>Retorno</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>
    </div>`;
}

/* ---------------------------------------------------------------- staff */

const POINT_KINDS = [
  { key: "start", label: "Largada", hint: "define a origem da pista" },
  { key: "finish", label: "Chegada", hint: "define a distancia e o rumo" },
  { key: "garage", label: "Garagem", hint: "onde o carro aparece" },
  { key: "admin", label: "Área admin", hint: "posto de apoio" },
  { key: "interact", label: "Interação", hint: "ponto de contato" },
];

const INTERACTION_KINDS = [
  { key: "treino", label: "Treino (solo)" },
  { key: "disputa", label: "Disputa (duelo)" },
  { key: "registro", label: "Registro (recordes)" },
];

function interactionLabel(kind) {
  const found = INTERACTION_KINDS.find((k) => k.key === kind);
  return found ? found.label : kind;
}

function trackPointsCard(t) {
  const all = (state.points || {})[t.id] || {};
  const o = t.origin || {};
  const num = (v) => Number(v || 0).toFixed(2);

  const rows = POINT_KINDS.map((k) => {
    const p = all[k.key];
    const pos = p ? `${num(p.x)}, ${num(p.y)}, ${num(p.z)}` : "não definido";
    const del = p
      ? `<button class="btn ghost" data-act="point-del" data-kind="${k.key}">Remover</button>`
      : "";
    const tp = p
      ? `<button class="btn" data-act="point-tp" data-x="${p.x}" data-y="${p.y}" data-z="${p.z}">Ir</button>`
      : "";

    return `<tr data-kind="${k.key}">
      <td><b>${k.label}</b><br><span class="sub">${k.hint}</span></td>
      <td>${pos}</td>
      <td class="actions" style="display:flex;gap:6px;flex-wrap:wrap">
        <button class="btn primary" data-act="point-save" data-kind="${k.key}">Usar minha posição</button>
        ${tp}${del}
      </td>
    </tr>`;
  }).join("");

  const cps = (all.checkpoints || []).map((cp, i) => `
    <tr data-index="${i + 1}">
      <td>#${i + 1}</td>
      <td>${num(cp.x)}, ${num(cp.y)}, ${num(cp.z)}</td>
      <td class="actions" style="display:flex;gap:6px">
        <button class="btn" data-act="point-tp" data-x="${cp.x}" data-y="${cp.y}" data-z="${cp.z}">Ir</button>
        <button class="btn ghost" data-act="point-del" data-kind="checkpoint" data-index="${i + 1}">Remover</button>
      </td>
    </tr>`).join("");

  const ints = (all.interactions || []).map((it, i) => `
    <tr data-index="${i + 1}">
      <td><b>${esc(interactionLabel(it.kind))}</b></td>
      <td>${num(it.x)}, ${num(it.y)}, ${num(it.z)}</td>
      <td class="actions" style="display:flex;gap:6px">
        <button class="btn" data-act="point-tp" data-x="${it.x}" data-y="${it.y}" data-z="${it.z}">Ir</button>
        <button class="btn ghost" data-act="interaction-del" data-index="${i + 1}">Remover</button>
      </td>
    </tr>`).join("");

  const test = state.test && state.test.track === t.id ? state.test : null;
  const testLine = test
    ? `<p class="sub">Último teste ${esc(test.finishedAt || "")}: ${
        test.et != null ? `ET <b>${t3(test.et)}</b> s · RT ${t3(test.rt)} s · ${t2(test.trap)} km/h · ${Number(test.checkpoints) || 0} checkpoint(s)` : "não completou (DNF)"
      }</p>`
    : '<p class="sub">Nenhum teste feito nesta pista.</p>';

  const cal = t.calibrated ? '<span class="tag ok">calibrada</span>' : '<span class="tag warn">sem pontos</span>';

  return `<div class="card track-card" data-track="${esc(t.id)}">
    <h3>${esc(t.label || t.id)} ${cal}</h3>
    <p class="sub">${esc(t.id)} · ${Number(t.distance || 0).toFixed(2)} m · rumo ${Number(t.bearing || 0).toFixed(1)}°</p>

    <div class="actions" style="margin-top:10px">
      <button class="btn primary" data-act="test-start">Iniciar teste</button>
      <button class="btn" data-act="test-stop">Encerrar teste</button>
      <button class="btn" data-act="test-spawn">Ir para a largada</button>
    </div>
    ${testLine}

    <h4 style="margin-top:14px">Pontos da pista</h4>
    <table>
      <thead><tr><th>Ponto</th><th>Posição</th><th></th></tr></thead>
      <tbody>${rows}</tbody>
    </table>

    <h4 style="margin-top:14px">Checkpoints (${(all.checkpoints || []).length})</h4>
    ${cps
      ? `<table><thead><tr><th>#</th><th>Posição</th><th></th></tr></thead><tbody>${cps}</tbody></table>`
      : '<p class="sub">Sem checkpoints. Sem checkpoint, a chegada vale por si.</p>'}
    <div class="actions" style="margin-top:8px">
      <button class="btn" data-act="point-save" data-kind="checkpoint">Adicionar checkpoint aqui</button>
    </div>

    <h4 style="margin-top:14px">Locais de interação (marker + E)</h4>
    <p class="sub">Treino abre corrida solo; Disputa desafia o jogador mais próximo; Registro mostra os recordes. Ficam salvos em <b>data/points.json</b>.</p>
    ${ints
      ? `<table><thead><tr><th>Tipo</th><th>Posição</th><th></th></tr></thead><tbody>${ints}</tbody></table>`
      : '<p class="sub">Nenhum local cadastrado nesta pista.</p>'}
    <div class="actions" style="margin-top:8px">
      <button class="btn primary" data-act="interaction-save" data-itype="treino">Treino aqui</button>
      <button class="btn" data-act="interaction-save" data-itype="disputa">Disputa aqui</button>
      <button class="btn" data-act="interaction-save" data-itype="registro">Registro aqui</button>
    </div>

    <details style="margin-top:14px">
      <summary class="sub">Ajuste fino da largada (avançado)</summary>
      <div class="form-row" style="margin-top:10px">
        <label class="field">X <input data-field="x" type="number" step="0.1" value="${num(o.x)}"></label>
        <label class="field">Y <input data-field="y" type="number" step="0.1" value="${num(o.y)}"></label>
        <label class="field">Z <input data-field="z" type="number" step="0.1" value="${num(o.z)}"></label>
        <label class="field">Rumo <input data-field="bearing" type="number" step="1" value="${num(t.bearing)}"></label>
      </div>
      <div class="actions" style="margin-top:8px">
        <button class="btn" data-act="map-save">Salvar largada</button>
        <button class="btn" data-act="map-here">Usar minha posição</button>
        <button class="btn" data-act="map-tp">Teleportar</button>
        <button class="btn" data-act="map-calibrate">Calibrar aqui</button>
      </div>
      <p class="sub" style="margin-top:8px">Sem largada/chegada cadastradas, a pista usa a geometria de <b>data/calibration.json</b>.</p>
    </details>
  </div>`;
}

function renderTracks() {
  if (!state.isStaff) {
    return `<div class="empty"><img src="assets/flag.svg" alt="">
      <h3>Área do staff</h3><p>Você não tem a permissão <b>srv1.arrancada</b>.</p></div>`;
  }

  const tracks = state.tracks || [];
  const blips = state.blips || [];

  const blipRows = blips.map((b) => `<tr class="blip-card" data-blip="${esc(b.id)}">
      <td><b>${esc(b.label || b.id)}</b><br><span class="sub">${b.moved ? "posição salva" : "sem posição própria"}</span></td>
      <td>
        <div class="form-row">
          <label class="field">X <input data-field="x" type="number" step="0.1" value="${Number(b.x || 0).toFixed(2)}"></label>
          <label class="field">Y <input data-field="y" type="number" step="0.1" value="${Number(b.y || 0).toFixed(2)}"></label>
          <label class="field">Z <input data-field="z" type="number" step="0.1" value="${Number(b.z || 0).toFixed(2)}"></label>
        </div>
      </td>
      <td class="actions" style="display:flex;gap:6px;flex-wrap:wrap">
        <button class="btn primary" data-act="blip-save">Salvar blip</button>
        <button class="btn" data-act="blip-here">Usar minha posição</button>
        <button class="btn" data-act="blip-tp">Ir</button>
        <button class="btn ghost" data-act="blip-reset">Resetar</button>
      </td>
    </tr>`).join("");

  return `
    <div class="card">
      <h3>Pistas</h3>
      <p class="sub">Cada pista tem seus próprios pontos, checkpoints e teste. Cadastre andando até o local e clicando em <b>Usar minha posição</b> — o servidor valida e grava.</p>
      <div class="actions" style="margin-top:10px">
        <button class="btn" data-act="map-editor">Editor completo (props, peds, textos)</button>
        <button class="btn" data-act="map-build">Construir pistas</button>
        <button class="btn" data-act="map-clear">Limpar props</button>
        <button class="btn" data-act="map-preview">Preview aqui</button>
      </div>
    </div>

    ${tracks.map(trackPointsCard).join("") || '<div class="empty"><h3>Sem pistas</h3></div>'}

    <div class="card" style="margin-top:14px">
      <h3>Blips das pistas</h3>
      <p class="sub">Sem posição salva o blip fica na largada. Salvar grava em <b>data/blips.json</b> e atualiza o mapa de todos na hora.</p>
      ${blipRows ? `<table style="margin-top:10px"><tbody>${blipRows}</tbody></table>` : '<p class="sub">Nenhuma pista com blip no config.</p>'}
    </div>`;
}

function renderNpcs() {
  if (!state.isStaff) {
    return `<div class="empty"><img src="assets/flag.svg" alt="">
      <h3>Área do staff</h3><p>Você não tem a permissão <b>srv1.arrancada</b>.</p></div>`;
  }

  const roles = {
    ticket: "Bilheteria",
    bookie: "Apostas",
    cashier: "Caixa",
    inspector: "Vistoria",
    crowd: "Torcida",
  };

  const list = state.npcs || [];
  const rows = list.map((npc) => {
    const status = npc.removed
      ? '<span class="tag bad">removido</span>'
      : npc.source === "added"
        ? '<span class="tag warn">adicionado</span>'
        : '<span class="tag ok">config</span>';
    const pos = npc.x
      ? `${t2(npc.x)}, ${t2(npc.y)}, ${t2(npc.z)}`
      : "—";

    const actions = [
      npc.x ? `<button class="btn" data-act="npc-tp" data-x="${npc.x}" data-y="${npc.y}" data-z="${npc.z}">TP</button>` : "",
      `<button class="btn" data-act="npc-edit" data-id="${esc(npc.id)}">Editar</button>`,
      !npc.removed ? `<button class="btn" data-act="npc-move" data-id="${esc(npc.id)}">Mover aqui</button>` : "",
      npc.source === "added"
        ? `<button class="btn danger" data-act="npc-delete" data-id="${esc(npc.id)}">Excluir</button>`
        : npc.removed
          ? `<button class="btn" data-act="npc-restore" data-id="${esc(npc.id)}">Restaurar</button>`
          : `<button class="btn danger" data-act="npc-remove" data-id="${esc(npc.id)}">Remover</button>`,
    ].filter(Boolean).join("");

    return `<tr style="${npc.removed ? "opacity:.5" : ""}">
      <td><b>${esc(npc.label)}</b><br><small>${esc(npc.id)}</small></td>
      <td>${esc(npc.track || "custom")}</td>
      <td>${esc(roles[npc.role] || npc.role || "—")}</td>
      <td><code>${esc(npc.model || "—")}</code></td>
      <td class="mono">${pos}</td>
      <td>${status}</td>
      <td><div class="actions">${actions}</div></td>
    </tr>`;
  }).join("");

  return `
    <div class="card">
      <h3>NPCs de operação</h3>
      <p class="sub">Os NPCs de config são a base. O que for adicionado/editado aqui fica em <b>data/npcs.json</b> e é aplicado para todos os clientes. “Mover aqui” usa a sua posição e o seu heading.</p>
      <div class="actions" style="margin-top:10px">
        <button class="btn primary" data-act="npc-add">Adicionar NPC</button>
        <button class="btn danger" data-act="npc-reset">Restaurar padrão</button>
      </div>
    </div>
    <div class="card" style="margin-top:14px">
      <h3>Lista</h3>
      ${list.length ? `<table>
        <thead><tr><th>NPC</th><th>Pista</th><th>Função</th><th>Modelo</th><th>Posição</th><th>Status</th><th>Ações</th></tr></thead>
        <tbody>${rows}</tbody>
      </table>` : '<div class="empty"><h3>Sem NPCs</h3><p>Adicione o primeiro na sua posição.</p></div>'}
    </div>`;
}

function renderStaff() {
  if (!state.isStaff) {
    return `<div class="empty"><img src="assets/flag.svg" alt="">
      <h3>Área do staff</h3><p>Você não tem a permissão <b>srv1.arrancada</b>.</p></div>`;
  }

  const e = state.event;
  const st = e ? e.status : null;

  const createForm = `
    <div class="card">
      <h3>Novo evento</h3>
      <div class="form-row">
        <label class="field">Pista
          <select id="f-track">
            <option value="lsia">LSIA — Sul (1/4)</option>
            <option value="sandy">Sandy — Norte (1/8)</option>
            <option value="dragclean">Sandy — Drag Clean (1/4)</option>
          </select>
        </label>
        <label class="field">Modo
          <select id="f-mode">
            <option value="solo">Solo</option>
            <option value="duel" selected>1x1</option>
            <option value="dupla">Dupla eliminação</option>
            <option value="test">Test &amp; tune</option>
          </select>
        </label>
        <label class="field">Classe
          <select id="f-class">
            <option value="livre">Livre</option>
            <option value="street">Street</option>
            <option value="pro">Pro</option>
          </select>
        </label>
        <label class="field">&nbsp;
          <button class="btn primary" data-act="create" ${e && e.status !== "finished" ? "disabled" : ""}>Criar evento</button>
        </label>
      </div>
      ${e ? `<p class="sub">Já existe evento #${e.id} (${esc(STATUS_LABEL[e.status] || e.status)}). Finalize-o antes de criar outro.</p>` : ""}
    </div>`;

  const disabled = (cond) => (cond ? "disabled" : "");

  const actions = `
    <div class="card" style="margin-top:14px">
      <h3>Operação</h3>
      <div class="actions">
        <button class="btn" data-act="open" ${disabled(st !== "draft")}>Abrir inscrições</button>
        <button class="btn" data-act="close" ${disabled(st !== "entries_open")}>Fechar inscrições</button>
        <button class="btn" data-act="pair" ${disabled(st !== "entries_closed")}>Sortear chave</button>
        <button class="btn" data-act="call" ${disabled(st !== "running")}>Chamar par</button>
        <button class="btn primary" data-act="start" ${disabled(st !== "running")}>Iniciar bateria</button>
        <button class="btn danger" data-act="cancel" ${disabled(st !== "running")}>Cancelar bateria</button>
        <button class="btn danger" data-act="finish" ${disabled(!e || st === "finished")}>Finalizar evento</button>
      </div>
      <p class="sub" style="margin-top:10px">O tempo é medido no servidor; o painel só dispara a operação.</p>
    </div>`;

  const money = `
    <div class="card" style="margin-top:14px">
      <h3>Taxa e premiação</h3>
      <div class="form-row">
        <label class="field">Taxa de inscrição (R$)
          <input id="f-fee" type="number" min="0" step="50" value="${Number((e && e.entryFee) || 0)}" ${disabled(st === "running" || st === "finished")}>
        </label>
        <label class="field">Premiação total (R$)
          <input id="f-prize" type="number" min="0" step="100" value="${Number((e && e.prizePool) || 0)}" ${disabled(st === "running" || st === "finished")}>
        </label>
        <label class="field">&nbsp;
          <button class="btn" data-act="set-fee" ${disabled(!e || st === "running" || st === "finished")}>Salvar valores</button>
        </label>
      </div>
      <p class="sub">A taxa é cobrada na inscrição (dinheiro + banco) e devolvida ao sair antes do fechamento. O prêmio é pago no encerramento: 70% campeão e 30% vice (100% se não houver vice). Quem estiver offline recebe no caixa do NPC.</p>
    </div>`;

  const log = actionLog.length
    ? `<div class="log">${actionLog.map((l) =>
        `<div>[${l.t}] <b>${esc(l.name)}</b> — ${esc(l.msg)}</div>`).join("")}</div>`
    : "";

  return createForm + actions + money + (log ? `<div class="card" style="margin-top:14px"><h3>Últimas ações</h3>${log}</div>` : "");
}

/* ---------------------------------------------------------------- actions */

async function load() {
  const data = await nui("load", {});
  if (!data || data.ok === false) {
    toast("Falha ao carregar o painel", "err");
    return;
  }
  state = data;
  render();
}

function confirmAction(text) {
  return new Promise((resolve) => {
    $("#modal-text").textContent = text;
    $("#modal").classList.remove("hidden");

    const done = (v) => {
      $("#modal").classList.add("hidden");
      $("#modal-yes").onclick = null;
      $("#modal-no").onclick = null;
      resolve(v);
    };

    $("#modal-yes").onclick = () => done(true);
    $("#modal-no").onclick = () => done(false);
  });
}

let npcEditing = null;

function openNpcModal(npc) {
  npcEditing = npc || null;
  $("#npc-modal-title").textContent = npc ? "Editar NPC" : "Novo NPC";
  $("#npc-model").value = npc ? (npc.model || "") : "s_m_m_autoshop_01";
  $("#npc-label").value = npc ? (npc.label || "") : "NPC";
  $("#npc-role").value = npc ? (npc.role || "crowd") : "crowd";
  $("#npc-modal-hint").textContent = npc
    ? "A posição não muda aqui; use “Mover aqui” na lista."
    : "O NPC será criado na sua posição atual (solo), com o seu heading.";
  $("#npcModal").classList.remove("hidden");
}

function closeNpcModal() {
  $("#npcModal").classList.add("hidden");
  npcEditing = null;
}

async function saveNpcModal() {
  const payload = {
    model: ($("#npc-model") || {}).value || "",
    label: ($("#npc-label") || {}).value || "",
    role: ($("#npc-role") || {}).value || "crowd",
  };

  const res = npcEditing
    ? await nui("npcEdit", { id: npcEditing.id, ...payload })
    : await nui("npcAdd", payload);

  const ok = res && res.ok;
  toast((res && res.msg) || (ok ? "NPC salvo" : "falhou"), ok ? "ok" : "err");
  if (ok) {
    closeNpcModal();
    await load();
  }
}

async function runAction(name, args) {
  const res = await nui("action", { name, args: args || {} });
  const ok = res && res.ok;
  const msg = (res && res.msg) || (ok ? "ok" : "falhou");

  toast(msg, ok ? "ok" : "err");
  actionLog.unshift({ t: new Date().toLocaleTimeString("pt-BR"), name, msg, ok });
  actionLog = actionLog.slice(0, 8);

  await load();
}

async function runMapAction(name, track) {
  const res = await nui("mapAction", { name, track });
  const ok = res && res.ok;
  const msg = (res && res.msg) || (ok ? "ok" : "falhou");

  toast(msg, ok ? "ok" : "err");
  actionLog.unshift({ t: new Date().toLocaleTimeString("pt-BR"), name: `mapa:${name}`, msg, ok });
  actionLog = actionLog.slice(0, 8);

  // a calibração é salva em thread no servidor; dá um tempo antes de reler
  if (name === "calibrate" && ok) await new Promise((r) => setTimeout(r, 700));
  await load();
}

/* ---------------------------------------------------------------- events */

content.addEventListener("click", async (ev) => {
  const btn = ev.target.closest("[data-act]");
  if (!btn) return;

  const act = btn.dataset.act;

  if (act === "npc-add") {
    openNpcModal(null);
    return;
  }

  if (act === "npc-edit") {
    const npc = (state.npcs || []).find((n) => n.id === btn.dataset.id);
    if (npc) openNpcModal(npc);
    return;
  }

  if (act === "npc-move") {
    const res = await nui("npcMove", { id: btn.dataset.id });
    const ok = res && res.ok;
    toast((res && res.msg) || (ok ? "NPC movido" : "falhou"), ok ? "ok" : "err");
    if (ok) await load();
    return;
  }

  if (act === "npc-tp") {
    await nui("npcTeleport", {
      x: Number(btn.dataset.x), y: Number(btn.dataset.y), z: Number(btn.dataset.z),
    });
    return;
  }

  if (act === "npc-delete") {
    if (await confirmAction("Excluir este NPC adicionado?")) {
      await runAction("npc_delete", { id: btn.dataset.id });
    }
    return;
  }

  if (act === "npc-remove") {
    if (await confirmAction("Remover este NPC da operação? Ele pode ser restaurado depois.")) {
      await runAction("npc_remove", { id: btn.dataset.id });
    }
    return;
  }

  if (act === "npc-restore") {
    await runAction("npc_restore", { id: btn.dataset.id });
    return;
  }

  if (act === "npc-reset") {
    if (await confirmAction("Restaurar todos os NPCs para o config.lua?")) {
      await runAction("npc_reset", {});
    }
    return;
  }

  if (act === "point-save") {
    const card = btn.closest(".track-card");
    if (!card) return;
    const kind = btn.dataset.kind || "start";
    const here = await nui("racewars:here", {});
    if (!here || !here.ok) {
      toast("Não consegui pegar a sua posição.", "err");
      return;
    }
    await runAction("pointSave", {
      track: card.dataset.track, kind,
      x: here.x, y: here.y, z: here.z, heading: here.heading,
    });
    return;
  }

  if (act === "point-del") {
    const card = btn.closest(".track-card");
    if (!card) return;
    const index = btn.dataset.index ? Number(btn.dataset.index) : undefined;
    await runAction("pointDelete", {
      track: card.dataset.track, kind: btn.dataset.kind, index,
    });
    return;
  }

  if (act === "interaction-save") {
    const card = btn.closest(".track-card");
    if (!card) return;
    const itype = btn.dataset.itype || "treino";
    const here = await nui("racewars:here", {});
    if (!here || !here.ok) {
      toast("Não consegui pegar a sua posição.", "err");
      return;
    }
    await runAction("interactionSave", {
      track: card.dataset.track, itype,
      x: here.x, y: here.y, z: here.z, heading: here.heading,
    });
    return;
  }

  if (act === "interaction-del") {
    const card = btn.closest(".track-card");
    if (!card) return;
    if (!(await confirmAction("Remover este local de interação?"))) return;
    await runAction("interactionDelete", {
      track: card.dataset.track, index: Number(btn.dataset.index),
    });
    return;
  }

  if (act === "point-tp") {
    const res = await nui("racewars:teleport", {
      x: Number(btn.dataset.x), y: Number(btn.dataset.y), z: Number(btn.dataset.z),
    });
    toast(res && res.ok ? "Teleportado." : "Não consegui teleportar.", res && res.ok ? "ok" : "err");
    return;
  }

  if (act === "test-start") {
    const card = btn.closest(".track-card");
    if (!card) return;
    const res = await nui("action", { name: "testStart", args: { track: card.dataset.track } });
    const ok = res && res.ok;
    toast((res && res.msg) || (ok ? "teste iniciado" : "falhou"), ok ? "ok" : "err");
    if (ok) nui("close", {});
    else await load();
    return;
  }

  if (act === "test-stop") {
    await runAction("testStop", {});
    return;
  }

  if (act === "test-spawn") {
    const card = btn.closest(".track-card");
    if (!card) return;
    const res = await nui("action", { name: "testSpawn", args: { track: card.dataset.track } });
    const ok = res && res.ok;
    toast((res && res.msg) || (ok ? "teleportado" : "falhou"), ok ? "ok" : "err");
    if (ok) nui("close", {});
    return;
  }

  if (act === "map-editor") {
    openMapFrame();
    return;
  }

  if (act === "map-save" || act === "map-here" || act === "map-nudge") {
    const card = btn.closest(".track-card");
    if (!card) return;
    const track = card.dataset.track;
    const field = (name) => card.querySelector(`[data-field="${name}"]`);
    const read = () => ({
      x: Number((field("x") || {}).value || 0),
      y: Number((field("y") || {}).value || 0),
      z: Number((field("z") || {}).value || 0),
      bearing: Number((field("bearing") || {}).value || 0),
    });

    let values = read();

    if (act === "map-here") {
      const here = await nui("racewars:here", {});
      if (!here || !here.ok) {
        toast("Não consegui pegar a sua posição.", "err");
        return;
      }
      values = { x: here.x, y: here.y, z: here.z, bearing: here.heading };
      field("x").value = Number(values.x).toFixed(2);
      field("y").value = Number(values.y).toFixed(2);
      field("z").value = Number(values.z).toFixed(2);
      field("bearing").value = Number(values.bearing).toFixed(1);
    }

    if (act === "map-nudge") {
      const op = btn.dataset.nudge || "";
      const step = Number(btn.dataset.step || 1);
      const key = op.replace(/[+-]$/, "");
      const sign = op.endsWith("-") ? -1 : 1;
      if (!(key in values)) return;
      values[key] = values[key] + sign * step;
      if (key === "bearing") values.bearing = ((values.bearing % 360) + 360) % 360;
      field(key).value = Number(values[key]).toFixed(key === "bearing" ? 1 : 2);
    }

    await runAction("trackSave", {
      track, x: values.x, y: values.y, z: values.z, bearing: values.bearing,
    });
    return;
  }

  if (act === "blip-save" || act === "blip-here" || act === "blip-nudge") {
    const card = btn.closest(".blip-card");
    if (!card) return;
    const blip = card.dataset.blip;
    const field = (name) => card.querySelector(`[data-field="${name}"]`);
    const read = () => ({
      x: Number((field("x") || {}).value || 0),
      y: Number((field("y") || {}).value || 0),
      z: Number((field("z") || {}).value || 0),
    });

    let values = read();

    if (act === "blip-here") {
      const here = await nui("racewars:here", {});
      if (!here || !here.ok) {
        toast("Não consegui pegar a sua posição.", "err");
        return;
      }
      values = { x: here.x, y: here.y, z: here.z };
      for (const key of ["x", "y", "z"]) field(key).value = Number(values[key]).toFixed(2);
    }

    if (act === "blip-nudge") {
      const op = btn.dataset.nudge || "";
      const step = Number(btn.dataset.step || 1);
      const key = op.replace(/[+-]$/, "");
      const sign = op.endsWith("-") ? -1 : 1;
      if (!(key in values)) return;
      values[key] = values[key] + sign * step;
      field(key).value = Number(values[key]).toFixed(2);
    }

    await runAction("blipSave", { blip, x: values.x, y: values.y, z: values.z });
    return;
  }

  if (act === "blip-reset") {
    const card = btn.closest(".blip-card");
    if (!card) return;
    await runAction("blipReset", { blip: card.dataset.blip });
    return;
  }

  if (act === "blip-tp") {
    const card = btn.closest(".blip-card");
    if (!card) return;
    const read = (name) => Number((card.querySelector(`[data-field="${name}"]`) || {}).value || 0);
    const res = await nui("racewars:teleport", { x: read("x"), y: read("y"), z: read("z") });
    toast(res && res.ok ? "Teleportado para o blip." : "Não consegui teleportar.", res && res.ok ? "ok" : "err");
    return;
  }

  if (act === "entry-dq") {
    const name = btn.closest("tr") ? btn.closest("tr").querySelector("td:nth-child(2)").textContent.trim() : "este piloto";
    if (await confirmAction(`Desclassificar ${name}? As baterias pendentes viram W.O.`)) {
      await runAction("dq", { entryId: Number(btn.dataset.id) });
    }
    return;
  }

  if (act === "entry-manual") {
    const target = (($("#f-entry") || {}).value || "").trim();
    if (!target) {
      toast("Informe o ID ou citizenid.", "err");
      return;
    }
    await runAction("manualEntry", { target });
    return;
  }

  if (act === "run-winner") {
    await runAction("editResult", {
      runId: Number(btn.dataset.run),
      winner: btn.dataset.side,
    });
    return;
  }

  if (act === "set-fee") {
    await runAction("setFee", {
      fee: Number((($("#f-fee") || {}).value || 0)),
      prize: Number((($("#f-prize") || {}).value || 0)),
    });
    return;
  }

  if (act.startsWith("map-")) {
    const map = {
      "map-build": "build",
      "map-clear": "clear",
      "map-preview": "preview",
      "map-calibrate": "calibrate",
      "map-tp": "teleport",
    };
    const card = btn.closest(".track-card");
    const track = btn.dataset.track || (card && card.dataset.track) || undefined;
    await runMapAction(map[act], track);
    return;
  }

  if (act === "goto-staff") {
    tab = "staff";
    render();
    return;
  }

  if (act === "create") {
    const track = ($("#f-track") || {}).value;
    const mode = ($("#f-mode") || {}).value;
    const klass = ($("#f-class") || {}).value;
    if (!track || !mode || !klass) return;
    await runAction("create", { track, mode, class: klass });
    return;
  }

  if (act === "cancel") {
    const ok = await confirmAction("Cancelar a bateria em andamento? O par volta para a fila.");
    if (!ok) return;
  }

  await runAction(act, {});
});

$("#btn-close").addEventListener("click", () => nui("close", {}));
$("#map-frame-close").addEventListener("click", () => closeMapFrame(true));
$("#npc-cancel").addEventListener("click", closeNpcModal);
$("#npc-save").addEventListener("click", saveNpcModal);

window.addEventListener("keydown", (ev) => {
  if (ev.key === "Escape") {
    if (!$("#npcModal").classList.contains("hidden")) {
      closeNpcModal();
      return;
    }
    nui("close", {});
  }
});

/* ---------------------------------------------------------------- tree */

let treeTimers = [];

function clearTree() {
  treeTimers.forEach((t) => clearTimeout(t));
  treeTimers = [];

  const tree = $("#tree");
  if (!tree) return;
  tree.querySelectorAll(".light").forEach((l) => l.classList.remove("on"));
  const label = $("#tree-label");
  if (label) {
    label.classList.remove("go");
    label.textContent = "STAGE";
  }
}

function showTree(delay) {
  clearTree();

  const tree = $("#tree");
  const label = $("#tree-label");
  if (!tree || !label) return;

  tree.classList.remove("hidden");
  delay = Math.max(0, Number(delay) || 0);

  const ambers = tree.querySelectorAll(".light.amber");
  const green = tree.querySelector(".light.green");

  [0, 1, 2].forEach((i) => {
    const at = Math.max(0, delay - (3 - i) * 500);
    treeTimers.push(setTimeout(() => ambers[i].classList.add("on"), at));
  });

  treeTimers.push(setTimeout(() => {
    ambers.forEach((a) => a.classList.remove("on"));
    green.classList.add("on");
    label.textContent = "GO!";
    label.classList.add("go");
  }, delay));

  treeTimers.push(setTimeout(() => tree.classList.add("hidden"), delay + 900));
}

window.addEventListener("message", (ev) => {
  const data = ev.data || {};
  const frame = $("#map-iframe");

  // Mensagens do RaceWars (usa `action`) vão para o iframe do editor.
  if (data.action) {
    if (frame && frame.contentWindow) frame.contentWindow.postMessage(data, "*");
    const holder = $("#map-frame");
    if (holder && data.action === "open") holder.classList.remove("hidden");
    if (holder && data.action === "close") holder.classList.add("hidden");
    return;
  }

  if (data.type === "minimize") {
    $("#app").classList.add("hidden");
    const holder = $("#map-frame");
    if (holder) holder.classList.add("hidden");
  }

  if (data.type === "restore") {
    $("#app").classList.remove("hidden");
  }

  if (data.type === "open") {
    $("#app").classList.remove("hidden");
    closeMapFrame(false);
    tab = "dashboard";
    load();
  }

  if (data.type === "close") {
    $("#app").classList.add("hidden");
    closeMapFrame(false);
    closeNpcModal();
  }

  if (data.type === "tree") {
    showTree(data.delay);
  }

  if (data.type === "treeAbort") {
    clearTree();
    $("#tree").classList.add("hidden");
  }
});

/* ---------------------------------------------------------------- preview (dev)
   Abre o painel fora do jogo com dados de exemplo:
   index.html?mock=1&tab=staff
*/
(function previewMode() {
  const params = new URLSearchParams(location.search);
  if (!params.has("mock")) return;

  state = {
    ok: true,
    isStaff: true,
    event: { id: 12, track: "lsia", mode: "dupla", class: "livre", status: "running", round: 2 },
    entries: [
      { id: 1, name: "Vini DR", vehicle: "Sultan RS", status: "confirmed" },
      { id: 2, name: "Kelvin", vehicle: "Banshee", status: "confirmed" },
      { id: 3, name: "Nando", vehicle: "Elegy RH8", status: "confirmed" },
      { id: 4, name: "Bia", vehicle: "Jester RR", status: "confirmed" },
    ],
    runs: [
      { id: 1, round: 1, bracket: "wb", status: "finished", a: "Vini DR", b: "Bia", aId: 1, bId: 4, winner: 1, etA: 12.412, etB: 13.088 },
      { id: 2, round: 1, bracket: "wb", status: "finished", a: "Kelvin", b: "Nando", aId: 2, bId: 3, winner: 3, etA: 12.905, etB: 12.771 },
      { id: 3, round: 2, bracket: "wb", status: "scheduled", a: "Vini DR", b: "Nando", aId: 1, bId: 3, winner: null, etA: null, etB: null },
      { id: 4, round: 1, bracket: "lb", status: "scheduled", a: "Bia", b: "Kelvin", aId: 4, bId: 2, winner: null, etA: null, etB: null },
    ],
    ranking: [
      { name: "Vini DR", points: 185, events: 6 },
      { name: "Nando", points: 160, events: 5 },
      { name: "Kelvin", points: 120, events: 5 },
      { name: "Bia", points: 95, events: 4 },
    ],
    records: [
      { name: "Vini DR", et: 12.181, trap: 187.4, rt: 0.092, created_at: "2026-11-07 22:14:00" },
      { name: "Nando", et: 12.301, trap: 184.1, rt: 0.115, created_at: "2026-11-06 21:50:00" },
      { name: "Kelvin", et: 12.442, trap: 181.9, rt: 0.141, created_at: "2026-11-06 21:38:00" },
    ],
    track: { label: "LSIA — Arrancada Sul", distance: 402.34 },
    tracks: [
      { id: "lsia", label: "LSIA — Arrancada Sul", origin: { x: 10.0, y: 20.0, z: 30.0 }, bearing: 30.0, distance: 402.34, calibrated: false },
      { id: "sandy", label: "Sandy — Norte", origin: { x: 1700.0, y: 3200.0, z: 41.0 }, bearing: 330.0, distance: 201.16, calibrated: false },
      { id: "dragclean", label: "Sandy — Drag Clean", origin: { x: 1720.0, y: 3250.0, z: 41.0 }, bearing: 255.6, distance: 398.26, calibrated: true },
    ],
    blips: [
      { id: "lsia", label: "LSIA — Arrancada Sul", x: 10.0, y: 20.0, z: 30.0, sprite: 315, color: 1, scale: 1.0, moved: false },
      { id: "sandy", label: "Sandy — Norte", x: 1700.0, y: 3200.0, z: 41.0, sprite: 315, color: 1, scale: 1.0, moved: true },
      { id: "dragclean", label: "Sandy — Drag Clean", x: 1720.0, y: 3250.0, z: 41.0, sprite: 315, color: 1, scale: 1.0, moved: false },
    ],
    series: {
      id: 3, name: "Copa LSIA", track: "lsia", class: "livre", status: "open",
      stages: [
        { id: 10, stage_no: 1, status: "finished", created_at: "2026-10-18 20:00:00" },
        { id: 11, stage_no: 2, status: "finished", created_at: "2026-10-25 20:00:00" },
        { id: 12, stage_no: 3, status: "running", created_at: "2026-11-08 20:00:00" },
      ],
      standings: [
        { name: "Vini DR", points: 260, events: 3 },
        { name: "Nando", points: 225, events: 3 },
        { name: "Kelvin", points: 180, events: 3 },
        { name: "Bia", points: 140, events: 2 },
      ],
    },
    bets: {
      a: "Vini DR",
      b: "Nando",
      rake: 0.10,
      pool: { a: 4500, b: 3200, count: 6 },
      list: [
        { name: "Bia", lane: "a", amount: 1000, status: "pending", payout: null },
        { name: "Kelvin", lane: "b", amount: 700, status: "pending", payout: null },
        { name: "Rafa", lane: "a", amount: 2500, status: "pending", payout: null },
        { name: "Duda", lane: "b", amount: 1500, status: "pending", payout: null },
        { name: "Igor", lane: "a", amount: 1000, status: "pending", payout: null },
        { name: "Léo", lane: "b", amount: 1000, status: "pending", payout: null },
      ],
    },
  };

  tab = params.get("tab") || "dashboard";
  document.getElementById("app").classList.remove("hidden");
  render();

  if (params.has("tree")) {
    setTimeout(() => showTree(2500), 300);
  }

  const mockTrace = (et, rt, exp) => {
    const total = et + rt;
    const out = [];
    for (let ms = 0; ms <= total * 1000; ms += 40) {
      const s = ms / 1000;
      const f = Math.max(0, Math.min(1, (s - rt) / et));
      const d = -6 + 408.34 * Math.pow(f, exp);
      const prev = out[out.length - 1];
      const v = prev ? ((d - prev.d) / ((ms - prev.t) / 1000)) * 3.6 : 0;
      out.push({ t: ms, d: +d.toFixed(1), v: Math.round(v) });
    }
    return out;
  };

  window.__MOCK_ANALYSIS__ = {
    ok: true,
    isStaff: true,
    __startT: 6.2,
    run: {
      id: 3, round: 2, bracket: "wb", status: "finished", winner: 1,
      etA: 11.2, etB: 11.6, rtA: 0.112, rtB: 0.094, trapA: 187.4, trapB: 183.9,
      a: { id: 1, name: "Vini DR", vehicle: "Sultan RS" },
      b: { id: 3, name: "Nando", vehicle: "Elegy RH8" },
    },
    track: { id: "lsia", label: "LSIA — Arrancada Sul", distance: 402.34 },
    traces: { a: mockTrace(11.2, 0.112, 1.45), b: mockTrace(11.6, 0.094, 1.65) },
    runs: [{ id: 3, label: "#3 R2  11.200 x 11.600" }],
  };
})();
