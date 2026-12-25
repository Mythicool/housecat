"use strict";
// The page around the game: a sheet of paper on which a pencil draws a cat at a window while the parts come in. The letters and the drawing are those of the game (web/build.mjs copies the strokes).
// The game talks to it through window.housecat, see game/src/core/web_page.gd.
const $ = id => document.getElementById(id), canvas = $("canvas"), paper = $("paper"), tail = $("tail"), pen = paper.getContext("2d");
const INK = "#212b54", LEAD = "#383638", RED = "#b8211f", SHEET = "#f4ecd9";
const JOKES = ["The cat is not lost. The cat is under something.", "Nothing on this table was important.", "It was like that when I got here.", "Please do not tap on the glass. That is my job.", "No vases were harmed. Yet.",
  "The box is better than what came in it.", "Sleep is also a plan.", "Closed doors are a kind of question."];
const joke = JOKES[Math.floor(Math.random() * JOKES.length)], query = new URLSearchParams(location.search);

// ---------------------------------------------------------------- the pen (as pen.gd)
const shapes = new Map();
function smooth(p) {
  if (p.length < 3) return p;
  const out = [p[0]], last = p.length - 1, d = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
  const mix = (a, b, ta, tb, t) => { const k = (t - ta) / (tb - ta); return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k]; };
  for (let i = 0; i < last; i++) {
    const b = p[i], c = p[i + 1], a = p[i - 1] || [b[0] * 2 - c[0], b[1] * 2 - c[1]], e = p[i + 2] || [c[0] * 2 - b[0], c[1] * 2 - b[1]];
    const t1 = Math.max(Math.sqrt(d(a, b)), .01), t2 = t1 + Math.max(Math.sqrt(d(b, c)), .01), t3 = t2 + Math.max(Math.sqrt(d(c, e)), .01), n = Math.min(7, Math.max(2, Math.ceil(d(b, c) / 1.3)));
    for (let j = 1; j <= n; j++) { const t = t1 + (t2 - t1) * j / n, a1 = mix(a, b, 0, t1, t), a2 = mix(b, c, t1, t2, t), a3 = mix(c, e, t2, t3, t); out.push(mix(mix(a1, a2, 0, t2, t), mix(a2, a3, t1, t3, t), t1, t2, t)); }
  }
  return out;
}
function strokes(text, slant = 0) {
  const key = slant + text; if (shapes.has(key)) return shapes.get(key);
  const out = [];
  for (const s of text.split("|")) { let run = [];
    for (const w of s.split(" ").filter(Boolean)) { const [x, y] = w.replace("!", "").split(",").map(Number), q = [x + y * slant, y]; run.push(q); if (w.endsWith("!")) { if (run.length > 1) out.push(smooth(run)); run = [q]; } }
    if (run.length > 1) out.push(smooth(run)); }
  shapes.set(key, out); return out;
}
const long = s => { let n = 0; for (const r of s) for (let i = 1; i < r.length; i++) n += Math.hypot(r[i][0] - r[i - 1][0], r[i][1] - r[i - 1][1]); return n; };
function lines(c, all, share = 1) {      // draws the first part of the way
  let left = share >= 1 ? Infinity : long(all) * share; c.beginPath();
  for (const r of all) { if (left <= 0) break; c.moveTo(r[0][0], r[0][1]);
    for (let i = 1; i < r.length && left > 0; i++) { const n = Math.hypot(r[i][0] - r[i - 1][0], r[i][1] - r[i - 1][1]), k = Math.min(1, left / (n || 1)); c.lineTo(r[i - 1][0] + (r[i][0] - r[i - 1][0]) * k, r[i - 1][1] + (r[i][1] - r[i - 1][1]) * k); left -= n; } }
  c.stroke();
}
const letter = ch => { const s = LETTERS[ch] || LETTERS["."] || "6;", i = s.indexOf(";"); return [parseFloat(s) + 1, s.slice(i + 1)]; };
const wide = (t, size) => [...t].reduce((n, c) => n + letter(c)[0], 0) * size / 25;
function write(t, x, y, size, color, o = {}) {
  const k = size / 25, rows = [[]]; let w = 0;
  for (const word of t.split(" ")) { const n = wide(word + " ", size); if (o.wide && w + n > o.wide && w) { rows.push([]); w = 0; } rows[rows.length - 1].push(word); w += n; }
  let seed = o.seed || t.length * 7 + 3; const chance = () => (seed = (seed * 16807) % 2147483647) / 2147483647 - .5;
  pen.strokeStyle = color; pen.lineCap = pen.lineJoin = "round";
  rows.forEach((r, i) => { let at = x + (o.middle ? -wide(r.join(" "), size) / 2 : 0);
    for (const ch of r.join(" ")) { const [n, s] = letter(ch); pen.save(); pen.translate(at, y + (i * 25 + 17.5) * k + chance() * .7 * k); pen.rotate(o.still ? 0 : chance() * .044); pen.scale(k, -k); pen.lineWidth = 1.6 * (o.weight || 1); lines(pen, strokes(s, .07)); pen.restore(); at += n * k; } });
  return rows.length;
}

