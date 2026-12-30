#!/bin/sh
set -e; cd "$(dirname "$0")"; mkdir -p build/test
K=$(test/built.sh); rm -f build/made; [ "$1" != test ] || rm -f build/test/made # what this is made from: written down at the end, see test/built.sh
CXX="toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wl,--no-insert-timestamp -Wall -Wno-misleading-indentation"
$CXX -shared -o build/faultrep.dll src/loader.cpp src/faultrep.def -luser32
{ [ -f build/liblua.a ] && [ -z "$(find third_party/lua -newer build/liblua.a)" ]; } || { mkdir -p build/lua; ls third_party/lua/*.c | xargs -P 4 -I{} sh -c 'toolchain/bin/i686-w64-mingw32-clang -O2 -c {} -o build/lua/$(basename {} .c).o'; toolchain/bin/i686-w64-mingw32-ar rcs build/liblua.a build/lua/*.o; }
$CXX -shared -o build/swlpad_core.dll src/core.cpp build/liblua.a -lwinmm -luser32 -lgdi32 -lhid -lsetupapi
$CXX ${SWLPAD_VERSION:+-DSWLPAD_VERSION=\"$SWLPAD_VERSION\"} -shared -o build/swlpad_launcher.dll src/launcher.cpp -luser32 -lgdi32 -lhid -lsetupapi
cp src/swlpad.ini build/
for a in addons/*/; do n=$(basename "$a"); mkdir -p "build/addons/$n"; if [ -f "$a"addon.cpp ]; then $CXX -shared -o "build/addons/$n/addon.dll" "$a"addon.cpp -Isrc -luser32; [ ! -f "$a"helper.cpp ] || $CXX -mwindows -o "build/addons/$n/swlpad_shaders.exe" "$a"helper.cpp; else cp "$a"*.lua "build/addons/$n/"; fi; cp "$a"*.ini "build/addons/$n/"; done
if [ "$1" = test ]; then
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Isrc -o build/mapper_test test/mapper_test.cpp; build/mapper_test src/swlpad.ini
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/perf_test test/perf_test.cpp; build/perf_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/threads_test test/threads_test.cpp; build/threads_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/stutter_test test/stutter_test.cpp; build/stutter_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/draw_test test/draw_test.cpp; build/draw_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/shade_test test/shade_test.cpp; build/shade_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -fno-sanitize=alignment -Wall -o build/sparks_test test/sparks_test.cpp; build/sparks_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/ahead_test test/ahead_test.cpp; build/ahead_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/news_test test/news_test.cpp; build/news_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/keep_test test/keep_test.cpp; build/keep_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/unpack_test test/unpack_test.cpp; build/unpack_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/shipped_test test/shipped_test.cpp; build/shipped_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/ready_test test/ready_test.cpp; build/ready_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/quick_test test/quick_test.cpp; build/quick_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/variants_test test/variants_test.cpp; build/variants_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/standin_test test/standin_test.cpp; build/standin_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/looks_test test/looks_test.cpp; build/looks_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/launch_test test/launch_test.cpp; build/launch_test
  python3 -I test/shaderkeys_test.py; python3 -I test/launcher_known.py "$(. ./where.sh 2> /dev/null; echo "$G/ClientPatcher.exe")"
  cp build/faultrep.dll build/swlpad_core.dll build/test/; cp test/test.ini build/test/swlpad.ini
  $CXX -DCORE_FAILS -shared -o build/test/core_fails.dll src/core.cpp build/liblua.a -lwinmm -luser32 -lgdi32 -lhid -lsetupapi 2> /dev/null
  $CXX -DSTANDIN -shared -o build/test/launcher_standin.dll src/launcher.cpp -luser32 -lgdi32 -lhid -lsetupapi
  $CXX -std=c++17 -o build/test/fakelauncher.exe test/fakelauncher.cpp build/faultrep.dll -luser32 -lgdi32
  $CXX -shared -o build/test/xinput1_4.dll test/fakexinput.cpp test/xinput.def
  $CXX -o build/test/fakegame.exe test/fakegame.cpp build/faultrep.dll -ld3d11 -ldxgi -luser32 -lgdi32
  $CXX -shared -o build/test/testaddon.dll test/addon/addon.cpp -Isrc -luser32; for v in 6 99; do $CXX -DBUILT_FOR=$v -shared -o build/test/testaddon$v.dll test/addon/addon.cpp -Isrc -luser32 2> /dev/null; done
fi
[ "$(test/built.sh)" = "$K" ] || { echo "a source changed while this was built: build again"; exit 1; }
echo "$K" > build/made; [ "$1" != test ] || echo "$K" > build/test/made
