#!/usr/bin/env bash
# Builds build/Housecat/Housecat.exe from the last commit (not from half-finished files), about 40 seconds. usage: tools/export.sh [release|debug]
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; KIND="${1:-release}"; W="$ROOT/build/src"; O="$ROOT/build/Housecat"
take_turn; mkdir -p "$ROOT/build"; echo "*" > "$ROOT/build/.gdignore"; rm -rf "$W"; mkdir -p "$W" "$O"
git -C "$ROOT" archive HEAD game | tar -x -C "$W"
timeout 170 "$GDEXE" --headless --path "$W/game" --import > "$ROOT/build/import.log" 2>&1
timeout 250 "$GDEXE" --headless --path "$W/game" --export-$KIND "Windows" "$O/Housecat.exe" > "$ROOT/build/export.log" 2>&1; echo "export $KIND: exit $?"
grep -aE "ERROR|WARNING" "$ROOT/build/export.log" | sort | uniq -c | cut -c1-200 | head -6
git -C "$ROOT" log -1 --format='built from %h, %ad: %s' --date=format:'%d %b %H:%M' | tee "$O/version.txt"; ls -la "$O" | awk 'NR>1 && $9 !~ /^\.+$/ {printf "%s %.0f MB\n", $9, $5/1048576}'
exit; }
