#!/bin/sh
# Does "consts" give the same pictures on a real Direct3D 11 (DXVK, as the game gets it), also when it is switched in the middle of frames, and how long does it take? Invisible, and nothing of the client is started.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files"; T=build/consts; mkdir -p $T
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o $T/consts.exe test/consts.cpp -ld3d11 -ld3dcompiler_47 || exit 1
for f in dxvk/i386-windows/d3d11 dxvk/i386-windows/dxgi ../vkd3d/i386-windows/libvkd3d-1 ../vkd3d/i386-windows/libvkd3d-shader-1 ../vkd3d/i386-windows/libvkd3d-utils-1; do [ -f $T/$(basename $f).dll ] || cp "$W/lib/wine/$f.dll" $T/ || exit 1; done; cd $T || exit 1 # the last three compile the shaders
export WINEPREFIX="${TESTPFX:-$PWD/pfx}" WINEDEBUG=-all DXVK_LOG_LEVEL=none WINEDLLOVERRIDES="d3d11,dxgi=n;mscoree,mshtml="; mkdir -p "$WINEPREFIX"
env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE nice -n 2 timeout -k 5 110 gamescope --backend headless -W 640 -H 360 -- sh -c '"$0/wine" consts.exe > out.txt 2>&1; "$0/wineserver" -k' "$W/bin" > gamescope.txt 2>&1; tr -d '\r' < out.txt; grep -q "^PASS" out.txt
