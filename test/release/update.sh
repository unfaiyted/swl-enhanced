#!/bin/bash
# The program that updates, under Proton's Wine on an invisible display, against a server on this computer that stands in for GitHub: update.py. usage: test/release/update.sh <swl-enhanced-x.zip>       after linux.sh, which makes the invented game, and ./build.sh test
cd "$(dirname "$0")/../.." || exit 1; Z=$(realpath "$1"); T=$PWD/build/release-test/update; rm -rf "$T"; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files"
export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx-update}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; trap tools/winedone EXIT; mkdir -p "$WINEPREFIX"
env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE timeout -k 5 1500 gamescope --backend headless -W 1280 -H 720 -- sh -c 'python3 -I test/release/update.py "$1" build/release-test build/test "$2" "$0/wine" > "$2.txt" 2>&1; "$0/wineserver" -k' "$W/bin" "$Z" "$T" > build/release-test/gamescope.txt 2>&1
cat "$T.txt"; tail -1 "$T.txt" | grep -q ^PASS
