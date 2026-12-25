#!/usr/bin/env bash
# A clean copy of a commit (HEAD) for tests while agents change the files here. Prints its folder. Each commit has a folder of its own in build/copies (7 MB), so a running test never sees a change.
# usage: W=$(bash tools/copy.sh [commit]); TAG=x bash "$W/tools/gd.sh" 60 -- --auto=t_boot      The test places and shots/ are the same as here (a junction).
# To delete an old copy: first  cmd //c rmdir "<copy>\shots"  (only the link), then the folder. Never the other way round.
source "$(dirname "$0")/env.sh"; C=$(git -C "$ROOT" rev-parse --short "${1:-HEAD}") || exit 1; W="$ROOT/build/copies/$C"; mkdir -p "$ROOT/build/copies"
if mkdir "$W" 2>/dev/null; then
  git -C "$ROOT" archive "$C" game tools | tar -x -C "$W"; cmd //c mklink //J "$(cygpath -w "$W/shots")" "$(cygpath -w "$ROOT/shots")" > /dev/null
  timeout 200 "$GDEXE" --headless --path "$W/game" --import > /dev/null 2>&1; : > "$W/.ready"
else for i in $(seq 200); do [ -f "$W/.ready" ] && break; sleep 1; done; fi
echo "$W"
