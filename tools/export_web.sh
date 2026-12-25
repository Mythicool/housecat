#!/usr/bin/env bash
# Builds build/web/ (the page with the game) from the last commit: bakes what is missing or old, exports, makes the page (web/build.mjs), and starts it once in Chrome.
# usage: tools/export_web.sh [release|debug]     SKIP="bake test" leaves parts out, BAKE=all makes both packs again.     A look at it: node tools/browser.mjs --serve=8123, then http://127.0.0.1:8123/
# NAME=_try SKIP="bake test" makes build/web_try beside the real one, with the packs as they are, while another export runs.
# Ends with 0 only when everything went well, the test in Chrome too. After a failed bake or export build/web stays as it was.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; KIND="${1:-release}"; W="$ROOT/build/src_web$NAME"; R="$ROOT/build/raw_web$NAME"; O="$ROOT/build/web$NAME"; P="$ROOT/build/web_pack"; export NEED=${NEED:-900}; HERE="$ROOT/tools"
mkdir -p "$W" "$R" "$O" "$P"; echo "*" > "$ROOT/build/.gdignore"
# one export at a time, all of them use the same folders. Nobody holds a test place while waiting here
L="$ROOT/build/.export$NAME"; SAID=; until mkdir "$L" 2>/dev/null; do [ -z "$SAID" ] && { SAID=1; echo "(another export runs, this one waits)"; }; _dead "$L" && rm -rf "$L"; sleep 5; done; echo $$ > "$L/pid"; trap 'rm -rf "$L"' EXIT
C=$(git -C "$ROOT" rev-parse --short HEAD)
# A pack knows its commit (build/<file>.from). It is old when something that is in it has changed since: the page finds shapes by their names alone, and an old sofa would stand in the new house without a word
old() { local c; [ "$BAKE" = all ] || [ ! -f "$P/$1" ] || ! c=$(cat "$ROOT/build/$1.from" 2>/dev/null) || ! git -C "$ROOT" diff --quiet "$c" "$C" -- "${@:2}" 2>/dev/null; }
bake() {  # bake <file that is written last> <words of the lines to show> <seconds> <arguments of the game>
  local f=$1 show=$2 s=$3 D; shift 3; D=$(bash "$HERE/copy.sh" "$C"); [ -n "$D" ] || { echo "there is no copy of $C to bake with"; return 1; }
  rm -f "$ROOT/build/$f.from"; : > "$ROOT/build/.bake"; TAG=webbake LINES_MAX=12 bash "$D/tools/gd.sh" "$s" "$@" "--pack=$P" | grep -a "$show"
  [ "$P/$f" -nt "$ROOT/build/.bake" ] || { echo "the bake of $f failed (shots/gd_webbake.log), build/web stays as it was"; return 1; }
  echo "$C" > "$ROOT/build/$f.from"
}
if [[ " $SKIP " != *" bake "* ]]; then
  if old pack.txt game/src/gen game/src/cat game/src/human game/src/house game/src/props game/src/goat/visitor game/src/goat/porch game/shaders; then echo "bake the picture"; NEED=2900 bake pack.txt bake 1800 --resolution 640x360 -- --auto=bake --bake_web || exit 1; fi
  if old sound.bin game/src/audio game/shaders/audio game/src/human/mind_words.gd; then echo "bake the sounds"; NEED=1500 bake sound.bin "bake  sound" 1200 --resolution 320x180 -- --mods=core,audio --auto=bake --bake_sound || exit 1; fi
fi
take_turn; trap '_give; rm -rf "$L"' EXIT; rm -rf "$W/game/src" "$W/game/tests" "$W/game/shaders" "$W/game/web_pack"; git -C "$ROOT" archive "$C" game | tar -x -C "$W"
mkdir -p "$W/game/web_pack"; cp "$P"/* "$W/game/web_pack/"
# keep: without it the import turns the pictures into .ctex files, WebPack looks for the .webp, finds none, and every texture of the house is white
for f in "$W/game/web_pack/"*.webp; do printf '[remap]\n\nimporter="keep"\n' > "$f.import"; done
# only the tests that play in the page (?args=--auto=t_demo), the others stay at home
(cd "$W/game/tests" && ls | grep -vE "^(bench|t_demo|t_boot|t_browser|t_page|cat_bot|cat_bench|whole_bot)\." | xargs rm -rf)
rm -f "$R"/index.*      # or the files of the last export are taken when this one fails
timeout 600 "$GDEXE" --headless --path "$W/game" --import > "$ROOT/build/import_web.log" 2>&1
timeout 900 "$GDEXE" --headless --path "$W/game" --export-$KIND "Web" "$R/index.html" > "$ROOT/build/export_web.log" 2>&1; E=$?; echo "export $KIND: exit $E"
grep -aE "ERROR|WARNING" "$ROOT/build/export_web.log" | sort | uniq -c | cut -c1-200 | head -6
[ $E = 0 ] && [ -s "$R/index.pck" ] && [ -s "$R/index.html" ] || { echo "the export failed, build/web stays as it was"; exit 1; }
N=$(ls "$P"/*.webp | wc -l); H=$(node -e 'const b = require("fs").readFileSync(process.argv[1]); let n = 0; for (let i = b.indexOf("web_pack/"); i >= 0; i = b.indexOf("web_pack/", i + 9)) if (/^web_pack\/\w+\.webp(?!\.)/.test(b.toString("latin1", i, i + 90))) n++; console.log(n)' "$R/index.pck")
echo "$H of $N pictures of the pack are in the export"; [ "$H" -ge "$N" ] || { echo "so textures would be white, build/web stays as it was"; exit 1; }
node "$ROOT/web/build.mjs" "$R" "$O" || exit 1
git -C "$ROOT" log -1 --format='built from %h, %ad: %s' --date=format:'%d %b %H:%M' "$C" | tee "$O/version.txt"; _give
[[ " $SKIP " == *" test "* ]] && exit 0
set -o pipefail; TAG=web NEED=2200 bash "$HERE/browser.sh" --args="--auto=t_browser" --time=300 <<< 'await until("RESULT", 280); await stats(); await shot("export")' | tail -15
exit; }
