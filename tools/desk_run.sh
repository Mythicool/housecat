#!/usr/bin/env bash
# Sits at the test desk (tools/desk.sh): plays the tests, lets Codex explain what is red and write new tests, lets Gemini look at films. Costs no Claude allowance.
# usage: bash tools/desk_run.sh &        one is enough for all sessions. It ends when shots/.desk/stop exists, or after 10 hours.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; D="$ROOT/shots/.desk"; mkdir -p "$D"; rm -f "$D/stop"; export DESK=1
{ read -r p < "$D/pid"; } 2>/dev/null; if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then echo "somebody sits there already ($p)"; exit 0; fi
echo $$ > "$D/pid"; DELEGATE=~/.claude/skills/codex-delegate/delegate.mjs
codex() {  # codex <read|write> <tier> <task> <brief file> : prints the answer
  local out; out=$(node "$DELEGATE" run --engine "$1" --tier "$2" --effort "${EFFORT:-medium}" --project "$ROOT" --task "$3" --brief "$4" --by "${BY:-claude-opus-5-6}" 2>&1); local a; a=$(sed -n 's/^answer: //p' <<< "$out" | tail -1)
  if [ -s "$a" ]; then cat "$a"; else echo "(Codex gave no answer: $(tail -3 <<< "$out" | tr '\n' ' ' | cut -c1-300))"; return 1; fi; }
