#!/usr/bin/env bash
# Runs parts of tests side by side, at most JOBS (3) at once, and prints one line for each and everything that failed. The parts must not need each other.
# Speed is not measured here: other programs run at the same time. Every line of the input: <tag> <seconds> <game arguments>
#   bash tools/side.sh <<'X'
#   p1 60 --auto=t_props --mods=core,gen,house,props,cat --only=calm,fall
#   p2 75 --auto=t_props --mods=core,gen,house,props,cat --only=push
#   X
# BLIND=1: no window, fixed steps of 1/60 s, a quarter of the memory. Use it for all parts that make no pictures.
# RES=640x360 changes the size of the windows. FPS=240 lets the time run in fixed steps (t_human_motion, t_motion). The whole text of a part lies in shots/o_<tag>.txt
source "$(dirname "$0")/env.sh"; mkdir -p "$ROOT/shots"; N=0
one() { local t0=$SECONDS; TAG=$1 bash "$ROOT/tools/gd.sh" "$2" --audio-driver Dummy --resolution "${RES:-320x180}" -- "${@:3}" --side > "$ROOT/shots/o_$1.txt" 2>&1
  echo "$1  $((SECONDS-t0)) s  $(grep -a RESULT "$ROOT/shots/o_$1.txt" | tail -1)  $(tail -1 "$ROOT/shots/o_$1.txt")"; grep -aE "FAIL|ERROR" "$ROOT/shots/o_$1.txt" | cut -c1-260 | head -12; }
while read -r TAGN SECS ARGS; do
  [ -z "$TAGN" ] && continue
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-3}" ]; do wait -n; done
  one "$TAGN" "$SECS" $ARGS &
done
wait
