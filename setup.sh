#!/bin/bash
# Fetches everything the build needs that is not ours to store in git. Pinned versions, checked by hash; safe to run again.
# ./setup.sh         (about 700 MB on disk, nearly all of it the compiler)
# ./setup.sh build   only what building needs, without Microsoft's DLLs and the player for the UI tests
# SWL_DOWNLOADS=<folder> keeps the downloaded files there and takes them from there the next time, checked all the same
set -euo pipefail; cd "$(dirname "$0")"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
get() { local k="${SWL_DOWNLOADS:-}"; if [ -n "$k" ] && [ -f "$k/$3" ]; then cp "$k/$3" "$T/$2"; else curl -fsSL --retry 3 -o "$T/$2" "$1"; fi
  echo "$3  $T/$2" | sha256sum -c --quiet - || { echo "checksum mismatch: $1"; exit 1; }; [ -z "$k" ] || { mkdir -p "$k"; cp "$T/$2" "$k/$3"; }; }

if [ ! -x toolchain/bin/i686-w64-mingw32-clang++ ]; then echo "compiler: llvm-mingw 20261215"
  get https://github.com/mstorsjo/llvm-mingw/releases/download/20261215/llvm-mingw-20261215-ucrt-ubuntu-22.04-x86_64.tar.xz c.tar.xz 7f4e94c4c3a22644d55d161c15c3c0cb4aae2373a83af87e460bb8c0af7058be
  mkdir -p toolchain; tar -xf "$T/c.tar.xz" -C toolchain --strip-components=1; fi

if [ ! -x toolchain-as2/x/usr/bin/mtasc ]; then echo "ActionScript 2 compiler: mtasc 1.14-3 (Debian)"
  get https://snapshot.debian.org/file/dcfd2e992b22e5d663c6413abe22e93181bd7ab5 mtasc.deb 86210e92dd51790c910b36d52f5075e35624833963a91f82deb9d83d3be4d782
  mkdir -p toolchain-as2/x; bsdtar -xOf "$T/mtasc.deb" 'data.tar.*' | bsdtar -xf - -C toolchain-as2/x; fi

if [ ! -d ui/api/secretworldlegends ]; then echo "game API declarations: descendent/secretworldlegends-as2"
  git clone -q https://github.com/descendent/secretworldlegends-as2 ui/api; git -C ui/api checkout -q edba1d0ba1ed570d631e3291344f1db7e9fb7dac; fi

[ "${1:-}" != build ] || { echo "ready to build"; exit; }

if [ ! -f vendor/directx/d3dcompiler_43.dll ]; then echo "DirectX June 2010 shader DLLs (Microsoft)"
  get https://download.microsoft.com/download/8/4/A/84A35BF1-DAFE-4AE8-82AF-AD2AE20B6B14/directx_Jun2010_redist.exe dx.exe 053f76dcbb28802e23341b6a787e3b0791c0fa5c8d4d011b1044172dbf89c73b
  mkdir -p "$T/cab" "$T/dll" vendor/directx; bsdtar -xf "$T/dx.exe" -C "$T/cab"
  find "$T/cab" -iname '*_43_x86.cab' | grep -iE 'd3dcompiler|d3dx9|d3dx11' | while read -r c; do bsdtar -xf "$c" -C "$T/dll"; done
  for f in d3dcompiler_43 d3dx9_43 d3dx11_43; do cp "$(find "$T/dll" -iname "$f.dll" | head -1)" "vendor/directx/$f.dll"; done; fi

if [ ! -f toolchain/ruffle/ruffle.js ]; then echo "Ruffle 0.8.0 (UI tests only)"
  get https://registry.npmjs.org/@ruffle-rs/ruffle/-/ruffle-0.8.0.tgz r.tgz 33e36db218a69723bf9263ccaddcabf2a8cf59d4634e28fa89a60d6969357363
  mkdir -p toolchain/ruffle; tar -xf "$T/r.tgz" -C toolchain/ruffle --strip-components=1; fi
echo "ready: ./build.sh test && ./ui/build.sh && ./install.sh"
