const $ = (sel) => document.querySelector(sel);

let state = null;
let plate = null;
let marketState = null;
let currentView = "shop";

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

function brl(v) { return "R$ " + (Number(v) || 0).toLocaleString("pt-BR"); }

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
    { text: `Dinheiro ${brl(d.moneyCash == null ? d.money : d.moneyCash)}`, cls: "" },
    { text: `Banco ${brl(d.moneyBank == null ? d.money : d.moneyBank)}`, cls: "" },
    ...(d.dyno && d.dyno.hp ? [{ text: `Dyno ${d.dyno.hp} hp`, cls: "ok" }] : []),
    ...(d.classTarget ? [{ text: `Alvo ${d.classTarget.label} ${d.classTarget.min}–${d.classTarget.max}s`, cls: "" }] : []),
  ];

  $("#badges").innerHTML = badges.map((b) =>
    `<span class="tag ${b.cls}">${esc(b.text)}</span>`
  ).join("");
}

function renderStats(d) {
  const s = d.specs;
  const power = s.powerMeasured != null ? s.powerMeasured : s.power;
  const powerSub = s.powerMeasured != null
    ? `medida no dinamômetro${d.dyno && d.dyno.rpm ? ` @ ${d.dyno.rpm} rpm` : ""}`
    : "estimada de tabela (sem dyno)";
  const etSub = s.etReal ? "melhor tempo real na arrancada" : "estimado (sem corrida registrada)";
  const cards = [
    ["Potência", `${power} hp`, powerSub],
    ["Peso", `${s.weight} kg`, "com redução"],
    ["Relação", `${fmt(s.pwr, 1)} hp/t`, s.powerMeasured != null ? "medida/peso" : "potência/peso"],
    ["ET", `${fmt(s.et, 2)} s`, etSub],
    ["Trap", `${s.trap} km/h`, s.etReal ? "estimado pela potência" : "velocidade final (estimada)"],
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
  const canvas = $("#dyno-chart");
  if (!canvas || typeof canvas.getContext !== "function") return;

  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const m = 38;

  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = "#07090d";
  ctx.fillRect(0, 0, W, H);

  if (!Array.isArray(dyno) || dyno.length < 2) {
    ctx.fillStyle = "#8b93a7";
    ctx.font = "12px Segoe UI";
    ctx.fillText("Sem curva: rode o dinamometro para gerar.", m, H / 2);
    return;
  }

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

function renderDynoMeta(d) {
  const el = $("#dyno-meta");
  if (!el) return;

  const hit = d && d.dyno;
  if (!hit || hit.hp == null) {
    el.textContent = "Sem medição — rode o dinamômetro para gerar a curva real.";
    return;
  }

  const at = hit.at ? String(hit.at).replace("T", " ").slice(0, 16) : "data desconhecida";
  const delta = hit.prevHp != null ? ` · ${hit.hp - hit.prevHp >= 0 ? "+" : ""}${hit.hp - hit.prevHp} hp vs. anterior` : "";
  el.textContent = `Medido em ${at}: ${hit.hp} hp @ ${hit.rpm} rpm${delta}`;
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

let dynoRaf = null;
let dynoHideTimer = null;
let dynoRunning = false;
let dynoRun = null;

const DYNO_MAX_RPM = 8000;

/* A mesma curva do client (client/dyno.lua) para o ponteiro e o som ficarem
   casados com o RPM aplicado no veiculo: varredura so de subida + limitador. */
function dynoRpmAt(t, peak, maxRpm) {
  const top = Math.min(peak * 1.02, maxRpm);

  if (t < 0.82) {
    const x = t / 0.82;
    const e = x * x * (3 - 2 * x);
    return 1000 + (top - 1000) * e;
  }

  const bob = Math.sin((t - 0.82) * 62);
  return Math.min(peak * 1.03, maxRpm) - 150 + bob * 110;
}

function dynoHpAt(curve, rpm) {
  if (!Array.isArray(curve) || curve.length === 0) return 0;

  let prev = curve[0];
  for (const p of curve) {
    if (p.rpm >= rpm) {
      if (p.rpm === prev.rpm) return p.hp;
      const f = (rpm - prev.rpm) / (p.rpm - prev.rpm);
      return prev.hp + (p.hp - prev.hp) * f;
    }
    prev = p;
  }

  return prev.hp;
}

function fallbackDynoCurve(hp) {
  const out = [];
  for (let rpm = 1000; rpm <= 7500; rpm += 250) {
    const x = (rpm - 1000) / 6500;
    const curve = 0.45 + 0.55 * Math.sin(Math.PI * Math.min(1, x * 0.95));
    out.push({ rpm, hp: Math.max(6, hp * Math.max(0.25, curve)) });
  }
  return out;
}

function drawDynoRun(canvas, curve, rpm, maxRpm) {
  if (!canvas || typeof canvas.getContext !== "function") return;

  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const m = 40;
  const maxHp = Math.max(...curve.map((p) => p.hp)) * 1.12 || 1;

  const xOf = (v) => m + ((v - 1000) / (maxRpm - 1000)) * (W - m * 2);
  const yOf = (hp) => H - m - (hp / maxHp) * (H - m * 2);

  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = "#07090d";
  ctx.fillRect(0, 0, W, H);

  ctx.strokeStyle = "#161d28";
  ctx.fillStyle = "#6d7688";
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
    const v = 1000 + (i / 4) * (maxRpm - 1000);
    ctx.fillText(`${Math.round(v / 1000)}k`, xOf(v) - 8, H - m + 16);
  }

  /* curva completa, apagada */
  ctx.beginPath();
  curve.forEach((p, i) => {
    const x = xOf(p.rpm);
    const y = yOf(p.hp);
    if (i === 0) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  });
  ctx.strokeStyle = "#2a3242";
  ctx.lineWidth = 1.5;
  ctx.stroke();

  /* trecho ja varrido */
  const done = curve.filter((p) => p.rpm <= rpm);
  if (done.length > 1) {
    ctx.beginPath();
    done.forEach((p, i) => {
      const x = xOf(p.rpm);
      const y = yOf(p.hp);
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    });
    ctx.strokeStyle = "#ff3b30";
    ctx.lineWidth = 2.5;
    ctx.stroke();
  }

  ctx.lineWidth = 1;

  /* rpm atual */
  const cx = xOf(rpm);
  ctx.strokeStyle = "rgba(255, 176, 32, .35)";
  ctx.beginPath();
  ctx.moveTo(cx, m);
  ctx.lineTo(cx, H - m);
  ctx.stroke();

  ctx.fillStyle = "#ffb020";
  ctx.beginPath();
  ctx.arc(cx, yOf(dynoHpAt(curve, rpm)), 4, 0, Math.PI * 2);
  ctx.fill();
}

function setDynoGauge(frac) {
  const pct = Math.max(0, Math.min(1, frac));
  const needle = $("#dyno-needle");
  const fill = $("#dyno-gauge-fill");

  if (needle) needle.setAttribute("transform", `rotate(${-90 + 180 * pct} 130 135)`);
  if (fill) fill.style.strokeDashoffset = String(314.16 * (1 - pct));
}

function dynoAudio() {
  return window.srv1Audio || null;
}

function showDyno(d) {
  const el = $("#dyno");
  if (!el) return;

  const peak = Number(d.rpm) || 4250;
  const maxRpm = Number(d.maxRpm) || DYNO_MAX_RPM;
  const duration = Math.max(1500, Number(d.duration) || 8000);
  const hp = Number(d.hp) || 0;
  const volume = Math.max(0, Math.min(1, d.volume == null ? 0.55 : Number(d.volume)));
  const curve = Array.isArray(d.curve) && d.curve.length >= 2 ? d.curve : fallbackDynoCurve(hp);

  if (dynoHideTimer) clearTimeout(dynoHideTimer);
  dynoHideTimer = null;

  el.classList.remove("hidden");
  $("#dyno-result").classList.add("hidden");
  $("#dyno-cost").textContent = d.cost ? brl(d.cost) : "—";
  $("#dyno-peak").textContent = "medindo…";
  $("#dyno-delta").textContent = "";
  setDynoGauge(0);

  const run = { curve, peak, maxRpm, hp, volume, started: performance.now() };
  dynoRun = run;
  dynoRunning = true;

  const audio = dynoAudio();
  if (audio) {
    audio.play("dyno_beep", { volume: Math.min(1, volume * 1.1) });
    audio.play("dyno_roll", { loop: true, volume: volume * 0.2 });
  }

  let limited = false;

  const loop = (now) => {
    const t = Math.min(1, (now - run.started) / duration);
    const rpm = dynoRpmAt(t, peak, maxRpm);
    const frac = Math.max(0, Math.min(1, (rpm - 1000) / (maxRpm - 1000)));

    setDynoGauge(frac);
    $("#dyno-rpm").textContent = String(Math.round(rpm));
    $("#dyno-hp").textContent = String(Math.round(dynoHpAt(curve, rpm)));
    $("#dyno-bar").style.width = `${frac * 100}%`;
    drawDynoRun($("#dyno-curve"), curve, rpm, maxRpm);

    if (audio) {
      const roll = audio.get("dyno_roll");
      if (roll) {
        roll.volume = volume * (0.18 + frac * 0.5);
        roll.playbackRate = 0.85 + frac * 0.55;
      }
    }

    if (!limited && t >= 0.82) {
      limited = true;
      if (audio) audio.play("dyno_limit", { volume: Math.min(1, volume * 1.1) });
    }

    if (t < 1) dynoRaf = requestAnimationFrame(loop);
    else finishDyno(d);
  };

  if (dynoRaf) cancelAnimationFrame(dynoRaf);
  dynoRaf = requestAnimationFrame(loop);
}

function finishDyno(d) {
  if (!dynoRunning) return;
  dynoRunning = false;

  if (dynoRaf) cancelAnimationFrame(dynoRaf);
  dynoRaf = null;

  const run = dynoRun || {};
  const hp = Math.round(Number((d && d.hp) != null ? d.hp : run.hp) || 0);
  const peak = Number((d && d.rpm) || run.peak) || 0;
  const prev = d && d.prevHp != null ? Number(d.prevHp) : null;
  const volume = run.volume == null ? 0.55 : run.volume;

  const audio = dynoAudio();
  if (audio) {
    audio.stop("dyno_roll");
    audio.play("dyno_end", { volume });
  }

  setDynoGauge(1);
  $("#dyno-peak").textContent = `${hp} hp @ ${peak} rpm`;
  $("#dyno-delta").textContent = prev
    ? `${hp - prev >= 0 ? "+" : ""}${hp - prev} hp vs. última medição (${prev} hp)`
    : "primeira medição desse carro";
  $("#dyno-result").classList.remove("hidden");

  if (dynoHideTimer) clearTimeout(dynoHideTimer);
  dynoHideTimer = setTimeout(hideDyno, 6500);
}

function hideDyno() {
  if (dynoRaf) cancelAnimationFrame(dynoRaf);
  dynoRaf = null;
  dynoRunning = false;
  dynoRun = null;

  if (dynoHideTimer) clearTimeout(dynoHideTimer);
  dynoHideTimer = null;

  const audio = dynoAudio();
  if (audio) audio.stopAll();

  const el = $("#dyno");
  if (el) el.classList.add("hidden");
}

function showService(label, duration) {
  const el = $("#service");
  if (!el) return;

  el.classList.remove("hidden");
  $("#service-label").textContent = label;

  const bar = $("#service-bar");
  bar.style.transition = "none";
  bar.style.width = "0%";

  requestAnimationFrame(() => {
    bar.style.transition = `width ${duration}ms linear`;
    bar.style.width = "100%";
  });
}

function hideService() {
  const el = $("#service");
  if (el) el.classList.add("hidden");
}

function renderShop(d) {
  const shop = d.shop;
  if (!shop) return;

  $("#shop-title").textContent = shop.label;
  $("#shop-sub").textContent = shop.owned
    ? `Dono: ${shop.ownerName || "—"} · Nível ${shop.level || 1} (${shop.levelLabel || "Bronze"}) · caixa ${brl(shop.balance)}`
    : `À venda por ${brl(shop.price)}`;

  $("#shop-xp").innerHTML = shop.owned
    ? `<div class="xp-bar"><i style="width:${shop.progress || 0}%"></i></div>
       <small class="sub">XP ${shop.xp || 0}${shop.nextXp ? ` / ${shop.nextXp}` : " (máximo)"}</small>`
    : "";

  const actions = [];

  if (!shop.owned) {
    actions.push(`<button class="btn primary" data-shop="buy">Comprar oficina ${brl(shop.price)}</button>`);
  }

  if (shop.mine) {
    actions.push('<span class="tag ok">Sua oficina</span>');
    actions.push(`<button class="btn" data-shop="withdraw">Sacar ${brl(shop.balance)}</button>`);
  }

  $("#shop-actions").innerHTML = actions.join("");

  $("#shop-actions").querySelectorAll("[data-shop]").forEach((btn) => {
    btn.addEventListener("click", () => shopAction(btn.dataset.shop));
  });
}

async function shopAction(kind) {
  const name = kind === "buy" ? "shopBuy" : "shopWithdraw";
  const res = await nui(name, {});

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha na operação.");
    return;
  }

  state = res;
  render(res);
  toast(res.msg || "Feito.");
}

function renderTune(d) {
  const tuning = d.tuning;
  if (!tuning) return;

  $("#tune-budget").textContent = `${tuning.used}/${tuning.budget}`;

  $("#tune").innerHTML = (tuning.keys || []).map((k) => {
    const canMinus = k.value > k.min;
    const canPlus = k.value < k.max && tuning.used < tuning.budget;

    return `<div class="tune-row">
      <div class="tune-info"><b>${esc(k.label)}</b><small>${esc(k.desc || "")}</small></div>
      <div class="tune-ctl">
        <button class="btn sm" data-tune="${k.key}" data-delta="-1" ${canMinus ? "" : "disabled"}>−</button>
        <span class="mono">${k.value > 0 ? "+" : ""}${k.value}</span>
        <button class="btn sm" data-tune="${k.key}" data-delta="1" ${canPlus ? "" : "disabled"}>+</button>
      </div>
    </div>`;
  }).join("");

  $("#tune").querySelectorAll("[data-tune]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const key = btn.dataset.tune;
      const delta = Number(btn.dataset.delta);
      const entry = (tuning.keys || []).find((k) => k.key === key);
      if (!entry) return;
      tuneAction(key, entry.value + delta);
    });
  });
}

