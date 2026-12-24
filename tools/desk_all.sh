#!/usr/bin/env bash
# All old tests (tools/desk_all.txt) on a clean copy of the last commit, through the test desk. Codex explains what is red. The answer goes to docs/reviews/desk_all.md.
# usage: bash tools/desk_all.sh [only these tags, as a pattern]      example: bash tools/desk_all.sh 'a_bite|a_stunt'      Runs for about half an hour, start it in the background.
source "$(dirname "$0")/env.sh"; W="$(cygpath -m "$TEMP")/housecat_desk"; C=$(git -C "$ROOT" log -1 --format=%h); mkdir -p "$W"; rm -rf "$W/game/src" "$W/game/tests" "$W/game/shaders" "$W/tools"
git -C "$ROOT" archive HEAD game tools | tar -x -C "$W"; [ -e "$W/shots" ] || cmd //c mklink //J "$(cygpath -w "$W/shots")" "$(cygpath -w "$ROOT/shots")" > /dev/null
timeout 200 "$GDEXE" --headless --path "$W/game" --import > /dev/null 2>&1
grep -E "${1:-.}" "$ROOT/tools/desk_all.txt" | bash "$ROOT/tools/desk.sh" ALL "These are the old tests on a clean copy of commit $C (folder $W, the same files as git show $C). Which package has broken what since the last run? Name the owner by the prefix of the commits (H1: H3: G11: P2: ..). One line for each fault that can be copied into the letter box: owner, path:line, what happens." > "$ROOT/shots/.desk_all"
J=$(sed -n 's/.*will be: //p' "$ROOT/shots/.desk_all" | xargs dirname); echo "$W" > "$J/copy"
until [ -f "$J/answer.md" ]; do sleep 6; done; { echo "# All old tests on $C, $(date '+%Y-%m-%d %H:%M')"; echo; cat "$J/answer.md"; } > "$ROOT/docs/reviews/desk_all.md"; cat "$ROOT/docs/reviews/desk_all.md"
