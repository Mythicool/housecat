#!/usr/bin/env bash
# Proves that the Depot changes no existing file. usage: bash tools/depot/guard.sh
# 1. No commit of the Depot (its subject begins with "The Depot") touches a file outside of its own folders.
# 2. No new file has a class_name, and none is a picture, sound, model or font.
cd "$(dirname "$0")/../.." || exit 1
export OWN='^(game/src/depot/|game/shaders/depot/|game/tests/(t_)?depot|game/depot\.tscn|docs/depot/|tools/depot/)'; BASE=$(cat tools/depot/base.txt); BAD=0
git log --grep='^The Depot' --name-only --format='@%h %s' "$BASE"..HEAD | awk '
  /^@/ { c = substr($0, 2); next }
  NF && $0 !~ ENVIRON["OWN"] { if (c != last) print "commit " c " touches:"; last = c; print "   " $0; bad = 1 }
  END { exit bad }' || BAD=1
n=$(grep -rlE '^class_name ' game/src/depot game/tests/*depot* 2>/dev/null); [ -n "$n" ] && { echo "class_name in: $n"; BAD=1; }
a=$(find game/src/depot game/shaders/depot docs/depot tools/depot -type f 2>/dev/null | grep -vE '\.(gd|uid|gdshader|gdshaderinc|md|tscn|txt|sh)$'); [ -n "$a" ] && { echo "not code: $a"; BAD=1; }
[ $BAD = 0 ] && echo "guard ok" || { echo "guard BAD"; exit 1; }
