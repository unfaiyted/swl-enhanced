#!/bin/bash
# Step 2 of the UI: adds the fonts, icons, map signs and maps of the player's own game. The result is for this computer only, never to be passed on.
# usage: addgame.sh <game folder> <folder with the .swf files of bare.sh>      also part of a release; addgame.cs does the same on Windows
cd "$(dirname "$0")" || exit 1; F="$1/Data/Gui/Default/Flash"; B="$2/SwlPadBar.swf"
python3 -I addicons.py "$F" "$B" || echo "without the game's icons, the UI writes words instead"
python3 -I addfonts.py "$F/gfxfontlib.swf" "$B" && python3 -I addmapicons.py "$1/Data/Gui/Default/gfx/WorldmapGUI" "$B" && python3 -I addmaps.py "$1" "$2/maps" && python3 -I addfonts.py "$F/gfxfontlib.swf" "$2/SwlPadLogin.swf" && python3 -I addfonts.py "$F/gfxfontlib.swf" "$2/SwlPadSmall.swf" && python3 -I addfonts.py "$F/gfxfontlib.swf" "$2/SwlPadDesk.swf"
