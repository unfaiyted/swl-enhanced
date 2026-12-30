#!/bin/bash
# The controller in the launcher's own Flash, offline in an invisible browser: src/launch.h drives the installed Patcher.swf, which is copied to build/ for it and never kept in here.
cd "$(dirname "$0")/.."; G=$(. ./where.sh 2> /dev/null; echo "$G"); D=$PWD/build/launch; S="$G/Data/Gui/Default/Flash/Patcher.swf"; [ -f "$S" ] || { echo "PASS launcherui (left out: the game is not installed here)"; exit 0; }
mkdir -p "$D"; cp "$S" "$D/Patcher.swf"; M=toolchain-as2/x/usr; ui/compile.sh "$M" "$D/stand.swf" -cp $M/share/mtasc/std -cp $M/share/mtasc/std8 -cp test/launch -version 8 -header 792:692:36 -main test/launch/Stand.as && clang++ -std=c++17 -O1 -Wall -o "$D/brain" test/launch/brain.cpp && timeout 280 node test/launch/scene.mjs "$D" "$PWD/toolchain/ruffle"
