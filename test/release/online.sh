#!/bin/bash
# The one line for Linux (get.sh), against a server on this computer that stands in for GitHub. usage: test/release/online.sh <swl-enhanced-x.zip>       after linux.sh, which makes the invented game
cd "$(dirname "$0")/../.." || exit 1; Z=$(realpath "$1"); T=$PWD/build/release-test/online; rm -rf "$T"; mkdir -p "$T/at" "$T/tmp"; bad=0; export TMPDIR="$T/tmp"
ok() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; diff <(echo "$2") <(echo "$3") | head -5; tail -5 "$T/out.txt"; bad=1; fi; }
state() { (cd "$G" && find . -type d | LC_ALL=C sort && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) | sha256sum; }
publish() { python3 -I test/release/again.py "$Z" "$1" "$T/at" "$2"; }; said() { grep -c "$1" "$T/out.txt"; }; has() { cat "$G/swlpad.version" 2> /dev/null; }
python3 -I test/release/server.py "$T/at" "$T/log" & S=$!; trap 'kill $S $P 2> /dev/null' EXIT; for i in {1..50}; do [ -s "$T/log" ] && break; sleep .1; done; U="http://127.0.0.1:$(head -1 "$T/log")"; cp get.sh "$T/at/"
G="$T/Secret World [Legends] ü"; game() { cp -r build/release-test/game "$1"; for n in d3dcompiler_43 d3dx11_43 d3dx9_43; do echo "stands in for Microsoft's" > "$1/$n.dll"; done; }; game "$G"; export SWL_DIR="$G" SWL_SOURCE="$U"; before=$(state)
line() { curl -fsSL "$U/get.sh" | bash -s -- "$@" > "$T/out.txt" 2>&1; echo $?; }

ok "nothing published: ends" "$(line; said 'no finished version yet')" "1
1"; publish 0.0.1-pre.1 one; ok "a test version is not taken by the short line" "$(line; state)" "1
$before"
ok "with pre it is" "$(line pre; has; grep -c '^TestVersions=1' "$G/swlpad.ini")" "0
0.0.1-pre.1
1"; with=$(state); ok "again: nothing to do" "$(line; said 'Nothing to do'; state)" "0
1
$with"
mkdir "$T/few"; ln -s /usr/bin/* "$T/few/" 2> /dev/null; rm -f "$T/few/"{bsdtar,7z,7zz,7za,cabextract}; mv "$G/d3dx9_43.dll" "$T/"; ok "the newest one, but a DirectX file is missing: goes on with that alone" "$(PATH="$T/few" line; said 'Only the DirectX files'; said 'install one of these: bsdtar')" "1
1
1"; mv "$T/d3dx9_43.dll" "$G/"; ok "and nothing else was touched" "$(state)" "$with"
echo "; mine" >> "$G/swlpad.ini"; echo x > "$G/swlpad/addons/perf/shaders.bin"; keep=$(cat "$G/swlpad.ini" "$G/swlpad/addons/perf/shaders.bin"); publish 0.0.1-pre.2 two
ok "a newer one: the short line updates and keeps the settings" "$(line; has; tail -c3 "$G/swlpad_core.dll"; echo; cat "$G/swlpad.ini" "$G/swlpad/addons/perf/shaders.bin")" "0
0.0.1-pre.2
two
$keep"
publish 0.0.1 fin; publish 0.0.2-pre.1 next; ok "stable: the finished one" "$(line stable; has; line; has; grep '^TestVersions=' "$G/swlpad.ini")" "0
0.0.1
0
0.0.1
TestVersions=0"
ok "on a Deck it ends with what is set" "$(rm "$G/swlpad.version"; SWL_PRODUCT=Jupiter line; said "For this Steam Deck"; said "layout whose name begins")" "0
1
1"
ok "back by the number" "$(line version 0.0.1-pre.1; has)" "0
0.0.1-pre.1"; with=$(state); s="$T/at/0.0.1/SHA256SUMS"; cp "$s" "$T/right"; sed -i 's/^......../00000000/' "$s"; ok "a wrong checksum: refused" "$(line; said 'checksum is wrong')" "1
1"; cp "$T/right" "$s"
touch "$T/at/busy"; ok "GitHub refuses: ends" "$(line; said 'in an hour')" "1
1"; rm "$T/at/busy"; SWL_SOURCE=http://127.0.0.1:9; ok "no network: ends" "$(line; said 'could not be reached')" "1
1"; SWL_SOURCE=$U
cp "$(command -v python3)" "$T/ClientPatcher"; (cd "$G" && exec "$T/ClientPatcher" -c 'import time; time.sleep(600)') & P=$!; sleep .5; ok "the launcher is running: ends, and leaves it alone" "$(line; said 'mod is open'; kill -0 $P && echo runs)" "1
1
runs"; kill $P; wait $P 2> /dev/null
cp "$(command -v python3)" "$T/swlpad_update.exe"; (cd "$G" && exec "$T/swlpad_update.exe" -c 'import time; time.sleep(600)') & P=$!; sleep .5; ok "the program that updates is open: the same" "$(line; said 'mod is open')" "1
1"; kill $P; wait $P 2> /dev/null; ok "in all that nothing was changed" "$(state)" "$with"
ok "removes" "$(line remove; state)" "0
$before"; ok "no folder is left behind" "$(command ls "$T/tmp" | wc -l)" 0; ok "nothing but the name of the mod was sent" "$(sed 1d "$T/log" | grep -E '^/(releases|files)' | cut -d'|' -f2- | sort -u)" " swl-enhanced | "
# where the game may be, with an invented home: in Steam's list, on a memory card Steam's list does not name (Steam Deck), as a Flatpak. Both searches, get.sh and where.sh, are the same
found() { rm -rf "$T/home" "$T/media"; mkdir -p "$T/home/$1/steamapps" "$T/media" "$2/steamapps/common"; [ -z "$3" ] || printf '"libraryfolders"\n{\n\t"1"\n\t{\n\t\t"path"\t\t"%s"\n\t}\n}\n' "$3" > "$T/home/$1/steamapps/libraryfolders.vdf"; game "$2/steamapps/common/Secret World Legends"
  ( unset SWL_DIR; export HOME="$T/home" SWL_MEDIA="$T/media" SWL_OS="$T/os"; echo ID=steamos > "$T/os"; . ./where.sh; echo "$G"; line; cat "$2/steamapps/common/Secret World Legends/swlpad.version" ); }
want() { printf '%s\n0\n%s' "$1/steamapps/common/Secret World Legends" "$V"; }; V=$(cd "$T/at" && sed -n 's/.*swl-enhanced-\(.*\)\.zip$/\1/p' */SHA256SUMS | grep -v pre | sort -V | tail -1)
L="$T/other drive"; ok "finds the game in a library of Steam's list" "$(found .local/share/Steam "$L" "$L")" "$(want "$L")"
L="$T/media/deck/my card"; ok "on a memory card that is mounted elsewhere than Steam's list says" "$(found .local/share/Steam "$L" /run/media/gone)" "$(want "$L")"; ok "on SteamOS it says to leave Steam Input on" "$(said 'leave Steam Input on')" 1
L="$T/home/.var/app/com.valvesoftware.Steam/data/Steam"; ok "with Steam as a Flatpak" "$(found .var/app/com.valvesoftware.Steam/data/Steam "$L")" "$(want "$L")"
[ $bad = 0 ] && echo "PASS one line, Linux"; exit $bad
