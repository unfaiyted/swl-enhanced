#!/bin/sh
# beside.sh <wine> <program> <command...>: another program runs in the same Windows while the command does: fakeprogram.exe under another name, which notes in said.txt that it is there and ends after 4 s. headless.sh, BESIDE
w=$1; p=$2; shift 2; rm -f said.txt; "$w" "$p" > /dev/null 2>&1 & i=0; while [ ! -s said.txt ] && [ $i -lt 100 ]; do sleep .05; i=$((i+1)); done; exec "$@"
