// Prepares the shaders of the game while the page still downloads.
// Chrome on Windows translates every shader for Direct3D, 1 to 15 s each, and Godot asks for them one after the other: the page stood still for minutes.
// Here all of them are asked for at once in a small context of their own. Chrome works on them side by side, and Godot finds the finished ones in its cache (24 Dec 2026: 12 s became 0.1 s).
// shaders.json is made by web/shader_list.mjs from a recording in Chrome. A program that is missing or different there does no harm, the game then makes it by itself.

// Godot makes a general version of every surface first (all kinds of light at once, single and for crowds) and never draws with it: what it draws is made for the lights that are there, and says DISABLE_FOG, because the browser version has no fog.
// The general ones were the most expensive, 58 of 195 on 24 Dec 2026. Chrome gets a stand-in for them. The same for the depth versions: no lamp of the engine throws a shadow here and there is no depth pre-pass. If fog or such shadows ever come into this version, take this out (web/visit.js says STAND-IN DRAWN).
const spare = s => s.length > 25000 && s.includes("#define BASE_PASS\n") && !s.includes("#define DISABLE_FOG\n") && !s.includes("#define DISABLE_LIGHTING\n");
{ const P = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype, o = P && P.shaderSource;
  if (o) P.shaderSource = function (shader, s) {
    if (spare(s)) { warm.spared++; s = "#version 300 es\nprecision highp float;\n" + (this.getShaderParameter(shader, this.SHADER_TYPE) === this.VERTEX_SHADER ? "void main() { gl_Position = vec4(0.0); }\n" : "out vec4 c;\nvoid main() { c = vec4(0.5); }\n"); }
    return o.call(this, shader, s); }; }

// In every picture the engine asks two things that it has set itself: is the scissor test on, and which framebuffer is bound. In a browser such a question waits until the process of the graphics card has done
// everything before it: 48 of 84 ms of a picture (25 Dec 2026, web/profile.js). So the page remembers both when they are set, and answers at once. Both begin as off and none in a new context.
{ const P = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype, SCISSOR = 0x0C11, BOUND = 0x8CA6, known = new WeakMap(), of = g => { let k = known.get(g); if (!k) known.set(g, k = {scissor: false, bound: null}); return k; };
  if (P) {
    const {enable, disable, bindFramebuffer, deleteFramebuffer, getParameter, isEnabled} = P;
    P.enable = function (c) { if (c === SCISSOR) of(this).scissor = true; enable.call(this, c); };
    P.disable = function (c) { if (c === SCISSOR) of(this).scissor = false; disable.call(this, c); };
    P.bindFramebuffer = function (t, f) { if (t !== this.READ_FRAMEBUFFER) of(this).bound = f || null; bindFramebuffer.call(this, t, f); };
    P.deleteFramebuffer = function (f) { const k = of(this); if (f && k.bound === f) k.bound = null; deleteFramebuffer.call(this, f); };
    P.getParameter = function (q) { return q === SCISSOR ? of(this).scissor : q === BOUND ? of(this).bound : getParameter.call(this, q); };
    P.isEnabled = function (c) { return c === SCISSOR ? of(this).scissor : isEnabled.call(this, c); };
  } }

// The browser renderer of Godot 4.7.2 counts the numbers of a CUSTOM attribute as bytes / 4 (mesh_storage.cpp, "fmtsize[fmt] / sizeof(float)"). For four bytes that is 1 and not 4, for four halves 2 and not 4, so the shader got
// x and nothing else: the lie of the fur was nearly zero along the back (black marks), and nobody had shares of legs and tail or open sky. Places 6 to 9 are CUSTOM0 to 3 (25 Dec 2026). When the engine counts right, this does nothing.
{ const P = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype, o = P && P.vertexAttribPointer;
  if (o) P.vertexAttribPointer = function (i, n, type, norm, stride, at) {
    if (i >= 6 && i <= 9) { if (n === 1 && (type === 0x1400 || type === 0x1401)) n = 4; else if (type === 0x140B && n <= 2) n *= 2; }
    return o.call(this, i, n, type, norm, stride, at); }; }