// ---------------------------------------------------------------- the sheet
let share = 0, words = "The cat gets up", left = "", state = "load", message = null;      // load, click, play, broken
function draw() {
  if (state === "play") return;
  const r = Math.min(devicePixelRatio || 1, 2), w = innerWidth, h = innerHeight, k = Math.min(h / 1080, w / 1000);
  if (paper.width !== Math.round(w * r) || paper.height !== Math.round(h * r)) { paper.width = Math.round(w * r); paper.height = Math.round(h * r); paper.style.width = w + "px"; paper.style.height = h + "px"; }
  pen.setTransform(r, 0, 0, r, 0, 0); pen.fillStyle = "#1b1715"; pen.fillRect(0, 0, w, h);
  pen.translate(w / 2, h / 2); pen.scale(k, k); pen.rotate(-1.2 * Math.PI / 180); pen.translate(-450, -412);
  pen.save(); pen.shadowColor = "rgba(0,0,0,.55)"; pen.shadowBlur = 34 * k * r; pen.shadowOffsetY = 12 * k * r; pen.fillStyle = SHEET; pen.fillRect(0, 0, 900, 800); pen.restore();
  pen.strokeStyle = "rgba(70,95,150,.13)"; pen.lineWidth = 1.5; pen.beginPath(); for (let y = 92; y < 790; y += 44) { pen.moveTo(0, y); pen.lineTo(900, y); } pen.stroke();
  pen.save(); pen.translate(450, 4); pen.rotate(.035); pen.fillStyle = "rgba(226,205,150,.8)"; pen.fillRect(-65, -19, 130, 38); pen.restore();
  pen.save(); pen.translate(88, 540); pen.scale(2.4, -2.4); pen.strokeStyle = LEAD; pen.globalAlpha = message ? .25 : .85; pen.lineWidth = 1.05; pen.lineCap = pen.lineJoin = "round"; lines(pen, strokes(WINDOW), Math.max(share, .002)); pen.restore();
  if (message) { let y = 150; for (const [t, size, c] of message) y += write(t, 96, y, size, c, {wide: 710}) * size + 14; }
  else if (state === "click") write("Click to wake up", 450, 580, 74, INK, {middle: true, weight: 1.15, seed: 3});
  else { write(Math.floor(share * 100) + "%", 96, 566, 88, INK, {weight: 1.15, seed: 3, still: true}); write(words, 330, 574, 38, INK, {seed: 9}); write(left, 332, 622, 28, LEAD, {seed: 5}); }
  if (!message) write(joke, 98, 696, 28, RED, {wide: 700});
  // the tail hangs from the sill, on a canvas of its own
  const on = share > .5 && !message, a = -1.2 * Math.PI / 180, px = 88 + 167 * 2.4 - 450, py = 540 - 40 * 2.4 - 412; tail.style.opacity = 0; if (on && false) { px; py; a; }
  const n = Math.floor(share * 100); $("spoken").setAttribute("aria-valuenow", n); $("spoken").textContent = message ? message.map(m => m[0]).join(" ") : n + "% " + words;
}
addEventListener("resize", draw);
function show(s, w) { share = Math.max(share, Math.min(s, 1)); if (w) words = w; draw(); }
function stop(...m) { state = "broken"; message = m; $("small").classList.remove("on"); paper.classList.remove("gone"); paper.style.pointerEvents = "auto"; draw(); }
const seconds = s => s < 1.5 ? "a moment" : s < 90 ? "about " + Math.ceil(s) + " seconds" : "about " + Math.ceil(s / 60) + " minutes";

