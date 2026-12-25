// Turns a recording of the shaders (lines "@@n@@{json}" in the output of tools/browser.sh, see web/shader_record.js) into the small list that web/warm.js reads.
//   node web/shader_list.mjs raw.txt build/web/shaders.json
// The sources are 90 % the same, so every line of text is kept once. The most expensive programs come first, equal ones only once.
import fs from "node:fs";
const [from, to] = process.argv.slice(2), lines = [], at = new Map(), sources = [], known = new Map(), programs = [], seen = new Set();
const line = l => { let i = at.get(l); if (i === undefined) { at.set(l, i = lines.length); lines.push(l); } return i; };
const source = s => { let i = known.get(s); if (i === undefined) { known.set(s, i = sources.length); sources.push(s.split("\n").map(line)); } return i; };
let read = 0, spare = 0;
for (const l of fs.readFileSync(from, "utf8").split(/\r?\n/)) {
  const m = l.match(/@@\d+@@(\{.*\})\s*$/); if (!m) continue;
  let p; try { p = JSON.parse(m[1]); } catch { continue; }
  if (!p.s.length || p.s.some(x => !x[1])) continue;
  if (p.s.some(([, s]) => s.length < 200 && s.includes("vec4(0.5); }"))) { spare++; continue; }      // already a stand-in of warm.js
  if (p.s.some(([, s]) => s.length > 25000 && s.includes("#define BASE_PASS\n") && !s.includes("#define DISABLE_FOG\n") && !s.includes("#define DISABLE_LIGHTING\n") && !s.includes("#define MODE_RENDER_DEPTH\n"))) { spare++; continue; }      // never drawn, see spare() in web/warm.js
  read++; const o = {s: p.s.map(([type, s]) => [type, source(s)]), at: p.at, tf: p.tf}, key = JSON.stringify(o); if (seen.has(key)) continue;
  seen.add(key); programs.push({...o, size: p.s.reduce((a, x) => a + (/#define MODE_RENDER_DEPTH/.test(x[1]) ? x[1].length / 100 : x[1].length), 0)});
}
if (!programs.length) { console.log("no shaders in " + from); process.exit(1); }
programs.sort((a, b) => b.size - a.size); const big = programs.filter(p => p.size > 50000).length; for (const p of programs) delete p.size;
fs.writeFileSync(to, JSON.stringify({lines, sources, programs}));
console.log(`${programs.length} programs (${big} big) of ${read} recorded, ${spare} never drawn, ${Math.round(fs.statSync(to).size / 1024)} KB`);