window.warm = {
  spared: 0,
  all: 0, done: 0, failed: 0, seconds: 0,
  async start(url = "shaders.json") {
    const t = performance.now();
    try {
      // In the context of the game itself: the engine asks the same canvas for a context later and gets this one. In a context of its own the page prepared all of them in vain,
      // Chrome made each one again for the game, 0.5 to 6 s (25 Dec 2026). The settings are those that the engine would ask for.
      const gl = document.getElementById("canvas").getContext("webgl2", {alpha: false, antialias: false, depth: true, stencil: false, premultipliedAlpha: true, preserveDrawingBuffer: true}), k = gl && gl.getExtension("KHR_parallel_shader_compile");
      if (!k) return this;                                  // Firefox: without the extension asking would block, and its cache works in another way
      for (const e of gl.getSupportedExtensions()) if (!/lose_context|debug/i.test(e)) gl.getExtension(e);      // as the engine does
      const r = await fetch(url); if (!r.ok) return this;
      const {lines, sources, programs: both} = await r.json(), text = sources.map(s => s.map(i => lines[i]).join("\n")), programs = both.filter(p => !p.later);
      this.texts = new Set(text); this.all = programs.length; this.keep = [gl]; this.rest = {gl, k, text, list: both.filter(p => p.later)};
      const open = [], shaders = new Map(), shader = (type, i) => { const key = type + "," + i; let s = shaders.get(key); if (!s) { shaders.set(key, s = gl.createShader(type)); gl.shaderSource(s, text[i]); gl.compileShader(s); } return s; };
      for (const p of programs) {
        const o = gl.createProgram();
        for (const [type, i] of p.s) gl.attachShader(o, shader(type, i));
        for (const [i, name] of p.at) gl.bindAttribLocation(o, i, name);
        if (p.tf) gl.transformFeedbackVaryings(o, p.tf[0], p.tf[1]);
        gl.linkProgram(o); open.push(o); this.keep.push(o);
        if (open.length % 8 === 0) await new Promise(f => setTimeout(f));
      }
      while (open.length) {
        for (let i = open.length - 1; i >= 0; i--) if (gl.isContextLost() || gl.getProgramParameter(open[i], k.COMPLETION_STATUS_KHR)) { if (!gl.getProgramParameter(open[i], gl.LINK_STATUS)) this.failed++; open.splice(i, 1); this.done++; }
        this.seconds = (performance.now() - t) / 1000;
        if (open.length) await new Promise(f => setTimeout(f, 100));
      }
    } catch (e) { console.warn("shaders are not prepared: " + e); }
    return this;
  },
  // What is only seen when something rare happens (a flood, the visitor, the ball of snow) is not worth a second at the start. It is prepared one after the other while somebody plays, so nothing stands still when it comes.
  async more() {
    const {gl, k, text, list} = this.rest || {list: []}; this.rest = null; this.later = 0;
    for (const p of list) {
      if (gl.isContextLost()) return;
      const o = gl.createProgram(), parts = p.s.map(([type, i]) => { const s = gl.createShader(type); gl.shaderSource(s, text[i]); gl.compileShader(s); gl.attachShader(o, s); return s; });
      for (const [i, name] of p.at) gl.bindAttribLocation(o, i, name);
      if (p.tf) gl.transformFeedbackVaryings(o, p.tf[0], p.tf[1]);
      gl.linkProgram(o);
      do await new Promise(f => setTimeout(f, 150)); while (!gl.isContextLost() && !gl.getProgramParameter(o, k.COMPLETION_STATUS_KHR));
      parts.forEach(s => gl.deleteShader(s)); gl.deleteProgram(o); this.later++;
    }
    if (list.length) console.log(`shaders: ${this.later} rare ones prepared`);
  },
  share() { return this.all ? this.done / this.all : 1; },
  end() { if (this.keep) { const gl = this.keep[0]; for (const p of this.keep.slice(1)) gl.deleteProgram(p); this.keep = null; } },
};
