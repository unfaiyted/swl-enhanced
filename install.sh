#!/bin/bash
# ./install.sh          install; if the game is running, the new core goes live within a second
# ./install.sh stage    also the developer's stage for taking pictures (docs/stage.md); without this word it is left out
# ./install.sh remove   take it all back out
cd "$(dirname "$0")"
G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"
if [ "$1" = remove ]; then ./keys.sh remove; rm -f "$G/faultrep.dll" "$G/swlpad_core.dll" "$G/swlpad.ini" "$G/swlpad.log"; rm -f "$G/Data/Gui/Custom/Flash/SwlPad/"{SwlPadBar.swf,SwlPadLogin.swf,Modules.xml,Modules.bxml,CharPrefs.xml,CharPrefs.bxml,bar.xml,state.xml,say.xml,chat.xml,chatall.xml,typed.xml}; rm -rf "$G/Data/Gui/Custom/Flash/SwlPad/maps"; rmdir "$G/Data/Gui/Custom/Flash/SwlPad" 2>/dev/null; for a in addons/*/; do n=$(basename "$a"); rm -f "$G/swlpad/addons/$n/"{addon.dll,main.lua,addon.ini,options.ini,saved.ini,starting,watch.log,watch.old.log}; [ "$n" != stage ] || { rm -f "$G/swlpad/addons/stage/"{do.txt,do.new,done.txt,done.txt.new,shots/*.bmp}; rmdir "$G/swlpad/addons/stage/shots" 2>/dev/null; }; rmdir "$G/swlpad/addons/$n" 2>/dev/null; done; rmdir "$G/swlpad/addons" "$G/swlpad" 2>/dev/null; echo "removed. If the ability bar is still hidden, type in game: /setoption ability_bar_visibility true"; exit; fi
put() { cp "$1" "$G/$2.new" && mv "$G/$2.new" "$G/$2"; }
[ -e "$G/swlpad.ini" ] || put src/swlpad.ini swlpad.ini
if [ -f build/ui/SwlPad/SwlPadBar.swf ]; then
  U="Data/Gui/Custom/Flash/SwlPad"; cmp -s build/ui/SwlPad/Modules.xml "$G/$U/Modules.xml" || echo "new part of the UI: restart the game once"; mkdir -p "$G/$U"
  for f in build/ui/SwlPad/*; do [ -f "$f" ] || continue; n=$(basename "$f"); cmp -s "$f" "$G/$U/$n" || { put "$f" "$U/$n"; echo "ui: $n (type /reloadui)"; }; done
  M=build/ui/SwlPad/maps; if [ -f $M/stamp ] && ! cmp -s $M/stamp "$G/$U/maps/stamp"; then rm -rf "$G/$U/maps.new"; cp -r $M "$G/$U/maps.new" && rm -rf "$G/$U/maps" && mv "$G/$U/maps.new" "$G/$U/maps" && echo "ui: maps"; fi # pictures from this computer's own game files
fi
for a in build/addons/*/; do n=$(basename "$a"); [ "$n" != stage ] || [ "$1" = stage ] || [ -e "$G/swlpad/addons/stage/addon.dll" ] || continue; D="swlpad/addons/$n"; mkdir -p "$G/$D"; [ -e "$G/$D/addon.ini" ] || put "$a/addon.ini" "$D/addon.ini"; [ ! -e "$a/options.ini" ] || cmp -s "$a/options.ini" "$G/$D/options.ini" || put "$a/options.ini" "$D/options.ini"; for f in "$a"/addon.dll "$a"/*.lua; do [ -e "$f" ] || continue; cmp -s "$f" "$G/$D/${f##*/}" || { put "$f" "$D/${f##*/}"; echo "addon: $n"; }; done; done
./keys.sh
put build/swlpad_core.dll swlpad_core.dll && echo "core installed"
cmp -s build/faultrep.dll "$G/faultrep.dll" || { put build/faultrep.dll faultrep.dll && echo "loader changed: restart the game once"; }
