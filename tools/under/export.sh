#!/usr/bin/env bash
# Builds build/Housecat-Under/Housecat.exe: the game with the second place in it, from the last commit. About a minute. usage: bash tools/under/export.sh [release|debug]
# After the pattern of tools/export.sh, and like it the old program stays until the new one is whole. build/Housecat is never touched.
# Only the COPY of project.godot is changed: the scene it starts with, and its name. The name gives this program a folder of its own for lives and caches, because
# the normal game writes only what it knows into a life (Sim._more): it would throw away everything of the Under, and an older version would write over a newer life.
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/../env.sh" || exit 1
KIND="${1:-release}"; B="$ROOT/build"; W="$B/.export-under"; O="$B/Housecat-Under"
case "$KIND" in release|debug) ;; *) sed -n 2p "$0" >&2; exit 2;; esac
take_turn || exit 1
mkdir -p "$B" && echo "*" > "$B/.gdignore" || exit 1
mkdir "$W" || { echo "cannot start: another export, or an interrupted one, is in $W" >&2; exit 1; }
NEXT="$W/new"; PROMOTED=
cleanup_export() {
  if [ -d "$W/previous" ] && [ -z "$PROMOTED" ]; then mv -T "$W/previous" "$O" || { echo "the program before is in $W/previous" >&2; return 1; }; fi
  rm -rf -- "$W"
}
trap 'cleanup_export; _give' EXIT; trap 'exit 130' INT; trap 'exit 143' TERM
mkdir "$NEXT" || exit 1
REV=$(git -C "$ROOT" rev-parse --verify HEAD) || exit $?
set -o pipefail
git -C "$ROOT" archive "$REV" game | tar -x -C "$W" || exit $?
P="$W/game/project.godot"
sed -i -e 's#^run/main_scene=.*#run/main_scene="res://under.tscn"#' -e 's#^config/name=.*#config/name="Housecat The Under"#' "$P" || exit 1
[ "$(grep -cE '^(run/main_scene="res://under.tscn"|config/name="Housecat The Under")' "$P")" = 2 ] || { echo "project.godot has another form than expected" >&2; exit 1; }
run_stage() {
  local LOG="$B/under_$1.log" LABEL=$2 R; shift 2
  timeout -k 2 "$@" > "$LOG" 2>&1; R=$?
  echo "$LABEL: exit $R"
  grep -aE 'ERROR|WARNING|Parse Error|Compile Error|Failed to load script' "$LOG" | sort | uniq -c | cut -c1-200 | head -6
  [ "$R" = 0 ] || return "$R"
  ! grep -aqE 'ERROR:|SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script' "$LOG"
}
run_stage import import 170 "$GDEXE" --headless --path "$W/game" --import || exit $?
run_stage check "check scripts" 280 "$GDEXE" --headless --path "$W/game" -- --auto=t_check --mods=none || exit $?
grep -aqE '^RESULT ok([,[:space:]]|$)' "$B/under_check.log" || { echo "missing check result" >&2; exit 1; }
for part in above bunnies cliffs dunes lost metronome sleeper sneeze sound spire storm vinyl; do
  [ -s "$W/game/src/under/parts/$part.gd" ] || { echo "missing part: $part" >&2; exit 1; }
done
run_stage export "export $KIND" 250 "$GDEXE" --headless --path "$W/game" "--export-$KIND" Windows "$NEXT/Housecat.exe" || exit $?
[ -s "$NEXT/Housecat.exe" ] || { echo "missing or empty Housecat.exe" >&2; exit 1; }
git -C "$ROOT" log -1 --format='built from %h, %ad: %s' --date=format:'%d %b %H:%M' "$REV" > "$NEXT/version.txt" && [ -s "$NEXT/version.txt" ] || exit 1
if [ -e "$O" ]; then mv -T "$O" "$W/previous" || exit $?; fi
mv -T "$NEXT" "$O" || exit $?
PROMOTED=1
cat "$O/version.txt"
ls -la "$O" | awk 'NR>1 && $9 !~ /^\.+$/ {printf "%s %.0f MB\n", $9, $5/1048576}'
exit 0; }
