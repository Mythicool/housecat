#!/usr/bin/env bash
# Checks every script for mistakes in one run (about 10 seconds). New files are registered first. usage: tools/check.sh
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"
[ -d "$GAME/.godot" ] || NEW=1; wait_quiet
while IFS= read -r f; do [ -f "$f.uid" ] || NEW=1; done < <(find "$GAME/src" "$GAME/tests" "$GAME/shaders" -name '*.gd' -o -name '*.gdshader' -o -name '*.gdshaderinc')
[ -n "$NEW" ] && timeout 120 "$GDEXE" --headless --path "$GAME" --import > /dev/null 2>&1
L=$(mktemp); timeout 280 "$GDEXE" --headless --path "$GAME" -- --auto=t_check --mods=none > "$L" 2>&1
grep -aA1 -E "SCRIPT ERROR|Parse Error|FAIL" "$L" | grep -av "^--" | sed -E 's/SCRIPT ERROR: //' | awk '!s[$0]++' | cut -c1-260 | head -${LINES_MAX:-40}
grep -a "RESULT\|checked" "$L"; rm -f "$L"
exit; }
