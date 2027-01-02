#!/bin/sh
set -e; cd "$(dirname "$0")"; mkdir -p build/test
exec 6> build/build.lock; flock 6 2> /dev/null || : # two builds in one copy would write into each other
K=$(test/built.sh); rm -f build/made; [ "$1" != test ] || rm -f build/test/made # what this is made from: written down at the end, see test/built.sh
CXX="toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -Wl,--no-insert-timestamp -Wall -Wno-misleading-indentation"; map() { echo "-Wl,-Map=build/maps/$1.map"; }; mkdir -p build/maps # which function is where, for tools/report; not in the package
# res <file> <name of the DLL> <what it is> [version]: its details in Explorer. A release sets SWL_VERSION. The loader has a number of its own, for with each new one the game has to be started anew
V="${SWL_VERSION:-0.0.0}"; res() { rv="${4:-$V}"; rn="${rv%%-*}"; toolchain/bin/i686-w64-mingw32-windres -O coff $MANIFEST -DNUMBER="$(echo "$rn" | tr . ,),0" -DVERSION="\\\"$rv\\\"" -DNAME="\\\"$2\\\"" -DWHAT="\\\"$3\\\"" src/version.rc "$1"; }
mkdir -p build/res build/gen; tools/forms.py > build/gen/forms.new; cmp -s build/gen/forms.new build/gen/forms.h && rm build/gen/forms.new || mv build/gen/forms.new build/gen/forms.h # what a line of our logs can look like, for the problem report
res build/res/loader.o faultrep.dll "SWL Enhanced: loads the mod into Secret World Legends" 1.3.0; res build/res/core.o swlpad_core.dll "SWL Enhanced: core"; res build/res/launcher.o swlpad_launcher.dll "SWL Enhanced: the controller in the launcher of Secret World Legends"; res build/res/helper.o swlpad_shaders.exe "SWL Enhanced: makes shaders for the game beforehand"
$CXX $(map faultrep) -shared -o build/faultrep.dll src/loader.cpp src/faultrep.def build/res/loader.o -luser32
{ [ -f build/liblua.a ] && [ -z "$(find third_party/lua -newer build/liblua.a)" ]; } || { mkdir -p build/lua; ls third_party/lua/*.c | xargs -P 4 -I{} sh -c 'toolchain/bin/i686-w64-mingw32-clang -O2 -c {} -o build/lua/$(basename {} .c).o'; toolchain/bin/i686-w64-mingw32-ar rcs build/liblua.a build/lua/*.o; }
NAMED="${SWL_VERSION:+-DSWLPAD_VERSION=\"$SWL_VERSION\"}"; rm -f build/swlpad.version; [ -z "$SWL_VERSION" ] || echo "$SWL_VERSION" > build/swlpad.version # only a release has a version: in the DLLs, and in this file beside them for the installers. What somebody builds here asks nobody for a newer one
$CXX $NAMED $(map swlpad_core) -shared -o build/swlpad_core.dll src/core.cpp build/res/core.o build/liblua.a -lwinmm -luser32 -lgdi32 -lhid -lsetupapi
$CXX $NAMED $(map swlpad_launcher) -shared -o build/swlpad_launcher.dll src/launcher.cpp build/res/launcher.o -luser32 -lgdi32 -lshell32 -lole32 -lhid -lsetupapi
UPDATE="-municode -mwindows -std=c++17 -Ibuild/gen -lwinhttp -lbcrypt -lcomctl32 -luser32 -lgdi32 -lhid -lsetupapi -ladvapi32 -lshell32 -lole32"; MANIFEST=-DMANIFEST; res build/res/update.o swlpad_update.exe "SWL Enhanced: update, and problem report"; MANIFEST=; $CXX $(map swlpad_update) -o build/swlpad_update.exe src/update.cpp build/res/update.o $UPDATE
cp src/swlpad.ini build/
for a in addons/*/; do n=$(basename "$a"); mkdir -p "build/addons/$n"; if [ -f "$a"addon.cpp ]; then res build/res/$n.o addon.dll "SWL Enhanced: addon $n"; $CXX $(map "addon-$n") -shared -o "build/addons/$n/addon.dll" "$a"addon.cpp build/res/$n.o -Isrc -luser32; [ ! -f "$a"helper.cpp ] || $CXX -mwindows -o "build/addons/$n/swlpad_shaders.exe" "$a"helper.cpp build/res/helper.o; else cp "$a"*.lua "build/addons/$n/"; fi; cp "$a"*.ini "build/addons/$n/"; done
ends() { timeout -k 5 "${LIMIT:-300}" "$@" || { r=$?; [ $r != 124 ] || echo "FAIL $1: it does not come to an end"; return $r; }; } # a test that waits for ever fails, instead of holding up the build
if [ "$1" = test ]; then
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Isrc -o build/mapper_test test/mapper_test.cpp; ends build/mapper_test src/swlpad.ini
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Isrc -o build/keys_test test/keys_test.cpp; ends build/keys_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Isrc -o build/pressed_test test/pressed_test.cpp; ends build/pressed_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/updates_test test/updates_test.cpp; ends build/updates_test test/versions.txt
  clang++ -std=c++17 -g -O1 -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/gameparts_test test/gameparts_test.cpp; ends build/gameparts_test | grep -v "^ok"
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/perf_test test/perf_test.cpp; ends build/perf_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/loads_test test/loads_test.cpp; ends build/loads_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/foresee_test test/foresee_test.cpp; ends build/foresee_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/threads_test test/threads_test.cpp; ends build/threads_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/stutter_test test/stutter_test.cpp; ends build/stutter_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/rec_test test/rec_test.cpp; ends build/rec_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/history_test test/history_test.cpp; ends build/history_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/draw_test test/draw_test.cpp; ends build/draw_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/shade_test test/shade_test.cpp; ends build/shade_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -fno-sanitize=alignment -Wall -o build/sparks_test test/sparks_test.cpp; ends build/sparks_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/ahead_test test/ahead_test.cpp; ends build/ahead_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/news_test test/news_test.cpp; ends build/news_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/keep_test test/keep_test.cpp; ends build/keep_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/unpack_test test/unpack_test.cpp; ends build/unpack_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/shipped_test test/shipped_test.cpp; ends build/shipped_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/ready_test test/ready_test.cpp; ends build/ready_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/quick_test test/quick_test.cpp; ends build/quick_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/variants_test test/variants_test.cpp; ends build/variants_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/standin_test test/standin_test.cpp; ends build/standin_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/looks_test test/looks_test.cpp; ends build/looks_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/scenes_test test/scenes_test.cpp; ends build/scenes_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/extras_test test/extras_test.cpp; ends build/extras_test
  for t in fetch order; do clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/${t}_test test/${t}_test.cpp -lpthread; ends build/${t}_test; done
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/launch_test test/launch_test.cpp; ends build/launch_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -Isrc -o build/due_test test/due_test.cpp; ends build/due_test; python3 -I test/clocks.py
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -o build/guard_test test/guard_test.cpp; ends build/guard_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -o build/selfcheck_test test/selfcheck_test.cpp; ends build/selfcheck_test
  clang++ -std=c++17 -g -fsanitize=address,undefined -Wall -Wno-misleading-indentation -pthread -o build/first_test test/first_test.cpp; ends build/first_test
  clang++ -std=c++17 -g -O1 -fsanitize=address,undefined -Wall -Wno-misleading-indentation -Ibuild/gen -o build/sieve_test test/sieve_test.cpp; ends build/sieve_test build/track.bin; python3 -I test/formnames.py; python3 -I test/logging.py build/track.bin; python3 -I test/diagnoserules.py; python3 -I test/diagnose.py
  python3 -I test/defaults.py; python3 -I test/shaderkeys_test.py; python3 -I test/launcher_known.py "$(. ./where.sh 2> /dev/null; echo "$G/ClientPatcher.exe")"
  cp build/faultrep.dll build/swlpad_core.dll build/test/; cp test/test.ini build/test/swlpad.ini
  $CXX -DCORE_ABI=99 -shared -o build/test/core_abi.dll src/core.cpp build/liblua.a -lwinmm -luser32 -lgdi32 -lhid -lsetupapi 2> /dev/null
  $CXX -DCORE_FAILS -shared -o build/test/core_fails.dll src/core.cpp build/liblua.a -lwinmm -luser32 -lgdi32 -lhid -lsetupapi 2> /dev/null
  $CXX -DCORE_HANGS=9000 -shared -o build/test/core_hangs.dll src/core.cpp build/liblua.a -lwinmm -luser32 -lgdi32 -lhid -lsetupapi 2> /dev/null
  $CXX -DSTANDIN -shared -o build/test/launcher_standin.dll src/launcher.cpp -luser32 -lgdi32 -lshell32 -lole32 -lhid -lsetupapi
  $CXX -o build/test/fakeupdate.exe test/fakeupdate.cpp; $CXX -DSTANDIN -o build/test/update_standin.exe src/update.cpp build/res/update.o $UPDATE; $CXX -municode -mwindows -o build/test/fakeprogram.exe test/fakeprogram.cpp -luser32
  $CXX -std=c++17 -o build/test/fakelauncher.exe test/fakelauncher.cpp build/faultrep.dll -luser32 -lgdi32
  $CXX -o build/test/crashgame.exe test/crashgame.cpp build/faultrep.dll -luser32; $CXX -o build/test/logcost.exe test/logcost.cpp; $CXX -shared -o build/test/latecrash.dll test/latecrash.cpp build/faultrep.dll
  $CXX -DDXGI -shared -Wl,--kill-at -o build/test/twohooks_dxgi.dll test/twohooks.cpp; $CXX -DCORE -shared -o build/test/twohooks_core.dll test/twohooks.cpp; $CXX -o build/test/twohooks.exe test/twohooks.cpp build/faultrep.dll -ldxgi
  $CXX -shared -o build/test/xinput1_4.dll test/fakexinput.cpp test/xinput.def
  $CXX -o build/test/fakegame.exe test/fakegame.cpp build/faultrep.dll -ld3d11 -ldxgi -luser32 -lgdi32
  $CXX -DFAKE_CLASSIC -o build/test/fakeclassic.exe test/fakegame.cpp build/faultrep.dll -ld3d11 -ldxgi -luser32 -lgdi32
  $CXX -shared -o build/test/testaddon.dll test/addon/addon.cpp -Isrc -luser32; for v in 6 99; do $CXX -DBUILT_FOR=$v -shared -o build/test/testaddon$v.dll test/addon/addon.cpp -Isrc -luser32 2> /dev/null; done
fi
[ "$(test/built.sh)" = "$K" ] || { echo "a source changed while this was built: build again"; exit 1; }
echo "$K" > build/made; [ "$1" != test ] || echo "$K" > build/test/made