work() {
  local J=$1 WHO ASK W COPY; COPY=$(cat "$J/copy" 2>/dev/null); WHO=$(cat "$J/who"); ASK=$(cat "$J/ask.txt"); W=$(cat "$J/write"); echo running > "$J/state"
  local WHY= A="$J/part.md"; : > "$A"
  if [ -n "$W" ]; then
    cat > "$J/brief_write.md" <<E
# Write a test for the game Housecat (Godot 4.7.2, GDScript, everything made by code)
**Goal:** write or extend the one file \`$W\` for package $WHO. $ASK
**Read:** \`game/tests/bench.gd\` (the base: go, expect, secs, wait, press, snap, sheet), \`game/tests/t_toys2.gd\` and \`game/tests/t_goat.gd\` as examples, \`docs/briefs/$WHO.md\` with its STATE, then the code of the package. Names of this Godot version: grep in \`.api/\`.
**Rules:** play with the real keys of the bot, as a player would, and never call the inner function that the key should reach. Wait for the event (a loop with a limit), not for a number of seconds. Every check says in its text what was measured. A part is a function, chosen by \`--only=\`. It must be possible for each check to be red. Each part below a minute. Leave the cat free, Robin calm and the time scale at 1 at the end of each part. Tabs, no new files, no picture files, nothing outside of \`$W\`.
**Do not** run Godot, change other files, commit, or make branches. Other agents work in this folder at the same moment.
**Reply:** the parts, one line each with what it proves, and what you could not prove by a test. Under 15 lines.
E
    echo "## Codex wrote $W" >> "$A"; codex write workhorse "housecat test for $WHO" "$J/brief_write.md" >> "$A"
    COPY=$(bash "$ROOT/tools/copy.sh" --with "desk_$(basename "$J")" "$W")          # the last commit and the new test: half written files of others stop nobody
    local E; E=$(bash "$COPY/tools/check.sh" 2>&1 | grep -aF "$(basename "$W")" | head -12)
    if [ -n "$E" ]; then { cat "$J/brief_write.md"; printf '\n**It does not compile yet.** Repair only these errors in the file that you wrote:\n%s\n' "$E"; } > "$J/brief_fix.md"; echo "(second round: it did not compile)" >> "$A"; codex write workhorse "housecat test for $WHO, repair" "$J/brief_fix.md" >> "$A"; COPY=$(bash "$ROOT/tools/copy.sh" --with "desk_$(basename "$J")" "$W"); fi
  fi
  if [ -s "$J/lines.txt" ]; then
    [ -z "$COPY" ] && COPY=$(bash "$ROOT/tools/copy.sh")          # the last commit
    [ "$WHO" = ALL ] && export LAST=1          # old tests stand behind the tests of those who build
    LINES_MAX=300 JOBS=${DESK_JOBS:-2} bash "${COPY:-$ROOT}/tools/side.sh" < "$J/lines.txt" > "$J/res.txt" 2>&1
    { echo "## Results"; echo '```'; grep -v "BUG, indexing" "$J/res.txt" | cut -c1-260 | head -60; echo '```'; } >> "$A"
    if grep -qE "RESULT BAD|FAIL|SCRIPT ERROR|exit (124|error|1[0-9][0-9])\]" "$J/res.txt" || [ "$(grep -c 'RESULT ok' "$J/res.txt")" -lt "$(grep -cE '^\S+ [0-9]+ ' "$J/lines.txt")" ]; then
      cat > "$J/brief_why.md" <<E
# Explain red tests of the game Housecat (Godot 4.7.2, GDScript)
The tests ran on a copy of commit $(git -C "$ROOT" log -1 --format=%h). Tests without pictures ran without a window and in fixed steps of 1/60 s (no graphics device, no sound), so a slow computer is no reason for a red check there.
You read and think, you change nothing and run no game. The tests have just been played by a script.
**Question of package $WHO:** $ASK
**Results:** \`$(sed "s#$ROOT/##" <<< "$J/res.txt")\`. The whole text of a test with the tag T lies in \`shots/gd_T.log\`. The tests are in \`game/tests/\`, the brief in \`docs/briefs/$WHO.md\`. What changed lately: \`git log --oneline -25\`, \`git diff HEAD~12 -- <file>\`, and changes without a commit.
**For each red check, error or run without a result line:** is it a fault of the game or of the test (busy computer, wrong start place, a number that is too strict)? The cause in one or two sentences with path:line. The smallest repair, at most 8 lines of GDScript. Whose file it is (the package in the messages of its last commits). Look at the code a second time before you write it. Say (guess) when you cannot prove it by reading. No praise, no summary. At most 400 words.
E
      echo "## Codex on what is red" >> "$A"; codex read "$(cat "$J/tier" 2>/dev/null || echo workhorse)" "housecat tests of $WHO" "$J/brief_why.md" > "$J/why.md" & WHY=$!
    else echo "All green." >> "$A"; WHY=; fi
  fi
  : > "$J/gem.md"; if [ -s "$J/films.txt" ]; then          # Gemini looks while Codex reads
    local F=(); while read -r f; do f="$ROOT/${f#$ROOT/}"; [ -f "$f" ] && magick "$f" -resize '1600x1600>' "$J/$(basename "$f")" 2>/dev/null && F+=("$J/$(basename "$f")"); done < <(head -5 "$J/films.txt")
    if [ ${#F[@]} -gt 0 ]; then echo "## Gemini on the films" >> "$J/gem.md"
      LIMIT=360 bash "$ROOT/tools/ask_gemini.sh" "These sheets are moments of a funny cat game (realistic look, small gray cat, one human called Robin), from the camera of the player, in order from left to right, row by row. Package $WHO asks: $ASK
For each sheet: does one understand the joke without a word? What looks wrong or broken (row and column)? What is not funny, and the one change that would help most? At most 180 words for each sheet." "${F[@]}" >> "$J/gem.md" 2>&1; fi
  fi
  [ -n "$WHY" ] && wait $WHY; cat "$J/why.md" "$J/gem.md" >> "$A" 2>/dev/null
  mv "$A" "$J/answer.md"; echo "done" > "$J/state"
  { read -r OUT < "$J/out"; } 2>/dev/null; if [ -n "$OUT" ]; then { cat "$J/head"; echo; cat "$J/answer.md"; } > "$OUT.new" && mv "$OUT.new" "$OUT"; fi; }
for X in "$D"/*/state; do S=; { read -r S < "$X"; } 2>/dev/null; case "$S" in taken|running) echo "ended in the middle" > "$X";; esac; done      # jobs of a desk that was killed
T0=$SECONDS; echo "the desk is open ($$)"
while [ ! -f "$D/stop" ] && [ $((SECONDS-T0)) -lt 36000 ]; do
  for J in "$D"/*/; do J=${J%/}; S=; { read -r S < "$J/state"; } 2>/dev/null; [ "$S" = new ] || continue      # no cat: two programs for each old job, all day long
    [ "$(jobs -rp | wc -l)" -ge "${DESK_HANDS:-7}" ] && break
    if [[ $J == *_ALL* ]]; then N=0; for X in "$D"/*_ALL*/state; do S=; { read -r S < "$X"; } 2>/dev/null; [ "$S" = taken ] || [ "$S" = running ] && N=$((N+1)); done; [ $N -ge "${DESK_OLD:-4}" ] && continue; fi      # the old tests leave hands for the others
    echo taken > "$J/state"; work "$J" & done
  nap 4
done; wait; P=; { read -r P < "$D/pid"; } 2>/dev/null; [ "$P" = $$ ] && rm -f "$D/pid"
exit; }
