# Shared by all tools: where the project and the Godot program are.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -W)"
GDEXE=$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v*_console.exe 2>/dev/null | sort | tail -1)
GAME="$ROOT/game"
# nap 1 = sleep 1, but no program starts. With six games and twenty waiting scripts the `sleep` programs alone kept one of the four cores busy, because Windows and its virus scanner look at each new program.
nap() { if [ -z "$_NAP" ]; then local f="${TMPDIR:-/tmp}/nap_$$_$BASHPID"; mkfifo "$f" 2>/dev/null && exec {_NAP}<>"$f"; rm -f "$f"; fi; if [ -n "$_NAP" ]; then read -rt "$1" -u "$_NAP" _; else sleep "$1"; fi; return 0; }
clean_log() { grep -avP "^Godot Engine v|^Vulkan [0-9]|^\s*$|OpenGL API|GDScript backtrace|^\s+\[[0-9]+\]|Unreferenced static|RID allocations|PagedAllocator|leaked|Leaked|at: (_free_rids|finalize|cleanup|~|unref)|\x1b\[" "$1" | awk '!seen[$0]++' | cut -c1-${WIDE:-240} | awk -v n="${LINES_MAX:-60}" 'NR<=n || /RESULT/'; }

# --- Taking turns. Several sessions share this computer (4 cores, window budget in turn.py, NEED overrides it in MiB). Three places for games with a window, one more for tests without one (BLIND=1), so four games at most. The others wait in line, first come, first served.
# The queue is tools/turn.py: it also looks whether there is memory and whether somebody plays the finished game. Its test is tools/t_turn.sh.
# The time limit of a test begins when it has its place. QUIET=1 (speed tests): waits until no other test runs and keeps all others out until it ends, live benches rest meanwhile.
TURNS="${TURNS_DIR:-$ROOT/shots/.turns}"; TURN=
[ -f "$GAME/override.cfg" ] || printf '; Written by tools/env.sh, not in git. Windows of tests never take the keyboard from the user, and main.gd puts them outside the screens. For a person main.gd undoes it.\n[display]\nwindow/size/no_focus=true\nwindow/size/initial_position_type=0\nwindow/size/initial_position=Vector2i(12000, 300)\n' > "$GAME/override.cfg"
_dead() { local p=; { read -r p < "$1/pid"; } 2>/dev/null; if [ -n "$p" ]; then ! kill -0 "$p" 2>/dev/null; else [ -n "$(find "$1" -maxdepth 0 -mmin +1 2>/dev/null)" ]; fi; }
_sweep() { local d; for d in "$TURNS"/*; do if [ -d "$d" ] && [ ! -s "$d/win" ] && _dead "$d"; then rm -rf "$d"; fi; done; }      # places with a file win belong to turn.py: rm starts so slowly that somebody else can have the place by then
_give() { local p=; [ -n "$TURN" ] || return 0; { read -r p < "$TURNS/$TURN/pid"; } 2>/dev/null; [ "$p" = $$ ] && rm -rf "$TURNS/$TURN"; TURN=; }      # gives the place back, only the own one
wait_quiet() { while [ -d "$TURNS/quiet" ] && ! _dead "$TURNS/quiet"; do nap 1; done; }
take_turn() {  # take_turn [bench|blind|window]. The place is given back when the script ends.
  local t0=$SECONDS at=${EPOCHREALTIME/[.,]/} kind=${1:-window} need=${NEED:-auto} win= said= ans= bad=0
  [ -z "$1" ] && [ "${NEED:-1500}" -lt 1500 ] && kind=blind      # older callers pass only NEED
  [ "$kind" = blind ] && need=${NEED:-900}
  [ -n "$QUIET" ] && kind=quiet
  [ -n "$FIRST" ] && at=$((at-1000000000000))      # FIRST=1: before all others that wait (only the lead session). Never more games at once
  [ -n "$LAST" ] && at=$((at+600000000))           # LAST=1: whatever comes in the next ten minutes goes first. The long lists of old tests, so that nobody who builds waits for them
  mkdir -p "$TURNS"; trap _give EXIT; read -r win < /proc/$$/winpid
  while [ -z "$TURN" ]; do
    _sweep; ans=$(python -S "$ROOT/tools/turn.py" "$TURNS" "$kind" "$need" $$ "$win" "$at" 90)
    case "$ans" in
      [1-9]|quiet) TURN=$ans;;
      wait*) bad=0; ans=${ans#wait }; [ "${ans%%[0-9:,]*}" != "$said" ] && echo "($ans)"; said=${ans%%[0-9:,]*};;
      *) bad=$((bad+1)); sleep "${TURN_NAP:-15}"      # python does not start: no memory, or somebody is just writing turn.py. All who wait would begin at once, so nobody does
         [ $bad -ge "${TURN_TRIES:-40}" ] && { rm -f "${TURNS%/*}/.queue/"*"_$win"; echo "(the queue does not answer, this test was NOT played)"; exit 1; };;
    esac
  done
  [ $((SECONDS-t0)) -gt 3 ] && echo "(waited $((SECONDS-t0)) s for a place)"; return 0
}
