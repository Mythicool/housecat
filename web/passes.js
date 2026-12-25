// What the process of the graphics card spends its time on: waits for it before and after every pass (drawing into one target) and every upload, and adds up. Slows the game down, the shares count.
//   TAG=passes WIDE=300 LINES_MAX=300 bash tools/browser.sh --args="--auto=t_browser --only=scripts --secs=40" --time=200 < web/passes.js
await send("Page.addScriptToEvaluateOnNewDocument", {source: `window.__real = WebGL2RenderingContext.prototype.getParameter;`}); await reload();
await until("start:", 150); await sleep(8000);
await ev(`(() => { const P = WebGL2RenderingContext.prototype, o = {}, g = window.__c = {}; for (const k of Object.getOwnPropertyNames(P)) { try { if (typeof P[k] === "function") o[k] = P[k]; } catch {} }
  const sync = gl => { __real.call(gl, 0x0C11); return performance.now(); }, add = (k, d, n = 0) => { const x = g[k] || (g[k] = [0, 0, 0]); x[0]++; x[1] += d; x[2] += n; }; let t = 0, view = "", draws = 0, ids = new WeakMap(), c = 0, cur = "screen", progs = new Set(), prog = null, pid = new WeakMap(), pc = 0;
  const close = gl => { const n = sync(gl); if (draws) add("PASS " + cur + " " + view, n - t, draws); else add("between", n - t); t = n; draws = 0; };
  P.bindFramebuffer = function (w, f) { if (w !== this.READ_FRAMEBUFFER) { close(this); if (f && !ids.has(f)) ids.set(f, ++c); cur = f ? "target" + ids.get(f) : "screen"; } return o.bindFramebuffer.call(this, w, f); };
  P.viewport = function (x, y, w, h) { if (draws) close(this); view = w + "x" + h; return o.viewport.call(this, x, y, w, h); };
  for (const k of ["drawArrays", "drawElements", "drawArraysInstanced", "drawElementsInstanced", "drawRangeElements"]) P[k] = function (...a) { draws++; return o[k].apply(this, a); };
  for (const k of ["texImage2D", "texSubImage2D", "texSubImage3D", "texImage3D", "generateMipmap", "bufferData", "bufferSubData", "blitFramebuffer", "copyBufferSubData", "beginTransformFeedback", "endTransformFeedback", "copyTexSubImage2D", "getBufferSubData", "readPixels", "fenceSync", "clientWaitSync", "getSyncParameter"]) if (o[k]) P[k] = function (...a) { const s = sync(this), r = o[k].apply(this, a), e = sync(this), l = k + (k.startsWith("tex") ? " " + a.filter(x => typeof x === "number").slice(1, 6).join(",") : ""); add(l, e - s); t += e - s; return r; };
  t = performance.now(); __s.n = 0; })()`);
await sleep(8000); const r = await ev("({c: __c, n: __s.n})"); let sum = 0; for (const v of Object.values(r.c)) sum += v[1]; log("PASSES pictures", r.n, "ms a picture", (sum / r.n).toFixed(1));
Object.entries(r.c).sort((a, b) => b[1][1] - a[1][1]).slice(0, 34).forEach(([k, v]) => log("PASSES", (v[1] / r.n).toFixed(2).padStart(7), "ms", (v[0] / r.n).toFixed(1).padStart(6), "times", v[2] ? (v[2] / v[0]).toFixed(0) + " draws" : "", k));
