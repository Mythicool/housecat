#!/usr/bin/env bash
# Plays the finished program outside the project folder. usage: [TEST=t_under_tour] [ONLY=boot,walk,leave] [LIMIT=900] bash tools/under/play.sh
# Log and pictures: shots/under/build/. Its window lies outside of the screens and does not take the keyboard.
{
source "$(dirname "$0")/../env.sh" || exit 1
O="$ROOT/build/Housecat-Under"; D="$ROOT/shots/under/build"; mkdir -p "$D/under" || exit 1
[ -s "$O/Housecat.exe" ] || { echo "no program yet: bash tools/under/export.sh" >&2; exit 1; }
take_turn || exit 1
[ ! -e "$O/override.cfg" ] || { echo "Existing override.cfg left intact. Test a separate release copy." >&2; exit 1; }
{ cat "$GAME/override.cfg"; printf '[application]\nrun/flush_stdout_on_print=true\n'; } > "$O/override.cfg"
(cd "$O" && timeout -k 2 "${LIMIT:-900}" ./Housecat.exe --audio-driver Dummy --resolution 1280x720 -- "--auto=${TEST:-t_under_tour}" --ui --mind ${ONLY:+"--only=$ONLY"} "--dir=$D") > "$D/log.txt" 2>&1; R=$?
rm -f "$O/override.cfg"; clean_log "$D/log.txt"; echo "[exit $R]"; cat "$O/version.txt"
[ "$R" = 0 ] || exit "$R"
! grep -aqE 'SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|^[[:space:]]*FAIL|^ERROR:' "$D/log.txt" || exit 1
grep -aqE '^RESULT ok([,[:space:]]|$)' "$D/log.txt"; }
