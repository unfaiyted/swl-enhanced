#!/bin/sh
set -e; cd "$(dirname "$0")"; mkdir -p build/test
CXX="toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wl,--no-insert-timestamp -Wall -Wno-misleading-indentation"
$CXX -shared -o build/faultrep.dll src/loader.cpp src/faultrep.def -luser32
$CXX -shared -o build/swlpad_core.dll src/core.cpp -lwinmm -luser32 -lgdi32 -lhid -lsetupapi
cp src/swlpad.ini build/
for a in addons/*/; do n=$(basename "$a"); mkdir -p "build/addons/$n"; $CXX -shared -o "build/addons/$n/addon.dll" "$a"addon.cpp -Isrc -luser32; cp "$a"addon.ini "build/addons/$n/"; done
if [ "$1" = test ]; then
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/mapper_test test/mapper_test.cpp && build/mapper_test src/swlpad.ini
  cp build/faultrep.dll build/swlpad_core.dll build/test/; cp test/test.ini build/test/swlpad.ini
  $CXX -shared -o build/test/xinput1_4.dll test/fakexinput.cpp test/xinput.def
  $CXX -o build/test/fakegame.exe test/fakegame.cpp build/faultrep.dll -ld3d11 -ldxgi -luser32 -lgdi32
  $CXX -shared -o build/test/testaddon.dll test/addon/addon.cpp -Isrc -luser32
fi
