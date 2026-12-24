#!/usr/bin/env bash
# The test desk: hand tests to Codex and Gemini and go on building. It returns at once and prints where the answer will lie.
#   bash tools/desk.sh H3 "The bag is new. What is red, and why?" [--film shots/h3/bag.jpg,shots/h3/label.jpg] <<'X'
#   h3_goat 200 --auto=t_goat --mind
#   h3_stunt 240 --auto=t_stunt --only=camera,slide
#   X
#   bash tools/desk.sh H3 --write game/tests/t_gadgets.gd "Parts bag label wrap save: what has to be proven .." <<'X'      Codex writes or extends this one file, then the lines run
#   h3_new 120 --auto=t_gadgets --mind
#   X
# Lines as for tools/side.sh: <tag> <seconds> <game arguments>, tags of your own. No lines: only the films are judged.
# Wait for it in the background when you need it: until [ -f <answer> ]; do sleep 5; done; cat <answer>
source "$(dirname "$0")/env.sh"; D="$ROOT/shots/.desk"; WHO=$1; shift; FILM=; WRITE=; ASK=
while [ $# -gt 0 ]; do case "$1" in --film) FILM=$2; shift 2;; --write) WRITE=$2; shift 2;; *) ASK="$ASK $1"; shift;; esac; done
J="$D/$(date +%H%M%S)_$WHO"; while [ -d "$J" ]; do J="${J}b"; done; mkdir -p "$J"
if [ -t 0 ]; then : > "$J/lines.txt"; else cat > "$J/lines.txt"; fi
echo "$WHO" > "$J/who"; echo "$ASK" > "$J/ask.txt"; echo "$WRITE" > "$J/write"; tr ',' '\n' <<< "$FILM" | grep -v '^\s*$' > "$J/films.txt"
echo new > "$J/state"; echo "The desk has it. The answer will be: $J/answer.md"
{ read -r p < "$D/pid"; } 2>/dev/null; kill -0 "$p" 2>/dev/null || echo "(nobody sits at the desk now: start it with  bash tools/desk_run.sh &)"
