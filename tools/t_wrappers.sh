#!/usr/bin/env bash
# Git Bash: bash tools/t_wrappers.sh. Only copied wrappers see the mock engine and fixture repository.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
BASE="$ROOT/build/fix16/03"
mkdir -p "$BASE"
D=$(mktemp -d "$BASE/wrappers.XXXXXX")
trap 'cd "$ROOT"; rm -rf -- "$D"' EXIT
export TMPDIR="$D" TMP="$D" TEMP="$D"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
unset BLIND KEEP FPS CRASH NEW TAG SHOT_DIR NEED TURNS_DIR
export QUIET=1   # avoid starving the mock at low priority on a busy test machine
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=0
export GIT_AUTHOR_NAME=Fixture GIT_COMMITTER_NAME=Fixture GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_EMAIL=test@example.invalid
cd "$D"
git init -q --template= .
mkdir -p tools game/{src,tests,shaders,.godot} build/Housecat shots
printf 'archived game\n' > game/project.godot
git add game/project.godot
TREE=$(git write-tree)
FIRST_REV=$(git commit-tree "$TREE" -m first)
export SECOND_REV=$(git commit-tree "$TREE" -p "$FIRST_REV" -m second)
git update-ref HEAD "$FIRST_REV"
FIRST_SHORT=$(git rev-parse --short HEAD)
printf 'uncommitted game\n' > game/project.godot
printf old > build/Housecat/Housecat.exe
printf previous > build/Housecat/version.txt
printf keep > build/Housecat/sidecar
cat > tools/env.sh <<'ENV'
ROOT=$(pwd -W); GAME="$ROOT/game"; GDEXE="$ROOT/engine.sh"; TURNS="$ROOT/shots/.turns"
nap() { sleep 0.15; }
wait_quiet() { :; }
_give() { echo released > released; }
take_turn() { trap _give EXIT; }
clean_log() { cat "$1"; }
# Let tar receive a valid archive even in the failing Git case. Check both sides of the pipe.
git() {
  if [[ $3 == archive && $MODE == archive ]]; then command git "$@" && return 21; fi
  if [[ $3 == log && $MODE == version ]]; then return 22; fi
  command git "$@"
}
tar() { command tar "$@" || return $?; if [[ $MODE == extract ]]; then return 23; fi; }
mv() {
  if [[ $MODE == promote && $2 == */new ]]; then return 24; fi
  command mv "$@"
}
ENV
cat > engine.sh <<'ENGINE'
#!/usr/bin/bash
set -eu
echo "$*" >> calls
case " $* " in
  *' --import '*)
    case "$MODE" in
      import) exit 9;;
      broken_import) echo 'SCRIPT ERROR: bad import';;
      change) git update-ref HEAD "$SECOND_REV";;
    esac
    exit 0;;
  *' --export-'*)
    [[ "$5" == Windows && "$4" == --export-* ]] || exit 31
    [[ $(<"$3/project.godot") == 'archived game' ]] || exit 32
    case "$MODE" in
      missing) exit 0;;
      empty) : > "$6"; exit 0;;
      export) echo partial > "$6"; echo 'ERROR: failed export'; exit 7;;
      broken_export) echo 'ERROR: failed export';;
    esac
    echo "$4" > "$6"; echo included > "${6%/*}/extra.dll"; echo 'WARNING: harmless'; exit 0;;
esac
case "$MODE" in
  bad) echo 'RESULT BAD, 0 passed, 1 failed'; exit 0;;
  none) echo 'stopped'; exit 0;;
  leave) echo '  leaving with: leave the game'; exit 0;;
  audit) echo 'RESULT hall: 42 checks, 0 failures; 3 boxes'; exit 0;;
  crash) echo 'RESULT ok'; exit 17;;
  timeout) echo 'RESULT ok'; sleep 10; exit 0;;
  late) printf 'RESULT ok\nSCRIPT ERROR: late'; exit 0;;
  shader) echo 'SHADER ERROR: bad shader';;
  retry) if [[ " $* " == *' --headless '* ]]; then echo "storage_buffer_create' on a null"; exit 1; fi;;
