#!/usr/bin/env bash
# Test the staged Windows program with private settings, lives and logs.
{
source "$(dirname "$0")/../env.sh" || exit 1
B="$ROOT/build/depot27"
read -r W < "$B/latest.txt" || exit 1
case "$W" in "$B"/export.*) ;; *) echo "Unknown export location"; exit 1;; esac
[ -s "$W/out/Housecat.exe" ] || exit 1
D="$ROOT/shots/depot/qa/build/${W##*/}"
mkdir -p "$W/test" "$D" "$W/lives" || exit 1
cp "$W/out/Housecat.exe" "$W/test/Housecat.exe" || exit 1
{ cat "$GAME/override.cfg"; printf '\n[application]\nrun/flush_stdout_on_print=true\n'; } > "$W/test/override.cfg"
export APPDATA="$W/lives"
take_turn || exit 1
testname=${TEST:-t_depot_tour}
log="$D/$testname.log"
(cd "$W/test" && timeout -k 3 900 ./Housecat.exe ${VERBOSE:+--verbose} --fixed-fps 60 --audio-driver Dummy --resolution "${SIZE:-1280x720}" --log-file "$D/$testname-engine.log" -- "--auto=$testname" --ui --mind --fresh --life=depot_qa --fps=0 "--dir=$D" ${ONLY:+"--only=$ONLY"}) > "$log" 2>&1
status=$?
clean_log "$log"
echo "[exit $status]"
[ "$status" = 0 ] || exit "$status"
grep -aqE '^RESULT ok([,[:space:]]|$)' "$log" || exit 1
if grep -aqE 'SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|^[[:space:]]*FAIL|^ERROR:' "$log" "$D/$testname-engine.log"; then exit 1; fi
if grep -aE 'ObjectDB instances? (was|were) leaked|RID allocations?.*leaked' "$log" "$D/$testname-engine.log"; then exit 1; fi
if [ "$testname" = t_depot_tour ] && [ -z "$ONLY" ]; then
  # Bind a clean exit to the exact binary tested, even if latest.txt changes later.
  (cd "$W/test" && sha256sum Housecat.exe > tour.sha256) || exit 1
  cp "$log" "$W/test/tour.log" || exit 1
fi
if [ "$testname" = t_depot_home ] && [ "$ONLY" = read ]; then
  (cd "$W/test" && sha256sum -c tour.sha256) || exit 1
  cp "$log" "$W/test/continue.log" || exit 1
fi
}
