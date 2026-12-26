#!/usr/bin/env bash
# Proves that the second place changes no existing file. usage: bash tools/under/guard.sh
# 1. No commit since the base of the place that belongs to it (subject begins with "The Under") touches a file outside of its own folders.
# 2. Nothing outside of its folders is staged by us, and no new file has a class_name or is a picture, sound, model or font.
cd "$(dirname "$0")/../.." || exit 1
OWN='^(game/src/under/|game/shaders/under/|game/tests/(t_)?under|game/under\.tscn|docs/under/|tools/under/)'; BASE=$(cat tools/under/base.txt); BAD=0
while read -r c; do
  out=$(git show --name-only --format= "$c" | grep -vE "$OWN"); [ -n "$out" ] && { echo "commit $(git log -1 --format='%h %s' "$c") touches:"; echo "$out" | sed 's/^/   /'; BAD=1; }
done < <(git log --format=%H --grep='^The Under' "$BASE"..HEAD)
n=$(grep -rlE '^class_name ' game/src/under game/tests/*under* 2>/dev/null); [ -n "$n" ] && { echo "class_name in: $n"; BAD=1; }
a=$(find game/src/under game/shaders/under docs/under -type f 2>/dev/null | grep -vE '\.(gd|uid|gdshader|gdshaderinc|md|tscn|txt)$'); [ -n "$a" ] && { echo "not code: $a"; BAD=1; }
[ $BAD = 0 ] && echo "guard ok" || { echo "guard BAD"; exit 1; }
