// Opens build/web in headless Chrome on the real graphics card, plays with it and reports. Called by tools/browser.sh, needs nothing but Node.
//   node tools/browser.mjs --serve=8123          only serves the folder, for a person
//   node tools/browser.mjs [--args="--auto=t_demo"] [--time=120] [--size=1280x720] [--dir=build/web] [--url=https://...] [--profile=keep] < steps.js
// Ends with 0 only when all went well. 1 Chrome did not start, 3 time is over, 4 a RESULT that is not ok, a step with an error, something waited for in vain or a crashed page, 5 stopped, 6 Chrome does not answer.
// steps.js is the body of an async function with: log(...), ev(js), shot(name), key(code, ms), click(x, y), move(dx, dy), sleep(ms), until(js or text of the log, seconds), stats(), fps(seconds), reload(), send(method, params), gd(lines of GDScript, with --auto=t_page), lines
import {spawn, spawnSync} from "node:child_process"; import fs from "node:fs"; import http from "node:http"; import path from "node:path"; import {fileURLToPath} from "node:url";
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), ".."), o = {args: "", time: "120", size: "1280x720", dir: "build/web", url: "", profile: "", serve: "", live: ""};
for (const a of process.argv.slice(2)) { const m = a.match(/^--(\w+)=([^]*)$/); if (m) o[m[1]] = m[2]; }
const sleep = ms => new Promise(r => setTimeout(r, ms)), t0 = Date.now(), at = () => ((Date.now() - t0) / 1000).toFixed(1).padStart(6);
const TYPES = {".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".json": "application/json", ".png": "image/png", ".svg": "image/svg+xml", ".css": "text/css"};
const dir = path.resolve(root, o.dir); let sent = 0;
const server = http.createServer((q, s) => {
  const f = path.join(dir, decodeURIComponent(new URL(q.url, "http://x").pathname).replace(/\/$/, "/index.html"));
  if (!f.startsWith(dir) || !fs.existsSync(f)) { s.writeHead(404); return s.end(); }
  const n = fs.statSync(f).size; sent += n; s.writeHead(200, {"content-type": TYPES[path.extname(f)] || "application/octet-stream", "content-length": n, "cache-control": "no-store"}); fs.createReadStream(f).pipe(s);
});
await new Promise(r => server.listen(+o.serve || 0, "127.0.0.1", r)); if (o.serve) { console.log(`http://127.0.0.1:${o.serve}/  (Ctrl+C ends it)`); await new Promise(() => 0); }
const base = o.url || `http://127.0.0.1:${server.address().port}/`, url = base + (o.args ? (base.includes("?") ? "&" : "?") + "args=" + encodeURIComponent(o.args) : "");
const prof = path.join(root, "build", "chrome_" + (o.profile || process.pid)), out = path.join(root, "shots", process.env.TAG || "web"); fs.mkdirSync(out, {recursive: true});
for (const d of fs.readdirSync(path.join(root, "build"))) { const m = d.match(/^chrome_(\d+)$/); if (m) try { process.kill(+m[1], 0); } catch { fs.rm(path.join(root, "build", d), {recursive: true, force: true}, () => 0); } }      // folders of tests that have ended
const chrome = spawn(process.env.CHROME || "C:/Program Files/Google/Chrome/Application/chrome.exe", ["--headless=new", "--use-angle=d3d11", "--ignore-gpu-blocklist", "--enable-gpu-rasterization", "--no-first-run", "--mute-audio", "--hide-scrollbars",
  "--disable-background-timer-throttling", "--disable-renderer-backgrounding", "--disk-cache-size=1", "--remote-debugging-port=0", `--user-data-dir=${prof}`, `--window-size=${o.size.replace("x", ",")}`, "about:blank"], {stdio: "ignore"});
const kill = () => { try { spawnSync("taskkill", ["/T", "/F", "/PID", String(chrome.pid)], {stdio: "ignore"}); } catch {} };      // a page that hangs does not close its browser, and keeps 3 GB
// Limits that need no answer of the browser: everything below waits for one, and a Chrome that hangs never gives it (24 Dec 2026: one test held its place for over an hour)
const limit = (s, why) => setTimeout(() => { console.log(at(), why); kill(); try { if (!o.profile) fs.rmSync(prof, {recursive: true, force: true}); } catch {} process.exit(6); }, s * 1000);
const hard = limit(+o.time + 30, "HARD LIMIT, the browser does not answer"), start = limit(+(process.env.START || 90), "Chrome does not answer at its start");
let port; for (let i = 0; i < 120 && !port; i++) { try { port = +fs.readFileSync(path.join(prof, "DevToolsActivePort"), "utf8").split("\n")[0]; await fetch(`http://127.0.0.1:${port}/json/version`, {signal: AbortSignal.timeout(3000)}); } catch { port = 0; await sleep(250); } }
const end = async c => { setTimeout(() => { console.log(at(), "(Chrome closes slowly, its folder goes at the next start)"); kill(); process.exit(c); }, 9000); try { if (o.profile) { send("Browser.close"); await sleep(1500); } } catch {} kill(); server.close(); if (!o.profile) for (let i = 0; i < 8; i++) { try { fs.rmSync(prof, {recursive: true, force: true}); break; } catch { await sleep(400); } } process.exit(c); };
if (!port) { console.log("Chrome did not start"); kill(); process.exit(1); }
for (const s of ["SIGINT", "SIGTERM"]) process.on(s, () => { kill(); process.exit(5); });
const tgt = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find(t => t.type === "page");
const ws = new WebSocket(tgt.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let id = 0; const pend = new Map(), lines = [], seen = new Map(); let gone = false, code = 0;
const put = s => { lines.push(s); if (/RESULT (?!ok)/.test(s)) code ||= 4; const k = s.slice(0, 160), n = (seen.get(k) || 0) + 1; seen.set(k, n); if (n < 2 && seen.size < +(process.env.LINES_MAX || 70) || /RESULT/.test(s)) console.log(at(), s.slice(0, +(process.env.WIDE || 260))); };
ws.onmessage = e => { const m = JSON.parse(e.data);
  if (m.id) { pend.get(m.id)?.(m); pend.delete(m.id); }
  else if (m.method === "Runtime.exceptionThrown") put("EXC " + (m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text));
  else if (m.method === "Runtime.consoleAPICalled") put((m.params.type === "log" ? "" : m.params.type.toUpperCase() + " ") + m.params.args.map(a => a.value ?? a.description).join(" "));
  else if (m.method === "Log.entryAdded" && m.params.entry.level === "error") put("LOG " + m.params.entry.text + " " + (m.params.entry.url || ""));
  else if (m.method === "Inspector.targetCrashed") { gone = true; code ||= 4; put("THE PAGE HAS CRASHED (memory?)"); for (const f of pend.values()) f({}); } };
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend.set(i, r); if (gone) return r({}); ws.send(JSON.stringify({id: i, method, params})); });
for (const d of ["Runtime", "Page", "Log", "Inspector", "Performance"]) await send(d + ".enable");
const [w, h] = o.size.split("x").map(Number); await send("Emulation.setDeviceMetricsOverride", {width: w, height: h, deviceScaleFactor: 1, mobile: false}); await send("Emulation.setFocusEmulationEnabled", {enabled: true}); await send("Page.bringToFront");      // without the focus no page gets the mouse
await send("Page.addScriptToEvaluateOnNewDocument", {source: `(() => { const keep = r => { const x = (r.instance || r).exports; for (const k in x) if (x[k] instanceof WebAssembly.Memory) window.__mem = x[k]; return r; };
  for (const f of ["instantiate", "instantiateStreaming"]) { const g = WebAssembly[f]; WebAssembly[f] = function (...a) { return g.apply(this, a).then(keep); }; }
  const s = window.__s = {n: 0, worst: 0, last: 0, long: []}; const t = q => { if (s.last) { const d = q - s.last; if (d > s.worst) s.worst = d; if (d > 100) s.long.push(Math.round(d)); } s.last = q; s.n++; requestAnimationFrame(t); }; requestAnimationFrame(t); })();`});
