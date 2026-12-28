"use strict";

const storageKey = "algunos-indios-prime-v1";
const $ = id => document.getElementById(id);
const emptyLocal = () => ({ inventory: [], rigs: {}, last: "", setlist: "" });
const catalog = [];
let local = emptyLocal();
let selected = "";
let locationFilter = "all";
let detail = null;
let tab = "chain";

const palette = {
  Red: "#ee6f73", Orange: "#ff9a79", Yellow: "#ecc571", Green: "#8bc67a",
  Cyan: "#80d5c7", Blue: "#80a3f6", Purple: "#ba9ef3", Pink: "#e49bc4",
  White: "#ede7df", Gray: "#9b98a4", Grey: "#9b98a4", Black: "#61606a",
  Turquoise: "#80d5c7", Lime: "#b2cb74", Magenta: "#dc8ebf"
};
const hints = {
  "Amp": ["AMP", "#ebba81"], "Cab": ["CAB", "#d0bfa5"],
  "Dist": ["DRIVE", "#f19282"], "Fuzz": ["FUZZ", "#dc9274"],
  "Drive": ["DRIVE", "#f19282"], "Greener": ["DRIVE", "#99c080"],
  "Echo": ["ECO", "#85c1b2"], "Delay": ["DELAY", "#85c1b2"],
  "Reverb": ["REVERB", "#8ba6e5"], "Comp": ["COMP", "#bcabf4"],
  "EQ": ["EQ", "#e7b779"], "Tune": ["PITCH", "#dcaeeb"],
  "Harmony": ["OCTAVAS", "#c5a5f2"], "Wham": ["PITCH", "#e9919b"],
  "Feedback": ["FEEDBACK", "#e49bc4"], "De-Esser": ["DE-ESS", "#bcabf4"]
};
const epoch = value => new Date(value).toLocaleString("es-ES", { dateStyle: "medium", timeStyle: "short" });
const folded = value => value.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase();
const displayed = value => value === true ? "Sí" : value === false ? "No" : value ?? "—";

function node(tag, label, cls) {
  const el = document.createElement(tag);
  if (label !== null && label !== undefined) el.textContent = label;
  if (cls) el.className = cls;
  return el;
}

function pairs(data) {
  const dl = node("dl", null, "detail-table");
  for (const [label, value] of Object.entries(data)) {
    const row = node("div", null, "detail-row");
    row.append(node("dt", label), node("dd", displayed(value)));
    dl.append(row);
  }
  return dl;
}

function entries() {
  return [...catalog.map((rig, i) => ({ key: `lab:${i}`, rig, i, source: "lab" })),
    ...local.inventory.map((name, i) => ({ key: `prime:${name}`, i, source: "prime",
      rig: Object.hasOwn(local.rigs, name) ? local.rigs[name][0].rig : { name } }))];
}

function current() {
  return entries().find(entry => entry.key === selected);
}

function drawList() {
  const list = $("rig-list");
  const query = folded($("search").value.trim());
  const visible = entries().filter(({ rig, source }) =>
    (locationFilter === "all" || source === locationFilter) && folded(rig.name + " " + (rig.song || "")).includes(query));
  $("rig-count").textContent = visible.length;
  list.replaceChildren();
  for (const el of visible) {
    const button = node("button", null, selected === el.key ? "rig selected" : "rig");
    button.type = "button";
    if (selected === el.key) button.setAttribute("aria-current", "true");
    const name = node("span");
    name.append(node("strong", el.rig.song || el.rig.name),
      node("small", el.source === "lab" ? "Diseño LAB" : el.rig.lanes ? "Captura local" : "Solo inventario"));
    button.append(node("span", String(el.i + 1).padStart(2, "0"), "rig-number"), name);
    button.onclick = () => { selected = el.key; detail = null; draw(); list.querySelector('[aria-current=true]')?.focus(); };
    list.append(button);
  }
  if (!visible.length) list.append(node("p", "No hay rigs para este filtro.", "empty"));
}

function pedal(rule) {
  const selectedBlock = detail?.kind === "block" && detail.ref.slot === rule.slot;
  const el = node("button", null, `pedal${selectedBlock ? " selected" : ""}${rule.on === false ? " bypassed" : ""}`);
  const type = Object.keys(hints).find(key => rule.name.includes(key));
  const [label, tint] = hints[type] || ["FX", "#c2aafa"];
  el.style.setProperty("--pedal", palette[rule.color] || tint);
  el.type = "button";
  el.setAttribute("aria-pressed", String(selectedBlock));
  el.dataset.slot = String(rule.slot);
  const face = node("span", null, "face");
  face.setAttribute("aria-hidden", "true");
  face.append(node("i"), node("i"), node("i"));
  el.append(node("span", `${String(rule.slot).padStart(2, "0")} / ${label}`, "pedal-type"),
    node("span", rule.model || rule.name, "pedal-name"), face,
    node("span", rule.on === false ? "Bypass" : rule.on === true ? "Activo" : "Estado por comprobar", "pedal-status"));
  el.onclick = () => { detail = {kind: "block", ref: rule}; renderBoard(current().rig); drawDetail(); $("lanes").querySelector(`[data-slot="${rule.slot}"]`)?.focus(); };
  return el;
}

