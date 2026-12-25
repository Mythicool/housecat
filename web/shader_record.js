// Records the source of every shader that the game asks for: it is printed as @@n@@{json}, and the expensive picture programs are replaced by a stand-in, so the page does not wait for them. Called by tools/shaders_web.sh.
await send("Page.addScriptToEvaluateOnNewDocument", {source: `(() => { window.__nowarm = true;
  const P = WebGL2RenderingContext.prototype, src = new WeakMap(), info = new WeakMap(), seen = new WeakSet(); let n = 0;
  const wrap = (k, f) => { const o = P[k]; P[k] = function (...a) { return f.call(this, o, a); }; }, get = p => { let i = info.get(p); if (!i) info.set(p, i = {s: [], at: [], tf: null}); return i; };
  const STUB = "#version 300 es\\nprecision highp float;\\nout vec4 c;\\nvoid main() { c = vec4(0.5); }\\n";
  wrap("shaderSource", function (o, a) { src.set(a[0], a[1]); const frag = this.getShaderParameter(a[0], this.SHADER_TYPE) === this.FRAGMENT_SHADER; return o.call(this, a[0], frag && a[1].length > 25000 ? STUB : a[1]); });
  wrap("attachShader", function (o, a) { get(a[0]).s.push([this.getShaderParameter(a[1], this.SHADER_TYPE), src.get(a[1])]); return o.apply(this, a); });
  wrap("bindAttribLocation", function (o, a) { get(a[0]).at.push([a[1], a[2]]); return o.apply(this, a); });
  wrap("transformFeedbackVaryings", function (o, a) { get(a[0]).tf = [[...a[1]], a[2]]; return o.apply(this, a); });
  wrap("linkProgram", function (o, a) { if (!seen.has(a[0])) { seen.add(a[0]); const i = get(a[0]); console.log("@@" + (++n) + "@@" + JSON.stringify({t: Math.round(performance.now()), s: i.s, at: i.at, tf: i.tf})); } return o.apply(this, a); }); })()`});
await reload(); const ok = await until('document.querySelector(".click") !== null', 250); log("STUBBED ready:", ok);
if (ok) {
  await stats(); await click(640, 360); await sleep(5000); await key("Enter"); await sleep(1500); await key("Enter");      // title, a new life, wake up
  log("STUBBED life:", await until("document.body.dataset.state === 'playing'", 60)); await sleep(3000); await click(640, 360);
  for (let i = 0; i < 8; i++) { await key("KeyW", 2500); await move(350, 0); await key("Space", 100); await sleep(900); if (i % 3 === 2) { await key("KeyX"); await sleep(1500); } }
  await fps(6); log("STUBBED walked");
}
