#!/bin/bash
# ./install.sh          install; if the game is running, the new core goes live within a second
# ./install.sh remove   take it all back out
cd "$(dirname "$0")"
G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"
if [ "$1" = remove ]; then rm -f "$G/faultrep.dll" "$G/swlpad_core.dll" "$G/swlpad.ini" "$G/swlpad.log"; rm -f "$G/Data/Gui/Custom/Flash/SwlPad/"{SwlPadBar.swf,Modules.xml,CharPrefs.xml,bar.xml,state.xml}; rmdir "$G/Data/Gui/Custom/Flash/SwlPad" 2>/dev/null; echo "removed. If the ability bar is still hidden, type in game: /setoption ability_bar_visibility true"; exit; fi
put() { cp "$1" "$G/$2.new" && mv "$G/$2.new" "$G/$2"; }
[ -e "$G/swlpad.ini" ] || put src/swlpad.ini swlpad.ini
if [ -f build/ui/SwlPad/SwlPadBar.swf ]; then
  U="Data/Gui/Custom/Flash/SwlPad"; [ -d "$G/$U" ] || echo "new UI mod: restart the game once"; mkdir -p "$G/$U"
  for f in build/ui/SwlPad/*; do n=$(basename "$f"); cmp -s "$f" "$G/$U/$n" || { put "$f" "$U/$n"; echo "ui: $n (type /reloadui)"; }; done
fi
put build/swlpad_core.dll swlpad_core.dll && echo "core installed"
cmp -s build/faultrep.dll "$G/faultrep.dll" || { put build/faultrep.dll faultrep.dll && echo "loader changed: restart the game once"; }