function drawLed(color) {
  const led = node("i", null, "led");
  led.style.setProperty("--led", palette[color] || "#85818d");
  if (color) { led.title = color; led.setAttribute("aria-label", color); }
  return led;
}

function foot(switchInfo) {
  const on = detail?.kind === "switch" && detail.ref.number === switchInfo.number;
  const b = node("button", null, on ? "footswitch selected" : "footswitch");
  b.type = "button";
  b.dataset.switch = switchInfo.number;
  b.setAttribute("aria-pressed", String(on));
  const label = node("span", `FS${switchInfo.number} · ${switchInfo.mode}`);
  const title = node("strong");
  title.append(drawLed(switchInfo.color), document.createTextNode(switchInfo.label || "Sin asignar"));
  b.append(label, title);
  if (switchInfo.states.length > 1) b.append(node("span", "2 estados"));
  b.onclick = () => { detail = {kind: "switch", ref: switchInfo}; renderBoard(current().rig); drawDetail(); $("switches").querySelector(`[data-switch="${switchInfo.number}"]`)?.focus(); };
  return b;
}

function renderBoard(rig) {
  const chains = $("lanes");
  const board = $("switches");
  chains.replaceChildren();
  board.replaceChildren();
  $("block-count").textContent = rig.lanes ? `${rig.lanes.reduce((n, lane) => n + lane.blocks.length, 0)} bloques` : "";
  $("switch-count").textContent = rig.switches ? `${rig.switches.filter(s => s.mode !== "Libre").length} asignados` : "";
  if (!rig.lanes) {
    chains.append(node("p", "Este rig figura en el inventario. Selecciónalo en la Prime y toma una captura para ver su cadena.", "empty"));
    return;
  }
  for (const lane of rig.lanes) {
    const row = node("section", null, `lane${lane.kind === "guitar" ? " guitar" : ""}`);
    const rail = node("div", null, "rail");
    rail.append(node("span", "IN", "port"), ...lane.blocks.map(pedal));
    if (!lane.blocks.length) rail.append(node("span", "Sin bloques", "empty"));
    rail.append(node("span", "OUT", "port"));
    row.append(node("h3", lane.label, "lane-title"), rail);
    chains.append(row);
  }
  board.append(...rig.switches.map(foot));
  if (!rig.switches.length) board.append(node("p", "Sin asignaciones registradas.", "empty"));
}

function drawDetail() {
  const target = $("inspector");
  target.replaceChildren(node("p", "INSPECTOR", "eyebrow"));
  if (!detail) {
    target.append(node("h2", "Ajustes"), node("p", "Selecciona un bloque o pulsador para consultar sus parámetros.", "muted"));
    return;
  }
  const data = detail.ref;
  if (detail.kind === "block") {
    target.append(node("h2", data.model || data.name));
    if (data.model && data.name !== data.model) target.append(node("p", data.name, "muted"));
    target.append(pairs({ "Posición": data.slot, Estado: data.on === true ? "Activo" : data.on === false ? "Bypass" : "Sin lectura", ...(data.color ? { Color: data.color } : {}) }));
    target.append(Object.keys(data.params).length ? pairs(data.params) : node("p", data.retained ? "Bloque conservado del rig de partida. Captura en la Prime para ver sus valores." : "Sin parámetros registrados.", "muted"));
    return;
  }
  target.append(node("h2", `FS${data.number} · ${data.label || "Libre"}`),
    pairs({ Modo: data.mode, Color: data.color || "Sin lectura", ...(data.target ? { Acción: data.target } : {}) }));
  for (const [i, state] of data.states.entries()) {
    const title = node("h3", state.label || `Estado ${i + 1}`, "detail-group");
    if (state.color) title.append(node("span", state.color));
    const actions = Object.fromEntries(state.actions.map(row => [
      `${row.slot} · ${row.name}`,
      [row.mode, row.preset && row.preset !== "No Preset" ? row.preset : ""].filter(Boolean).join(" · ")
    ]));
    target.append(title, Object.keys(actions).length ? pairs(actions) : node("p", "Deja los bloques como están.", "muted"));
  }
}