async function tuneAction(key, value) {
  const res = await nui("setTune", { key, value });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha no ajuste.");
    return;
  }

  state = res;
  render(res);
  toast(res.msg || "Ajuste aplicado.");
}

function renderWorkshop(d) {
  const w = d.workshop;
  if (!w) return;

  $("#workshop-count").textContent = `${w.count || 0}/${w.max || 40}`;

  if (!w.catalog) {
    $("#workshop").innerHTML = `<tr><td colspan="4" class="sub">Só o dono constrói.</td></tr>`;
    return;
  }

  $("#workshop").innerHTML = w.catalog.map((p) => `
    <tr>
      <td>${esc(p.label)}</td>
      <td class="mono">${brl(p.price)}</td>
      <td class="mono">${p.count || 0}/${p.limit}</td>
      <td><button class="btn sm" data-prop="${p.kind}" ${p.count >= p.limit ? "disabled" : ""}>Colocar aqui</button></td>
    </tr>`).join("");

  $("#workshop").querySelectorAll("[data-prop]").forEach((btn) => {
    btn.addEventListener("click", () => workshopBuy(btn.dataset.prop));
  });
}

async function workshopBuy(kind) {
  const res = await nui("workshopBuy", { kind });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha ao colocar.");
    return;
  }

  state = res;
  render(res);
  toast(res.msg || "Prop colocado.");
}

