#!/usr/bin/env bash
# Records which shaders the page asks Chrome for, so that web/warm.js can prepare them during the download. Run it after an export in which a shader or the light has changed.
# Two visits side by side: a new life with a walk (web/shader_record.js), and the porch and other rare things (web/shader_porch.js). Both lists are joined.
# usage: bash tools/shaders_web.sh [folder of the page, else build/web]       writes build/shaders.json and <folder>/shaders.json
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
cd "$(dirname "$0")/.." || exit 1; O="${1:-build/web}"; mkdir -p shots/shaders; BAD=
[ -s "$O/warm.js" ] || { echo "no warm.js in $O: export the page first"; exit 1; }
one() { cat web/shader_spy.js "web/shader_$1.js" > "shots/shaders/$1.js"; TAG=shaders_$1 WIDE=900000 LINES_MAX=5000 bash tools/browser.sh --dir="$O" --time="${TIME:-290}" "${@:2}" < "shots/shaders/$1.js" > "shots/shaders/$1.txt" 2>&1; }
one record & one porch --args="--auto=t_page" & wait
for p in record porch; do
  grep -a "STUBBED\|fps\|wasm_mb\|LIMIT\|CRASH\|OVER\|ERROR\|mistake" "shots/shaders/$p.txt" | grep -av "@@" | cut -c1-240
  node web/shader_list.mjs "shots/shaders/$p.txt" "build/shaders_$p.json" || exit 1
  grep -aq "STUBBED walked" "shots/shaders/$p.txt" || { echo "the visit \"$p\" did not come to its end, so the list is not complete"; BAD=1; }
done
node web/shader_join.mjs build/shaders_record.json build/shaders_porch.json build/shaders.json && cp build/shaders.json "$O/shaders.json"
[ -n "$BAD" ] && exit 1; rm -f shots/shaders/record.txt shots/shaders/porch.txt
exit; }