// ---------------------------------------------------------------- three parts: the download (bytes), the engine (time of the last visit), the house (steps of main.gd)
const kept = (() => { try { return JSON.parse(localStorage.getItem("housecat_times")) || {}; } catch { return {}; } })(), took = {};
const guess = {engine: kept.engine || 8, house: kept.house || 40}; let down = kept.down || 25, phase = "down", since = performance.now(), got = 0;
const total = Object.values(FILES).reduce((n, f) => n + f.parts.reduce((m, p) => m + p[1], 0), 0) || 1;
const borders = () => { const a = down + guess.engine + guess.house; return [Math.max(.2, Math.min(.6, down / a)), 0].map((d, i) => i ? d : d); };
const D = borders()[0], E = D + (1 - D) * guess.engine / (guess.engine + guess.house);
function tick() {
  if (state !== "load") return;
  const t = (performance.now() - since) / 1000;
  if (phase === "down") { const f = got / total, speed = t > 1 ? got / t : 0; left = speed > 0 ? seconds((total - got) / speed + guess.engine + guess.house) : "Looking for the cat"; show(f * D); }
  else if (phase === "engine") { left = seconds(Math.max(guess.engine - t, 0) + guess.house); show(D + (E - D) * .96 * (1 - Math.exp(-1.6 * t / guess.engine))); }
  setTimeout(tick, 200);
}
function next(p) { took[phase] = (performance.now() - since) / 1000; phase = p; since = performance.now(); }

