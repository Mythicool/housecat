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
[ -z "$DESK" ] && echo "(MAIN SESSION, 24 Dec, 20:50. W1 and W2: your brief docs/briefs/W1.md has a new first paragraph, read it before your next step, the browser version has a folder of its own now. H1 H2 H7 H8 H9: the browser version comes first now. Finish the part that you have in hand, commit, write STATE, and end with your report; begin no new part, new sessions go on with it. Everybody: BLIND=1 for what needs no picture, W=\$(bash tools/copy.sh --with <name> <paths>) when files of others do not compile, old tests to bash tools/desk.sh.)"; exit 0
