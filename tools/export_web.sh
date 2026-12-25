#!/usr/bin/env bash
# Builds build/web/ (the page with the game) from the last commit: bakes what is missing or old, exports, makes the page (web/build.mjs), and starts it once in Chrome.
# usage: tools/export_web.sh [release|debug]     SKIP="bake test" leaves parts out, BAKE=all makes both packs again.     A look at it: node tools/browser.mjs --serve=8123, then http://127.0.0.1:8123/
source "$(dirname "$0")/env.sh"; KIND="${1:-release}"; W="$ROOT/build/src_web"; R="$ROOT/build/raw_web"; O="$ROOT/build/web"; P="$ROOT/build/web_pack"; export NEED=${NEED:-900}; HERE="$ROOT/tools"
mkdir -p "$W" "$R" "$O" "$P"; echo "*" > "$ROOT/build/.gdignore"; C=$(git -C "$ROOT" rev-parse --short HEAD)
newest() { git -C "$ROOT" log -1 --format=%ct HEAD -- "$@"; }
old() { [ "$BAKE" = all ] || [ ! -f "$P/$1" ] || [ "$(stat -c %Y "$P/$1")" -lt "$(newest "${@:2}")" ]; }
if [[ " $SKIP " != *" bake "* ]]; then
  if old pack.txt game/src/gen/web_bake.gd game/shaders/gen game/src/cat/cat_body_make.gd; then D=$(bash "$HERE/copy.sh"); echo "bake the picture"; TAG=webbake NEED=2900 LINES_MAX=12 bash "$D/tools/gd.sh" 900 --resolution 640x360 -- --auto=bake --bake_web "--pack=$P" | grep -a bake; fi
  if old sound.bin game/src/audio game/shaders/audio game/src/human/mind_words.gd; then D=$(bash "$HERE/copy.sh"); echo "bake the sounds"; TAG=webbake NEED=1500 LINES_MAX=12 bash "$D/tools/gd.sh" 400 --resolution 320x180 -- --mods=core,audio --auto=bake --bake_sound "--pack=$P" | grep -a "bake  sound"; fi
fi
take_turn; rm -rf "$W/game/src" "$W/game/tests" "$W/game/shaders" "$W/game/web_pack"; git -C "$ROOT" archive "$C" game | tar -x -C "$W"
mkdir -p "$W/game/web_pack"; cp "$P"/* "$W/game/web_pack/"
# only the tests that play in the page (?args=--auto=t_demo), the others stay at home
(cd "$W/game/tests" && ls | grep -vE "^(bench|t_demo|t_boot|t_browser|cat_bot|cat_bench|whole_bot)\." | xargs rm -rf)
timeout 170 "$GDEXE" --headless --path "$W/game" --import > "$ROOT/build/import_web.log" 2>&1
timeout 300 "$GDEXE" --headless --path "$W/game" --export-$KIND "Web" "$R/index.html" > "$ROOT/build/export_web.log" 2>&1; echo "export $KIND: exit $?"
grep -aE "ERROR|WARNING" "$ROOT/build/export_web.log" | sort | uniq -c | cut -c1-200 | head -6
node "$ROOT/web/build.mjs" "$R" "$O" || exit 1
git -C "$ROOT" log -1 --format='built from %h, %ad: %s' --date=format:'%d %b %H:%M' "$C" | tee "$O/version.txt"; rm -rf "$TURNS/$TURN"; TURN=
[[ " $SKIP " == *" test "* ]] && exit 0
TAG=web bash "$HERE/browser.sh" --args="--auto=t_browser" --time=300 <<< 'await until("RESULT", 280); await stats(); await shot("export")' | tail -15