// The big files come in parts, squeezed with gzip, so any simple server will do. Godot asks for index.wasm and index.pck as always and gets them put together.
const ask = window.fetch.bind(window);
async function part(name, tries = 3) {
  for (let i = 1; ; i++) { let mine = 0;
    try { const r = await ask(name); if (!r.ok) throw new Error(name + ": " + r.status); const out = []; const rd = r.body.getReader(); for (;;) { const {done, value} = await rd.read(); if (done) break; out.push(value); mine += value.length; got += value.length; } return out; }
    catch (e) { got -= mine; if (i >= tries) throw e; await new Promise(f => setTimeout(f, 1000 * i)); } }
}
async function whole(name) {
  const f = FILES[name], jobs = f.parts.map(p => part(p[0]));
  jobs.forEach(j => j.catch(() => 0));
  const src = new ReadableStream({async start(c) { try { for (const j of jobs) { for (const b of await j) c.enqueue(b); } if (name === "index.pck") await window.warming; c.close(); } catch (e) { c.error(e); } }});
  return new Response(f.gzip ? src.pipeThrough(new DecompressionStream("gzip")) : src, {headers: {"content-type": name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream"}});
}
window.fetch = (what, o) => { const n = String(what && what.url || what).split("/").pop().split("?")[0]; return FILES[n] ? whole(n) : ask(what, o); };

// ---------------------------------------------------------------- the sound may only begin after a click
const sounds = [];
for (const n of ["AudioContext", "webkitAudioContext"]) if (window[n]) { const C = window[n]; window[n] = new Proxy(C, {construct(T, a) { const c = new T(...a); sounds.push(c); return c; }}); }
const wake = () => sounds.forEach(c => { if (c.state !== "running") c.resume().catch(() => 0); });
for (const e of ["pointerdown", "keydown"]) addEventListener(e, wake, true);

// ---------------------------------------------------------------- the mouse: the browser gives it only after a click, and takes it back with Esc
let wants = false, asked = 0, refused = "", onEscape = null, onHide = null, playing = false;
const lock = canvas.requestPointerLock.bind(canvas), unlock = document.exitPointerLock.bind(document);
const take = o => { asked = performance.now(); try { const p = lock(o); if (p && p.catch) p.catch(e => { refused = String(e); }); return p; } catch { return undefined; } };
canvas.requestPointerLock = o => { wants = true; return take(o); };
document.exitPointerLock = () => { wants = false; hint(""); return unlock(); };
canvas.addEventListener("pointerdown", () => { canvas.focus(); if (wants && !document.pointerLockElement) take(); }, true);
document.addEventListener("pointerlockchange", () => {
  if (document.pointerLockElement) { hint(""); return; }
  if (wants) { wants = false; if (onEscape) onEscape(); }        // Esc, or another window: the game rests
});
document.addEventListener("pointerlockerror", () => { if (wants) setTimeout(() => { if (wants && !document.pointerLockElement) hint("Click to hold the mouse"); }, 200); });
setInterval(() => { if (wants && !document.pointerLockElement && performance.now() - asked > 600) hint("Click to hold the mouse"); }, 500);
function hint(t) { if (t) $("hint").textContent = t; $("hint").classList.toggle("on", !!t); }

document.addEventListener("visibilitychange", () => { if (document.hidden && onHide) onHide(); });
addEventListener("pagehide", () => { if (onHide) onHide(); });
addEventListener("beforeunload", e => { if (playing) e.preventDefault(); });      // Ctrl+W beside the W key: the browser asks first
canvas.addEventListener("contextmenu", e => e.preventDefault());
addEventListener("keydown", e => { if (["Tab", "Space", "ArrowUp", "ArrowDown", "F1", "F3", "Slash", "Quote", "AltLeft"].includes(e.code) || e.ctrlKey && "sdfgpruoe".includes(e.key.toLowerCase())) if (state === "play") e.preventDefault(); }, true);

const full = $("full");
full.onclick = async () => { try { if (document.fullscreenElement) await document.exitFullscreen(); else { await document.documentElement.requestFullscreen(); if (navigator.keyboard && navigator.keyboard.lock) await navigator.keyboard.lock(["KeyW", "ControlLeft", "Tab"]).catch(() => 0); } } catch {} canvas.focus(); };
document.addEventListener("fullscreenchange", () => { full.textContent = document.fullscreenElement ? "Leave full screen" : "Full screen"; });

// ---------------------------------------------------------------- what the game calls
window.housecat = {
  tell(s, w, rest) { if (phase !== "house") next("house"); left = rest >= 0 ? seconds(rest) : ""; show(E + (1 - E) * s * .999, w); },
  ready() { warm.end(); next("done"); show(1); state = "click"; paper.classList.add("click"); draw(); try { localStorage.setItem("housecat_times", JSON.stringify(took)); } catch {}
    const go = () => { if (state !== "click") return; state = "play"; wake(); paper.classList.add("gone"); canvas.focus(); document.dispatchEvent(new Event("housecat")); };
    if (query.has("args")) go(); else { paper.onclick = go; addEventListener("keydown", go, {once: true}); } },
  listen(escape, hide) { onEscape = escape; onHide = hide; },
  state(s) { playing = s === "playing"; document.body.dataset.state = s; $("small").classList.toggle("on", s !== "playing"); },
  times: took,
};

// ---------------------------------------------------------------- start
const gl = (() => { try { return document.createElement("canvas").getContext("webgl2"); } catch { return null; } })();
const hands = matchMedia("(hover: none) and (pointer: coarse)").matches && !matchMedia("(any-pointer: fine)").matches;
function start() {
  message = null; state = "load"; since = performance.now(); draw(); tick();
  GODOT.args = (query.get("args") || "").split(" ").filter(Boolean); if (GODOT.args.length) GODOT.args.unshift("--");
  GODOT.canvas = canvas;
  if (!window.__nowarm) window.warming = window.warming || warm.start(WARM).then(w => { if (w.all) console.log(`shaders: ${w.done} of ${w.all} prepared in ${w.seconds.toFixed(1)} s, ${w.failed} failed`); });      // see warm.js
  const engine = window.engine = new Engine(GODOT);
  engine.startGame({onProgress: () => { if (phase === "down" && got >= total) next("engine"); }, onExit: () => { playing = false; stop(["The cat has gone to sleep.", 60, INK], ["Load the page again to wake it up.", 34, LEAD]); }})
    .catch(e => { console.error(e); stop(["Something fell off a table.", 56, INK], [String(e && e.message || e).slice(0, 160), 28, LEAD], ["Load the page again. If that does not help, close other tabs: the house needs about 1 GB of memory.", 32, RED]); });
}
canvas.addEventListener("webglcontextlost", e => { e.preventDefault(); stop(["The graphics card has dropped the house.", 50, INK], ["Load the page again. Your life is saved.", 34, LEAD]); });
if (!gl) stop(["This browser has no WebGL 2.", 56, INK], ["Housecat runs in Chrome, Edge or Firefox on a computer. If this is one of them: turn on the graphics acceleration in its settings.", 34, LEAD]);
else if (hands && !query.has("anyway")) { stop(["A cat needs a keyboard.", 60, INK], ["Housecat is played with a keyboard and a mouse, or with a gamepad. Please open this page on a computer.", 34, LEAD], ["Tap the paper to try it all the same.", 30, RED]); paper.onclick = () => { paper.onclick = null; start(); }; }
else { gl.getExtension("WEBGL_lose_context")?.loseContext(); start(); }
