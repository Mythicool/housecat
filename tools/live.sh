#!/usr/bin/env bash
# The live bench: the game stays open and runs small GDScript pieces, so one look takes seconds, not a new start.
#   tools/live.sh start [godot arguments] [-- game arguments]    run it in the background. Example: tools/live.sh start --resolution 1280x720 -- --mods=core,gen,cat
#   tools/live.sh <<'X' ... X                                     runs the lines inside the game: t.look(from, to, fov); await t.wait(20); await t.snap("name"); t.say(value)
#   tools/live.sh stop
# BENCH=name gives every session its own bench folder (shots/<name>). Use it always.
# At most two benches are open at once, a third one waits. A bench closes by itself after 5 minutes without a piece (--rest=seconds changes that), then start it again.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; L="$ROOT/shots/${BENCH:-live}"; mkdir -p "$L"
if [ "$1" = start ]; then
  shift; echo "waiting for a place" > "$L/log.txt"
  TURNS=$(cygpath -am "$TURNS") || exit 1
  take_turn bench || exit 1
  rm -f "$L/out.txt" "$L/cmd.gd"
  # Later calls may come from another shell. Remember the queue and this launcher's two process IDs.
  owner=
  if [ "$TURN" = quiet ]; then
    read -r win < /proc/$$/winpid
    [ -n "$win" ] || exit 1
    owner="$$ $win"
  fi
  printf '%s\n%s\n' "$TURNS" "$owner" > "$L/turn" || exit 1
  A=(); B=(); X=
  for a in "$@"; do if [ "$a" = "--" ]; then X=1; elif [ -n "$X" ]; then B+=("$a"); else A+=("$a"); fi; done
  TURNS_DIR="$TURNS" timeout -k 2 ${LIMIT:-7200} "$GDEXE" --path "$GAME" "${A[@]}" -- --auto=t_live "--dir=$L" "${B[@]}" "--quiet-owner=$owner" > "$L/log.txt" 2>&1; echo "[closed $?]"; rm -f "$L/turn"; exit
fi
if [ "$1" = stop ]; then BODY='t.get_tree().quit()'; else BODY=$(cat); fi
grep -qa "^closed" "$L/log.txt" 2>/dev/null && { echo "this bench is closed, start it again"; exit 1; }
grep -qa "^waiting for a place" "$L/log.txt" 2>/dev/null && { echo "this bench still waits for a place (two others are open)"; exit 1; }
owner=
if [ -f "$L/turn" ]; then { IFS= read -r TURNS; read -r owner; } < "$L/turn"; fi
stale=
while [ -d "$TURNS/quiet" ]; do
  pid= win=
  { read -r pid < "$TURNS/quiet/pid"; read -r win < "$TURNS/quiet/win"; } 2>/dev/null
  if [[ $pid =~ ^[1-9][0-9]*$ && $win =~ ^[1-9][0-9]*$ ]]; then
    [ "$owner" = "$pid $win" ] && break
    # Only Git Bash can check the shell PID. Let this piece pass that exact dead slot, never its successor.
    if _dead "$TURNS/quiet"; then stale="$pid $win"; break; fi
  fi
  nap 1
done
rm -f "$L/out.txt"; N=$(wc -l < "$L/log.txt" 2>/dev/null || echo 0)
{
  [ -n "$stale" ] && echo "# stale quiet $stale"
  echo 'extends RefCounted'; echo 'func run(t) -> void:'; echo "$BODY" | sed 's/^/\t/'
} > "$L/cmd.tmp"; mv "$L/cmd.tmp" "$L/cmd.gd"
[ "$1" = stop ] && { sleep 2; exit; }
for i in $(seq ${WAIT:-240}); do
  [ -f "$L/out.txt" ] && { cat "$L/out.txt"; echo; break; }
  [ $i -gt 8 ] && [ -n "$(tail -n +$((N+1)) "$L/log.txt" | grep -a "SCRIPT ERROR")" ] && break
  sleep 0.25
done
tail -n +$((N+1)) "$L/log.txt" | grep -aA2 "ERROR" | grep -av "^--" | cut -c1-240 | awk '!s[$0]++' | head -${ERRS:-12}
exit; }
