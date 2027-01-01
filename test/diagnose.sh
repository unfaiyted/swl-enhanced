#!/bin/bash
# tools/diagnose with reports that the real program made (swlpad_update.exe report collect, as install.ps1 -Logs starts it) after starts that really went wrong: our loader in the program of test/crashgame.cpp and our part in the stand-in for the launcher. Each time the right cause, without anybody reading a log. More cases with made-up files: test/diagnose.py.
cd "$(dirname "$0")/.."; D=$PWD/build/test/diagnose; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"; trap '"$W/wineserver" -k 2>/dev/null; tools/winedone' EXIT
quiet() { (cd "$D" && env -u DISPLAY -u WAYLAND_DISPLAY nice -n 2 timeout -k 2 40 "$W/wine" "$@" > out.txt 2>/dev/null); }
fresh() { rm -rf "$D"; mkdir -p "$D/swlpad"; cp build/faultrep.dll build/swlpad_core.dll build/swlpad_launcher.dll "$D/"; cp build/swlpad_update.exe "$D/swlpad/"; cp build/test/crashgame.exe "$D/SecretWorldLegendsDX11.exe"; cp build/test/xinput1_4.dll "$D/RTSSHooks.dll"; printf '[Settings]\nMode=2\n' > "$D/swlpad.ini"; }
play() { for h in "$@"; do quiet SecretWorldLegendsDX11.exe "$h"; cat "$D/out.txt" >> "$D/all.txt"; done; }
ask() { local t0=$(date +%s%N); quiet swlpad/swlpad_update.exe report collect; r=$?; MS=$((($(date +%s%N) - t0) / 1000000)); Z=$(command ls -t "$D"/swlpad/reports/*.zip 2> /dev/null | head -1); python3 -I tools/diagnose "$Z" > "$D/said.txt" 2>&1; C=$(sed -n 's/^LIKELY CAUSE: //p' "$D/said.txt"); P=$(tr -d '\r' < "$D/swlpad/reports/made.txt" | tail -n +6); mv "$Z" "$PWD/build/test/diagnose.zip"; }
case_() { ck "$1: $C" '[ $r = 0 ] && [[ "$C" == "'"$2"'"* ]]'; [ -z "$3" ] || ck "  and it says: $3" 'grep -qE "'"$3"'" "$D/said.txt"'; [ $bad = 0 ] || [ -n "$shown" ] || { shown=1; cat "$D/said.txt"; }; echo "     the player reads: $(head -4 <<< "$P" | paste -sd' ')"; }
fresh; play well; sed -i "/this client is not as expected/d" "$D/swlpad.log"; ask; case_ "a healthy start" "nothing unusual"; echo "     the report took $MS ms"; ck "  and the player reads of no fault" '! grep -qi "crash\|SWL-" <<< "$P"'
fresh; play fine fine fine; ask; case_ "it closes itself at each start" SWL-203 "last 3 starts of the game ended badly"
fresh; play well starts-switch; ask; case_ "ended in a switch of Perf" SWL-201 "switch of Perf Instance.*never ended"
fresh; play null; ask; case_ "a crash in the game" "The game crashed in a place" "at SecretWorldLegendsDX11.exe\+"
fresh; play stood; ask; case_ "it stood still for ten seconds" "The game stood still" "10.2 s without a picture"
fresh; play well; printf '[2027-01-01 19:42:00Z #1] [ID:0] INFO: NetworkClient - Connecting to the Universe Manager at 192.0.2.1\r\n[2027-01-01 19:42:21Z #1] [ID:0] ERROR: NetworkClient - Failed to connect to 192.0.2.1\r\n' > "$D/ClientLog.txt"; ask; case_ "the servers cannot be reached" SWL-501 "cannot be reached"; ck "  without the address" '! grep -q "192\.0\." "$D/said.txt"'
fresh; play guest; ask; case_ "an overlay in the game, and all is well" SWL-701 "RTSSHooks.dll; [0-9]+ other"; grep "one look" "$D/all.txt"
fresh; rm "$D/swlpad_core.dll"; play well; ask; case_ "a file was taken away" SWL-204 "swlpad_core.dll"
# The program is a stand-in, so the core says rightly that it is no client it knows (SWL-701); where nothing else is wrong those lines are taken out of the log.
# the launcher, in the folder where its stand-in lives
T=build/test; was=$D; start() { rm -rf "$T/swlpad" "$T"/swlpad*.log "$T/swlpad_launcher.dll" "$T/out.txt" "$T/mouse.txt"; mkdir -p "$T/swlpad"; cp test/test.ini "$T/swlpad.ini"; cp build/faultrep.dll build/swlpad_core.dll "$T/"; cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; cp "$1" "$T/swlpad_launcher.dll"; cp build/swlpad_update.exe "$T/swlpad/"; echo "0 0 0" > "$T/pad.txt"; FAKE_MS=${ms:-7000} FAKE_PAD=f FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null; D=$PWD/$T; ask; D=$was; cp "$PWD/$T/said.txt" "$D/"; }
start "$T/launcher_standin.dll"; case_ "the launcher, healthy" "nothing unusual" "closed normally"
start "$T/xinput1_4.dll"; case_ "the launcher, our part is broken" SWL-101
FAKE_WRONG=place ms=9000 start "$T/launcher_standin.dll"; case_ "another launcher" SWL-102
rm -rf "$T/swlpad" "$T/ClientPatcher.exe" "$T/swlpad_launcher.dll" "$T"/swlpad*.log; [ $bad = 0 ] && echo "PASS the cause is found by itself"; exit $bad
