// Makes the finished page: node web/build.mjs <folder of Godot's export> <folder of the page>. Squeezes the big files, cuts them into parts, and copies letters and drawing out of the game.
import fs from "node:fs"; import path from "node:path"; import zlib from "node:zlib"; import {fileURLToPath} from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url)), [from, to] = process.argv.slice(2), PART = 20 * 1048576;      // some free hosts take no file above 25 MB
const gd = f => fs.readFileSync(path.join(here, "../game/src/ui", f), "utf8");
const letters = {}; for (const m of gd("pen_letters.gd").split("const LETTERS")[1].split("\n}")[0].matchAll(/"((?:[^"\\]|\\.))": "([^"]*)"/g)) letters[JSON.parse(`"${m[1]}"`)] = m[2];
const win = gd("doodles.gd").match(/&"window": \{[^}]*"lines": "([^"]*)"/)[1];
fs.mkdirSync(to, {recursive: true}); for (const f of fs.readdirSync(to)) if (/^index\.|^page\./.test(f)) fs.rmSync(path.join(to, f));
const godot = JSON.parse(fs.readFileSync(path.join(from, "index.html"), "utf8").match(/const GODOT_CONFIG = (\{.*\});/)[1]), files = {}; let sum = 0;
for (const f of ["index.wasm", "index.pck"]) {
  const raw = fs.readFileSync(path.join(from, f)), gz = zlib.gzipSync(raw, {level: 9}), parts = [];
  for (let i = 0; i < gz.length; i += PART) { const n = `${f}.${parts.length}.bin`; fs.writeFileSync(path.join(to, n), gz.subarray(i, i + PART)); parts.push([n, Math.min(PART, gz.length - i)]); }
  files[f] = {gzip: true, size: raw.length, parts}; sum += gz.length; console.log(`${f}: ${(raw.length / 1048576).toFixed(1)} MB, squeezed ${(gz.length / 1048576).toFixed(1)} MB in ${parts.length} parts`);
}
for (const f of fs.readdirSync(from)) if (/\.js$/.test(f)) { fs.copyFileSync(path.join(from, f), path.join(to, f)); sum += fs.statSync(path.join(from, f)).size; }
const stamp = Date.now().toString(36); for (const f of Object.values(files)) for (const p of f.parts) p[0] += "?" + stamp;      // a new version is not mixed with the old one in the cache of a browser
const put = {LETTERS: letters, WINDOW: win, FILES: files, GODOT: godot}; let page = fs.readFileSync(path.join(here, "page.html"), "utf8");
for (const k in put) page = page.replace(new RegExp(`/\\*${k}\\*/(\\{\\}|"")`), () => JSON.stringify(put[k]).replace(/</g, "\\u003c"));
page = page.replace("/*WARM*/\"\"", JSON.stringify("shaders.json?" + stamp)).replace(/src="(\w+\.js)"/g, `src="$1?${stamp}"`);
fs.writeFileSync(path.join(to, "index.html"), page); fs.copyFileSync(path.join(here, "page.js"), path.join(to, "page.js")); fs.copyFileSync(path.join(here, "warm.js"), path.join(to, "warm.js"));
const list = path.join(here, "../build/shaders.json");      // the shaders that the page prepares, recorded by tools/shaders_web.sh
if (fs.existsSync(list)) fs.copyFileSync(list, path.join(to, "shaders.json")); else console.log("no list of shaders yet: bash tools/shaders_web.sh");
console.log(`download ${(sum / 1048576).toFixed(1)} MB`);
