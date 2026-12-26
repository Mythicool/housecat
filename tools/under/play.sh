#!/usr/bin/env bash
# Plays the finished program (tools/under/export.sh) with a test, outside of the project folder. usage: [TEST=t_under_ways] [ONLY=in,out] [LIMIT=120] bash tools/under/play.sh
# Log and pictures: shots/under/build/. Its window lies outside of the screens and does not take the keyboard.
{
source "$(dirname "$0")/../env.sh" || exit 1
O="$ROOT/build/Housecat-Under"; D="$ROOT/shots/under/build"; mkdir -p "$D"; rm -f "$D"/*
[ -s "$O/Housecat.exe" ] || { echo "no program yet: bash tools/under/export.sh" >&2; exit 1; }
take_turn || exit 1
{ cat "$GAME/override.cfg"; printf '[application]\nrun/flush_stdout_on_print=true\n'; } > "$O/override.cfg"
(cd "$O" && timeout -k 2 "${LIMIT:-120}" ./Housecat.exe --audio-driver Dummy --resolution 1280x720 -- "--auto=${TEST:-t_under_ways}" ${ONLY:+"--only=$ONLY"} "--dir=$D") > "$D/log.txt" 2>&1; R=$?
rm -f "$O/override.cfg"; clean_log "$D/log.txt"; echo "[exit $R]"; cat "$O/version.txt"
exit; }
