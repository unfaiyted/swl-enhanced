#!/bin/sh
# The switches in the render thread all at once, with our pointer, on a real Direct3D 11 (DXVK): the same pictures as without, also when they are turned in the middle of frames, the picture changes its size or the device is made anew. Invisible. The installed client is only read.
cd "$(dirname "$0")/.." || exit 1; trap "\"$PWD/tools/winedone\"" EXIT; D="$HOME/.local/share/Steam/steamapps/common"; W="$D/Proton - Experimental/files"; T=build/together; mkdir -p $T
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Isrc -o $T/together.exe test/together.cpp -ld3d11 -ld3dcompiler_47 -lgdi32 || exit 1
for f in dxvk/i386-windows/d3d11 dxvk/i386-windows/dxgi ../vkd3d/i386-windows/libvkd3d-1 ../vkd3d/i386-windows/libvkd3d-shader-1 ../vkd3d/i386-windows/libvkd3d-utils-1; do [ -f $T/$(basename $f).dll ] || cp "$W/lib/wine/$f.dll" $T/ || exit 1; done; cd $T || exit 1
export WINEPREFIX="${TESTPFX:-$PWD/pfx}" WINEDEBUG=-all DXVK_LOG_LEVEL=none WINEDLLOVERRIDES="d3d11,dxgi=n;mscoree,mshtml="; mkdir -p "$WINEPREFIX"
env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE nice -n 2 timeout -k 5 170 gamescope --backend headless -W 640 -H 360 -- sh -c '"$0/wine" together.exe "$1" > out.txt 2>&1; "$0/wineserver" -k' "$W/bin" "Z:$D/Secret World Legends/SecretWorldLegendsDX11.exe" > gamescope.txt 2>&1; tr -d '\r' < out.txt; grep -q "^PASS" out.txt
