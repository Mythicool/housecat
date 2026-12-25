// The browser around the game: click, title, mouse, Esc, another tab, saving, a second visit.     TAG=things LINES_MAX=120 bash tools/browser.sh --time=290 < web/things.js      (STUB: the big shaders are empty, so it is quick and the house is gray)
await send("Page.addScriptToEvaluateOnNewDocument", {source: `(() => { const P = WebGL2RenderingContext.prototype, o = P.shaderSource;
  P.shaderSource = function (sh, s) { if (s.length > 20000 && s.includes("SceneData")) s = "#version 300 es\\nprecision highp float;\\n" + (this.getShaderParameter(sh, this.SHADER_TYPE) === this.VERTEX_SHADER ? "void main() { gl_Position = vec4(0.0); }" : "out vec4 c;\\nvoid main() { c = vec4(0.3, 0.3, 0.35, 1.0); }"); return o.call(this, sh, s); }; })()`});
const good = (ok, what) => { log(ok ? "  ok  " : "  BAD ", what); bad += !ok; }; let bad = 0;
const st = () => ev("document.body.dataset.state"), ready = async () => { await reload(); return until("state === 'click'", 200); };
good(await ready(), "the page is ready to be clicked"); await shot("1_ready");
good(await ev("sounds.length > 0"), "there is a sound context: " + await ev("sounds.map(s => s.state).join()"));
await click(w / 2, h / 2); await sleep(4000); await shot("2_title"); good(await st() === "title", "the title: " + await st());
good(await ev("sounds.every(s => s.state === 'running')"), "sound runs after the click");
await key("Enter"); await sleep(700); await key("Enter"); await sleep(1500); await shot("3_after"); good(await until("document.body.dataset.state === 'playing'", 30), "a life begins with Enter: " + await st());
await sleep(1500); await click(w / 2, h / 2); await sleep(800); good(await ev("!!document.pointerLockElement"), "the mouse is held " + await ev("refused"));
await fps(4); await key("KeyW", 1200); await shot("4_play");
await ev("unlock()"); await sleep(900); good(await st() === "paused", "Esc gives the mouse back and opens the pause: " + await st()); await shot("5_pause");
await key("Enter"); await sleep(1800); good(await st() === "playing", "Enter goes on: " + await st());
await ev("Object.defineProperty(document, 'hidden', {value: true, configurable: true}); document.dispatchEvent(new Event('visibilitychange'))"); await sleep(1500); good(await st() === "paused", "another tab pauses: " + await st());
const db = await ev(`new Promise(f => { const q = indexedDB.open("/userfs"); q.onsuccess = () => { try { const g = q.result.transaction("FILE_DATA").objectStore("FILE_DATA").getAllKeys(); g.onsuccess = () => f(g.result.join(" ")); } catch (e) { f("" + e); } }; q.onerror = () => f("none"); })`);
good(/life\.json/.test(db), "the life lies in the browser: " + String(db).slice(0, 200));
good(await ready(), "the second visit"); await click(w / 2, h / 2); await sleep(4000); await shot("6_again"); log("times", JSON.stringify(await ev("housecat.times")));
log(bad ? "RESULT BAD, " + bad + " wrong" : "RESULT ok");
