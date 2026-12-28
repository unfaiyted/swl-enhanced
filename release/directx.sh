#!/bin/bash
# Microsoft's own shader DLLs (June 2010 DirectX runtime), fetched from Microsoft and checked by hash: Proton's built-in compiler can't build this game's shaders.
# usage: directx.sh [remove]     removes only what it has put there itself (swlpad/directx in the game's folder lists it)
set -e; . "$(dirname "$0")/where.sh"; L="$G/swlpad/directx"
want="2f23182ec6f4889397ac4bf03d62536136c5bdba825c7d2c4ef08c827f3a8a1c  d3dcompiler_43.dll
492e960cb3ccfc8c25fc83f7c464ba77c86a20411347a1a9b3e5d3e8c9180a8d  d3dx11_43.dll
0b28546be22c71834501f7d7185ede5d79742457331c7ee09efc14490dd64f5f  d3dx9_43.dll"
if [ "$1" = remove ]; then
  [ -f "$L" ] || exit 0
  while read -r h f; do if grep -qx "$f" "$L" && echo "$h  $G/$f" | sha256sum -c --status - 2> /dev/null; then rm "$G/$f"; echo "removed $f"; fi; done <<< "$want"
  rm "$L"; exit
fi
miss=; while read -r h f; do [ -e "$G/$f" ] || miss=1; done <<< "$want"
[ -n "$miss" ] || { echo "the three DLLs are already there, left alone"; exit; }
for t in bsdtar cabextract 7z ''; do if [ -z "$t" ] || command -v "$t" > /dev/null; then break; fi; done
[ -n "$t" ] || { echo "to unpack Microsoft's file, please install one of: bsdtar (libarchive, libarchive-tools), cabextract, 7z (p7zip)"; exit 1; }
unpack() { case $t in bsdtar) bsdtar -xf "$1" -C "$2";; cabextract) cabextract -q -d "$2" "$1";; 7z) 7z x -y -o"$2" "$1" > /dev/null;; esac; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; mkdir "$T/cab" "$T/dll"; echo "fetching 96 MB from Microsoft ..."
python3 -I -c 'import shutil, sys, urllib.request as u; r = u.urlopen(sys.argv[1], timeout=60); shutil.copyfileobj(r, open(sys.argv[2], "wb"))' \
  https://download.microsoft.com/download/8/4/A/84A35BF1-DAFE-4AE8-82AF-AD2AE20B6B14/directx_Jun2010_redist.exe "$T/dx.exe"
echo "053f76dcbb28802e23341b6a787e3b0791c0fa5c8d4d011b1044172dbf89c73b  $T/dx.exe" | sha256sum -c --quiet - || { echo "checksum mismatch, nothing was changed"; exit 1; }
unpack "$T/dx.exe" "$T/cab"
find "$T/cab" -iname '*_43_x86.cab' | grep -iE 'd3dcompiler|d3dx9|d3dx11' | while read -r c; do unpack "$c" "$T/dll"; done
mkdir -p "$G/swlpad"
while read -r h f; do
  [ ! -e "$G/$f" ] || { echo "$f already there, left alone"; continue; }
  n=$(find "$T/dll" -iname "$f" | head -1); echo "$h  $n" | sha256sum -c --quiet -; cp "$n" "$G/$f"; echo "$f" >> "$L"; echo "installed $f"
done <<< "$want"
