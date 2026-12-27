#!/bin/sh
# Swaps the core five times mid-run, including one corrupt build, on the invisible display.
cd "$(dirname "$0")/.."; rm -f build/test/swlpad.log; FAKE_MS=9000 ./test/headless.sh >/dev/null & p=$!
i=0; while ! grep -q "core: started" build/test/swlpad.log 2>/dev/null && [ $i -lt 40 ]; do sleep .25; i=$((i+1)); done
put() { cp "$1" build/test/c.new; mv build/test/c.new build/test/swlpad_core.dll; }
for n in 1 2 bad 3 4; do sleep 1.1; [ $n = bad ] && { echo junk > build/test/junk; put build/test/junk; } || put build/swlpad_core.dll; done
wait $p; grep -E "core:|FAILED" build/test/swlpad.log; grep frames build/test/out.txt
[ "$(grep -c RELOADED build/test/swlpad.log)" = 4 ] && [ "$(grep -c 'keeping the current' build/test/swlpad.log)" = 1 ] && grep -q frames build/test/out.txt && echo "PASS reload" || echo "FAIL reload"
cp build/swlpad_core.dll build/test/
