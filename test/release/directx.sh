#!/bin/bash
# Microsoft's three DirectX files with the Linux installer, all made up: taken from Steam's package, or from "Microsoft", checked, never overwritten, taken out again. usage: test/release/directx.sh <unpacked package>       after linux.sh, which makes the invented game. No network
# The package is tried as a copy in which only the checksums and the address are others, those of our made-up files.
cd "$(dirname "$0")/../.." || exit 1; T=$PWD/build/release-test/directx; rm -rf "$T"; mkdir -p "$T/made" "$T/tmp"; cp -r "$1" "$T/package"; P=$T/package; X=$P/tools/directx.sh; M=$T/made; bad=0; export TMPDIR="$T/tmp" HOME="$T/home" SWL_MEDIA="$T/media"
ok() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; diff <(echo "$2") <(echo "$3") | head -5; tail -5 "$T/out.txt"; bad=1; fi; }; said() { grep -c "$1" "$T/out.txt"; }
state() { (cd "$G" && find . -type d | LC_ALL=C sort && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) | sha256sum; }; hash() { sha256sum "$1" | cut -d' ' -f1; }
ALL="d3dcompiler_43 d3dx11_43 d3dx9_43"; cabs=(); for n in $ALL; do head -c 70000 /dev/urandom > "$M/$n.dll"; c="$M/Jun2010_${n/d3dcompiler/D3DCompiler}_x86.cab"; python3 -I test/release/cabs.py "$c" "$M/$n.dll" "${n/d3dcompiler/D3DCompiler}.dll" "$M/$n.dll" other.inf; cabs+=("$c" "$(basename "$c")"); sed -i "s/^\(want=\"\)\{0,1\}[0-9a-f]\{64\}  $n\b/\1$(hash "$M/$n.dll")  $n/" "$X"; done
python3 -I test/release/cabs.py "$M/ms.exe" "${cabs[@]}"; was=$(grep -c '053f76dcbb28802e23341b6a787e3b0791c0fa5c8d4d011b1044172dbf89c73b\|https://download.microsoft.com/[^ ]*' "$X"); sed -i "s/053f76dcbb28802e23341b6a787e3b0791c0fa5c8d4d011b1044172dbf89c73b/$(hash "$M/ms.exe")/; s#https://download.microsoft.com/[^ ]*redist.exe#file://$M/at.exe#" "$X"; ok "the copy knows our made-up files" "$was $(grep -c "file://\|$(hash "$M/ms.exe")" "$X") $(for n in $ALL; do grep -c "$(hash "$M/$n.dll")" "$X"; done | paste -sd' ')" "2 2 1 1 1"
(cd "$P" && find . -type f ! -name SHA256SUMS | sed 's#^\./##' | LC_ALL=C sort | xargs -d '\n' sha256sum > SHA256SUMS)
card="$T/media/deck/my [card] ü"; home="$T/home/.local/share/Steam"; R="steamapps/common/Steamworks Shared/_CommonRedist/DirectX/Jun2010"; G="$card/steamapps/common/Secret World Legends"; export SWL_DIR="$G"
begin() { rm -rf "$T/home" "$T/media" "$M/at.exe"; mkdir -p "$home/steamapps/common" "$card/steamapps/common"; cp -r build/release-test/game "$G"; before=$(state); }
shared() { mkdir -p "$1/$R"; cp "$M"/*.cab "$1/$R/"; }
dx() { bash "$X" "$@" > "$T/out.txt" 2>&1 < /dev/null; echo $?; }; inst() { bash "$P/install.sh" "$@" > "$T/out.txt" 2>&1 < /dev/null; echo $?; }
right() { for n in $ALL; do cmp -s "$M/$n.dll" "$G/$n.dll" && echo y || echo n; done | paste -sd' '; }; none() { command ls "$G" | grep -ciE '_43\.dll|\.new$'; }

begin; shared "$card"; cp "$M/ms.exe" "$M/at.exe"; ok "the installer takes them from Steam's package, beside the game on a card with blanks in its name" "$(inst; right; said 'from Microsoft')" "0
y y y
0"; ok "and notes which are ours" "$(sort "$G/swlpad/directx" | paste -sd' ')" "d3dcompiler_43.dll d3dx11_43.dll d3dx9_43.dll"; with=$(state); ok "once more: nothing new" "$(inst; said 'already there, left alone'; state)" "0
1
$with"; ok "remove takes them out again" "$(inst remove; rm -rf "$G/swlpad"; state)" "0
$before"
begin; shared "$home"; (cd "$home/$R" && for f in *.cab; do mv "$f" "$(echo "$f" | tr a-z A-Z)"; done); mv "$home/steamapps/common/Steamworks Shared" "$home/steamapps/common/steamworks shared"; ok "from another library, with large letters" "$(dx; right)" "0
y y y"
begin; shared "$card"; shared "$home"; echo x >> "$card/$R/Jun2010_d3dx9_43_x86.cab"; python3 -I test/release/cabs.py "$card/$R/Jun2010_d3dx11_43_x86.cab" "$M/d3dx9_43.dll" d3dx11_43.dll; ok "one with a wrong checksum is not used, and the next library is asked" "$(dx; right; said 'd3dx11_43.dll is damaged')" "0
y y y
1"
begin; shared "$card"; rm "$card/$R/"*d3dx9*; cp "$M/ms.exe" "$M/at.exe"; ok "what Steam does not have comes from Microsoft, and that is said before" "$(dx; right; said 'Fetching them from Microsoft (96 MB)')" "0
y y y
1"
begin; cp "$M/ms.exe" "$M/at.exe"; echo x >> "$M/at.exe"; ok "a download with a wrong checksum: refused, and the rest is installed" "$(inst; none; said 'checksum is wrong'; said 'All the rest is installed'; cmp "$P/mod/swlpad_core.dll" "$G/swlpad_core.dll" 2>&1; ls "$G/swlpad/directx" 2> /dev/null)" "0
0
1
1"
begin; ok "no connection: the same" "$(inst; none; said 'could not be reached'; said 'install.sh directx'; cmp "$P/mod/swlpad_core.dll" "$G/swlpad_core.dll" 2>&1)" "0
0
1
1"; ok "and the word directx alone says by its number that it failed" "$(inst directx)" 1; export SWL_LINE=1; ok "who came with the one line gets that one" "$(inst; said 'get.sh | bash -s -- directx')" "0
1"; unset SWL_LINE; cp "$M/ms.exe" "$M/at.exe"; ok "directx alone, later" "$(inst directx; right)" "0
y y y"
begin; shared "$card"; mkdir "$T/few"; ln -s /usr/bin/* "$T/few/" 2> /dev/null; rm -f "$T/few/"{bsdtar,7z,7zz,7za,cabextract}; PATH_=$PATH; export PATH="$T/few"; ok "nothing to unpack with: said, and the rest is installed" "$(inst; none; said 'install one of these: bsdtar'; cmp "$P/mod/swlpad_core.dll" "$G/swlpad_core.dll" 2>&1)" "0
0
1"
tool() { begin; shared "$card"; rm -f "$T/few/7z" "$T/few/cabextract"; printf '#!/bin/bash\n%s\n' "$2" > "$T/few/$1"; chmod +x "$T/few/$1"; dx; right; }   # the other two as stand-ins that take just the words we give them
ok "with 7z" "$(tool 7z '[ "$1 $2" = "x -y" ] && [ "${3#-o}" != "$3" ] && [ $# = 4 ] && exec /usr/bin/bsdtar -xf "$4" -C "${3#-o}"')" "0
y y y"; ok "with cabextract" "$(tool cabextract '[ "$1 $2" = "-q -d" ] && [ $# = 4 ] && exec /usr/bin/bsdtar -xf "$4" -C "$3"')" "0
y y y"; export PATH=$PATH_
begin; shared "$card"; echo mine > "$G/D3DX9_43.dll"; echo mine > "$G/d3dx11_43.dll"; ok "what is there stays, whatever its letters" "$(dx; cat "$G/D3DX9_43.dll" "$G/d3dx11_43.dll"; ls "$G/d3dx9_43.dll" 2> /dev/null; cat "$G/swlpad/directx")" "0
mine
mine
d3dcompiler_43.dll"; ok "remove leaves it" "$(dx remove; command ls "$G" | grep -i _43 | LC_ALL=C sort)" "0
D3DX9_43.dll
d3dx11_43.dll"
begin; shared "$card"; ok "one of ours that somebody has changed since" "$(dx; echo x >> "$G/d3dx9_43.dll"; dx remove; command ls "$G" | grep -i _43; said 'another one by now')" "0
0
d3dx9_43.dll
1"; ok "nothing stays in the folder for temporary files" "$(command ls "$T/tmp" | wc -l)" 0
chmod -R u+w "$T"; rm -rf "$T"; [ $bad = 0 ] && echo "PASS Microsoft's DirectX files"; exit $bad
