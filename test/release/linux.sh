#!/bin/bash
# The Linux installer of a release against an invented game: install, update, remove, and what it must refuse. usage: test/release/linux.sh <unpacked package>
# Microsoft's three DirectX files are there already, so none is fetched: they have test/release/directx.sh. Leaves build/release-test with that game and the finished UI in it, for test/release/windows.ps1 to compare with.
cd "$(dirname "$0")/../.." || exit 1; P=$(cd "$1" && pwd) || exit 1; T=$PWD/build/release-test; rm -rf "$T"; mkdir -p "$T"; bad=0
python3 -I test/release/invent.py "$T/game" || exit 1
ok() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; diff <(echo "$2") <(echo "$3") | head -5; bad=1; fi; }
state() { (cd "$1" && find . -type d | LC_ALL=C sort && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum); }
run() { SWL_DIR="$G" "$P/install.sh" "$@" > "$T/out.txt" 2>&1 < /dev/null; echo $?; }
G="$T/Secret World [Legends] ü"; cp -r "$T/game" "$G"; for n in d3dcompiler_43 d3dx11_43 d3dx9_43; do echo "stands in for Microsoft's" > "$G/$n.dll"; done; before=$(state "$G"); U="$G/Data/Gui/Custom/Flash/SwlPad"

