const $ = (sel) => document.querySelector(sel);

let state = null;
let plate = null;

function esc(v) {
  return String(v == null ? "" : v).replace(/[&<>"']/g, (c) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  }[c]));
}

function nui(name, data) {
  return fetch(`https://srv1_oficina/${name}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data || {}),
  }).then((r) => r.json()).catch(() => null);
}

function toast(text) {
  const el = document.createElement("div");
  el.className = "toast";
  el.textContent = text;
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 3500);
}

function fmt(v, d) {
  if (v == null || v === "") return "—";
  return Number(v).toFixed(d || 0);
}

function tireLabel(id) {
  return { street: "Street", radial: "Radial", slick: "Slick" }[id] || id;
}

function renderBadges(d) {
  const wear = d.wear;
  const badges = [
    { text: d.vehicle.class, cls: "" },
    { text: d.vehicle.drive, cls: "" },
    { text: tireLabel(d.specs.tire), cls: "" },
    { text: `Motor ${wear.engine}%`, cls: wear.engine >= 20 ? "warn" : "ok" },
    { text: `Lataria ${wear.body}%`, cls: wear.body >= 30 ? "warn" : "" },
    { text: `Combustível ${wear.fuel}%`, cls: wear.fuel < 25 ? "bad" : "" },
    { text: `Banco R$ ${d.money || 0}`, cls: "" },
  ];

  $("#badges").innerHTML = badges.map((b) =>
    `<span class="tag ${b.cls}">${esc(b.text)}</span>`
  ).join("");
}

function renderStats(d) {
  const s = d.specs;
  const cards = [
    ["Potência", `${s.power} hp`, "estimada"],
    ["Peso", `${s.weight} kg`, "com redução"],
    ["Relação", `${fmt(s.pwr, 1)} hp/t`, "potência/peso"],
    ["ET estimado", `${fmt(s.et, 2)} s`, "1/4 milha"],
    ["Trap", `${s.trap} km/h`, "velocidade final"],
  ];

  $("#stats").innerHTML = cards.map(([title, big, sub]) => `
    <div class="card"><h3>${title}</h3><div class="big">${esc(big)}</div>
    <div class="sub">${esc(sub)}</div></div>`).join("");
}

function renderBars(d) {
  const b = d.build;
  const rows = [
    ["Motor", b.engine, 4],
    ["Turbo", b.turbo, 1],
    ["Câmbio", b.transmission, 3],
    ["Freio", b.brakes, 3],
    ["Suspensão", b.suspension, 3],
    ["Peso", b.weightReduction, 4],
  ];

  $("#bars").innerHTML = rows.map(([label, value, max]) => {
    const pct = Math.max(0, Math.min(100, (value / max) * 100));
    return `<div class="bar-row">
      <span>${label}</span>
      <div class="bar"><i style="width:${pct}%"></i></div>
      <b>${value}/${max}</b>
    </div>`;
  }).join("");
}

function drawDyno(dyno) {
  const canvas = $("#dyno");
  if (!canvas) return;

  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const m = 38;

  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = "#07090d";
  ctx.fillRect(0, 0, W, H);

  const minRpm = dyno[0].rpm;
  const maxRpm = dyno[dyno.length - 1].rpm;
  const maxHp = Math.max(...dyno.map((p) => p.hp)) * 1.12;

  const xOf = (rpm) => m + ((rpm - minRpm) / (maxRpm - minRpm)) * (W - m * 2);
  const yOf = (hp) => H - m - (hp / maxHp) * (H - m * 2);

  ctx.strokeStyle = "#1d2430";
  ctx.fillStyle = "#8b93a7";
  ctx.font = "10px Segoe UI";

  for (let i = 0; i <= 4; i++) {
    const y = m + (i / 4) * (H - m * 2);
    ctx.beginPath();
    ctx.moveTo(m, y);
    ctx.lineTo(W - m, y);
    ctx.stroke();
    ctx.fillText(`${Math.round(maxHp * (1 - i / 4))}`, 8, y + 3);
  }

  for (let i = 0; i <= 4; i++) {
    const rpm = minRpm + (i / 4) * (maxRpm - minRpm);
    const x = xOf(rpm);
    ctx.fillText(`${Math.round(rpm / 1000)}k`, x - 8, H - m + 16);
  }

  ctx.beginPath();
  dyno.forEach((p, i) => {
    const x = xOf(p.rpm);
    const y = yOf(p.hp);
    if (i === 0) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  });
  ctx.strokeStyle = "#ff3b30";
  ctx.lineWidth = 2.5;
  ctx.stroke();
  ctx.lineWidth = 1;

  const peak = dyno.reduce((a, b) => (b.hp > a.hp ? b : a));
  const px = xOf(peak.rpm);
  const py = yOf(peak.hp);

  ctx.fillStyle = "#ffb020";
  ctx.beginPath();
  ctx.arc(px, py, 4, 0, Math.PI * 2);
  ctx.fill();

  ctx.fillStyle = "#e8ecf4";
  ctx.font = "11px Segoe UI";
  ctx.fillText(`${peak.hp} hp @ ${peak.rpm} rpm`, px - 40, py - 12);
}

function renderInjection(d) {
  const current = d.injection.current;
  const options = d.injection.options || [];

  $("#injection").innerHTML = options.map((o) =>
    `<button class="btn ${o.id === current ? "active" : ""}" data-map="${o.id}">${esc(o.label)}</button>`
  ).join("");

  const hints = {
    economy: "Menos potência, menos calor e menos desgaste.",
    normal: "Equilíbrio entre potência e durabilidade.",
    race: "Mais potência, mais calor e desgaste acelerado.",
  };
  $("#inj-hint").textContent = hints[current] || "—";

  $("#injection").querySelectorAll("[data-map]").forEach((btn) => {
    btn.addEventListener("click", () => setInjection(btn.dataset.map));
  });
}

function renderParts(d) {
  const rows = (d.parts || []).map((p) => {
    const cls = p.wear >= 50 ? "bad" : p.wear >= 25 ? "warn" : "ok";
    const repair = p.repairCost > 0
      ? `<button class="btn sm" data-repair="${p.key}">R$ ${p.repairCost}</button>`
      : `<button class="btn sm" disabled>—</button>`;
    const upgrade = p.upgradeCost != null
      ? `<button class="btn sm" data-upgrade="${p.key}">R$ ${p.upgradeCost}</button>`
      : "—";

    return `<tr>
      <td>${esc(p.label)}</td>
      <td class="mono">${p.level}/${p.max}</td>
      <td><div class="bar small"><i style="width:${p.wear}%"></i></div></td>
      <td class="mono ${cls}">${p.wear}%</td>
      <td>${repair}</td>
      <td>${upgrade}</td>
    </tr>`;
  }).join("");

  $("#parts").innerHTML = rows;
  $("#money").textContent = `Banco: R$ ${d.money || 0}`;

  $("#parts").querySelectorAll("[data-repair]").forEach((btn) => {
    btn.addEventListener("click", () => shopAction("repair", btn.dataset.repair));
  });

  $("#parts").querySelectorAll("[data-upgrade]").forEach((btn) => {
    btn.addEventListener("click", () => shopAction("upgrade", btn.dataset.upgrade));
  });
}

async function shopAction(kind, part) {
  const res = await nui(kind, { plate, part });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha na operação.");
    return;
  }

  state = res;
  render(res);
  toast(res.msg || "Feito.");
}

function repCard(rep, extra) {
  return `<div class="rep-tier">${esc(rep.tier || "Novato")}</div>
    <div class="rep-score">${rep.score || 0} pts</div>
    <div class="rep-line"><span>Corridas</span><b>${rep.races || 0}</b></div>
    <div class="rep-line"><span>Vitórias</span><b>${rep.wins || 0}</b></div>
    <div class="rep-line"><span>Recordes</span><b>${rep.records || 0}</b></div>
    <div class="rep-line"><span>Melhor ET</span><b>${fmt(rep.bestEt, 3)}</b></div>
    ${extra || ""}`;
}

function renderReputation(d) {
  $("#driver-rep").innerHTML = repCard(d.driver || {}, "");
  $("#car-rep").innerHTML = repCard(d.car || {}, `<div class="rep-line"><span>Donos</span><b>${(d.car && d.car.owners) || 1}</b></div>`);

  const history = d.history || [];
  $("#history").innerHTML = history.length
    ? history.map((h) => `<div class="history-line">
        <span class="tag ${h.kind === "record" ? "warn" : "ok"}">${esc(h.kind)}</span>
        <span>${esc(h.detail || "")}</span>
        <small>${esc(String(h.created_at || "").slice(0, 10))}</small>
      </div>`).join("")
    : `<div class="sub">Sem vitórias ou recordes registrados.</div>`;
}

function renderTips(d) {
  $("#tips").innerHTML = (d.suggestions || []).map((s) =>
    `<div class="tip ${s.level}"><i></i><span>${esc(s.text)}</span></div>`
  ).join("");
}

function render(d) {
  $("#v-name").textContent = d.vehicle.label;
  $("#v-sub").textContent = `${d.vehicle.plate} · ${d.vehicle.class} · ${d.vehicle.drive}`;

  renderBadges(d);
  renderStats(d);
  renderBars(d);
  drawDyno(d.dyno || []);
  renderInjection(d);
  renderParts(d);
  renderReputation(d);
  renderTips(d);
}

function showError(data) {
  $("#v-name").textContent = "Sem dados";
  $("#v-sub").textContent = (data && data.msg) || "Entre em um veículo seu.";
  $("#badges").innerHTML = "";
  $("#stats").innerHTML = "";
  $("#bars").innerHTML = "";
  $("#injection").innerHTML = "";
  $("#tips").innerHTML = `<div class="tip warn"><i></i><span>${esc((data && data.msg) || "Veículo não encontrado.")}</span></div>`;
}

async function load() {
  const data = await nui("load", { plate });
  if (!data || data.ok === false) {
    showError(data);
    return;
  }
  state = data;
  render(data);
}

async function setInjection(map) {
  const res = await nui("setInjection", { plate, map });
  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha ao salvar o mapa.");
    return;
  }
  state = res;
  render(res);
  toast("Mapa de injeção atualizado.");
}

async function applyBuild() {
  const res = await nui("apply", { plate });
  toast(res && res.ok ? "Build aplicada no carro." : (res && res.msg) || "Falha ao aplicar.");
}

$("#btn-apply").addEventListener("click", applyBuild);

$("#btn-close").addEventListener("click", () => nui("close", {}));

window.addEventListener("keydown", (ev) => {
  if (ev.key === "Escape") nui("close", {});
});

window.addEventListener("message", (ev) => {
  const data = ev.data || {};

  if (data.type === "open") {
    plate = data.plate;
    $("#app").classList.remove("hidden");
    load();
  }

  if (data.type === "close") {
    $("#app").classList.add("hidden");
  }
});

/* preview fora do jogo: index.html?mock=1 */
(function preview() {
  if (!new URLSearchParams(location.search).has("mock")) return;

  const dyno = [];
  for (let rpm = 1000; rpm <= 7500; rpm += 250) {
    const x = (rpm - 1000) / 6500;
    const curve = 0.45 + 0.55 * Math.sin(Math.PI * Math.min(1, x * 0.95));
    dyno.push({ rpm, hp: Math.floor(292 * Math.max(0.25, curve)) });
  }

  const mock = {
    ok: true,
    vehicle: { model: "sultan", label: "Karin Sultan", plate: "ABC1D23", class: "street", drive: "AWD" },
    specs: { power: 292, weight: 1450, pwr: 201.4, et: 13.05, trap: 156, grip: 1.0, tire: "street" },
    build: { engine: 2, turbo: 0, transmission: 2, brakes: 1, suspension: 2, weightReduction: 1, injection: "normal" },
    wear: { engine: 8, body: 12, fuel: 72 },
    money: 12500,
    parts: [
      { key: "engine", label: "Motor", level: 2, max: 4, wear: 18, repairCost: 2160, upgradeCost: 20000 },
      { key: "turbo", label: "Turbo", level: 0, max: 1, wear: 0, repairCost: 0, upgradeCost: 12000 },
      { key: "transmission", label: "Câmbio", level: 2, max: 3, wear: 9, repairCost: 810, upgradeCost: 12000 },
      { key: "brakes", label: "Freio", level: 1, max: 3, wear: 4, repairCost: 240, upgradeCost: 5000 },
      { key: "suspension", label: "Suspensão", level: 2, max: 3, wear: 6, repairCost: 420, upgradeCost: 8500 },
      { key: "tires", label: "Pneu", level: 0, max: 1, wear: 32, repairCost: 1280, upgradeCost: null },
    ],
    injection: {
      current: "normal",
      options: [
        { id: "economy", label: "Economia" },
        { id: "normal", label: "Normal" },
        { id: "race", label: "Corrida" },
      ],
    },
    driver: { races: 14, wins: 5, records: 2, bestEt: 12.181, score: 114, tier: "Veterano" },
    car: { races: 9, wins: 4, records: 1, bestEt: 12.181, score: 74, tier: "Veterano", owners: 2 },
    history: [
      { kind: "record", detail: "12.181s", created_at: "2026-11-07 22:14:00" },
      { kind: "win", detail: "12.402s", created_at: "2026-11-07 21:58:00" },
      { kind: "win", detail: "12.511s", created_at: "2026-11-06 20:12:00" },
    ],
    suggestions: [
      { text: "Pneu street limita a tração nessa potência. Radial ou slick ganham largada.", level: "info" },
      { text: "Sem turbo: o ganho de potência é o maior salto por custo nessa faixa.", level: "info" },
      { text: "Mapa de injeção Corrida rende mais potência, mas aquece e desgasta mais.", level: "info" },
    ],
    dyno,
  };

  document.getElementById("app").classList.remove("hidden");
  state = mock;
  render(mock);
})();
