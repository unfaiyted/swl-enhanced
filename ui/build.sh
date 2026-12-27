#!/bin/sh
# Compiles the controller UI. In game, /reloadui picks up a new build.
cd "$(dirname "$0")" || exit 1; M=../toolchain-as2/x/usr; mkdir -p ../build/ui/SwlPad; O=../build/ui/SwlPad/SwlPadBar.swf; G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"
"$M/bin/mtasc" -cp "$M/share/mtasc/std" -cp "$M/share/mtasc/std8" -cp api/flash/src -cp api/secretworldlegends/src -cp . -version 8 -header 800:600:30 -main -swf $O SwlPadBar.as || exit 1
python3 -I addfonts.py "$G/Data/Gui/Default/Flash/gfxfontlib.swf" $O && python3 -I addmapicons.py "$G/Data/Gui/Default/gfx/WorldmapGUI" $O && cp SwlPad/*.xml ../build/ui/SwlPad/ && python3 -I addmaps.py "$G" ../build/ui/SwlPad/maps && echo "ui built: $(stat -c %s $O) bytes"
