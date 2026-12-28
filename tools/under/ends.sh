#!/usr/bin/env bash
# Ends the program at different moments and looks at how it ends. Each time it has to end by itself with exit 0. Without a window about 4 minutes.
# usage: bash tools/under/ends.sh [check first reading translating closing leaving]     COPY=<name> tests build/copies/<name> instead of the folder, WINDOW=1 opens a window, so that the card has work too
# A job on another core that nobody has collected shows itself only here: exit 139 is a crash, exit 124 means that the program was still there when the time was up (exit1 and exit2 in docs/under/REVIEW.md).
# Not tested here: the seconds in which the house is built. Three rooms of the old game leave a job of their own behind then (exit3).
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/../env.sh" || exit 1
RUN="$ROOT${COPY:+/build/copies/$COPY}/tools/gd.sh"; WANTED="$*"; BAD=0
[ -s "$RUN" ] || { echo "no such copy: $COPY" >&2; exit 2; }
[ -n "$WINDOW" ] || export BLIND=1 KEEP=1
end() {      # name, seconds, options of the engine, options of the game
  local OUT
  [ -n "$WANTED" ] && [[ " $WANTED " != *" $1 "* ]] && return
  OUT=$(TAG="under_end_$1" LINES_MAX=20 bash "$RUN" "$2" --audio-driver Dummy --resolution 960x540 $3 -- $4 2>&1 < /dev/null)
  RIGHT=$(grep -ac '^RESULT ok' <<< "$OUT"); OUT=$(grep -a '^\[exit' <<< "$OUT" | tail -1)
  printf '%-12s %s%s\n' "$1" "${OUT:-did not run}" "$([ "$1" != first ] && [ "$RIGHT" = 0 ] && echo ', the test did not get to its end')"
  [ "$OUT" = "[exit 0]" ] && { [ "$1" = first ] || [ "$RIGHT" != 0 ]; } || BAD=1
}
end check 40 "res://under.tscn" "--auto=t_check --mods=none"                 # all scripts are read, and no module is there that cleans up behind us
end first 40 "--quit-after 5 res://under.tscn" "--auto=t_live"               # the window is closed in the first second
for part in reading translating closing leaving; do
  end $part 120 "" "--auto=t_under_safe --only=$part --mods=core,gen,house,props,cat"
done
exit $BAD; }
