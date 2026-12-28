#!/bin/bash
# Swaps the core mid-run on the invisible display: one corrupt build, one that cannot start, and then while threads of the game are inside its code.
cd "$(dirname "$0")/.." || exit 1; T=build/test; L=$T/swlpad.log; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
begin() { rm -f build/test/swlpad.log; cp build/swlpad_core.dll build/test/; FAKE_DO=$1 FAKE_MS=$2 ./test/headless.sh >/dev/null & p=$!; i=0; while ! grep -q "core: started" $L 2>/dev/null && [ $i -lt 40 ]; do sleep .25; i=$((i+1)); done; }
put() { cp "$1" $T/c.new; mv $T/c.new $T/swlpad_core.dll; }
begin "" 11500; echo junk > $T/junk; for f in build/swlpad_core.dll build/swlpad_core.dll $T/junk build/swlpad_core.dll $T/core_fails.dll build/swlpad_core.dll; do sleep 1.3; put $f; done
wait $p; grep -E "core:|FAILED" $L; O=$(tr -d '\r' < $T/out.txt); grep "^frames" <<< "$O"; H=$(grep "^hooks" <<< "$O" | cut -d' ' -f2 | paste -sd,)
ck "swapped, the broken one left aside" '[ "$(grep -c RELOADED $L)" = 3 ] && [ "$(grep -c "core: started" $L)" = 2 ] && [ "$(grep -c "keeping the current" $L)" = 1 ] && grep -q "^frames" <<< "$O"'
ck "one that cannot start leaves nothing in the game, and the next one works ($H)" 'grep -q "could not start.*put back" $L && [ "$H" = 8,0,8 ]'
sed "s/PointerMode=0/PointerMode=1\nLoginClip=1/; /FrontEnd=0/d" test/test.ini > $T/swlpad.ini; begin slow 12000; sleep 1; for f in build/swlpad_core.dll build/swlpad_core.dll $T/core_fails.dll build/swlpad_core.dll build/swlpad_core.dll; do sleep 1.6; put $f; done
wait $p; grep -E "core:|clip: ready" $L; O=$(tr -d '\r' < $T/out.txt); grep "^slow" <<< "$O"
ck "swapped while the game is in its code: nothing crashes, nobody gets a wrong answer" '[ "$(grep -c RELOADED $L)" = 3 ] && ! grep -q "stuck\|crash" $L && [ "$(grep -c "own clip: ready" $L)" -ge 3 ] && grep -q "^slow: heard [0-9][0-9]*, wrong answers 0" <<< "$O"'
rm -f build/test/junk; cp build/swlpad_core.dll build/test/; cp test/test.ini $T/swlpad.ini; [ $bad = 0 ] && echo "PASS reload" || { cat $L | tail -40; exit 1; }