function renderStock(d) {
  const stock = d.stock;
  if (!stock) return;

  const mine = d.shop && d.shop.mine;
  $("#stock-sub").textContent = mine ? "sua oficina" : "estoque da oficina";

  $("#stock").innerHTML = stock.map((s) => {
    const restock = mine
      ? `<button class="btn sm" data-restock="${s.key}" ${s.qty >= s.max ? "disabled" : ""}>Repor</button>`
      : "—";

    return `<tr>
      <td>${esc(s.label)}</td>
      <td class="mono">${s.qty}/${s.max}</td>
      <td>${restock}</td>
    </tr>`;
  }).join("");

  $("#stock").querySelectorAll("[data-restock]").forEach((btn) => {
    btn.addEventListener("click", () => restock(btn.dataset.restock));
  });
}

async function restock(part) {
  const res = await nui("shopRestock", { part });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha ao repor.");
    return;
  }

  state = res;
  render(res);
  toast(res.msg || "Estoque reposto.");
}

function renderParts(d) {
  const rows = (d.parts || []).map((p) => {
    const cls = p.wear >= 50 ? "bad" : p.wear >= 25 ? "warn" : "ok";
    const repair = p.repairCost > 0
      ? `<button class="btn sm" data-repair="${p.key}">R$ ${p.repairCost}</button>`
      : `<button class="btn sm" disabled>—</button>`;
    const stockRow = (d.stock || []).find((s) => s.key === p.key);
    const noStock = stockRow && stockRow.qty <= 0;

    const upgrade = p.upgradeCost != null
      ? `<button class="btn sm" data-upgrade="${p.key}" ${noStock ? "disabled" : ""}>R$ ${p.upgradeCost}</button>`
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
  $("#money").textContent = `Banco: ${brl(d.money)}`;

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
  renderShop(d);
  renderStats(d);
  renderBars(d);
  drawDyno(d.dynoCurve || []);
  renderDynoMeta(d);
  renderInjection(d);
  renderParts(d);
  renderStock(d);
  renderWorkshop(d);
  renderTune(d);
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

function setView(view) {
  currentView = view;

  const shop = $("#view-shop");
  const market = $("#view-market");
  if (shop) shop.classList.toggle("hidden", view !== "shop");
  if (market) market.classList.toggle("hidden", view !== "market");

  document.querySelectorAll("[data-view]").forEach((btn) => {
    btn.classList.toggle("active", btn.dataset.view === view);
  });

  if (view === "market") loadMarket();
}

async function loadMarket() {
  let data;

  if (location.search.includes("mock") && window.__MOCK_MARKET__) {
    data = window.__MOCK_MARKET__;
  } else {
    data = await nui("market", {});
  }

  if (!data || data.ok === false) {
    toast((data && data.msg) || "Falha ao carregar o mercado.");
    return;
  }

  marketState = data;
  renderMarket(data);
}

function renderMarket(d) {
  $("#mk-money").textContent = `Banco: ${brl(d.money)}`;

  const listings = d.listings || [];
  $("#market-list").innerHTML = listings.length
    ? listings.map((l) => `<tr>
        <td>${esc(l.label)}<div class="sub">${esc(l.plate)} · ${l.owners} dono(s)</div></td>
        <td>${esc(l.seller)}</td>
        <td class="mono">${brl(l.price)}</td>
        <td class="sub">${l.carWins}V · ${l.carRecords}R</td>
        <td>${l.mine
          ? '<span class="tag">seu</span>'
          : `<button class="btn sm" data-buy="${l.id}">Comprar</button>`}</td>
        <td>${l.mine
          ? "—"
          : `<input class="offer-input" type="number" data-offer-input="${l.id}" placeholder="R$">
             <button class="btn sm" data-offer="${l.id}">Ofertar</button>`}</td>
      </tr>`).join("")
    : `<tr><td colspan="5" class="sub">Nenhum carro anunciado.</td></tr>`;

  const mine = d.mine || [];
  $("#market-mine").innerHTML = mine.length
    ? mine.map((l) => `<tr>
        <td>${esc(l.label)}</td>
        <td class="mono">${esc(l.plate)}</td>
        <td class="mono">${brl(l.price)}</td>
        <td><button class="btn sm" data-cancel="${l.id}">Cancelar</button></td>
      </tr>`).join("")
    : `<tr><td colspan="4" class="sub">Você não tem anúncios ativos.</td></tr>`;

  $("#market-list").querySelectorAll("[data-buy]").forEach((btn) => {
    btn.addEventListener("click", () => marketAction("marketBuy", { id: Number(btn.dataset.buy) }));
  });

  const offers = d.offers || [];
  $("#market-offers").innerHTML = offers.length
    ? offers.map((o) => `<tr>
        <td>${esc(o.label)}<div class="sub">${esc(o.plate)}</div></td>
        <td>${esc(o.buyer)}</td>
        <td class="mono">${brl(o.amount)}</td>
        <td>
          <button class="btn sm" data-accept="${o.id}">Aceitar</button>
          <button class="btn sm" data-decline="${o.id}">Recusar</button>
        </td>
      </tr>`).join("")
    : `<tr><td colspan="4" class="sub">Nenhuma oferta pendente.</td></tr>`;

  $("#market-offers").querySelectorAll("[data-accept]").forEach((btn) => {
    btn.addEventListener("click", () => marketRespond(Number(btn.dataset.accept), true));
  });

  $("#market-offers").querySelectorAll("[data-decline]").forEach((btn) => {
    btn.addEventListener("click", () => marketRespond(Number(btn.dataset.decline), false));
  });

  $("#market-list").querySelectorAll("[data-offer]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const id = Number(btn.dataset.offer);
      const input = document.querySelector(`[data-offer-input="${id}"]`);
      marketOffer(id, input ? Number(input.value) : 0);
    });
  });

  $("#market-mine").querySelectorAll("[data-cancel]").forEach((btn) => {
    btn.addEventListener("click", () => marketAction("marketCancel", { id: Number(btn.dataset.cancel) }));
  });
}

