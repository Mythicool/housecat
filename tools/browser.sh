#!/usr/bin/env bash
# build/web in headless Chrome, takes a test place like the others.   TAG=w2 bash tools/browser.sh --args="--auto=t_demo" --time=120 <<< 'await until("RESULT", 100); await stats(); await shot("a")'     all helpers: top of browser.mjs
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh"; export NEED=${NEED:-2200} FIRST=${FIRST-1}; take_turn; cd "$ROOT" && node tools/browser.mjs "$@"
exit; }
