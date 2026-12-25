#!/usr/bin/env bash
# Records which shaders the page asks Chrome for, so that web/warm.js can prepare them during the download. Run it after an export in which a shader or the light has changed.
# usage: bash tools/shaders_web.sh [folder of the page, else build/web]       writes build/shaders.json and <folder>/shaders.json
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
cd "$(dirname "$0")/.." || exit 1; ROOT=$PWD; O="${1:-build/web}"; mkdir -p shots/shaders; RAW=shots/shaders/raw.txt
[ -s "$O/warm.js" ] || { echo "no warm.js in $O: export the page first"; exit 1; }
TAG=shaders WIDE=900000 LINES_MAX=5000 bash tools/browser.sh --dir="$O" --time="${TIME:-290}" < web/shader_record.js > "$RAW" 2>&1; E=$?
grep -a "STUBBED\|fps\|wasm_mb\|LIMIT\|CRASH\|OVER" "$RAW" | grep -av "@@" | cut -c1-240
node web/shader_list.mjs "$RAW" build/shaders.json || exit 1
grep -aq "STUBBED walked" "$RAW" || { echo "the game did not come to walking (exit $E), so the list is not complete"; cp build/shaders.json "$O/shaders.json"; exit 1; }
cp build/shaders.json "$O/shaders.json"; rm -f "$RAW"
exit; }
