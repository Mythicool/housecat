#!/usr/bin/env bash
# Install a verified preview beside the other games. Never replace a release.
{
set -eo pipefail
source "$(dirname "$0")/../env.sh"
cd "$ROOT"
read -r W < build/depot27/latest.txt
[[ "$W" = "$ROOT"/build/depot27/export.* && -d "$W" ]] || exit 1
dest="$ROOT/build/Housecat-Depot"
if [ -n "$1" ]; then
  [[ "$1" =~ ^[A-Za-z0-9_-]+$ ]] || exit 1
  dest="$dest-$1"
fi
if [ -e "$dest" ]; then echo "Already installed at $dest"; exit 1; fi
bash tools/depot/guard.sh
grep -aq '^RESULT ok,' "$W/check.log"
grep -aq '^RESULT ok,' "$W/test/tour.log"
grep -aq '^RESULT ok,' "$W/test/continue.log"
grep -aq 'all gifts return before another visit' "$W/test/continue.log"
(cd "$W/out" && sha256sum -c ../test/tour.sha256)
cmp "$W/game/depot.tscn" game/depot.tscn
diff -qr "$W/game/src/depot" game/src/depot
diff -qr "$W/game/shaders/depot" game/shaders/depot
for test in game/tests/*depot* "$W"/game/tests/*depot*; do
  cmp "$W/game/tests/${test##*/}" "game/tests/${test##*/}"
done
test -s "$W/out/version.txt"
mkdir "$dest"
cp "$W/out/Housecat.exe" "$W/out/version.txt" "$dest/"
(cd "$dest" && sha256sum -c "$W/test/tour.sha256")
echo "$dest/Housecat.exe"
}
