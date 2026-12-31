#!/bin/bash
# ./install.sh          install; if the game is running, the new core goes live within a second
# ./install.sh stage    also the developer's stage for taking pictures and for commands from a shell (docs/stage.md); without this word it is left out
# ./install.sh remove   take it all back out
# SWL_MODE=native       at the first installation: the game's own controls, without the question in the game; controller: the controller, without it (docs/native.md)
# SWL_BUILD=<folder>    take the files from there instead of build/ (the installer of a release does that)
cd "$(dirname "$0")"
. ./where.sh; B="${SWL_BUILD:-build}"; A="$B/addons"; [ -d "$A" ] || A=addons
other() { [ -e "$G/faultrep.dll" ] && ! grep -q swlpad_core.dll "$G/faultrep.dll"; }   # another mod can have a loader of that name
if [ "$1" = remove ]; then bash ./keys.sh remove; other || rm -f "$G/faultrep.dll" "$G/faultrep.dll.new"; rm -f "$G/swlpad_core.dll" "$G/swlpad_launcher.dll" "$G/swlpad_launcher.dll.new" "$G/swlpad.version" "$G/swlpad.ini" "$G/swlpad/"{update.txt,started.txt,update.log,swlpad_update.exe,swlpad_update.exe.new,swlpad_update.old}; rm -rf "$G/swlpad/updating"; rm -f "$G/swlpad.log" "$G/swlpad_launcher.log"; rm -f "$G/Data/Gui/Custom/Flash/SwlPad/"{SwlPadBar.swf,SwlPadLogin.swf,SwlPadSmall.swf,SwlPadDesk.swf,Modules.xml,Modules.bxml,CharPrefs.xml,CharPrefs.bxml,bar.xml,state.xml,say.xml,chat.xml,chatall.xml,typed.xml,wells.xml,marks.xml,addon.xml}{,.new}; rm -rf "$G/Data/Gui/Custom/Flash/SwlPad/maps" "$G/Data/Gui/Custom/Flash/SwlPad/maps.new"; rmdir "$G/Data/Gui/Custom/Flash/SwlPad" 2>/dev/null; for a in "$A"/*/; do n=$(basename "$a"); rm -f "$G/swlpad/addons/$n/"{addon.dll,swlpad_shaders.exe,shaders.bin,missed.txt,variants.bin,main.lua,addon.ini,options.ini,cards.ini,saved.ini,addon.ini.bak,starting,watch.log,watch.old.log,before.txt,marks.bin,results.csv,results.txt,{perf,spikes,frames,memory}.csv,{perf,spikes,frames,memory}.old.csv}; [ "$n" != stage ] || { rm -f "$G/swlpad/addons/stage/"{do.txt,do.new,done.txt,done.txt.new,card.txt,card.new,shots/*.bmp}; rmdir "$G/swlpad/addons/stage/shots" 2>/dev/null; }; rmdir "$G/swlpad/addons/$n" 2>/dev/null; done; rm -f "$G/swlpad/run/"swlpad_*.dll; grep -lsF "/setoption SwlPadArgs " "$G/Scripts/"* | while IFS= read -r f; do rm -f "$f"; done; rmdir "$G/Scripts" "$G/swlpad/run" "$G/swlpad/addons" "$G/swlpad" 2>/dev/null; echo "removed. If the ability bar is still hidden, type in game: /setoption ability_bar_visibility true"; exit; fi
other && { echo "in the game's folder is a faultrep.dll of another mod, and only one can be there. Nothing was changed."; exit 1; }
put() { cp "$1" "$G/$2.new" && mv "$G/$2.new" "$G/$2" || { echo "could not write $2"; exit 1; }; }
if [ ! -e "$G/swlpad.ini" ]; then T=$(mktemp); case "$SWL_MODE" in native) sed 's/^Setup=1/Setup=0/' "$B/swlpad.ini";; controller) sed 's/^Setup=1/Setup=0/; s/^Mode=2/Mode=0/' "$B/swlpad.ini";; *) cat "$B/swlpad.ini";; esac > "$T"; put "$T" swlpad.ini; rm -f "$T"; fi   # only the first time; docs/native.md
if [ -f "$B"/ui/SwlPad/SwlPadBar.swf ]; then
  U="Data/Gui/Custom/Flash/SwlPad"; cmp -s "$B"/ui/SwlPad/Modules.xml "$G/$U/Modules.xml" || echo "new part of the UI: restart the game once"; mkdir -p "$G/$U"
  for f in "$B"/ui/SwlPad/*; do [ -f "$f" ] || continue; n=$(basename "$f"); cmp -s "$f" "$G/$U/$n" || { put "$f" "$U/$n"; echo "ui: $n (type /reloadui)"; }; done
  M="$B"/ui/SwlPad/maps; if [ -f "$M/stamp" ] && ! cmp -s "$M/stamp" "$G/$U/maps/stamp"; then rm -rf "$G/$U/maps.new"; cp -r "$M" "$G/$U/maps.new" && rm -rf "$G/$U/maps" && mv "$G/$U/maps.new" "$G/$U/maps" && echo "ui: maps"; fi # pictures from this computer's own game files
fi
for a in "$B"/addons/*/; do n=$(basename "$a"); [ "$n" != stage ] || [ "$1" = stage ] || [ -e "$G/swlpad/addons/stage/addon.dll" ] || continue; D="swlpad/addons/$n"; mkdir -p "$G/$D"; [ -e "$G/$D/addon.ini" ] || put "$a/addon.ini" "$D/addon.ini"; for f in options.ini cards.ini; do [ ! -e "$a/$f" ] || cmp -s "$a/$f" "$G/$D/$f" || put "$a/$f" "$D/$f"; done; for f in "$a"/addon.dll "$a"/*.exe "$a"/*.lua; do [ -e "$f" ] || continue; cmp -s "$f" "$G/$D/${f##*/}" || { put "$f" "$D/${f##*/}"; echo "addon: $n"; }; done; done
bash ./keys.sh   # also with the game's own controls: they take no key away, and a later change to the controller then needs no restart
put "$B/swlpad_core.dll" swlpad_core.dll && echo "core installed"
cmp -s "$B/swlpad_launcher.dll" "$G/swlpad_launcher.dll" || { put "$B/swlpad_launcher.dll" swlpad_launcher.dll && echo "the part for Funcom's launcher: from its next start"; }
[ ! -f "$B/swlpad_update.exe" ] || cmp -s "$B/swlpad_update.exe" "$G/swlpad/swlpad_update.exe" || put "$B/swlpad_update.exe" swlpad/swlpad_update.exe   # "Update now" in the launcher starts it
rm -rf "$G/swlpad/updating"   # of an update that was stopped half way: all of it is new now
cmp -s "$B/faultrep.dll" "$G/faultrep.dll" || { put "$B/faultrep.dll" faultrep.dll && echo "loader changed: restart the game once"; }
if [ -f "$B/swlpad.version" ]; then put "$B/swlpad.version" swlpad.version; else rm -f "$G/swlpad.version"; fi   # the last: whoever stops this before has not installed the new version
