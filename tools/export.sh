#!/usr/bin/env bash
# Builds build/Housecat/Housecat.exe from the last commit (not from half-finished files), about 40 seconds. usage: tools/export.sh [release|debug]
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh" || exit 1
KIND="${1:-release}"; B="$ROOT/build"; W="$B/.export-windows"; O="$B/Housecat"
case "$KIND" in release|debug) ;; *) echo "usage: tools/export.sh [release|debug]" >&2; exit 2;; esac
take_turn || exit 1
mkdir -p "$B" && echo "*" > "$B/.gdignore" || exit 1
# An exclusive, fresh directory also keeps concurrent writers out of the two build logs.
mkdir "$W" || { echo "cannot start export: check for another export or an interrupted build in $W" >&2; exit 1; }
NEXT="$W/new"; PROMOTED=
cleanup_export() {
  if [ -d "$W/previous" ] && [ -z "$PROMOTED" ]; then
    mv -T "$W/previous" "$O" || { echo "previous build kept in $W/previous" >&2; return 1; }
  fi
  rm -rf -- "$W"
}
trap 'cleanup_export; _give' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
mkdir "$NEXT" || exit 1
REV=$(git -C "$ROOT" rev-parse --verify HEAD) || exit $?
set -o pipefail
git -C "$ROOT" archive "$REV" game | tar -x -C "$W" || exit $?
run_stage() {
  local LOG="$B/$1.log" LABEL=$2 R; shift 2
  timeout -k 2 "$@" > "$LOG" 2>&1; R=$?
  echo "$LABEL: exit $R"
  grep -aE 'ERROR|WARNING|Parse Error|Compile Error|Failed to load script' "$LOG" | sort | uniq -c | cut -c1-200 | head -6
  [ "$R" = 0 ] || return "$R"
  if grep -aqE 'ERROR:|SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script' "$LOG"; then return 1; fi
  return 0
}
run_stage import import 170 "$GDEXE" --headless --path "$W/game" --import || exit $?
run_stage export "export $KIND" 250 "$GDEXE" --headless --path "$W/game" "--export-$KIND" Windows "$NEXT/Housecat.exe" || exit $?
[ -f "$NEXT/Housecat.exe" ] && [ -s "$NEXT/Housecat.exe" ] || { echo "missing or empty Housecat.exe" >&2; exit 1; }
git -C "$ROOT" log -1 --format='built from %h, %ad: %s' --date=format:'%d %b %H:%M' "$REV" > "$NEXT/version.txt" || exit $?
[ -s "$NEXT/version.txt" ] || exit 1
# Swap the complete directory, including any sidecars. The EXIT trap restores the old one on failure.
if [ -e "$O" ]; then mv -T "$O" "$W/previous" || exit $?; fi
mv -T "$NEXT" "$O" || exit $?
PROMOTED=1
cat "$O/version.txt"
ls -la "$O" | awk 'NR>1 && $9 !~ /^\.+$/ {printf "%s %.0f MB\n", $9, $5/1048576}'
exit 0; }
