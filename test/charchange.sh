#!/bin/bash
# The way back to the character list, with everything Perf has switched on: login, list, world, list, world, list, and the core started anew while the list is there. The made-up game must go on after each step.
# It has none of the client's drawing, files or jobs. So this only shows that our own parts stand it a second time: the check of clips, the login state, the pad, the addon's threads.
cd "$(dirname "$0")/.."; T=build/test; A="$T/swlpad/addons/perf"; L="$T/swlpad.log"; rm -rf "$T/Data" "$T/swlpad" "$T/Scripts"; mkdir -p "$T/Data/Gui/Custom/Flash/SwlPad" "$A"; rm -f "$L" "$T/out.txt" "$T/login.txt" "$T/end.txt"; : > "$T/ClientLog.txt"
cp build/addons/perf/* "$A/"; { cat "$A/addon.ini"; sed -n '/^\[Options\]/,$ s/^\([A-Za-z]*\)=[^|]*|b|.*/\1=1/p' "$A/options.ini"; } > "$T/i.new"; mv "$T/i.new" "$A/addon.ini"
sed "s/PointerMode=0/PointerMode=1\nLoginClip=2/; /FrontEnd=0/d" test/test.ini > "$T/swlpad.ini"; printf '\n[Addons]\nperf=1\n' >> "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; echo "0 0 0" > "$T/pad.txt"
bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; count() { local c; c=$(grep -c -- "$1" "$2" 2>/dev/null); echo "${c:-0}"; }
till() { local i=0; until eval "$1" 2>/dev/null; do [ $i -lt 600 ] && kill -0 $H 2>/dev/null || return 1; sleep .1; i=$((i+1)); done; }
state() { local n; to=$1; n=$(count "^state $1:" "$T/out.txt"); echo "$1" > "$T/l.new"; mv "$T/l.new" "$T/login.txt"; ck "$2" 'till "[ \$(count \"^state $to:\" $T/out.txt) -gt $n ]" && kill -0 $H'; sleep "${3:-1}"; }
FAKE_PAD=front FAKE_DO=login FAKE_SIZE=1600x900 FAKE_MS=400000 FAKE_MAX=420 ./test/headless.sh > /dev/null & H=$!
ck "Perf is there" 'till "grep -q \"addon perf: \" $L"'; sleep 3; state 1 "login"; state 6 "character list, the first time" 2; state 12 "in the world" 4
for i in 2 3; do state 1 "back to the login" .3; state 5 "on the way"; state 6 "character list, time $i" 2; [ $i = 3 ] || state 12 "in the world again" 3; done
n=$(count "RELOADED" "$L"); cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; ck "the core starts anew on the list" 'till "[ \$(count RELOADED $L) -gt $n ]"'; state 12 "and into the world"; state 6 "and to the list once more" 2
: > "$T/end.txt"; ck "the game ends" 'till "! kill -0 $H" || ! kill -0 $H 2>/dev/null'; kill -0 $H 2>/dev/null && pkill -P $H; wait $H
ck "it never stood still for 5 s" '! grep -q "====" "$A/hang.txt"'; ck "no crash" '! grep -qi "crash" "$L"'; echo "     $(grep -c ": on" "$L") switches said they are on"
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt" "$T/login.txt" "$T/end.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS charchange" || { tail -30 "$L"; exit 1; }
