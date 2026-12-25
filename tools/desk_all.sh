#!/usr/bin/env bash
# All old tests (tools/desk_all.txt) on a clean copy of the last commit, through the test desk. Codex explains what is red. The answer goes to docs/reviews/desk_all.md.
# usage: bash tools/desk_all.sh [only these tags, as a pattern] [name of the answer]      example: bash tools/desk_all.sh 'a_bite|a_stunt' teeth      Start it in the background, the whole list needs about an hour.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; C=$(git -C "$ROOT" log -1 --format=%h); O="$ROOT/docs/reviews/desk_${2:-all}.md"
A=$(grep -E "${1:-.}" "$ROOT/tools/desk_all.txt" | sed "s/^a_/${2:-a}_/" | bash "$ROOT/tools/desk.sh" ALL "These are the old tests on a clean copy of commit $C. Which package has broken what? Name the owner by the prefix of the commits (H1: H3: G11: P2: ..). One line for each fault that can be copied into the letter box: owner, path:line, what happens." | sed -n 's/.*will be: //p')
until [ -f "$A" ]; do sleep 6; done; { echo "# Old tests on $C (${1:-all}), $(date '+%Y-%m-%d %H:%M')"; echo; cat "$A"; } > "$O"; cat "$O"
exit; }
