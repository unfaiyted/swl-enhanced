#!/bin/bash
# "/perf record" in the real DLL: a whole run in a folder of its own, over a new start of the addon, a game that is closed, and its own end.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; L="$T/swlpad.log"; P="$A/perf"; O="$T/out.txt"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
# await <what> <condition>: waits for what the next step needs, however busy the computer is. If it does not come in 2 minutes, or the game is gone, that is said here, where it went wrong, and nothing more is waited for.
await() { local from=$SECONDS; until eval "$2"; do [ $lost = 0 ] || return 1; if [ $((SECONDS-from)) -ge ${WAIT:-120} ] || ! kill -0 $H 2>/dev/null; then echo "FAIL waited in vain for $1 after $((SECONDS-from)) s, $(kill -0 $H 2>/dev/null && echo "the game still runs" || echo "the game is gone")"; bad=1; lost=1; return 1; fi; sleep .1; done; }
till() { local w="$1" m=${2:-1} f="${3:-$L}"; await "\"$w\", $m times" '[ $(count "$w" "$f") -ge $m ]'; } # till <words> [how often] [file]
count() { local c; c=$(grep -c -- "$1" "${2:-$L}" 2>/dev/null); echo "${c:-0}"; }
game() { lost=0; began=$SECONDS; env FAKE_MS=${MS:-600000} FAKE_MAX=660 "$@" ./test/headless.sh > /dev/null & H=$!; } # it ends when done_ says so, not after a time
done_() { local from=$SECONDS; : > "$T/end.txt"; while kill -0 $H 2>/dev/null && [ $((SECONDS-from)) -lt ${WAIT:-120} ]; do sleep .1; done; if kill -0 $H 2>/dev/null; then echo "FAIL the game does not end (build/test/fakegame.exe comes from ./build.sh test)"; bad=1; pkill -P $H; fi; wait $H; rm -f "$T/end.txt"; echo "     the game played $((SECONDS-began)) s"; }
ask() { local i; for i in $(seq 20); do word "$1"; for _ in $(seq 40); do [ $(count "$2") -ge ${3:-1} ] && return; sleep .1; done; done; till "$2" ${3:-1}; } # ask <words> <answer> [how often it stands there then]: said again after 4 s, as a word is lost while the addon starts anew, and /perf has nothing to say in its first second
word() { q=$((q+1)); say "command $q $(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/perf" | tr -d "\r") $1"; }

