#!/bin/bash
# Three DLLs of Microsoft (DirectX, June 2010) into the game's folder. With Proton's own ones thousands of the game's pictures cannot be loaded: menus stay white, and the game stands still meanwhile. Its compiler cannot build all of the game's shaders either.
# They come from Steam's own package on this disk, or else from Microsoft (96 MB). Each is checked by hash before it goes in; one that is there already, whoever put it there, is left alone. Nothing of Microsoft is in our package.
# usage: directx.sh [remove]     removes only what it has put there itself and nobody has changed since (swlpad/directx in the game's folder lists it)
set -e; . "$(dirname "$0")/where.sh"; L="$G/swlpad/directx"
want="2f23182ec6f4889397ac4bf03d62536136c5bdba825c7d2c4ef08c827f3a8a1c  d3dcompiler_43
492e960cb3ccfc8c25fc83f7c464ba77c86a20411347a1a9b3e5d3e8c9180a8d  d3dx11_43
0b28546be22c71834501f7d7185ede5d79742457331c7ee09efc14490dd64f5f  d3dx9_43"
right() { echo "$1  $2" | sha256sum -c --status - 2> /dev/null; }
if [ "$1" = remove ]; then
  [ -f "$L" ] || exit 0
  while read -r h n; do f=$n.dll; grep -qx "$f" "$L" && [ -e "$G/$f" ] || continue; if right "$h" "$G/$f"; then rm "$G/$f"; echo "removed $f"; else echo "$f is another one by now, left alone"; fi; done <<< "$want"
  rm "$L"; exit
fi
there() { [ -n "$(find "$G/" -maxdepth 1 -iname "$1.dll" -print -quit)" ]; }   # for Proton small and large letters are the same
missing() { local h n; while read -r h n; do there "$n" || echo "$h $n"; done <<< "$want"; }
[ -n "$(missing)" ] || { echo "Microsoft's three DirectX files are already there, left alone."; exit; }
for t in bsdtar 7z 7zz 7za cabextract ''; do if [ -z "$t" ] || command -v "$t" > /dev/null; then break; fi; done
[ -n "$t" ] || { echo "Three DirectX files of Microsoft are missing, and nothing is here to unpack them. Please install one of these: bsdtar (in the package libarchive-tools, bsdtar or libarchive), 7z (p7zip or 7zip), cabextract."; exit 1; }
unpack() { mkdir -p "$2"; case $t in bsdtar) bsdtar -xf "$1" -C "$2";; cabextract) cabextract -q -d "$2" "$1";; *) "$t" x -y -o"$2" "$1";; esac > /dev/null 2>&1; }
T=$(mktemp -d); new=; trap 'rm -rf "$T"; [ -z "$new" ] || rm -f "$new"' EXIT
add() { # <hash> <name> <cab>: unpacks it, checks the DLL and puts it there. No: something was wrong with it
  local d; d=$(mktemp -d "$T/XXXXXX"); unpack "$3" "$d" || return 1; d=$(find "$d" -type f -iname "$2.dll" -print -quit); [ -n "$d" ] && right "$1" "$d" || return 1
  new="$G/$2.dll.new"; cp "$d" "$new" && mkdir -p "$G/swlpad" || return 1; grep -qsx "$2.dll" "$L" || echo "$2.dll" >> "$L" || return 1; mv "$new" "$G/$2.dll" || return 1; new=; echo "added $2.dll"; } # noted first, and in its place only when it is whole
packages() { # the folders with Steam's own package: of the library with the game first, then of all others
  { [ "${G%/steamapps/common/*}" = "$G" ] || printf '%s\n' "${G%/steamapps/common/*}"; libraries 2> /dev/null; } | awk '!seen[$0]++' | while IFS= read -r l; do [ ! -d "$l/steamapps/common" ] || find -L "$l/steamapps/common/" -maxdepth 1 -iname "Steamworks Shared" 2> /dev/null; done; }
while IFS= read -r p; do
  while read -r h n; do [ -n "$n" ] || continue; c=$(find -L "$p/" -maxdepth 5 -type f -ipath "*/DirectX/Jun2010/Jun2010_${n}_x86.cab" -print -quit 2> /dev/null); [ -n "$c" ] || continue; add "$h" "$n" "$c" || echo "Steam's own copy of $n.dll is damaged, looking further."; done <<< "$(missing)"
done < <(packages)
if [ -n "$(missing)" ]; then
  echo "DirectX files of Microsoft are missing, and Steam has none on this disk. Fetching them from Microsoft (96 MB) ..."
  python3 -I -c 'import shutil, sys, urllib.request as u; r = u.urlopen(sys.argv[1], timeout=60); shutil.copyfileobj(r, open(sys.argv[2], "wb"))' \
    https://download.microsoft.com/download/8/4/A/84A35BF1-DAFE-4AE8-82AF-AD2AE20B6B14/directx_Jun2010_redist.exe "$T/dx.exe" 2> /dev/null || { echo "Microsoft's server could not be reached, or the download broke off."; exit 1; }
  right 053f76dcbb28802e23341b6a787e3b0791c0fa5c8d4d011b1044172dbf89c73b "$T/dx.exe" || { echo "What came from Microsoft is not what we know: its checksum is wrong. Nothing of it was used."; exit 1; }
  unpack "$T/dx.exe" "$T/cab" || { echo "Microsoft's file could not be unpacked."; exit 1; }
  while read -r h n; do c=$(find "$T/cab" -iname "Jun2010_${n}_x86.cab" -print -quit); [ -n "$c" ] && add "$h" "$n" "$c" || { echo "$n.dll could not be put there."; exit 1; }; done <<< "$(missing)"
fi
