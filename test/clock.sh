#!/bin/bash
# What a player with a computer that is on for weeks has: after 24.9 days the clock reads as a negative number, after 49.7 days it begins again at 0. Until 0.1.0-pre.11 the real DLLs then found no controller, took over no setting and heard nothing from the UI, and in the launcher there was nothing of ours. See src/due.h
cd "$(dirname "$0")/.."; T=build/test; O=$T/out.txt; LL=$T/swlpad_launcher.log; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
sees() { for i in {1..80}; do grep -qE "$1" "$2" 2>/dev/null && return 0; sleep .1; done; return 1; }; pad() { echo "$1 0 0" > "$T/pad.new"; mv "$T/pad.new" "$T/pad.txt"; }
launcher() { # our part in the stand-in for the launcher: the panel, and Cross on Start
  rm -rf "$T/swlpad" "$O" "$LL" "$T"/shot.*; cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; cp "$T/launcher_standin.dll" "$T/swlpad_launcher.dll"; cp test/test.ini "$T/swlpad.ini"; pad 0
  FAKE_MS=14000 FAKE_PAD=f FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null & H=$!
  sees "first frame" "$O"; ck "$1: our panel is in the launcher" 'grep -q "as expected" $LL && grep -q "our panel is there" $O'; sleep .8; pad 1000; sleep .15; pad 0; wait $H; ck "$1: Cross starts the game" 'grep -q "START THE GAME" $O'; rm -rf "$T/swlpad" "$T/ClientPatcher.exe" "$T/swlpad_launcher.dll" "$T/pad.txt"; }
updater() { # the window of the updater: Circle closes it
  D=$T/clock; rm -rf "$D"; mkdir -p "$D/swlpad"; cp "$T/update_standin.exe" "$D/swlpad/swlpad_update.exe"; cp "$T/xinput1_4.dll" "$D/swlpad/"; echo "0 0 0" > "$D/pad.txt"
  (cd "$D"; export WINEPREFIX="${TESTPFX:-$PWD/../pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="xinput1_4=n;mscoree,mshtml=" FAKE_PAD=f; mkdir -p "$WINEPREFIX"; env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE timeout -k 5 60 ${FAKE_UPTIME:+../../../test/uptime.sh $FAKE_UPTIME} gamescope --backend headless -W 1280 -H 720 -- sh -c 'timeout 20 "$0/wine" swlpad/swlpad_update.exe; echo "ended $?" > ended.txt; "$0/wineserver" -k' "$W" > gamescope.txt 2>&1) & H=$!
  sleep 9; echo "2000 0 0" > "$D/pad.new"; mv "$D/pad.new" "$D/pad.txt"; wait $H; ck "$1: Circle closes the window of the updater" 'grep -q "ended 0" $D/ended.txt'; rm -rf "$D"; }
trap tools/winedone EXIT; cp build/swlpad_core.dll "$T/"
for c in "a fresh start:" "24.9 days, while it runs:2147480" "30 days:2592000" "47 days:4080026" "49.7 days, while it runs:4294963"; do n=${c%:*}; export FAKE_UPTIME=${c##*:}; [ -n "$FAKE_UPTIME" ] || unset FAKE_UPTIME
  # menu.sh: the controller is found, the UI's messages are taken, the settings are written and read again
  ./test/menu.sh > "$T/clock.txt" 2>&1; ck "$n: in the game" 'grep -q "^PASS" $T/clock.txt'; grep FAIL "$T/clock.txt"; launcher "$n"; updater "$n"; done
rm -f "$T/clock.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS clock" || { tail -20 "$LL"; exit 1; }
