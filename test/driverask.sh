#!/bin/bash
# The client's question about old graphics drivers (src/driverask.h) in the stand-in, which has the client's own bytes there: asked before, not with us, and left alone on Windows, with other code, and when the player wants it. About 40 s.
cd "$(dirname "$0")/.." || exit 1; T=build/test; L=$T/swlpad.log; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
run() { cp build/swlpad_core.dll build/faultrep.dll "$T/"; cp test/test.ini "$T/swlpad.ini"; [ -z "$2" ] || sed -i "s/^\[Settings\]/[Settings]\n$2/" "$T/swlpad.ini"; FAKE_DRIVER=$1 FAKE_PAD=none FAKE_MS=3500 ./test/headless.sh > /dev/null 2>&1; grep -a "drivers:\|graphics driver" "$T/out.txt" "$L" | cut -c1-200; }
asked() { grep -q "^drivers: ASKED" "$T/out.txt"; }; quiet() { grep -q "^drivers: not asked" "$T/out.txt"; }
run old SkipDriverQuestion=0; ck "switched off: it asks, as without us, and the log says so" 'asked && grep -q "left as it is, as SkipDriverQuestion=0 says" $L'
run old; ck "an old driver: not asked" 'quiet && grep -q "drivers: left out" $L'; ck "and the log says what the client thinks of it" 'grep -q "takes the graphics driver for outdated" $L'
run new; ck "a new one: nothing to ask" 'quiet && grep -q "takes the graphics driver for new enough" $L'
SWLPAD_LIKE_WINDOWS=1 run old; ck "on Windows: it asks, and nothing of it is touched" 'asked && ! grep -q "graphics driver" $L'
run other; ck "other code there: left alone" 'asked && grep -q "not found in this client, left as it is" $L'
cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS the question about old drivers" || exit 1
