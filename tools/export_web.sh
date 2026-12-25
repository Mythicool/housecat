#!/usr/bin/env bash
# Builds build/web/ (the game for the browser) from the last commit, about a minute.   usage: tools/export_web.sh [release|debug]
source "$(dirname "$0")/env.sh"; KIND="${1:-release}"; W="$ROOT/build/src_web"; O="$ROOT/build/web"; export NEED=${NEED:-900}
take_turn; mkdir -p "$ROOT/build"; echo "*" > "$ROOT/build/.gdignore"; rm -rf "$W/game/src" "$W/game/tests" "$W/game/shaders"; mkdir -p "$W" "$O"
git -C "$ROOT" archive HEAD game | tar -x -C "$W"
timeout 170 "$GDEXE" --headless --path "$W/game" --import > "$ROOT/build/import_web.log" 2>&1
timeout 250 "$GDEXE" --headless --path "$W/game" --export-$KIND "Web" "$O/index.html" > "$ROOT/build/export_web.log" 2>&1; echo "export $KIND: exit $?"
grep -aE "ERROR|WARNING" "$ROOT/build/export_web.log" | sort | uniq -c | cut -c1-200 | head -6
git -C "$ROOT" log -1 --format='built from %h, %ad: %s' --date=format:'%d %b %H:%M' | tee "$O/version.txt"; ls -la "$O" | awk 'NR>1 && $9 !~ /^\.+$/ {printf "%s %.1f MB\n", $9, $5/1048576}'
