#!/usr/bin/env bash
# Runs the game with a hard time limit and short output. Stops early on a script or shader error.
# usage: tools/gd.sh <seconds> [godot arguments] -- [game arguments]     example: tools/gd.sh 60 --resolution 1280x720 -- --auto=t_boot
# TAG=name keeps separate logs (needed when two sessions work at once). KEEP=1 goes on after errors. LINES_MAX=60 lines of output.
# BLIND=1 for everything that nobody has to look at: no window, fixed steps of 1/60 s. It needs 0.8 GB instead of 2.8 GB, and a busy computer cannot make a check red. No pictures. FPS=60 alone: fixed steps with a window (films).
# QUIET=1 for speed tests: nobody else runs meanwhile. A test may have to wait for a place, so give the call a long time limit.
source "$(dirname "$0")/env.sh"; S=$1; shift; STEPS=
if [ -n "$BLIND" ]; then STEPS="--headless --fixed-fps ${FPS:-60}"; export NEED=${NEED:-900}; elif [ -n "$FPS" ]; then STEPS="--fixed-fps $FPS"; fi
export SHOT_DIR="${SHOT_DIR:-$ROOT/shots}"; mkdir -p "$SHOT_DIR"; LOG="$SHOT_DIR/gd_${TAG:-main}.log"; take_turn; : > "$LOG"
$([ -z "$QUIET" ] && echo "nice -n 10") timeout -k 2 "$S" "$GDEXE" $STEPS --path "$GAME" "$@" > "$LOG" 2>&1 & PID=$!
R=0; exec 7< "$LOG"; L=; HALF=
while kill -0 $PID 2>/dev/null; do      # reads only what is new in the log and starts one small program per second, not five
  sleep 1
  while IFS= read -r -u 7 L || { HALF="$HALF$L"; false; }; do
    L="$HALF$L"; HALF=; case "$L" in *"SCRIPT ERROR"*|*"SHADER ERROR"*|*"Parse Error"*|*"Failed to load script"*) [ -z "$KEEP" ] && R=error;; esac
  done
  [ "$R" = error ] && { sleep 1; kill $PID 2>/dev/null; break; }
done
[ "$R" = 0 ] && { wait $PID; R=$?; }
clean_log "$LOG"; echo "[exit $R]"
[ -z "$DESK" ] && echo "(New at 19:05, the memory of this computer is nearly full. 1. Everything that needs no picture: BLIND=1 before the command (gd.sh and side.sh), no window, a quarter of the memory, and the checks do not depend on the speed. 2. Files of others do not compile? W=\$(bash tools/copy.sh --with <name> <your paths below game/>), then \$W/tools/gd.sh: the last commit plus your files. 3. Old tests, long lists, films to judge and new test files: bash tools/desk.sh)"; exit 0
