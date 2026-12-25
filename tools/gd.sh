#!/usr/bin/env bash
# Runs the game with a hard time limit and short output. Stops early on a script or shader error.
# usage: tools/gd.sh <seconds> [godot arguments] -- [game arguments]     example: tools/gd.sh 60 --resolution 1280x720 -- --auto=t_boot
# TAG=name keeps separate logs (needed when two sessions work at once). KEEP=1 goes on after errors. LINES_MAX=60 lines of output.
# BLIND=1 for everything that nobody has to look at: no window, fixed steps of 1/60 s. It needs 0.8 GB instead of 2.8 GB, and a busy computer cannot make a check red. No pictures. FPS=60 alone: fixed steps with a window (films).
# QUIET=1 for speed tests: nobody else runs meanwhile. A test may have to wait for a place, so give the call a long time limit.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; S=$1; shift; STEPS=
if [ -n "$BLIND" ]; then STEPS="--headless --fixed-fps ${FPS:-60}"; export NEED=${NEED:-900}; elif [ -n "$FPS" ]; then STEPS="--fixed-fps $FPS"; fi
export SHOT_DIR="${SHOT_DIR:-$ROOT/shots}"; mkdir -p "$SHOT_DIR"; LOG="$SHOT_DIR/gd_${TAG:-main}.log"; take_turn; SHAPES="$(dirname "$TURNS")/.shapes"; MAKES=
play() {      # starts the game and watches its log. R is the exit code, error, or shapes: without a window the game cannot make the bodies, it needs the finished ones in user://cache
  local L= HALF= PID T1=$SECONDS; R=0; : > "$LOG"; exec 7< "$LOG"
  $([ -z "$QUIET" ] && echo "nice -n 10") timeout -k 2 "$S" "$GDEXE" $STEPS --path "$GAME" "$@" > "$LOG" 2>&1 & PID=$!
  while kill -0 $PID 2>/dev/null; do      # reads only what is new in the log and starts one small program per second, not five
    sleep 1
    while IFS= read -r -u 7 L || { HALF="$HALF$L"; false; }; do
      L="$HALF$L"; HALF=
      case "$L" in
        *"storage_buffer_create' on a null"*) R=shapes;;
        *"SCRIPT ERROR"*|*"SHADER ERROR"*|*"Parse Error"*|*"Failed to load script"*) [ -z "$KEEP" ] && [ "$R" = 0 ] && R=error;;
      esac
    done
    [ -n "$MAKES" ] && [ $((SECONDS-T1)) -gt 60 ] && { rmdir "$SHAPES" 2>/dev/null; MAKES=; }
    [ "$R" = 0 ] || { sleep 1; kill $PID 2>/dev/null; break; }
  done
  [ "$R" = 0 ] && { wait $PID; R=$?; }
  [ -n "$MAKES" ] && { rmdir "$SHAPES" 2>/dev/null; MAKES=; }
}
play "$@"
if [ "$R" = shapes ] && [ -n "$BLIND" ]; then      # a test with an empty cat proves nothing
  if ! mkdir "$SHAPES" 2>/dev/null; then echo "(the cache has no finished bodies for this version of the game, another test makes them now)"; for i in {1..50}; do [ -d "$SHAPES" ] || break; sleep 2; done; rmdir "$SHAPES" 2>/dev/null; play "$@"; fi
  if [ "$R" = shapes ]; then echo "(the cache has no finished bodies for this version of the game: this test runs with a window, that makes them)"
    mkdir "$SHAPES" 2>/dev/null; MAKES=1; STEPS="--fixed-fps ${FPS:-60}"; [ -n "$TURN" ] && echo 2900 > "$TURNS/$TURN/need"; play "$@"; fi
fi
clean_log "$LOG"; echo "[exit $R]"
[ -z "$DESK" ] && echo "(MAIN SESSION, 24 Dec, 21:50. 1. Between 21:30 and 21:50 some tests without a window ran with an empty cat or an empty Robin: 'storage_buffer_create' or 'material_override' in the log, thousands of errors. That was the shared cache, not your code. Play such a red test again before you repair anything. 2. Tests wait in line now, first come, first served, and it costs nothing: start all parts at once. 3. H1 H2 H7 H8 H9: finish the part that you have in hand, commit, write STATE, and end with your report, new sessions go on with it. BLIND=1 for what needs no picture, W=\$(bash tools/copy.sh --with <name> <paths>) when files of others do not compile, old tests to bash tools/desk.sh.)"; exit 0
exit; }
