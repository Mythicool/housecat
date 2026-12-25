#!/usr/bin/env bash
# Commits only these paths, through an index of its own. Several sessions share this folder: what others have staged or half written never goes along.
# usage: bash tools/ci.sh "what is new, in one sentence" path [path ...]        paths from the project folder, a folder takes everything in it
{ cd "$(dirname "$0")/.." || exit 1
m="$1"; shift; [ -n "$m" ] && [ $# -gt 0 ] || { sed -n 2,3p "$0"; exit 2; }
for p in "$@"; do [ -e "$p" ] || git ls-files --error-unmatch -- "$p" > /dev/null 2>&1 || { echo "no such file: $p"; exit 1; }; done
export GIT_INDEX_FILE="$PWD/.git/index_ci_$$"; trap 'rm -f "$GIT_INDEX_FILE"' EXIT
for try in 1 2 3 4 5; do          # somebody else may commit at the same moment
  git read-tree HEAD && git add -A -- "$@" || exit 1
  git diff --cached --quiet && { echo "nothing new in these files"; exit 0; }
  [ "$try" = 1 ] && git diff --cached --stat | tail -8
  if git commit -q -m "$m" -m "Co-Authored-By: ${BY:-Claude Opus 5.6 <noreply@anthropic.com>}"; then
    git log --oneline -1; F="$GIT_INDEX_FILE"; unset GIT_INDEX_FILE; rm -f "$F"; git reset -q -- "$@"; exit 0; fi
  read -rt 3 < <(:) ; sleep 3
done
echo "not committed"; exit 1; }
