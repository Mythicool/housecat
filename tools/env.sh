# Shared by all tools: where the project and the Godot program are.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -W)"
GDEXE=$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v*_console.exe 2>/dev/null | sort | tail -1)
GAME="$ROOT/game"
# Everything that these tools start runs below the programs of the user: with five games at once even the name lookup of this computer timed out (24 Dec 2026). Speed tests run at the normal priority.
if [ -z "$NICED$QUIET" ] && [[ "$0" == *.sh ]]; then export NICED=1; exec nice -n 10 bash "$0" "$@"; fi
clean_log() { grep -avP "^Godot Engine v|^Vulkan [0-9]|^\s*$|OpenGL API|GDScript backtrace|^\s+\[[0-9]+\]|Unreferenced static|RID allocations|PagedAllocator|leaked|Leaked|at: (_free_rids|finalize|cleanup|~|unref)|\x1b\[" "$1" | awk '!seen[$0]++' | cut -c1-${WIDE:-240} | awk -v n="${LINES_MAX:-60}" 'NR<=n || /RESULT/'; }

# --- Taking turns. Several sessions share this computer (4 cores, one full game needs 2.6 GB). Three places, at most two of them for live benches, and one more for tests without a window (BLIND=1), so four games at most: with six of them every single one crawls. The others wait.
# The time limit of a test begins when it has its place. QUIET=1 (speed tests): waits until no other test runs and keeps all others out until it ends, live benches rest meanwhile.
TURNS="$ROOT/shots/.turns"; TURN=
[ -f "$GAME/override.cfg" ] || printf '; Written by tools/env.sh, not in git. Windows of tests never take the keyboard from the user, and main.gd puts them outside the screens. For a person main.gd undoes it.\n[display]\nwindow/size/no_focus=true\nwindow/size/initial_position_type=0\nwindow/size/initial_position=Vector2i(12000, 300)\n' > "$GAME/override.cfg"
_dead() { local p=; { read -r p < "$1/pid"; } 2>/dev/null; if [ -n "$p" ]; then ! kill -0 "$p" 2>/dev/null; else [ -n "$(find "$1" -maxdepth 0 -mmin +1 2>/dev/null)" ]; fi; }
_sweep() { local d; for d in "$TURNS"/*; do if [ -d "$d" ] && _dead "$d"; then rm -rf "$d"; fi; done; }
_tests_run() { local d; for d in "$TURNS"/[0-9]; do if [ -d "$d" ] && [ ! -f "$d/bench" ]; then return 0; fi; done; return 1; }
wait_quiet() { while [ -d "$TURNS/quiet" ] && ! _dead "$TURNS/quiet"; do sleep 1; done; }
# A person plays the finished game: no new test begins for up to 25 minutes, or their game stutters. After that one at a time, in case the game was left open.
_person_plays() { tasklist //FI "IMAGENAME eq Housecat.exe" //NH 2>/dev/null | grep -qi "housecat.exe"; }
wait_person() {
  local t0=$SECONDS said=
  while _person_plays; do
    [ -z "$said" ] && { said=1; echo "(somebody plays the finished game, this test waits)"; }
    if [ $((SECONDS-t0)) -gt 1500 ] && ! _tests_run; then break; fi
    sleep 12
  done
}
# Memory. A game with a window reserves about 2.8 GB (without a window 0.8 GB). When Windows has too little left to promise, the page file on C: grows until the drive is full, and programs of the user crash.
# (24 Dec 2026: C: fell from 6.8 to 1.7 GB in half an hour, and Codex died with "memory allocation failed".) So a test waits until there is room. NEED=900 for a game without a window.
_room() {
  local a c n=${NEED:-2900} spare=700; read -r a c < <(python "$ROOT/tools/room.py" 2>/dev/null | tr -d '\r'); [ -z "$c" ] && return 0
  ROOM="$a MB of memory, $c MB on C:"; _tests_run || spare=300
  local d m; for d in $(find "$TURNS"/[0-9] -maxdepth 0 -mmin -1 2>/dev/null | sed 's/ /?/g'); do m=2900; { read -r m < "$d/need"; } 2>/dev/null; a=$((a - m * 2 / 3)); done      # those that have just begun have not taken their part yet
  [ "$a" -ge $((n+spare)) ] && [ "$c" -ge 250 ]      # as long as there is enough to promise, the page file does not grow
}
take_turn() {  # take_turn [bench]. The place is given back when the script ends.
  local i t0=$SECONDS asked=-100 full= places="3 2 1"; [ "$1" = bench ] && places="1 2"; [ "${NEED:-2900}" -lt 1500 ] && places="4 3"; mkdir -p "$TURNS"; trap '[ -n "$TURN" ] && rm -rf "$TURNS/$TURN"' EXIT
  while [ -z "$TURN" ]; do
    if [ $((SECONDS-asked)) -ge 10 ]; then wait_person; asked=$SECONDS; _sweep; if _room; then full=; else [ -z "$full" ] && echo "(waits for memory: $ROOM free)"; full=1; fi; fi      # not in every turn of the loop, each look starts a program
    _sweep; if [ -n "$full" ]; then sleep 3; continue; fi
    if [ -n "$QUIET" ]; then
      if mkdir "$TURNS/quiet" 2>/dev/null; then TURN=quiet; echo $$ > "$TURNS/quiet/pid"; while _tests_run; do sleep 1; _sweep; done; sleep 2; fi
    elif [ ! -d "$TURNS/quiet" ]; then
      for i in $places; do
        mkdir "$TURNS/$i" 2>/dev/null || continue
        echo $$ > "$TURNS/$i/pid"; echo "${NEED:-2900}" > "$TURNS/$i/need"; [ "$1" = bench ] && : > "$TURNS/$i/bench"
        if [ -d "$TURNS/quiet" ]; then rm -rf "$TURNS/$i"; else TURN=$i; fi      # a speed test came at the same moment
        break
      done
    fi
    if [ -z "$TURN" ]; then if [ -d "$TURNS/quiet" ]; then sleep 4; else sleep 2; fi; fi      # every sleep starts a program, and the virus scanner looks at it: many waiting sessions made speed tests false
  done
  [ $((SECONDS-t0)) -gt 3 ] && echo "(waited $((SECONDS-t0)) s for a place)"; return 0
}
