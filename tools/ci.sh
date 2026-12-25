#!/usr/bin/env bash
# Commits only these paths, through an index of its own. Several sessions share this folder: what others have staged or half written never goes along.
# usage: bash tools/ci.sh "what is new, in one sentence" path [path ...]        paths from the project folder, a folder takes everything in it
# The branch moves only when it still stands where this commit began (update-ref with the old value). Before 13:20 on 25 December two commits in the same second could undo each other.
{ cd "$(dirname "$0")/.." || exit 1
m="$1"; shift; [ -n "$m" ] && [ $# -gt 0 ] || { sed -n 2,3p "$0"; exit 2; }
for p in "$@"; do [ -e "$p" ] || git ls-files --error-unmatch -- "$p" > /dev/null 2>&1 || { echo "no such file: $p"; exit 1; }; done
OWN="$PWD/.git/index_ci_$$"; trap 'rm -f "$OWN" "$OWN.lock"' EXIT; REF=$(git symbolic-ref HEAD) || exit 1
for try in {1..40}; do
  base=$(git rev-parse HEAD) && GIT_INDEX_FILE="$OWN" git read-tree "$base" && GIT_INDEX_FILE="$OWN" git add -A -- "$@" || exit 1
  tree=$(GIT_INDEX_FILE="$OWN" git write-tree) || exit 1
  [ "$tree" = "$(git rev-parse "$base^{tree}")" ] && { echo "nothing new in these files"; exit 0; }
  new=$(printf '%s\n\nCo-Authored-By: %s\n' "$m" "${BY:-Claude Opus 5.6 <noreply@anthropic.com>}" | git commit-tree "$tree" -p "$base") || exit 1
  if git update-ref -m "ci.sh: $m" "$REF" "$new" "$base" 2>/dev/null; then
    git diff --stat "$base" "$new" | tail -8; git log --oneline -1 "$new"; for k in {1..20}; do git reset -q -- "$@" 2>/dev/null && break; sleep 0.3; done; exit 0; fi          # the common index has to learn it too, or the next plain commit of somebody takes it back
  sleep "0.$((RANDOM % 9 + 1))"          # somebody else was faster: once more from their commit on
done
echo "not committed"; exit 1; }
