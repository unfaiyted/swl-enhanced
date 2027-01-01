#!/bin/sh
# Runs a command on a computer that seems to have been on for so many seconds, Wine's GetTickCount with it. Nothing else notices. Around Wine only: gamescope refuses to start in there, as root owns nothing in it. usage: test/uptime.sh <seconds> <command ...>
s=$1; shift; up=$(cut -d. -f1 /proc/uptime); exec unshare --user --map-current-user --time --monotonic $((s - up)) --boottime $((s - up)) --fork --kill-child "$@"
