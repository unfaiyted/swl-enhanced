#!/bin/sh
# Runs tests of the real DLL one after another. usage: test/wine.sh [test ...]   Refuses if build/ is not made from the sources as they are now (test/built.sh); test/all.sh builds then
cd "$(dirname "$0")/.." || exit 1; mkdir -p build; exec 7>build/wine.lock; flock -w 1700 7 || { echo "another test is still running in this copy"; exit 1; } # it would write the same files
# All copies together: three at once, as some of these tests measure real time.
i=0; while :; do for n in 1 2 3; do exec 8>"/tmp/swlpad-wine-$(id -u)-$n.lock"; flock -n 8 && break 2; done; i=$((i+1)); [ $i -lt 6800 ] || { echo "other tests are still running"; exit 1; }; sleep .25; done
[ "$*" != finds ] || set -- findchat findwatch findini findperf findperf1 findperf2 findperf3 findtogether findbackwards finddownloads findaddon findhit # what looks for its places in the installed client: after a game update
[ $# -gt 0 ] || set -- headless menu steps light front login loginstd driverask dxfiles reload retry settings bothini chat direct place wells marks follow addons perf record stage dev shoot pointer mouse look tilt dodge autorun fresh escape rumble clicks feel looks scenes consts native bars typing barsmouse classicmouse desk launcher launcherextras launcherui guard crash twohooks clock logcost report reportwindow reportgame diagnose diagnoseplay
test/built.sh check || exit 1
bad=0; for t in "$@"; do "test/$t.sh" > "build/$t.out" 2>&1 7>&- 8>&-; r=$?; grep -hE "FAIL|PASS" "build/$t.out"; { [ $r = 0 ] && grep -q "^PASS" "build/$t.out" && ! grep -q "^FAIL" "build/$t.out"; } || { echo "$t: FAILED, see build/$t.out"; bad=1; }; done; test/built.sh check || bad=1; exit $bad # once more: a source or build/ may have changed meanwhile