async function marketOffer(id, amount) {
  const res = await nui("marketOffer", { id, amount });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha na oferta.");
    return;
  }

  toast(res.msg || "Oferta enviada.");
  marketState = res;
  renderMarket(res);
}

async function marketRespond(id, accept) {
  const res = await nui("marketRespond", { id, accept });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha na resposta.");
    return;
  }

  toast(res.msg || "Feito.");
  marketState = res;
  renderMarket(res);
  if (accept) load();
}

async function marketAction(name, payload) {
  const res = await nui(name, payload);

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha na operação.");
    return;
  }

  toast(res.msg || "Feito.");
  marketState = res;
  renderMarket(res);

  if (name === "marketBuy") load();
}

$("#mk-list").addEventListener("click", async () => {
  const price = Number($("#mk-price").value);
  const description = $("#mk-desc").value;

  if (!plate) {
    toast("Entre em um carro para anunciar.");
    return;
  }

  const res = await nui("marketList", { plate, price, description });

  if (!res || res.ok === false) {
    toast((res && res.msg) || "Falha ao anunciar.");
    return;
  }

  toast("Carro anunciado.");
  marketState = res;
  renderMarket(res);
});

document.querySelectorAll("[data-view]").forEach((btn) => {
  btn.addEventListener("click", () => setView(btn.dataset.view));
});

