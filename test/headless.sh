#!/bin/sh
# End-to-end test on an invisible gamescope display: never touches the desktop's focus or cursor.
cd "$(dirname "$0")/../build/test" || exit 1; trap "\"$PWD/../../tools/winedone\"" EXIT
W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files"
export WINEPREFIX="${TESTPFX:-$PWD/pfx}" WINEDEBUG=-all DXVK_LOG_LEVEL=none WINEDLLOVERRIDES="d3d11,dxgi,xinput1_4=n;mscoree,mshtml="
for f in d3d11 dxgi; do [ -f $f.dll ] || cp "$W/lib/wine/dxvk/i386-windows/$f.dll" . || exit 1; done # DXVK, as the real game gets it
mkdir -p "$WINEPREFIX"; rm -f swlpad.log out.txt xcursor.txt
env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE FAKE_MS=${FAKE_MS:-7500} nice -n 2 timeout -k 5 ${FAKE_MAX:-40} gamescope --backend headless -W 640 -H 360 -- sh -c 'if [ -n "$FAKE_LOOK" ]; then python3 -I ../../test/xcursor.py > xcursor.txt 2>&1 & fi; ${FAKE_UPTIME:+../../test/uptime.sh $FAKE_UPTIME} ${BESIDE:+../../test/beside.sh "$0/wine" $BESIDE} $TOGETHER "$0/wine" ${FAKE_EXE:-fakegame.exe} >out.txt 2>&1; "$0/wineserver" -k; [ -z "$FAKE_LOOK" ] || kill $!' "$W/bin" >gamescope.txt 2>&1
want="key BC ext0,key 65 ext0,xbutton 1,key 21 ext1,wheel 120,wheel 120,key C0 ext0,key 1B ext0,key 4D ext0,wheel -120"
got=$(grep -E '^(key|xbutton|wheel|UP)' out.txt | tr -d '\r' | awk '!(/-120/ && $0 == was) { print } { was = $0 }' | paste -sd,)
grep frames out.txt; [ "$(grep -c "this client is not as expected" swlpad.log)" = 8 ] || { echo "FAIL free camera, the dodge, kept targets, loot, the guard for inventories, the parked orders, the clean-up, the memory and the end of the game must leave another program alone"; exit 1; }
if [ "$got" = "$want" ]; then echo "PASS input sequence"; else echo "FAIL got: $got"; exit 1; fi
