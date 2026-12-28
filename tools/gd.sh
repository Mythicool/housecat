#!/usr/bin/env bash
# Runs the game with a hard time limit and short output. Stops early on a script or shader error.
# usage: tools/gd.sh <seconds> [godot arguments] -- [game arguments]     example: tools/gd.sh 60 --resolution 1280x720 -- --auto=t_boot
# TAG=name keeps separate logs (needed when two sessions work at once). KEEP=1 goes on after errors. LINES_MAX=60 lines of output.
# BLIND=1 for everything that nobody has to look at: no window, fixed steps of 1/60 s. It reserves 900 MiB, and a busy computer cannot make a check red. No pictures. FPS=60 alone: fixed steps with a window (films).
# CRASH=1 when a program ends with 139 and says nothing: tools/crash.py watches it and prints the thread, the module and the way there.
# The seconds of a blind test count three times: its time runs in steps, so on a full computer it only takes longer (25 December: 400 s were over before the house stood).
# QUIET=1 for speed tests: nobody else runs meanwhile. A test may have to wait for a place, so give the call a long time limit.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh" || exit 1
S=$1; shift || exit 2; STEPS=
# A normal Bench test must finish. Live sessions, baking and a manual game use the process status.
AUTO=; ONLY=; EXPECT='^RESULT ok([,[:space:]]|$)'
for arg in "$@"; do
  case "$arg" in --auto=*) AUTO=${arg#*=};; --only=*) ONLY=${arg#*=};; esac
done
case "$AUTO" in
  ''|t_live|t_page|bake) EXPECT=;;
  hall_audit|office_audit|utility_audit) EXPECT="^RESULT ${AUTO%_audit}(: .* 0 failures| views:)";;
  t_ui) [[ ,$ONLY, == *,leave,* ]] && EXPECT='^[[:space:]]*leaving with:';;
esac
if [ -n "$BLIND" ]; then STEPS="--headless --fixed-fps ${FPS:-60}"; S=$((S*3)); elif [ -n "$FPS" ]; then STEPS="--fixed-fps $FPS"; fi
export SHOT_DIR="${SHOT_DIR:-$ROOT/shots}"; mkdir -p "$SHOT_DIR" || exit 1
LOG="$SHOT_DIR/gd_${TAG:-main}.log"; take_turn ${BLIND:+blind} || exit 1; SHAPES="$(dirname "$TURNS")/.shapes"; MAKES=
play() {      # starts the game and watches its log. R is the exit code, error, or shapes: without a window the game cannot make the bodies, it needs the finished ones in user://cache
  local L= HALF= PID STATUS T1=$SECONDS; R=0; : > "$LOG" && exec 7< "$LOG" || exit 1
  $([ -z "$QUIET" ] && echo "nice -n 10") timeout -k 2 "$S" ${CRASH:+python -S "$ROOT/tools/crash.py"} "$GDEXE" $STEPS --path "$GAME" "$@" > "$LOG" 2>&1 & PID=$!
  while kill -0 $PID 2>/dev/null; do      # reads only what is new in the log and starts no program for it
    nap 1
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
  wait "$PID"; STATUS=$?
  # Catch short runs and unterminated lines that the live reader may have missed.
  if grep -aqF "storage_buffer_create' on a null" "$LOG"; then R=shapes
  elif [ "$STATUS" != 0 ]; then R=$STATUS
  elif grep -aqE 'SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|^[[:space:]]*FAIL([[:space:]]|$)|^RESULT (BAD|no such test)' "$LOG"; then R=error
  elif [ -n "$EXPECT" ] && ! grep -aqE "$EXPECT" "$LOG"; then echo "missing success result for $AUTO"; R=error
  fi
  [ -n "$MAKES" ] && { rmdir "$SHAPES" 2>/dev/null; MAKES=; }
}
play "$@"
if [ "$R" = shapes ] && [ -n "$BLIND" ]; then      # a test with an empty cat proves nothing
  if [ -d "$SHAPES" ]; then echo "(the cache has no finished bodies for this version of the game, another test makes them now)"; for i in {1..50}; do [ -d "$SHAPES" ] || break; nap 2; done; rmdir "$SHAPES" 2>/dev/null; play "$@"; fi
  if [ "$R" = shapes ]; then echo "(the cache has no finished bodies for this version of the game: this test runs with a window, that makes them)"
    # Wait for a window and its memory without holding a headless place or the cache lock.
    _give; take_turn window || exit 1
    mkdir "$SHAPES" 2>/dev/null && MAKES=1; STEPS="--fixed-fps ${FPS:-60}"; play "$@"; fi
fi
clean_log "$LOG"; echo "[exit $R]"
case "$R" in error|shapes) exit 1;; *) exit "$R";; esac; }