ok "no tool of the developers is in the package" "$(find "$P" | grep -iE "addons/(stage|dev)|/tools/(stage|dev|shoot|ask|looks|tours)")" ""; ok "no picture of tools/dev among ours, names may be in those" "$(grep -rl "only to look at, names may be in it" --include="*.png" docs)" ""; ok "installs" "$(run)" 0; ok "nor in the game" "$(ls -d "$G"/swlpad/addons/{stage,dev} 2>/dev/null)" ""; ok "the core is there" "$(cmp "$P/mod/swlpad_core.dll" "$G/swlpad_core.dll" 2>&1)" ""; ok "the keys are there" "$(grep -c 'SLASH\|F6\|F7\|made by' "$G/Data/Gui/Custom/Hotkeys.xml")" 4
ok "fonts, icons and maps were added" "$(( $(stat -c %s "$U/SwlPadBar.swf") > $(stat -c %s "$P/mod/ui/SwlPad/SwlPadBar.swf") )) $(grep -c '<M ' "$U/maps/maps.xml")" "1 3"
cp -r "$U" "$T/ui"; cp "$G/Data/Gui/Custom/Hotkeys.xml" "$T/"
mkdir -p "$T/ui3"; cp "$P"/mod/ui/SwlPad/* "$T/ui3/"; ok "the program that updates makes the same of it (src/gameparts.h)" "$(build/gameparts_test "$G" "$T/ui3" > /dev/null; echo $?; python3 -I test/release/same.py "$T/ui" "$T/ui3" | cut -d: -f1)" "0
same content"
echo "; mine" >> "$G/swlpad.ini"; echo "; mine" >> "$G/swlpad/addons/status/addon.ini"; echo old > "$G/swlpad_core.dll"; mkdir -p "$G/swlpad/addons/mine" "$G/swlpad/run" "$G/Scripts"; echo x > "$G/swlpad/run/swlpad_12_0.dll"; printf "/setoption SwlPadArgs \"%%1\"\n" > "$G/Scripts/pad"; printf "/option SwlPadArgs \"%%1\"\n" > "$G/Scripts/perf"; echo x > "$G/swlpad/addons/perf/results.csv"; echo x > "$G/swlpad/addons/mine/main.lua"
mkdir -p "$G/swlpad/logs"; echo x > "$G/swlpad/logs/launcher-0.box"; ok "updates" "$(run)" 0; ok "the panel in the launcher gets its chance again" "$(ls "$G/swlpad/logs")" ""; rmdir "$G/swlpad/logs"; ok "settings are kept" "$(tail -qn1 "$G/swlpad.ini" "$G/swlpad/addons/status/addon.ini" | sort -u)" "; mine"; ok "the core is new again" "$(cmp "$P/mod/swlpad_core.dll" "$G/swlpad_core.dll" 2>&1)" ""
touch "$G/swlpad.log" "$G/swlpad_launcher.log"; mkdir -p "$G/swlpad/logs" "$G/swlpad/reports/last/logs"; touch "$G/swlpad/logs/"{0.box,1.log,1.crash.txt} "$G/swlpad/reports/"{made.txt,last/report.txt,last/logs/0.log,swl-report-1.zip}; ok "the part for the launcher is there" "$(cmp "$P/mod/swlpad_launcher.dll" "$G/swlpad_launcher.dll" 2>&1)" ""; ok "removes" "$(run remove)" 0; ok "an addon of the player stays" "$(cat "$G/swlpad/addons/mine/main.lua")" x; ok "the copy of a report goes, a report itself and the logs stay" "$(echo $(ls "$G/swlpad" "$G/swlpad/reports" "$G/swlpad/logs"))" "$G/swlpad: addons logs reports $G/swlpad/logs: 0.box 0.log 1.crash.txt 1.log launcher-0.log $G/swlpad/reports: swl-report-1.zip"; ok "and it says where" "$(grep -cF "did not work: $G/swlpad/logs." "$T/out.txt")" 1; rm -r "$G/swlpad"; ok "nothing else is left" "$(state "$G")" "$before"

ok "installs again" "$(run)" 0; head -c 400000 /dev/zero | tr '\0' a > "$G/swlpad.log"; mkdir -p "$G/swlpad/logs"; for i in {1..14}; do head -c 300000 /dev/zero > "$G/swlpad/logs/$i.log"; touch -d "-$i hours" "$G/swlpad/logs/$i.log"; done; ok "removes" "$(run remove)" 0
ok "a long log is cut, and all are 3 MB at most, the newest" "$(stat -c %s "$G/swlpad/logs/0.log") $(ls "$G/swlpad/logs" | wc -l) $([ -e "$G/swlpad/logs/1.log" ] && echo new) $(ls "$G/swlpad/logs/14.log" 2> /dev/null)" "266247 10 new "; ok "installs again" "$(run)" 0; ok "remove all: the logs, too" "$(run remove all; state "$G")" "0
$before"
ok "installs for the game's own controls" "$(run native)" 0; ok "as the file says" "$(grep -c '^Mode=2' "$G/swlpad.ini")" 1; ok "and nobody is asked" "$(grep '^Setup=' "$G/swlpad.ini")" Setup=0; ok "the keys are there, too" "$(cmp "$T/Hotkeys.xml" "$G/Data/Gui/Custom/Hotkeys.xml" 2>&1)" ""; ok "updates that" "$(run; grep -E '^(Mode|Setup)=' "$G/swlpad.ini")" "0
Mode=2
Setup=0"; ok "removes" "$(run remove)" 0; ok "nothing is left" "$(state "$G")" "$before"
export SWL_MODE=controller; ok "installs for the controller" "$(run)" 0; unset SWL_MODE; ok "as the file says, too" "$(grep -E '^(Mode|Setup)=' "$G/swlpad.ini")" "Mode=0
Setup=0"; ok "removes" "$(run remove)" 0
# a made-up Steam Deck: in a library of its own, with a folder of settings beside it or without
L="$T/deck/steamapps"; mkdir -p "$L/common"; was="$G"; cp -r "$G" "$L/common/Secret World Legends"; G="$L/common/Secret World Legends"; deck() { grep -E '^(DeckGraphics|SmallScreen)=' "$G/swlpad.ini" | sort | tr '\n' ' '; }; C="$L/compatdata/1/pfx/drive_c/users/steamuser/AppData/Local/Funcom/SWL/Prefs"
for d in Jupiter Galileo; do export SWL_PRODUCT=$d; ok "a new Deck, $d" "$(run; deck)" "0
DeckGraphics=2 SmallScreen=1 "; ok "removes" "$(run remove)" 0; done; mkdir -p "$C"; printf '<Root>\n</Root>\n' > "$C/Prefs_3.xml"; files=$(cat "$C/Prefs_3.xml"); ok "the launcher has run, but nobody has played" "$(run; deck)" "0
DeckGraphics=2 SmallScreen=1 "; sed -i 's/^DeckGraphics=2/DeckGraphics=0/' "$G/swlpad.ini"; ok "an update changes none of it" "$(run; deck)" "0
DeckGraphics=0 SmallScreen=1 "; ok "removes" "$(run remove)" 0; mkdir "$C/somebody"; ok "somebody has played: nothing is set" "$(run; deck)" "0"; ok "and no name is said" "$(grep -c somebody "$T/out.txt")" 0; ok "removes" "$(run remove)" 0; rm -r "$C/somebody"
export SWL_PRODUCT="Another computer"; ok "not a Deck" "$(run; deck)" "0"; ok "removes" "$(run remove)" 0; ok "the game's settings are untouched" "$(cat "$C/Prefs_3.xml")" "$files"; unset SWL_PRODUCT; G="$was"
printf '[Settings]\nMode=0\n' > "$G/swlpad.ini"; cp "$G/swlpad.ini" "$T/chosen"; ok "installs over settings from before the question" "$(run native)" 0; ok "which stay to the letter, so nobody is asked" "$(cmp "$T/chosen" "$G/swlpad.ini" 2>&1)" ""; ok "removes" "$(run remove)" 0; ok "nothing is left" "$(state "$G")" "$before"

echo "<Root/>" > "$G/Data/Gui/Custom/Hotkeys.xml"; with=$(state "$G"); ok "installs beside a Hotkeys.xml of somebody else" "$(run)" 0; ok "removes" "$(run remove)" 0; ok "which is untouched" "$(state "$G")" "$with"
echo "another mod" > "$G/faultrep.dll"; with=$(state "$G"); ok "refuses with a loader of somebody else" "$(run)" 1; ok "and changes nothing" "$(state "$G")" "$with"; ok "removing leaves it" "$(run remove; state "$G")" "0
$with"
G="$T/ui"; ok "refuses a folder that is not the game" "$(run)" 1
[ $bad = 0 ] && echo "PASS Linux installer"; exit $bad
