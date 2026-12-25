# Shared by all tools: where the project and the Godot program are.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -W)"
GDEXE=$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v*_console.exe 2>/dev/null | sort | tail -1)
GAME="$ROOT/game"
clean_log() { grep -avP "^Godot Engine v|^Vulkan [0-9]|^\s*$|OpenGL API|GDScript backtrace|^\s+\[[0-9]+\]|Unreferenced static|RID allocations|PagedAllocator|leaked|Leaked|at: (_free_rids|finalize|cleanup|~|unref)|\x1b\[" "$1" | awk '!seen[$0]++' | cut -c1-${WIDE:-240} | awk -v n="${LINES_MAX:-60}" 'NR<=n || /RESULT/'; }

# --- Taking turns. Several sessions share this computer (4 cores, a game with a window needs 2.8 GB, one without 0.8 GB). Three places for games with a window, two more for tests without one (BLIND=1), so five games at most. The others wait in line, first come, first served.
# The queue is tools/turn.py: it also looks whether there is memory and whether somebody plays the finished game. Its test is tools/t_turn.sh.
# The time limit of a test begins when it has its place. QUIET=1 (speed tests): waits until no other test runs and keeps all others out until it ends, live benches rest meanwhile.
TURNS="${TURNS_DIR:-$ROOT/shots/.turns}"; TURN=
[ -f "$GAME/override.cfg" ] || printf '; Written by tools/env.sh, not in git. Windows of tests never take the keyboard from the user, and main.gd puts them outside the screens. For a person main.gd undoes it.\n[display]\nwindow/size/no_focus=true\nwindow/size/initial_position_type=0\nwindow/size/initial_position=Vector2i(12000, 300)\n' > "$GAME/override.cfg"
_dead() { local p=; { read -r p < "$1/pid"; } 2>/dev/null; if [ -n "$p" ]; then ! kill -0 "$p" 2>/dev/null; else [ -n "$(find "$1" -maxdepth 0 -mmin +1 2>/dev/null)" ]; fi; }
_sweep() { local d; for d in "$TURNS"/*; do if [ -d "$d" ] && _dead "$d"; then rm -rf "$d"; fi; done; }
wait_quiet() { while [ -d "$TURNS/quiet" ] && ! _dead "$TURNS/quiet"; do sleep 1; done; }
take_turn() {  # take_turn [bench]. The place is given back when the script ends.
  local t0=$SECONDS at=${EPOCHREALTIME/[.,]/} kind=window win= said= ans= bad=0; [ "$1" = bench ] && kind=bench; [ "${NEED:-2900}" -lt 1500 ] && kind=blind; [ -n "$QUIET" ] && kind=quiet
  mkdir -p "$TURNS"; trap '[ -n "$TURN" ] && rm -rf "$TURNS/$TURN"' EXIT; read -r win < /proc/$$/winpid
  while [ -z "$TURN" ]; do
    _sweep; ans=$(python -S "$ROOT/tools/turn.py" "$TURNS" $kind "${NEED:-2900}" $$ "$win" "$at" 25)
    case "$ans" in
      [1-9]|quiet) TURN=$ans;;
      wait*) ans=${ans#wait }; [ "${ans%%[0-9:,]*}" != "$said" ] && echo "($ans)"; said=${ans%%[0-9:,]*};;
      *) bad=$((bad+1)); sleep 3; [ $bad -ge 5 ] && { echo "(the queue does not answer, this test begins without a place)"; break; };;
    esac
  done
  [ $((SECONDS-t0)) -gt 3 ] && echo "(waited $((SECONDS-t0)) s for a place)"; return 0
}