function changes(old, newer) {
  const rows = [];
  const collect = (before, after, label) => {
    for (const k of new Set([...Object.keys(before), ...Object.keys(after)])) {
      if (before[k] !== after[k]) rows.push(`${label} · ${k}: ${displayed(before[k])} → ${displayed(after[k])}`);
    }
  };
  if (old.routing !== newer.routing) rows.push(`Ruteo: ${old.routing} → ${newer.routing}`);
  const oldBlocks = new Map(old.lanes.flatMap(x => x.blocks).map(x => [x.slot, x]));
  const newBlocks = new Map(newer.lanes.flatMap(x => x.blocks).map(x => [x.slot, x]));
  for (const slot of new Set([...oldBlocks.keys(), ...newBlocks.keys()])) {
    const a = oldBlocks.get(slot), b = newBlocks.get(slot);
    if (a?.name !== b?.name) {
      rows.push(`Slot ${slot}: ${a?.name || "vacío"} → ${b?.name || "vacío"}`);
      continue;
    }
    collect({ Modelo: a.model, Activo: a.on, Color: a.color, ...a.params },
      { Modelo: b.model, Activo: b.on, Color: b.color, ...b.params }, b.name);
  }
  for (const b of newer.switches) {
    const a = old.switches.find(x => x.number === b.number);
    if (!a) { rows.push(`FS${b.number} · Nuevo pulsador`); continue; }
    const fields = p => ({ Etiqueta: p.label, Modo: p.mode, Color: p.color, Acción: p.target });
    collect(fields(a), fields(b), `FS${b.number}`);
    const scenes = p => Object.fromEntries(p.states.flatMap((s, i) => [
      [`Color estado ${i + 1}`, s.color || "Sin color"],
      ...s.actions.map(a => [`Estado ${i + 1} · ${a.slot} ${a.name}`, `${a.mode}${a.preset ? " · " + a.preset : ""}`])
    ]));
    collect(scenes(a), scenes(b), `FS${b.number}`);
  }
  return rows;
}

function drawHistory(entry) {
  const el = $("history-view");
  el.replaceChildren(node("h2", "Historial", "section-title"));
  if (entry.source === "lab") {
    el.append(node("p", "Historial de diseño. Las comprobaciones de la pedalera aparecen en la biblioteca Prime.", "muted"));
    for (const item of entry.rig.history || []) {
      const article = node("article");
      article.append(node("h3", item.title));
      const lines = node("ul");
      lines.append(...item.lines.map(line => node("li", line)));
      article.append(lines);
      el.append(article);
    }
    return;
  }
  const logs = Object.hasOwn(local.rigs, entry.rig.name) ? local.rigs[entry.rig.name] : [];
  if (!logs.length) el.append(node("p", "Todavía no hay capturas de este rig.", "muted"));
  logs.forEach((version, index) => {
    const article = node("article");
    const previous = logs[index + 1];
    article.append(node("h3", epoch(version.capturedAt)));
    if (previous) {
      const diff = changes(previous.rig, version.rig);
      if (diff.length) {
        const ul = node("ul"); ul.append(...diff.map(change => node("li", change))); article.append(ul);
      } else article.append(node("p", "Cadena y pulsadores sin cambios.", "muted"));
    } else article.append(node("p", "Primera captura disponible de este rig.", "muted"));
    el.append(article);
  });
}

function draw() {
  drawList();
  const entry = current();
  if (!entry) return;
  const rig = entry.rig;
  $("rig-name").textContent = rig.song || rig.name;
  $("source-name").textContent = entry.source === "lab" ? "DISEÑO LAB" :
    selected === local.last ? "ÚLTIMA CAPTURA PRIME" : "INVENTARIO PRIME";
  $("routing").textContent = rig.routing || "Pendiente de captura";
  const capture = Object.hasOwn(local.rigs, rig.name) ? local.rigs[rig.name][0] : null;
  $("rig-note").textContent = entry.source === "lab" ? rig.note || "" : [rig.name,
    capture ? epoch(capture.capturedAt) : "", capture?.setlist || "",
    rig.dirty ? "Cambios en la Prime sin guardar" : ""].filter(Boolean).join(" · ");
  $("chain-view").hidden = tab !== "chain";
  $("history-view").hidden = tab !== "history";
  $("tab-chain").setAttribute("aria-pressed", String(tab === "chain"));
  $("tab-history").setAttribute("aria-pressed", String(tab === "history"));
  if (tab === "chain") renderBoard(rig); else drawHistory(entry);
  drawDetail();
}

function notice(message) {
  $("notice").textContent = message;
  $("notice").hidden = !message;
}

function validText(value, length = 200) {
  return typeof value === "string" && value.length <= length;
}

