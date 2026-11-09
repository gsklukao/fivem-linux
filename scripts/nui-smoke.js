// Smoke test das NUI sem browser: DOM falso minimo + app.js real.
const fs = require("fs");
const path = require("path");

function makeEnv(htmlFile, search) {
  const html = fs.readFileSync(htmlFile, "utf8");
  const ids = new Set([...html.matchAll(/id="([^"]+)"/g)].map((m) => m[1]));
  const canvasIds = new Set([...html.matchAll(/<canvas[^>]*id="([^"]+)"/g)].map((m) => m[1]));
  const ctxCalls = [];
  const ctx = new Proxy({}, {
    get: (t, k) => {
      if (k === "measureText") return () => ({ width: 10 });
      return (...a) => { ctxCalls.push(k); };
    },
    set: () => true,
  });

  const listeners = {};
  const els = new Map();

  function el(id) {
    if (!els.has(id)) {
      const cls = new Set();
      els.set(id, {
        id,
        className: "",
        textContent: "",
        innerHTML: "",
        style: {},
        dataset: {},
        classList: {
          add: (c) => cls.add(c),
          remove: (c) => cls.delete(c),
          toggle: (c, v) => (v === undefined ? (cls.has(c) ? cls.delete(c) : cls.add(c)) : v ? cls.add(c) : cls.delete(c)),
          contains: (c) => cls.has(c),
        },
        getContext: canvasIds.has(id) ? () => ctx : undefined,
        setAttribute() {},
        getAttribute() { return null; },
        querySelectorAll: () => [],
        querySelector: () => null,
        appendChild() {},
        remove() {},
        addEventListener() {},
        set outerHTML(v) { this.innerHTML = v; },
      });
    }
    return els.get(id);
  }

  const document = {
    querySelector: (sel) => (sel.startsWith("#") ? (ids.has(sel.slice(1)) ? el(sel.slice(1)) : null) : null),
    querySelectorAll: () => [],
    getElementById: (id) => (ids.has(id) ? el(id) : null),
    createElement: (tag) => el(`__${tag}_${Math.random()}`),
    body: { appendChild() {} },
  };

  const window = {
    addEventListener: (type, fn) => { (listeners[type] = listeners[type] || []).push(fn); },
    dispatch: (type, data) => (listeners[type] || []).forEach((fn) => fn({ data })),
  };

  const sandbox = {
    document,
    window,
    Audio: function (src) {
      return {
        src, preload: "", volume: 1, playbackRate: 1, loop: false, currentTime: 0,
        play: () => Promise.resolve(),
        pause() {},
        addEventListener() {},
      };
    },
    location: { search },
    performance: { now: () => Date.now() },
    requestAnimationFrame: (fn) => { setTimeout(() => fn(Date.now()), 0); return 1; },
    cancelAnimationFrame: () => {},
    fetch: () => Promise.resolve({ json: () => Promise.resolve(null) }),
    setTimeout,
    clearTimeout,
    URLSearchParams,
    console,
  };

  return { sandbox, window, ctxCalls, ids };
}

function run(file, search) {
  const { sandbox, window, ctxCalls } = makeEnv(file, search);
  const base = file.replace(/index\.html$/, "");
  const audioFile = path.join(base, "audio.js");
  const audioCode = fs.existsSync(audioFile) ? fs.readFileSync(audioFile, "utf8") : "";
  const code = audioCode + "\n" + fs.readFileSync(path.join(base, "app.js"), "utf8");
  const names = Object.keys(sandbox);
  const fn = new Function(...names, `${code}\n;return {
    render: typeof render === "function" ? render : null,
    showDyno: typeof showDyno === "function" ? showDyno : null,
    finishDyno: typeof finishDyno === "function" ? finishDyno : null,
    hideDyno: typeof hideDyno === "function" ? hideDyno : null,
  };`);
  const api = fn(...names.map((n) => sandbox[n]));
  return { api, window, ctxCalls, sandbox };
}

// ---------------------------------------------------------------- oficina
try {
  const base = path.resolve("resources/local/srv1_oficina/web/index.html");
  const { api, window, ctxCalls } = run(base, "?mock=1");
  if (!ctxCalls.length) throw new Error("dyno-chart nao desenhou (getContext nao chamado)");

  const curve = [];
  for (let rpm = 1000; rpm <= 7500; rpm += 250) curve.push({ rpm, hp: 200 + rpm / 40 });

  window.dispatch("dynoStart", { type: "dynoStart", hp: 300, rpm: 4750, maxRpm: 8000, curve, duration: 200, cost: 500, prevHp: 288, volume: 0.5 });
  window.dispatch("dynoEnd", { type: "dynoEnd", hp: 302, rpm: 4800, prevHp: 288 });
  api.hideDyno();
  window.dispatch("serviceStart", { type: "serviceStart", label: "Reparando", duration: 500 });
  window.dispatch("serviceEnd", { type: "serviceEnd" });
  console.log("OK oficina: render com mock + dynoStart/dynoEnd + service (%d chamadas de canvas)", ctxCalls.length);
} catch (e) {
  console.log("FALHA oficina:", e.message);
  process.exitCode = 1;
}

// ---------------------------------------------------------------- arrancada
try {
  const base = path.resolve("resources/local/srv1_arrancada/web/index.html");
  const { api, window } = run(base, "?mock=1");
  api.render();
  api.render();
  window.dispatch("tree", { type: "tree", delay: 0 });
  window.dispatch("treeAbort", { type: "treeAbort" });
  console.log("OK arrancada: render x2 com evento + tree (pill nao destruido)");
} catch (e) {
  console.log("FALHA arrancada:", e.message);
  process.exitCode = 1;
}

// ---------------------------------------------------------------- arrancada/mapa
try {
  const base = path.resolve("resources/local/srv1_arrancada/web/index.html");
  const { sandbox } = run(base, "?mock=1&tab=map");
  const html = sandbox.document.getElementById("content").innerHTML;
  if (!html.includes("blip-card")) throw new Error("aba mapa nao renderizou os cards de blip");
  if (!html.includes('data-act="blip-save"')) throw new Error("card de blip sem botao salvar");
  console.log("OK arrancada/mapa: %d cards de blip + editor de largada", (html.match(/blip-card/g) || []).length);
} catch (e) {
  console.log("FALHA arrancada/mapa:", e.message);
  process.exitCode = 1;
}
