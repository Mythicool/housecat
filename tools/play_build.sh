#!/usr/bin/env bash
# Plays the finished Windows build (tools/export.sh) with the test t_demo and says if it works outside of the project folder. usage: tools/play_build.sh
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; O="$ROOT/build/Housecat"; D="$ROOT/shots/build"; mkdir -p "$D"; rm -f "$D"/*; take_turn
# its window must not take the keyboard during the test, and every line of the log is written at once
{ cat "$GAME/override.cfg"; printf '[application]\nrun/flush_stdout_on_print=true\n'; } > "$O/override.cfg"
(cd "$O" && timeout -k 2 ${LIMIT:-90} ./Housecat.exe --audio-driver Dummy --resolution 1280x720 -- --auto=${TEST:-t_demo} "--dir=$D") > "$D/log.txt" 2>&1; R=$?
rm -f "$O/override.cfg"; clean_log "$D/log.txt"; echo "[exit $R]"; cat "$O/version.txt"
exit; }
