#!/bin/sh
# Runs tests of the real DLL one after another, waiting for its turn if another copy of the repository is testing. usage: test/wine.sh [test ...]
cd "$(dirname "$0")/.." || exit 1; exec 8>"/tmp/swlpad-wine-$(id -u).lock"; flock -w 1700 8 || { echo "another test is still running"; exit 1; }
[ $# -gt 0 ] || set -- headless menu steps light front login loginstd reload chat direct place wells addons stage pointer mouse dodge autorun escape rumble
bad=0; for t in "$@"; do "test/$t.sh" > "build/$t.out" 2>&1 8>&-; r=$?; grep -hE "FAIL|PASS" "build/$t.out"; { [ $r = 0 ] && grep -q "^PASS" "build/$t.out" && ! grep -q "^FAIL" "build/$t.out"; } || { echo "$t: FAILED, see build/$t.out"; bad=1; }; done; exit $bad