async function applyBuild() {
  const res = await nui("apply", { plate });
  toast(res && res.ok ? "Build aplicada no carro." : (res && res.msg) || "Falha ao aplicar.");
}

$("#btn-apply").addEventListener("click", applyBuild);

$("#btn-3d").addEventListener("click", () => {
  nui("showcase", {});
});

$("#btn-close").addEventListener("click", () => nui("close", {}));

window.addEventListener("keydown", (ev) => {
  if (ev.key === "Escape") nui("close", {});
});

window.addEventListener("message", (ev) => {
  const data = ev.data || {};

  if (data.type === "open") {
    plate = data.plate;
    $("#app").classList.remove("hidden");
    setView("shop");
    load();
  }

  if (data.type === "close") {
    $("#app").classList.add("hidden");
  }

  /* overlays que rodam com o painel fechado (dinamometro e servicos) */
  if (data.type === "dynoStart") showDyno(data);
  if (data.type === "dynoEnd") finishDyno(data);
  if (data.type === "serviceStart") showService(data.label, data.duration);
  if (data.type === "serviceEnd") hideService();
});

/* preview fora do jogo: index.html?mock=1 */
(function preview() {
  const params = new URLSearchParams(location.search);
  if (!params.has("mock")) return;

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
    dyno: { hp: 291, rpm: 4250, at: "2026-11-08 21:00:00" },
    classTarget: { label: "Street", min: 12.5, max: 14.5 },
    workshop: {
      count: 5, max: 40, radius: 35,
      props: [],
      catalog: [
        { kind: "cone", label: "Cone", price: 300, limit: 20, count: 3 },
        { kind: "barrier", label: "Barreira", price: 1500, limit: 8, count: 1 },
        { kind: "light", label: "Luz de pista", price: 1200, limit: 10, count: 0 },
        { kind: "table", label: "Bancada", price: 3000, limit: 4, count: 1 },
        { kind: "monitor", label: "Monitor", price: 2500, limit: 4, count: 0 },
        { kind: "toolbox", label: "Caixa de ferramentas", price: 5000, limit: 4, count: 0 },
        { kind: "sign", label: "Placa da oficina", price: 8000, limit: 1, count: 0 },
      ],
    },
    stock: [
      { key: "engine", label: "Motor", qty: 4, max: 16 },
      { key: "turbo", label: "Turbo", qty: 2, max: 12 },
      { key: "transmission", label: "Câmbio", qty: 5, max: 12 },
      { key: "brakes", label: "Freio", qty: 6, max: 12 },
      { key: "suspension", label: "Suspensão", qty: 3, max: 12 },
      { key: "tires", label: "Pneu", qty: 8, max: 12 },
    ],
    tuning: {
      budget: 8,
      used: 3,
      keys: [
        { key: "ignition", label: "Ignição", value: 1, min: -3, max: 3, desc: "Avanço de ignição: potência x calor." },
        { key: "mixture", label: "Mistura", value: 1, min: -3, max: 3, desc: "Mistura ar/combustível: potência x consumo." },
        { key: "boost", label: "Boost", value: 0, min: -3, max: 3, desc: "Pressão do turbo: potência x confiabilidade." },
        { key: "aeroFront", label: "Aero dianteira", value: 0, min: -3, max: 3, desc: "Downforce x arrasto." },
        { key: "aeroRear", label: "Aero traseira", value: 0, min: -3, max: 3, desc: "Downforce x arrasto." },
        { key: "rideHeight", label: "Altura", value: 0, min: -3, max: 3, desc: "Altura do carro: centro de gravidade x arrasto." },
        { key: "camber", label: "Cambagem", value: 1, min: -3, max: 3, desc: "Cambagem: curva x reta." },
        { key: "tirePressure", label: "Pressão pneu", value: 0, min: -3, max: 3, desc: "Pressão: grip x resistência de rolagem." },
        { key: "gearRatio", label: "Relação", value: 0, min: -3, max: 3, desc: "Relação de câmbio: retomada x final." },
        { key: "finalDrive", label: "Diferencial", value: 0, min: -3, max: 3, desc: "Diferencial: aceleração x velocidade final." },
      ],
    },
    shop: {
      id: "lsia", label: "Oficina SRV1 — LSIA", price: 250000, cut: 0.65,
      ownerName: "Vini DR", owned: true, mine: true, balance: 18400,
      level: 2, levelLabel: "Prata", xp: 420, nextXp: 1000, progress: 60, maxStock: 16,
    },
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
    dynoCurve: dyno,
  };

  document.getElementById("app").classList.remove("hidden");
  state = mock;
  render(mock);

  window.__MOCK_MARKET__ = {
    ok: true,
    money: 12500,
    dyno: { hp: 291, rpm: 4250, at: "2026-11-08 21:00:00" },
    classTarget: { label: "Street", min: 12.5, max: 14.5 },
    workshop: {
      count: 5, max: 40, radius: 35,
      props: [],
      catalog: [
        { kind: "cone", label: "Cone", price: 300, limit: 20, count: 3 },
        { kind: "barrier", label: "Barreira", price: 1500, limit: 8, count: 1 },
        { kind: "light", label: "Luz de pista", price: 1200, limit: 10, count: 0 },
        { kind: "table", label: "Bancada", price: 3000, limit: 4, count: 1 },
        { kind: "monitor", label: "Monitor", price: 2500, limit: 4, count: 0 },
        { kind: "toolbox", label: "Caixa de ferramentas", price: 5000, limit: 4, count: 0 },
        { kind: "sign", label: "Placa da oficina", price: 8000, limit: 1, count: 0 },
      ],
    },
    stock: [
      { key: "engine", label: "Motor", qty: 4, max: 16 },
      { key: "turbo", label: "Turbo", qty: 2, max: 12 },
      { key: "transmission", label: "Câmbio", qty: 5, max: 12 },
      { key: "brakes", label: "Freio", qty: 6, max: 12 },
      { key: "suspension", label: "Suspensão", qty: 3, max: 12 },
      { key: "tires", label: "Pneu", qty: 8, max: 12 },
    ],
    tuning: {
      budget: 8,
      used: 3,
      keys: [
        { key: "ignition", label: "Ignição", value: 1, min: -3, max: 3, desc: "Avanço de ignição: potência x calor." },
        { key: "mixture", label: "Mistura", value: 1, min: -3, max: 3, desc: "Mistura ar/combustível: potência x consumo." },
        { key: "boost", label: "Boost", value: 0, min: -3, max: 3, desc: "Pressão do turbo: potência x confiabilidade." },
        { key: "aeroFront", label: "Aero dianteira", value: 0, min: -3, max: 3, desc: "Downforce x arrasto." },
        { key: "aeroRear", label: "Aero traseira", value: 0, min: -3, max: 3, desc: "Downforce x arrasto." },
        { key: "rideHeight", label: "Altura", value: 0, min: -3, max: 3, desc: "Altura do carro: centro de gravidade x arrasto." },
        { key: "camber", label: "Cambagem", value: 1, min: -3, max: 3, desc: "Cambagem: curva x reta." },
        { key: "tirePressure", label: "Pressão pneu", value: 0, min: -3, max: 3, desc: "Pressão: grip x resistência de rolagem." },
        { key: "gearRatio", label: "Relação", value: 0, min: -3, max: 3, desc: "Relação de câmbio: retomada x final." },
        { key: "finalDrive", label: "Diferencial", value: 0, min: -3, max: 3, desc: "Diferencial: aceleração x velocidade final." },
      ],
    },
    shop: {
      id: "lsia", label: "Oficina SRV1 — LSIA", price: 250000, cut: 0.65,
      ownerName: "Vini DR", owned: true, mine: true, balance: 18400,
      level: 2, levelLabel: "Prata", xp: 420, nextXp: 1000, progress: 60, maxStock: 16,
    },
    fee: 0.05,
    minPrice: 1000,
    maxPrice: 50000000,
    listings: [
      { id: 7, plate: "ELEGY01", vehicle: "elegy2", label: "Annis Elegy RH8", price: 85000, seller: "Nando", carWins: 4, carRecords: 1, owners: 2, mine: false },
      { id: 8, plate: "BANSHEE2", vehicle: "banshee", label: "Bravado Banshee", price: 120000, seller: "Kelvin", carWins: 7, carRecords: 2, owners: 3, mine: false },
      { id: 9, plate: "SULTANRS", vehicle: "sultanrs", label: "Karin Sultan RS", price: 210000, seller: "Vini DR", carWins: 12, carRecords: 5, owners: 1, mine: true },
    ],
    mine: [
      { id: 9, plate: "SULTANRS", label: "Karin Sultan RS", price: 210000 },
    ],
    offers: [
      { id: 4, listingId: 9, plate: "SULTANRS", label: "Karin Sultan RS", buyer: "Kelvin", amount: 185000 },
    ],
  };

  if (params.get("view") === "market") setView("market");
})();
