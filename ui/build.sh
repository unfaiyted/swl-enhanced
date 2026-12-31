#!/bin/bash
# Compiles the controller UI and adds what comes from the installed game. In game, /reloadui picks up a new build.
cd "$(dirname "$0")" || exit 1; . ../where.sh; O=../build/ui/SwlPad; mkdir -p $O; O=$(cd $O && pwd)
python3 -I ../tools/statics.py && ./bare.sh "$O" && ./addgame.sh "$G" "$O" && echo "ui built: $(stat -c %s "$O/SwlPadBar.swf"), $(stat -c %s "$O/SwlPadLogin.swf") $(stat -c %s "$O/SwlPadSmall.swf") and $(stat -c %s "$O/SwlPadDesk.swf") bytes"
