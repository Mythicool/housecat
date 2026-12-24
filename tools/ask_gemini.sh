#!/usr/bin/env bash
# Asks Gemini about pictures, sounds or files, in a throwaway folder that holds only copies. It costs no Claude allowance.
# usage: tools/ask_gemini.sh "<question that names the files>" <file> [file ...]        MODEL=gemini-4-neon-high for hard questions
source "$(dirname "$0")/env.sh"; Q="$1"; shift; T="$(mktemp -d)"; for f in "$@"; do cp "$f" "$T/"; done
cd "$T" && timeout ${LIMIT:-400} ~/.local/bin/agy.exe -p "$Q
Only look at the files in this folder, with your tool for reading files. Never run a terminal command, no shell, no git, no python: one refused command ends your work without an answer. Do not change or create files. Answer in plain text, most important point first." --model ${MODEL:-gemini-4-neon-medium} --mode accept-edits --sandbox --print-timeout 6m 2>&1 | head -${LINES_MAX:-120}; cd /; rm -rf "$T"
