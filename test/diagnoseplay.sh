#!/bin/bash
# tools/diagnose with what players had, played with the real DLLs in the stand-ins, each time up to the report the real program makes of it: the launcher that stands still, whose buttons are never found, whose clicks land beside; clicks that find nobody; a long loading screen; no controller, one that Steam holds, two; and the published versions before the repair of the clock, 47 days after Windows was started. Crashes and bad starts: test/diagnose.sh. What no stand-in can play: docs/logging.md. About 8 minutes, most of it games that have to last.
# usage: test/diagnoseplay.sh [launcher|clicks|loading|pads|old ...]      OLDS="<zip of pre.10 or pre.11> ...": for old; else build/keep/pre1[01]/*.zip. PWSH: PowerShell 7, then the old version's own script collects, as with a player
cd "$(dirname "$0")/.."; T=build/test; L=$T/swlpad.log; LL=$T/swlpad_launcher.log; bad=0; q=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; trap 'clean; tools/winedone' EXIT; OLDS=${OLDS:-$(command ls build/keep/pre1[01]/*.zip 2> /dev/null)}; PWSH=${PWSH:-$(command -v pwsh || command ls build/keep/pwsh/x/pwsh 2> /dev/null)}
clean() { rm -rf "$T/swlpad" "$T/Data" "$T/Scripts" "$T/ClientPatcher.exe" "$T/SecretWorldLegendsDX11.exe" "$T/swlpad_launcher.dll" "$T"/swlpad*.log "$T/ClientLog.txt" "$T/pad.txt" "$T/mouse.txt"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; cp test/test.ini "$T/swlpad.ini"; }
fresh() { clean; rm -f "$T/out.txt"; mkdir -p "$T/swlpad/addons" "$T/Data/Gui/Custom/Flash/SwlPad" "$T/Scripts"; cp build/swlpad_update.exe "$T/swlpad/"; cp build/swlpad_launcher.dll "$T/"; : > "$T/ClientLog.txt"; echo "0 0 0" > "$T/pad.txt"; }
say() { printf '[2027-01-01 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
sees() { for i in {1..300}; do grep -qE -- "$1" "$2" 2> /dev/null && return 0; kill -0 $H 2> /dev/null || return 1; sleep .1; done; return 1; }
run() { local ms=$1; shift; env FAKE_QUIT=1 FAKE_MS=$ms FAKE_MAX=$((ms / 1000 + 40)) "$@" ./test/headless.sh > /dev/null & H=$!; }
# The stand-in is no client the mod knows and says so, which is right (SWL-701); here that is not the question, so those lines go
read_() { python3 -I tools/diagnose "$1" > "$T/said.txt" 2>&1; C=$(sed -n 's/^LIKELY CAUSE: //p' "$T/said.txt"); }
unknown0() { python3 -I -c 'import struct, sys; p = sys.argv[1]; b = bytearray(open(p, "rb").read()); w, = struct.unpack_from("<I", b, 188); struct.pack_into("<I", b, 188, w & ~256); c = [x for x in struct.unpack_from("<16H", b, 192) if x != 701]; struct.pack_into("<16H", b, 192, *c, *[0] * (16 - len(c))); open(p, "wb").write(b)' "$T/swlpad/logs/0.box" 2> /dev/null; sed -i "/code SWL-701: /d" "$L" 2> /dev/null; } # and out of the box
ask() { sed -i '/this client is not as expected/d' "$L" 2> /dev/null; unknown0; (cd "$T" && env -u DISPLAY -u WAYLAND_DISPLAY WINEPREFIX="${TESTPFX:-$PWD/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" timeout -k 2 60 "$W/wine" swlpad/swlpad_update.exe report collect > /dev/null 2>&1); Z=$(command ls -t "$T"/swlpad/reports/*.zip 2> /dev/null | head -1); read_ "$Z"; }
case_() { ck "$1: $C" '[[ "$C" == *"'"$2"'"* ]]'; local r=$?; [ -z "$3" ] || ck "  and it says: $3" 'grep -qE -- "'"$3"'" "$T/said.txt"'; [ $bad = 0 ] || [ -n "$shown" ] || { shown=1; cat "$T/said.txt"; tail -25 "$L" "$LL" 2> /dev/null; }; }
patcher() { fresh; cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; cp "$T/launcher_standin.dll" "$T/swlpad_launcher.dll"; run "$1" FAKE_PAD=f FAKE_EXE=ClientPatcher.exe "${@:2}"; }
game() { fresh; sed -i 's/^FrontEnd=.*/FrontEnd=1/' "$T/swlpad.ini"; [ -z "$perf" ] || { mkdir -p "$T/swlpad/addons/perf"; cp build/addons/perf/* "$T/swlpad/addons/perf/"; printf '\n[Addons]\nperf=1\n' >> "$T/swlpad.ini"; }; cp "$T/fakegame.exe" "$T/SecretWorldLegendsDX11.exe"; run "$1" FAKE_EXE=SecretWorldLegendsDX11.exe "${@:2}"; sees "core: started" "$L"; sleep 2; say "front 1 1"; sleep 1; say "front 2 0"; sees "in the world" "$L"; }

launcher() {
  patcher 26000 FAKE_STAND=6000; wait $H; ask; case_ "1 the launcher stands still" SWL-103 "after [0-9]+ s: [0-9]+ pictures, the last 1[0-9]{4} ms ago"
  patcher 24000 FAKE_WRONG=empty; wait $H; ask; case_ "1 its buttons are never found" "never found the launcher's own buttons" "no button was found"
  patcher 12000 FAKE_ASIDE=29 FAKE_MAP="1 0 1.025 0"; sees "our panel is there" "$T/out.txt"; sleep 1; for m in "move 400 655" "down 400 655" "up 400 655"; do echo "$m" > "$T/mouse.new"; mv "$T/mouse.new" "$T/mouse.txt"; sleep .2; done; wait $H; ask; case_ "3 a click lands beside the pointer" SWL-104 "-29 up or down"
}
clicks() { # every click of test/classicmouse.sh, in a client whose list of things is empty
  fresh; sed -i 's/^\[Settings\]/[Settings]\nMode=1\nHotbarTrial=1/' "$T/swlpad.ini"; printf '\n[Style1]\nClassicMouse=1\n' >> "$T/swlpad.ini"; cp "$T/fakeclassic.exe" "$T/SecretWorldLegendsDX11.exe"; run 27500 FAKE_EXE=SecretWorldLegendsDX11.exe FAKE_PAD=front FAKE_DO=classic "$@"
  while kill -0 $H 2> /dev/null; do q=$((q+1)); say "front $q 0" "chatfocus $q 0"; sleep .15; done; wait $H; ask; }
loading() {
  perf=1; game 50000 FAKE_DO=perf FAKE_PAD=front; perf=; sees "chat command /perf" "$L"; say "data 5 zoneid=3030" "data 6 zone=Kingsmouth Town"; sleep 2; say "front 3 3"; sleep 24; say "front 4 0"; sees "loading 1, computer" "$L"; wait $H; grep -h "loading 1: " "$L"; ask; case_ "5 a loading screen of 24 s, in which nothing is read or downloaded" "no single part of it explains why" "loading 1: change of zone to 3030"
}
pads() {
  game 66000 FAKE_PAD=none; wait $H; ask; case_ "7 no controller" SWL-301 "none was seen"
  game 130000 FAKE_PAD=front; say "data 5 zoneid=3030"; wait $H; ask; case_ "7 a controller that Steam keeps for itself: it is there, and nothing comes from it" SWL-303 "no line about any use of it"
  game 76000 FAKE_PAD=front; wait $H; ask; case_ "an interface that never answers, only the login did" SWL-401 "code SWL-401: "
  game 20000 FAKE_PAD=front FAKE_PADS=2; wait $H; ask; case_ "7 two controllers" SWL-302 "controller 1 is there, too, and not used"
}
old() { # the DLLs as they were published, never changed
  [ -n "$OLDS" ] || { echo "left out: the published versions, as OLDS names none"; return; }
  for z in ${OLDS//$'\n'/ }; do local d=$PWD/$T/old n days; rm -rf "$d"; mkdir -p "$d"; python3 -I -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$z" "$d"; n=$(command ls "$d"); d=$d/$n
    for days in 2 47; do
      fresh; cp "$d"/mod/{faultrep,swlpad_core,swlpad_launcher}.dll "$T/"; cp "$d/mod/swlpad_update.exe" "$T/swlpad/"; cp "$T/fakegame.exe" "$T/SecretWorldLegendsDX11.exe"; cp "$d/VERSION" "$T/swlpad/VERSION" 2> /dev/null
      run 20000 FAKE_EXE=SecretWorldLegendsDX11.exe FAKE_PAD=front FAKE_UPTIME=$((days * 86400 + 6000)); sleep 9; for b in 1000 0 2000 0 20 30 0; do echo "$b 0 0" > "$T/pad.new"; mv "$T/pad.new" "$T/pad.txt"; sleep .4; done; wait $H
      grep -c "controller 0 connected" "$L" > "$T/found.txt"; ck "7 $n, $days days: the controller is $([ $days = 2 ] && echo found || echo "never found, as players had it")" '[ "$(cat $T/found.txt)" = '$([ $days = 2 ] && echo 1 || echo 0)' ]'; command ls "$T/swlpad/run" 2> /dev/null | tail -3
      [ -x "$PWSH" ] || { echo "left out: its report, as there is no PowerShell 7"; continue; }; local h=$PWD/$T/oldhome; rm -rf "$h"; mkdir -p "$h/Desktop" "$h/tmp"; HOME=$h XDG_DESKTOP_DIR=$h/Desktop TMPDIR=$h/tmp POWERSHELL_TELEMETRY_OPTOUT=1 "$PWSH" -NoProfile -File "$d/install.ps1" -Logs -Quiet -Game "$PWD/$T" > "$T/oldlogs.txt" 2>&1; Z=$(command ls "$h"/Desktop/*.zip "$h"/tmp/*.zip 2> /dev/null | head -1)
      read_ "$Z"; if [ $days = 47 ]; then case_ "  the old report" SWL-105 "47\.[01] days"; else ck "  the old report: $C" '[[ "$C" != *SWL-105* ]]'; fi
    done; done; rm -rf "$T/old" "$T/oldhome"
}
clicks_() { clicks FAKE_EMPTY=1; case_ "4 clicks that find nobody" "Clicks in the world find nobody" "clicks found nobody"; clicks; ck "4 clicks that find somebody: $C" '[[ "$C" != *"find nobody"* ]]'; }
for c in ${@:-launcher clicks loading pads old}; do [ $c = clicks ] && c=clicks_; $c; done; [ $bad = 0 ] && echo "PASS what players had, played: the cause is found by itself"; exit $bad
