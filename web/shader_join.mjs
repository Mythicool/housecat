// Joins two recorded shader lists: what one walk through the house did not draw, the other did. A program too many costs a second of a warm-up that runs side by side, one too few is a standstill in the game.
// What only the second list knows gets the mark "later": the page prepares it after the start, see more() in web/warm.js.
// usage: node web/shader_join.mjs <list> <other list> <result>      programs that are in the second list only and no longer made by the game do no harm; drop the old list after a big change of the shaders
import fs from "fs";
const [a, b, to] = process.argv.slice(2), lines = [], at = new Map(), sources = [], known = new Map(), programs = new Map();
const line = s => { if (!at.has(s)) { at.set(s, lines.length); lines.push(s); } return at.get(s); };
const source = s => { if (!known.has(s)) { known.set(s, sources.length); sources.push(s.split("\n").map(line)); } return known.get(s); };
for (const f of [a, b]) {
  const l = JSON.parse(fs.readFileSync(f, "utf8")), text = l.sources.map(s => s.map(i => l.lines[i]).join("\n"));
  for (const p of l.programs) { const q = {s: p.s.map(([type, i]) => [type, source(text[i])]), at: p.at, tf: p.tf}, k = JSON.stringify(q); if (!programs.has(k)) programs.set(k, f === a || p.later === 0 ? q : {...q, later: 1}); }
  console.log(f, l.programs.length, "->", programs.size);
}
fs.writeFileSync(to, JSON.stringify({lines, sources, programs: [...programs.values()]}));
