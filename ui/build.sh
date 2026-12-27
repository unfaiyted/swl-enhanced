#!/bin/sh
# Compiles the controller UI. In game, /reloadui picks up a new build.
cd "$(dirname "$0")" || exit 1; M=../toolchain-as2/x/usr; mkdir -p ../build/ui/SwlPad; O=../build/ui/SwlPad/SwlPadBar.swf
"$M/bin/mtasc" -cp "$M/share/mtasc/std" -cp "$M/share/mtasc/std8" -cp api/flash/src -cp api/secretworldlegends/src -cp . -version 8 -header 800:600:30 -main -swf $O SwlPadBar.as || exit 1
F="$HOME/.local/share/Steam/steamapps/common/Secret World Legends/Data/Gui/Default/Flash"
python3 -I addicons.py "$F" $O || echo "without the game's icons, the UI writes words instead"
python3 -I addfonts.py "$F/gfxfontlib.swf" $O && cp SwlPad/*.xml ../build/ui/SwlPad/ && echo "ui built: $(stat -c %s $O) bytes"
