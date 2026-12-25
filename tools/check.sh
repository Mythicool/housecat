#!/usr/bin/env bash
# Checks every script for mistakes in one run (about 10 seconds). New files are registered first. usage: tools/check.sh
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh" || exit 1
[ -d "$GAME/.godot" ] || NEW=1; wait_quiet
L=$(mktemp) || exit 1
trap 'rm -f "$L"' EXIT
find "$GAME/src" "$GAME/tests" "$GAME/shaders" -name '*.gd' -o -name '*.gdshader' -o -name '*.gdshaderinc' > "$L" || exit 1
while IFS= read -r f; do [ -f "$f.uid" ] || NEW=1; done < "$L"
ERR='SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|^[[:space:]]*FAIL([[:space:]]|$)|^RESULT (BAD|no such test)'
if [ -n "$NEW" ]; then
  timeout -k 2 120 "$GDEXE" --headless --path "$GAME" --import > "$L" 2>&1; R=$?
  if [ "$R" != 0 ] || grep -aqE "$ERR|ERROR:" "$L"; then
    echo "import: exit $R"; grep -aA1 -E "$ERR|ERROR:" "$L" | head -${LINES_MAX:-40}
    [ "$R" != 0 ] || R=1
    exit "$R"
  fi
fi
timeout -k 2 280 "$GDEXE" --headless --path "$GAME" -- --auto=t_check --mods=none > "$L" 2>&1; R=$?
grep -aA1 -E "$ERR" "$L" | grep -av "^--" | sed -E 's/SCRIPT ERROR: //' | awk '!s[$0]++' | cut -c1-260 | head -${LINES_MAX:-40}
grep -a "RESULT\|checked" "$L"
if [ "$R" != 0 ]; then echo "check: exit $R"; exit "$R"; fi
if grep -aqE "$ERR" "$L"; then exit 1; fi
grep -aqE '^RESULT ok([,[:space:]]|$)' "$L" || { echo "check: missing success result"; exit 1; }
exit 0; }
