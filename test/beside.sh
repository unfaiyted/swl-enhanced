#!/bin/sh
# beside.sh <wine> <program> <command...>: another program runs in the same Windows while the command does. headless.sh, BESIDE
w=$1; p=$2; shift 2; "$w" "$p" > /dev/null 2>&1 & sleep 1; exec "$@"
