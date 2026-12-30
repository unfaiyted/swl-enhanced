#!/bin/bash
# The addon "perf" in the real DLL: its table, its switches (on, compared, put back), configurations, and a client that is not as expected.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; L="$T/swlpad.log"; P="$A/perf"; O="$T/out.txt"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
till() { local i=0; until n=$(grep -c -- "$1" "${3:-$L}" 2>/dev/null); [ "${n:-0}" -ge "${2:-1}" ] || [ $i -ge ${4:-100} ]; do sleep .1; i=$((i+1)); done; }
word() { q=$((q+1)); say "command $q $(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/perf" | tr -d "\r") $1"; }
put() { for kv in "$@"; do if grep -q "^${kv%%=*}=" "$P/addon.ini"; then sed -i "s/^${kv%%=*}=.*/$kv/" "$P/addon.ini"; else printf '%s\n' "$kv" >> "$P/addon.ini"; fi; done; } # the switches are not in the file as it comes
begin() { rm -rf "$T/swlpad" "$T/Data" "$T/Scripts"; mkdir -p "$U" "$P"; rm -f "$L" "$O"; cp build/addons/perf/* "$P/"; put Record=1 Watch=1 Every=3 Block=3 EachBlock=2 Drop=1 Pairs=4 EachPairs=2 LimitFps=30 "$@"; cp test/test.ini "$T/swlpad.ini"; printf '\n[Addons]\nperf=1\n' >> "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"; q=10; }
begin Cores=1 Query=1 Walk=0 First=0
FAKE_DO=perf FAKE_MS=66000 FAKE_MAX=90 ./test/headless.sh > /dev/null & H=$!
till "Present hooked"; till "cores: on"; till "query: on"; till "chat command /perf"; say "data 5 zone=Kingsmouth Town" "data 6 zoneid=3030" "data 14 name=Somebody" "data 7 uistart=1000" "data 8 combat=1"; till ",3030," 1 "$P/perf.csv"; say "data 9 zoneid=5060" "data 11 zone=Agartha"; till ",zone,1," 1 "$P/perf.csv"; say "data 10 zoneid=3030" "data 12 zone=Kingsmouth Town"; till ",zone,2," 1 "$P/perf.csv"; word ""; till "free for anything new"
word "mark here, now"; till "here-now" 1 "$P/perf.csv"; word heaps; till "all of it is in heaps.csv"; word "config save both"; till "both saved"; word "config"; till "none: all off"; word "ab limit"; till "comparing limit"; till "limit, 4 pairs" 1 "$L" 330; cp "$P/results.txt" "$P/results.csv" "$T/"
word "ab each cores query"; till "comparing cores, query"; till "cores, 2 pairs"; word "stop"; till "stopped before the first pair"; left=$(grep -a "^Left=" "$P/saved.ini" | tr -d '\r'); word "config save both"; sleep .5; put Query=0; till "addon perf: started" 2; till "query: on" 1; sleep .7; word "config load both"; till "configuration both"
say "set 1 Addons.perf=0"; till "addon perf: stopped" 3; wait $H
ck "a table with a line every few seconds" '[ $(wc -l < "$P/perf.csv") -ge 5 ] && [ $(head -1 "$P/perf.csv" | tr , "\n" | wc -l) = $(tail -1 "$P/perf.csv" | tr , "\n" | wc -l) ]'
ck "frames, processor time and memory are in it" 'awk -F, "NR > 2 && \$9 > 50 && \$10 > 20 && \$10 < 400 && \$20 > 20 && \$22 > 100 && \$26 > 3 && \$27 > 10 { f = 1 } END { exit !f }" "$P/perf.csv"'
ck "/perf heaps: owners, and together what Windows counts" 'awk -F, "NR > 1 && NF != 11 { bad = 1 } \$3 == \"heap\" { h++ } \$3 == \"stacks\" { t = \$9 } \$3 ~ /^(client|heap|stacks|files|unknown)\$/ { s += \$7 } END { exit !(!bad && h && t > 3 && s > 30000) }" "$P/heaps.csv" && grep -q "^[^,]*,3030,.*,Kingsmouth Town" "$P/heaps.csv"'
ck "zone number and name, fight and time since the UI started, but no names of people" 'awk -F, "\$5 == 3030 && \$6 > 0 && \$4 >= 0 { f = 1 } END { exit !f }" "$P/perf.csv" && grep -q ",Kingsmouth Town" "$P/perf.csv" && grep -q "3030 Kingsmouth Town" "$T/results.txt" && grep -q "zone 3030 Kingsmouth Town" $L && ! grep -q "^[^,]*,[^,]*,[^,]*,[^,]*,5060,.*Kingsmouth" "$P/perf.csv" && grep -q "^[^,]*,[^,]*,[^,]*,[^,]*,5060,.*,Agartha" "$P/perf.csv" && ! grep -qi Somebody "$P"/*.csv "$P"/*.txt'
ck "the threads are looked at in long frames, each line whole, and /perf says what it cost" 'grep -q "long frames: written into frames.csv" $L && grep -q "long frames written down in frames.csv" $L && cp "$P/frames.csv" build/frames-test.csv && awk -F, "NF != 18 { bad = 1 } NR > 1 && \$12 >= 33 && (\$13 == \"main\" || \$13 == \"render\") { f++ } END { exit bad || f < 3 }" "$P/frames.csv"'
ck "the Flash lists are counted: 2 windows, 5 and 2 entries" 'awk -F, "\$30 == 2 && \$31 == 7 && \$32 == 5 { f = 1 } END { exit !f }" "$P/perf.csv"'
ck "a line at each change of zone, with the visit, and one for /perf that also says the memory" 'grep -q "^[^,]*,[^,]*,[^,]*,[^,]*,5060,.*,zone,1," "$P/perf.csv" && grep -q "^[^,]*,[^,]*,[^,]*,[^,]*,3030,.*,zone,2," "$P/perf.csv" && grep -q ",perf,2," "$P/perf.csv" && grep -q "MB free for anything new" $L'
ck "a mark, once and without anything that breaks the table" '[ $(grep -c "here-now" "$P/perf.csv") = 1 ]'
ck "the render thread is the one that works, not the one that shows" 'awk -F, "\$18 > 1.2 && \$18 < 5 && \$19 < \$18 { f = 1 } END { exit !f }" "$P/perf.csv"'
ck "the threads are moved" 'grep "^perf main" $O | grep -qv "main 1 show"'
ck "the flags are changed" 'grep -q "flags 00" $O'
ck "both come back, and stay back once it is off" 'all=$(sed -n "s/^perf begins with show \([0-9a-f]*\).*/\1/p" $O); [ -n "$all" ] && grep "^perf main" $O | tail -1 | grep -q "main 1 show $all flags 11"'
ck "the limit is kept, and the comparison finds it" 'awk -F, "\$3 == \"limit\" { exit !(\$8 > 28 && \$8 < 31 && \$13 < -30 && \$16 == -1) }" "$T/results.csv" && grep -q "fps: -[0-9.]* % (between.*worse" $L && grep -q "^limit " "$T/results.txt"'
ck "what a comparison can show is said before" 'grep -q "this shows gains from about 3 % in a calm place, 8 %" $L && grep -q "from about 5 % in a calm place, 10 %" $L'; ck "configurations that are there from the start, without what this client does not allow" 'grep -q "speed: .*(cores" $L && ! grep "  speed: " $L | grep -q "limit\|query"'
ck "after a comparison the switches are as before" 'grep -A400 "limit, 4 pairs" $L | grep -q "comparing cores, query"'
ck "stopping early says so, and what is left is remembered" 'grep -q "stopped before the first pair" $L && grep -q "too few to say" $L && [ "$left" = "Left=query" ]'
ck "a configuration is saved and loaded" 'grep -q "configuration both: cores, query" $L && grep -q "^Query=1" "$P/addon.ini" && grep -q "^Limit=0" "$P/addon.ini"'
ck "the addon is let go" '[ $(grep -c "addon perf: stopped" $L) -ge 3 ] && ! grep -q "still busy" $L'; ck "not slow" '! grep -q "addon perf: slow" $L'
[ $bad = 0 ] || { grep "perf" $L; grep "^perf" $O; tail -3 "$P/perf.csv"; cat "$T/results.txt"; }
begin Record=0 Pairs=2; FAKE_DO=perf FAKE_MS=40000 ./test/headless.sh > /dev/null & H=$!; till "first: on"; sleep 1; say "data 5 zoneid=3030" "data 6 zone=Kingsmouth Town" "data 7 combat=1"; sleep 4; word "mark here"; word ""; till "On: " 1 "$L" 150; word "ab limit"; till "limit, 2 pairs" 1 "$L" 150; sleep 1; wait $H
ck "Record off: no table is written, nothing is counted for one" '! ls "$P"/perf*.csv "$P"/spikes*.csv "$P"/memory*.csv 2> /dev/null | grep -q . && grep -q "how the game runs: off" $L && ! grep -q "Flash lists:\|tidying after" $L'
ck "Record off: /perf counts from then on, and says the memory" 'grep -q "Perf: counting for 10 seconds" $L && grep -q "Perf: [1-9][0-9]* fps.*zone 3030 Kingsmouth Town" $L && grep -q "MB free for anything new" $L'
ck "Record off: a comparison works" 'grep -q "limit, 2 pairs of 3 s. [1-9][0-9]* fps without, [23][0-9] with" $L && [ -s "$P/results.csv" ]'
[ $bad = 0 ] || grep "perf" $L
begin; ck "no switch is set in the file as it comes" '! grep -qE "^(Cores|Query|Look[A-Za-z]*|Latent)=" "$P/addon.ini"'; sed -i "s/^\(LookLamps=.*\)|0/\1|1/" "$P/options.ini"; # a default has one place: options.ini
 FAKE_DO=perf FAKE_MS=14000 ./test/headless.sh > /dev/null & H=$!; till "lamps: on"; sleep 2; say "set 1 Addons.perf=0"; till "addon perf: stopped"; sleep 1; say "set 2 Addons.perf=1"; till "lamps: on" 2; sleep 1; wait $H
ck "a switch about drawing: on, back when the addon goes, on again" '[ "$(grep -o "lamps [0-9]*" $O | uniq | tr -d "\r" | head -4 | paste -sd,)" = "lamps 10,lamps 5,lamps 10,lamps 5" ] && ! grep -q "still busy" $L'
[ $bad = 0 ] || { grep "perf" $L; grep "^perf" $O; }
begin Query=1; echo "time,other" > "$P/perf.csv"; echo "old line" >> "$P/perf.csv"; FAKE_MS=14000 ./test/headless.sh > /dev/null & H=$!; till "query stays off"; till "." 2 "$P/perf.csv"; till "chat command /perf"; word "try limit"; till "now (2 of 12)" 1 "$L" 120; word "stop"; wait $H
ck "a table with other columns is put aside" 'grep -q "old line" "$P/perf.old.csv" && ! grep -q "old line" "$P/perf.csv" && [ $(head -1 "$P/perf.csv" | tr , "\n" | wc -l) = $(tail -1 "$P/perf.csv" | tr , "\n" | wc -l) ]'
ck "a try: rounds, and a word when it is stopped" 'grep -q "now (1 of 12)" $L && grep -q "now (2 of 12)" $L && grep -q "limit: only 0 pairs, too few to say" $L'
ck "another client: the switch refuses, the lists are not counted, the table is written all the same" 'grep -q "query stays off, this client is not as expected" $L && grep -q "Flash lists: not counted" $L && grep -q "render thread: not found" $L && awk -F, "NR == 2 { exit !(\$30 == -1 && \$9 > 30) }" "$P/perf.csv"'
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/Scripts" "$T"/results.*; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS perf" || { tail -40 $L; exit 1; }