const ev = async js => { const r = await send("Runtime.evaluate", {expression: js, awaitPromise: true, returnByValue: true, userGesture: true}); return r.result?.exceptionDetails ? "THROW " + (r.result.exceptionDetails.exception?.description || r.result.exceptionDetails.text) : r.result?.result?.value; };
const shot = async name => { const r = await send("Page.captureScreenshot", {format: "jpeg", quality: 80, clip: {x: 0, y: 0, width: w, height: h, scale: Math.min(1, 960 / w)}}); if (r.result) fs.writeFileSync(path.join(out, name + ".jpg"), Buffer.from(r.result.data, "base64")); console.log(at(), "picture", path.join(out, name + ".jpg")); };
const CODES = {Space: [" ", 32], Escape: ["Escape", 27], Enter: ["Enter", 13], Tab: ["Tab", 9], ShiftLeft: ["Shift", 16], ControlLeft: ["Control", 17], F11: ["F11", 122], ArrowUp: ["ArrowUp", 38], ArrowDown: ["ArrowDown", 40]};
const raw = (type, code) => { const [k, vk] = CODES[code] || [code.slice(3).toLowerCase(), code.charCodeAt(3)]; return send("Input.dispatchKeyEvent", {type, code, key: k, windowsVirtualKeyCode: vk, ...(type === "keyDown" && k.length === 1 ? {text: k} : {})}); };
const key = async (code, ms = 80) => { await raw("keyDown", code); await sleep(ms); await raw("keyUp", code); };
const mouse = (type, x, y, more = {}) => send("Input.dispatchMouseEvent", {type, x, y, button: "left", clickCount: 1, ...more});
const click = async (x, y) => { await mouse("mouseMoved", x, y, {button: "none"}); await mouse("mousePressed", x, y); await sleep(60); await mouse("mouseReleased", x, y); };
let mx = w / 2, my = h / 2; const move = async (dx, dy) => { mx += dx; my += dy; await mouse("mouseMoved", mx, my, {button: "none"}); };
const until = async (what, s = 60) => { const isText = !/[(.=]/.test(what), e = Date.now() + s * 1000; while (Date.now() < e && !gone) { if (isText ? lines.some(l => l.includes(what)) : await ev(what) === true) return true; await sleep(200); } code ||= 4; console.log(at(), "WAITED IN VAIN for", what); return false; };
const stats = async () => { const m = (await send("Performance.getMetrics")).result?.metrics || [], g = n => m.find(x => x.name === n)?.value || 0; const s = {wasm_mb: Math.round(await ev("window.__mem ? __mem.buffer.byteLength / 1048576 : 0") || 0), js_mb: Math.round(g("JSHeapUsedSize") / 1048576), sent_mb: Math.round(sent / 1048576)}; console.log(at(), "stats", JSON.stringify(s)); return s; };
const fps = async (s = 5) => { await ev("__s.n = 0; __s.worst = 0; __s.long = []; 0"); const a = Date.now(); await sleep(s * 1000); const r = await ev("({n: __s.n, worst: Math.round(__s.worst), long: __s.long.length})"); if (r) console.log(at(), `fps ${(r.n / (Date.now() - a) * 1000).toFixed(1)}, longest picture ${r.worst} ms, above 100 ms: ${r.long}`); return r; };
const gd = code => ev("housecat_do(" + JSON.stringify(code) + ")");      // lines of GDScript in a page with --auto=t_page, see game/tests/t_page.gd
const go = q => send("Page.navigate", {url: q || url}), reload = () => { seen.clear(); return go(); };
const guard = setTimeout(async () => { code = 3; console.log(at(), "TIME IS OVER"); await Promise.race([sleep(6000), shot("end").then(stats)]); end(3); }, +o.time * 1000);
const log = (...a) => console.log(at(), ...a);
// --live=1: stays open and runs shots/<TAG>/do.js whenever that file appears (the pieces share the object `m`). Ends with the piece `end()` or after ten quiet minutes.
const live = async run => { const f = path.join(out, "do.js"), d = path.join(out, "done.txt"); let quiet = Date.now(); log("live, waits for", f); while (Date.now() - quiet < 600000) { if (!fs.existsSync(f)) { await sleep(300); continue; }
  await sleep(100); const js = fs.readFileSync(f, "utf8"); fs.rmSync(f); seen.clear(); let r = "ok"; if (/^\s*end\(\)/.test(js)) break; const l = limit(+o.time + 30, "HARD LIMIT, this piece does not end"); try { await run(js); } catch (e) { r = String(e); } finally { clearTimeout(l); } log("done", r); fs.writeFileSync(d, r); quiet = Date.now(); } };
let body = ""; if (!process.stdin.isTTY) for await (const c of process.stdin) body += c;
await go(); clearTimeout(start); log("open", url);
const m = {}, run = js => new (Object.getPrototypeOf(async () => {}).constructor)("log", "ev", "shot", "key", "raw", "mouse", "click", "move", "sleep", "until", "stats", "fps", "reload", "go", "send", "lines", "m", "w", "h", "gd", js)(log, ev, shot, key, raw, mouse, click, move, sleep, until, stats, fps, reload, go, send, lines, m, w, h, gd);
try { await run(body); if (o.live) { clearTimeout(guard); clearTimeout(hard); await live(run); } } catch (e) { code ||= 4; log("STEP ERROR", e); }
clearTimeout(guard); clearTimeout(hard); await end(code);
