#!/usr/bin/env bash
# Runs the game with a hard time limit and short output. Stops early on a script or shader error.
# usage: tools/gd.sh <seconds> [godot arguments] -- [game arguments]     example: tools/gd.sh 60 --resolution 1280x720 -- --auto=t_boot
# TAG=name keeps separate logs (needed when two sessions work at once). KEEP=1 goes on after errors. LINES_MAX=60 lines of output.
# QUIET=1 for speed tests: nobody else runs meanwhile. A test may have to wait for a place, so give the call a long time limit.
source "$(dirname "$0")/env.sh"; S=$1; shift
export SHOT_DIR="${SHOT_DIR:-$ROOT/shots}"; mkdir -p "$SHOT_DIR"; LOG="$SHOT_DIR/gd_${TAG:-main}.log"; take_turn; : > "$LOG"
timeout -k 2 "$S" "$GDEXE" --path "$GAME" "$@" > "$LOG" 2>&1 & PID=$!
R=0
while kill -0 $PID 2>/dev/null; do
  sleep 0.4
  if [ -z "$KEEP" ] && grep -qaE "SCRIPT ERROR|SHADER ERROR|Parse Error|Failed to load script" "$LOG"; then sleep 1; kill $PID 2>/dev/null; R=error; break; fi
done
[ "$R" = 0 ] && { wait $PID; R=$?; }
clean_log "$LOG"; echo "[exit $R]"
[ -z "$DESK" ] && echo "(New since 15:55, wish of the user: old tests, long lists, films to judge and new test files go to the test desk, Codex and Gemini do them:  bash tools/desk.sh  See the part Test desk in docs/briefs/COMMON.md)"; exit 0