function validRig(rig) {
  return rig && validText(rig.name) && rig.name.length > 0 && validText(rig.routing) &&
    Array.isArray(rig.lanes) && rig.lanes.length <= 2 && rig.lanes.every(lane =>
      validText(lane.label) && Array.isArray(lane.blocks) && lane.blocks.length <= 14 &&
      lane.blocks.every(x => Number.isInteger(x.slot) && x.slot >= 1 && x.slot <= 14 && validText(x.name) &&
        x.params && !Array.isArray(x.params) && typeof x.params === "object" &&
        Object.values(x.params).every(v => ["string", "number", "boolean"].includes(typeof v)))) &&
    Array.isArray(rig.switches) && rig.switches.length <= 8 && rig.switches.every(s =>
      Number.isInteger(s.number) && s.number >= 1 && s.number <= 8 && validText(s.mode) &&
      Array.isArray(s.states) && s.states.length <= 2 && s.states.every(state =>
        Array.isArray(state.actions) && state.actions.length <= 14));
}

function accept(snapshot) {
  if (!snapshot || snapshot.schema !== 1 || !validRig(snapshot.rig) ||
      !Array.isArray(snapshot.inventory) || !snapshot.inventory.every(name => validText(name) && name.length) ||
      !snapshot.inventory.includes(snapshot.rig.name) || !Number.isFinite(Date.parse(snapshot.capturedAt))) {
    throw new Error("La captura no tiene el formato del visor.");
  }
  const name = snapshot.rig.name;
  const history = Object.hasOwn(local.rigs, name) ? local.rigs[name] : [];
  const updated = [{ capturedAt: snapshot.capturedAt, rig: snapshot.rig, setlist: validText(snapshot.setlist) ? snapshot.setlist : "" }, ...history.filter(x => x.capturedAt !== snapshot.capturedAt)]
    .sort((a, b) => Date.parse(b.capturedAt) - Date.parse(a.capturedAt)).slice(0, 12);
  local.rigs = { ...local.rigs, [name]: updated };
  const previousDate = local.capturedAt || "";
  if (snapshot.capturedAt >= previousDate) {
    local.inventory = [...new Set(snapshot.inventory)];
    local.capturedAt = snapshot.capturedAt;
  }
  if (!local.inventory.includes(name)) local.inventory.push(name);
  selected = local.last = `prime:${name}`;
  detail = null;
  tab = "chain";
  setFilter("prime");
  try { localStorage.setItem(storageKey, JSON.stringify(local)); }
  catch { notice("Captura abierta. No se pudo guardar en el historial del navegador."); return; }
  notice("Captura abierta. Los datos se guardaron en este navegador.");
}

function setFilter(filter) {
  locationFilter = filter;
  for (const control of document.querySelectorAll("[data-filter]")) {
    control.setAttribute("aria-pressed", String(control.dataset.filter === filter));
  }
  drawList();
}

async function fromLink() {
  const value = location.hash;
  if (!value.startsWith("#captura=")) return;
  history.replaceState(null, "", location.pathname + location.search);
  if (value.length > 64000) throw new Error("La captura es demasiado grande para el enlace. Importa el JSON local.");
  const binary = atob(value.slice(9).replaceAll("-", "+").replaceAll("_", "/"));
  const buffer = Uint8Array.from(binary, char => char.charCodeAt(0));
  const decoder = new Blob([buffer]).stream().pipeThrough(new DecompressionStream("gzip"));
  const response = await new Response(decoder).blob();
  if (response.size > 2000000) throw new Error("La captura supera el tamaño permitido.");
  accept(JSON.parse(await response.text()));
}

async function init() {
  $("refresh").onclick = () => $("refresh-dialog").showModal();
  $("search").oninput = drawList;
  for (const button of document.querySelectorAll("[data-filter]")) button.onclick = () => setFilter(button.dataset.filter);
  for (const name of ["chain", "history"]) $(`tab-${name}`).onclick = () => { tab = name; draw(); };
  $("import-file").onchange = async event => {
    const file = event.target.files[0];
    if (!file) return;
    try {
      if (file.size > 2000000) throw new Error("El archivo supera el tamaño permitido.");
      accept(JSON.parse(await file.text()));
      draw();
    } catch (error) { notice(error.message); }
    finally { event.target.value = ""; }
  };
  try {
    const cached = JSON.parse(localStorage.getItem(storageKey));
    if (cached && Array.isArray(cached.inventory) && cached.rigs) local = cached;
  } catch { /* A fresh browser can still browse the published library. */ }
  try {
    const response = await fetch("library.json");
    if (!response.ok) throw new Error("Biblioteca no disponible.");
    const data = await response.json();
    if (!data.rigs.every(validRig)) throw new Error("Biblioteca no válida.");
    catalog.push(...data.rigs);
  } catch (error) { notice(error.message); }
  selected = entries().find(x => x.key === local.last)?.key || "lab:0";
  try { await fromLink(); } catch (error) { notice(`${error.message} Usa Importar captura para abrir el JSON.`); }
  draw();
}

init();