put() { for kv in "$@"; do if grep -q "^${kv%%=*}=" "$P/addon.ini"; then sed -i "s/^${kv%%=*}=.*/$kv/" "$P/addon.ini"; else printf '%s\n' "$kv" >> "$P/addon.ini"; fi; done; } # the switches are not in the file as it comes
begin() { rm -rf "$T/swlpad" "$T/Data" "$T/Scripts"; mkdir -p "$U" "$P"; rm -f "$L" "$O" "$T/end.txt"; cp build/addons/perf/* "$P/"; put Record=0 Watch=0 "$@"; cp test/test.ini "$T/swlpad.ini"; printf '\n[Addons]\nperf=1\n' >> "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"; q=10; }
R() { command ls -d "$P"/recordings/*/ 2> /dev/null | tail -${1:-1} | head -1; }   # the newest folder
second() { m=$((m+1)); t=$((t+1000)); say "meter $m s $t 60 90 800 ${1:-4} 0 40 2 4 7 0 0 0 | $((t-300)):${1:-4}:0:3"; sleep 1; }   # what our interface says each second
m=0; t=5000
begin; game FAKE_DO=perf; till "chat command /perf"; till "only you tilt"; ask "record stop" "nothing is being recorded"; say "front 1 0" "data 5 zoneid=7720" "data 6 zone=Steps to Niflheim" "data 7 name=Somebody" "data 8 uistart=1000" "data 9 combat=0"; word "record"; till "Perf: recording, for up to two hours"
say "meter 90 b 5000" "meter 91 n p 0 chat: drawing" "meter 92 n g 0 life and values, yours" "meter 93 e 5000 2.5"; for _ in 1 2 3 4; do second; done; word "record"; till "it is recording already"; word "record now"; till "record stop ends it"; word "ab limit"; till "not while a recording runs"; say "data 10 combat=1"; for _ in 1 2 3 4 5 6 7 8; do second 30; done; say "meter 94 m $t p 0:300:40:9" "data 11 combat=0"
put Every=29; till "chat command /perf" 2; for _ in 1 2 3; do second; done; ask "record stop" "Perf: recorded"; till "Perf: recorded"; till "The report: swlpad"; D=$(R); n=$(command ls -d "$P"/recordings/*/ | wc -l); n1=$(count "nothing is being recorded"); word "record stop"; till "nothing is being recorded" $((n1+1)); word "record"; till "Perf: recording, for up to two hours" 2; second; second; kill_=$(R); say "chat 1"; done_; echo "     the first: $D"
ck "one folder for a recording, also over a new start of the addon" '[ "$n" = 1 ] && grep -q "the addon was let go" "$D/events.csv" && grep -q "the addon was started again" "$D/events.csv"'
ck "all files are there, and each line has all cells" 'for f in hitches seconds steps parts memory events; do awk -F, "NR == 1 { n = NF } NF != n { bad = 1 } END { exit bad || NR < 2 }" "$D/$f.csv" || { echo "     $f.csv"; false; } || break; done && [ -s "$D/frames.bin" ] && [ -s "$D/about.txt" ] && [ -s "$D/report.txt" ]'
ck "the long frames, with what the threads did" 'awk -F, "NR > 1 && \$2 >= 60 { n++ } END { exit n < 2 }" "$D/hitches.csv" && awk -F, "NR > 1 && (\$14 == \"main\" || \$14 == \"render\") { n++ } END { exit n < 3 }" "$D/ways.csv"'
ck "what our interface says is in it" 'grep -q "^[0-9]*,30,chat: drawing,3" "$D/steps.csv" && grep -q ",part,chat: drawing,300,40,9" "$D/parts.csv" && grep -q ",60,90,800,30,chat: drawing," "$D/seconds.csv"'
ck "the fight, the zone" 'grep -q ",fight," "$D/events.csv" && grep -q "zone,7720 Steps to Niflheim" "$D/events.csv"'
ck "the report says first how busy other programs were" 'head -5 "$D/report.txt" | grep -q "Other programs kept .* processors busy"'
ck "no names of people" '! grep -rqi Somebody "$P/recordings"'
ck "about five lines at the end" '[ $(grep -A8 "Perf: recorded" $L | grep -c "Perf: recorded\|  Fights:\|  Hitches:\|  Our interface:\|The report:") = 5 ]'
ck "Perf asks our interface to measure, and to end it" 'grep -q "\[meter\]" "$U/say.xml" || grep -q "meter" $L'
ck "what a recording needs is taken back: nothing in Perf's own files" '! [ -e "$P/frames.csv" ] && ! [ -e "$P/perf.csv" ] && ! grep -q "still busy" $L'
ck "a game that ends in a recording: all until the last second is there" '[ ! -e "$kill_/report.txt" ] && [ $(wc -l < "$kill_/seconds.csv") -ge 2 ]'
grep "The recording itself" "$D/report.txt" | sed 's/^/     /'; [ $bad = 0 ] || { cat "$D/report.txt"; tail -n 5 "$D"/*.csv; }
rm -rf build/recording-test; cp -r "$D" build/recording-test
# the long report, tools/recording: the same numbers as the short one, also from files that break off in the middle, and two side by side
long=$(tools/recording build/recording-test 2>&1); ck "tools/recording reads it, with the same frames a second and hitches" '[ "$(sed -n "s/^all  *[0-9]* *\([0-9]*\) .*/\1/p" "$D/report.txt" | head -1)" = "$(sed -n "s/^  all .* s *\([0-9.]*\) fps.*/\1/p" <<< "$long" | xargs printf %.0f)" ] && grep -q "^Hitches: $(($(grep -c . "$D/hitches.csv")-1))," <<< "$long" && sed -n 2p <<< "$long" | grep -q "Other programs kept" && grep -q "in it: ours, by our own clock" <<< "$long"'
cp -r build/recording-test build/recording-cut; for f in frames.bin seconds.csv hitches.csv ways.csv; do truncate -s -7 build/recording-cut/$f; done; ck "tools/recording: also from files that break off" 'tools/recording build/recording-cut | grep -q "^Hitches: "'
ck "tools/recording: two side by side, and it says how busy others were" 'tools/recording build/recording-test build/recording-cut | grep -q "Under about the same load" && awk -F, -v OFS=, "NR == 1 { for (i = 1; i <= NF; i++) if (\$i == \"others_cores\") c = i } NR > 1 && \$c != \"\" { \$c += 9 } 1" "$D/seconds.csv" > build/recording-cut/seconds.csv && tools/recording build/recording-test build/recording-cut | grep -q "NOT UNDER THE SAME LOAD"'; rm -rf build/recording-cut
: > "$T/ClientLog.txt"; rm -f "$L" "$T/end.txt"; q=30; put RecordSeconds=6
game FAKE_DO=perf; till "chat command /perf"; till "only you tilt"; say "front 2 0" "data 15 zoneid=7720"; till "the recording ended because the game was closed"; till "The report: swlpad"; first=$([ -s "$kill_/report.txt" ] && echo 1); word "record"; till "Perf: recording, for up to two hours"; till "ended because its time was up"; till "The report: swlpad" 2; done_
ck "the next game brings it to its end and says so" '[ "$first" = 1 ]'; ck "it ends by itself when its time is up" '[ -s "$(R)/report.txt" ] && [ "$(R)" != "$kill_" ]'
# a mark without a recording: the seconds before it are there
: > "$T/ClientLog.txt"; rm -f "$L" "$T/end.txt"; q=50; game FAKE_DO=perf; till "chat command /perf"; till "only you tilt"; say "front 3 0" "data 25 zoneid=7720" "data 26 zone=Steps to Niflheim" "data 27 name=Somebody" "data 28 uistart=2000" "data 29 combat=0" "data 30 world=1"; till "the last seconds are kept for a mark"; sleep 6; word "mark here"; till "Perf: marked as here"; sleep 2; word "mark"; till "is noted beside here"; till "Perf: kept here"; M=$(command ls -d "$P"/marks/*_here | tail -1)
word "record"; till "Perf: recording, for up to two hours"; word "mark inside"; till "marked as inside in the recording"; sleep 2; word "record stop"; till "The report: swlpad"; done_; grep "Perf: kept\|the last seconds are kept" $L | sed 's/^/     /'; grep "^Keeping" "$M/about.txt" | sed 's/^/     /'
ck "a mark without a recording: a folder that reads like one" '[ -s "$M/report.txt" ] && grep -q ",mark,here" "$M/events.csv" && grep -q "a moment that was marked" "$M/report.txt" && tools/recording "$M" | grep -q "^Hitches: "'
ck "the seconds before the mark are in it" 'awk "/^ *0:[0-9]*  here/ { split(\$1, a, \":\"); ok = a[2] >= 4 } END { exit !ok }" "$M/report.txt"'
ck "a mark in a recording is in its report" 'grep -q "  inside" "$(R)/report.txt" && grep -q ",mark,inside" "$(R)/events.csv"'
ck "no names of people in it" '! grep -rqi Somebody "$P/marks"'; ck "all was put back" '! grep -q "still busy\|not everything was put back" $L'
[ $bad = 0 ] || grep "perf" $L | tail -30
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/Scripts"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS record" || { tail -20 $L; exit 1; }