esac
printf 'RESULT ok, 1 passed, 0 failed\r\n'
ENGINE
chmod +x engine.sh
N=0
fail() { echo "FAIL $TOOLSET $MODE: $*" >&2; cat calls output >&2; exit 1; }
run() {
  local expected=$1 wrapper=$3 status=0
  export MODE=$2
  shift 3
  : > calls; : > released
  bash "tools/$wrapper.sh" "$@" > output 2>&1 || status=$?
  [[ $status == "$expected" ]] || fail "$wrapper returned $status, expected $expected"
  [[ $wrapper == check || -s released ]] || fail 'turn was not returned'
  if [[ $wrapper == export && $status != 0 ]]; then
    [[ $(<build/Housecat/Housecat.exe) == old && $(<build/Housecat/version.txt) == previous &&
       $(<build/Housecat/sidecar) == keep && ! -e build/Housecat/extra.dll ]] || fail 'previous release changed'
  fi
  [[ ! -e build/.export-windows ]] || fail 'staging directory left behind'
  N=$((N+1))
  echo "  ok $TOOLSET $wrapper $MODE ($status)"
}
for TOOLSET in tools browser/tools; do
  cp "$ROOT/$TOOLSET"/{check,gd,export}.sh tools/
  for wrapper in check gd export; do bash -n "tools/$wrapper.sh"; done
  run 1 bad check
  run 1 bad gd 180 -- --auto=t_boot
  run 7 export export
  if [[ $TOOLSET == browser/tools ]]; then
    run 0 none gd 180 -- --auto=bake --bake_web
    run 0 ok gd 180 -- --auto=t_boot
    run 0 ok check
    break
  fi
  run 0 ok check
  run 1 none check
  run 1 late check
  run 17 crash check
  NEW=1 run 9 import check
  [[ $(<calls) != *--auto=* ]] || fail 'check ran after import failure'
  NEW=1 run 1 broken_import check
  run 0 ok gd 180 -- --auto=t_boot
  run 17 crash gd 180 -- --auto=t_boot
  run 124 timeout gd 1 -- --auto=t_boot
  run 1 none gd 180 -- --auto=t_boot
  run 1 late gd 180 -- --auto=t_boot
  KEEP=1 run 1 shader gd 180 -- --auto=t_boot
  run 0 none gd 180 --quit
  run 0 none gd 180 -- --auto=t_live
  run 0 leave gd 180 -- --auto=t_ui --only=leave
  run 0 audit gd 180 -- --auto=hall_audit
  BLIND=1 run 0 retry gd 180 -- --auto=t_boot
  [[ $(<calls) == *--headless*$'\n'*--auto=t_boot* ]] || fail 'no window retry'
  run 21 archive export
  [[ ! -s calls ]] || fail 'engine ran after archive failure'
  run 23 extract export
  run 9 import export
  [[ $(<calls) != *--export-* ]] || fail 'export ran after import failure'
  run 1 broken_import export
  run 1 broken_export export
  run 1 missing export
  run 1 empty export
  run 22 version export
  run 24 promote export
done
# Change HEAD between archive and versioning. The export must still describe the first revision.
for TOOLSET in tools browser/tools; do
  cp "$ROOT/$TOOLSET/export.sh" tools/
  git update-ref HEAD "$FIRST_REV"
  kind=release; [[ $TOOLSET == tools ]] || kind=debug
  run 0 change export "$kind"
  [[ $(git rev-parse HEAD) == "$SECOND_REV" && $(<build/Housecat/version.txt) == "built from $FIRST_SHORT,"*": first" ]] || fail 'wrong version'
  [[ $(<build/Housecat/Housecat.exe) == "--export-$kind" && -f build/Housecat/extra.dll && ! -e build/Housecat/sidecar ]] || fail 'incomplete release'
done
echo "RESULT ok, $N wrapper cases"
