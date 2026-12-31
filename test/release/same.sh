#!/bin/bash
# The three ways to add the parts of the player's own game (ui/*.py, ui/addgame.cs, src/gameparts.h) against the game installed here; they have to make the same. The invented game is compared in linux.sh and windows.ps1. usage: test/release/same.sh <unpacked package> [PowerShell]       after ./build.sh test
cd "$(dirname "$0")/../.." || exit 1; . ./where.sh; P=$(realpath "$1"); T=$PWD/build/same; rm -rf "$T"; for w in py cpp cs; do mkdir -p "$T/$w"; cp "$P"/mod/ui/SwlPad/*.swf "$T/$w/"; done; trap 'rm -rf "$T"' EXIT
ui/addgame.sh "$G" "$T/py" > /dev/null && build/gameparts_test "$G" "$T/cpp" > /dev/null || { echo "FAIL: one of them did not finish"; exit 1; }
python3 -I test/release/same.py "$T/py" "$T/cpp" || exit 1
[ -z "$2" ] || { A="$PWD/ui/addgame.cs" G="$G" T="$T" "$2" -NoProfile -Command 'Add-Type -Path $env:A -IgnoreWarnings; [SwlPadGame]::AddAll($env:G, "$env:T/cs", "x")' > /dev/null && python3 -I test/release/same.py "$T/py" "$T/cs"; } || { echo FAIL; exit 1; }
echo "PASS same parts${2:+, all three}"
