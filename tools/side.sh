#!/usr/bin/env bash
# Runs parts of tests side by side, at most JOBS (3) at once, and prints one line for each and everything that failed. The parts must not need each other.
# Speed is not measured here: other programs run at the same time. Every line of the input: <tag> <seconds> <game arguments>
#   bash tools/side.sh <<'X'
#   p1 60 --auto=t_props --mods=core,gen,house,props,cat --only=calm,fall
#   p2 75 --auto=t_props --mods=core,gen,house,props,cat --only=push
#   X
# BLIND=1: no window, fixed steps of 1/60 s, a quarter of the memory. Use it for all parts that make no pictures.
# RES=640x360 changes the size of the windows. FPS=240 lets the time run in fixed steps (t_human_motion, t_motion). The whole text of a part lies in shots/o_<tag>.txt
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; mkdir -p "$ROOT/shots"; N=0
# On the test desk (DESK=1) every part without pictures runs blind, and the others in fixed steps with a window. Costs and slow motion need the real clock.
needs_window() { grep -qE -- "--film|--shots|t_(frame|replay|cat_looks|cat_studio|shadows|sound|kit|perf|stutter|cost|kitchen|living|rooms|house|human) |--show" <<< "$* "; }
real_clock() { grep -qE -- "cost|slow|t_(stutter|perf|exit) " <<< "$* "; }
one() { local t0=$SECONDS; if [ -n "$DESK" ] && [ -z "$BLIND$FPS" ]; then if real_clock "${@:3}"; then :; elif needs_window "${@:3}"; then export FPS=60; else export BLIND=1; fi; fi; TAG=$1 bash "$ROOT/tools/gd.sh" "$2" --audio-driver Dummy --resolution "${RES:-320x180}" -- "${@:3}" --side > "$ROOT/shots/o_$1.txt" 2>&1
  echo "$1  $((SECONDS-t0)) s  $(grep -a RESULT "$ROOT/shots/o_$1.txt" | tail -1)  $(tail -1 "$ROOT/shots/o_$1.txt")"; grep -aE "FAIL|ERROR" "$ROOT/shots/o_$1.txt" | cut -c1-260 | head -12; }
while read -r TAGN SECS ARGS; do
  [ -z "$TAGN" ] && continue
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-3}" ]; do wait -n; done
  one "$TAGN" "$SECS" $ARGS &
done
wait
exit; }
