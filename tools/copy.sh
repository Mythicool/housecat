#!/usr/bin/env bash
# A copy of the game for tests while other agents change the files here. Prints its folder. The test places and shots/ are the same as here (a junction).
#   W=$(bash tools/copy.sh)                                               the last commit, clean. Each commit has a folder of its own in build/copies (7 MB), a running test never sees a change
#   W=$(bash tools/copy.sh --with h8 src/goat/office tests/t_office.gd)   the last commit plus YOUR files (paths below game/), in the folder "h8". Half written files of others cannot stop your test
#   then:  TAG=x bash "$W/tools/gd.sh" 60 -- --auto=t_boot     or  bash "$W/tools/side.sh" <<'X' ...     bash "$W/tools/check.sh" checks the scripts
# To delete an old copy: first  cmd //c rmdir "<copy>\shots"  (only the link), then the folder. Never the other way round.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; mkdir -p "$ROOT/build/copies"
if [ "$1" = --with ]; then
  N=$2; shift 2; C=$(git -C "$ROOT" rev-parse --short HEAD); W="$ROOT/build/copies/with_$N"; mkdir -p "$W"
  if [ "$(cat "$W/.c" 2>/dev/null)" != "$C" ]; then rm -rf "$W/game/src" "$W/game/tests" "$W/game/shaders" "$W/tools"; git -C "$ROOT" archive "$C" game tools | tar -x -C "$W"; echo "$C" > "$W/.c"; fi
  for f in "$@"; do f=${f#game/}; if [ -d "$ROOT/game/$f" ]; then mkdir -p "$W/game/$f"; cp -r "$ROOT/game/$f/." "$W/game/$f/"; elif [ -f "$ROOT/game/$f" ]; then mkdir -p "$(dirname "$W/game/$f")"; cp "$ROOT/game/$f" "$W/game/$f"; else echo "no such file: game/$f" >&2; fi; done
  mkdir -p "$W/tools/.new" && cp "$ROOT"/tools/*.sh "$ROOT"/tools/*.py "$W/tools/.new/" && mv -f "$W/tools/.new/"* "$W/tools/"      # by renaming: bash reads a script while it runs it
else C=$(git -C "$ROOT" rev-parse --short "${1:-HEAD}") || exit 1; W="$ROOT/build/copies/$C"
  if mkdir "$W" 2>/dev/null; then echo $$ > "$W/.pid"; else      # somebody makes it already: wait for it, or go on with it when that script was ended in the middle
    for i in $(seq 600); do
      [ -f "$W/.ready" ] && { echo "$W"; exit; }
      P=; { read -r P < "$W/.pid"; } 2>/dev/null
      if [ -n "$P" ]; then kill -0 "$P" 2>/dev/null || { mkdir "$W/.after_$P" 2>/dev/null && { echo $$ > "$W/.pid"; break; }; }
      elif [ $i -gt 30 ]; then mkdir "$W/.after_none" 2>/dev/null && { echo $$ > "$W/.pid"; break; }; fi
      sleep 1
    done
    P=; { read -r P < "$W/.pid"; } 2>/dev/null; [ "$P" = $$ ] || { echo "the copy of $C did not get ready" >&2; exit 1; }
  fi
  git -C "$ROOT" archive "$C" game tools | tar -x -C "$W"
fi
[ -e "$W/shots" ] || cmd //c mklink //J "$(cygpath -w "$W/shots")" "$(cygpath -w "$ROOT/shots")" > /dev/null
# new class names have to be registered once
S=$(cd "$W/game" && grep -rhE "^class_name " src tests --include=*.gd | sort | md5sum); if [ "$(cat "$W/.names" 2>/dev/null)" != "$S" ]; then timeout 200 "$GDEXE" --headless --path "$W/game" --import > /dev/null 2>&1; echo "$S" > "$W/.names"; fi
: > "$W/.ready"; echo "$W"
exit; }
