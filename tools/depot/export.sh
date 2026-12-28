#!/usr/bin/env bash
# Build a separate Windows game from a snapshot of the current working game.
# No change to game/project.godot, normal lives or the two other programs.
{
source "$(dirname "$0")/../env.sh" || exit 1
set -eo pipefail
cd "$ROOT"
B="$ROOT/build/depot27"
mkdir -p "$B"
W=$(mktemp -d "$B/export.XXXXXXXX")
mkdir -p "$W/game" "$W/out"
echo "$W" > "$B/latest.txt"
git ls-files --cached --others --exclude-standard -z -- game > "$W/source.list"
tar --null -T "$W/source.list" -cf - | tar -C "$W" -xf -
P="$W/game/project.godot"
test ! -e "$W/game/override.cfg"
test ! -e "$W/game/.godot"
sed -i -e 's#^run/main_scene=.*#run/main_scene="res://depot.tscn"#' -e 's#^config/name=.*#config/name="Housecat The Depot"#' "$P"
grep -qx 'run/main_scene="res://depot.tscn"' "$P"
grep -qx 'config/name="Housecat The Depot"' "$P"
for part in arm belts city den desk first fits home labels movers pool scanner sort sound tube; do
  test -s "$W/game/src/depot/parts/$part.gd"
done
stage() {
  local log="$W/$1.log"
  echo "Depot $1 in $W"
  shift
  timeout -k 3 660 "$GDEXE" --headless --path "$W/game" "$@" > "$log" 2>&1 || { tail -30 "$log"; exit 1; }
  if grep -aqE 'ERROR:|Parse Error|Compile Error|Failed to load script|^RESULT BAD' "$log"; then
    grep -aA1 -E 'ERROR:|Parse Error|Compile Error' "$log" | head -30
    exit 1
  fi
}
stage import --import
stage check -- --auto=t_check --mods=none
grep -a '^RESULT ok' "$W/check.log"
stage export --export-release Windows "$W/out/Housecat.exe"
test -s "$W/out/Housecat.exe"
printf 'Housecat The Depot\nLocal preview built %s from working files at %s\n' "$(date -Iseconds)" "$(git rev-parse --short HEAD)" > "$W/out/version.txt"
echo "Test with bash tools/depot/play.sh. Output $W/out/Housecat.exe"
}
