#!/bin/bash
# What the loader notes when the game ends badly (src/crashnote.h, src/session.h): a program that really crashes, in many ways. Without a window, so without a display. And that the program's own way to deal with it goes on as without us.
cd "$(dirname "$0")/.."; D=build/test/crash; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"; trap '"$W/wineserver" -k 2>/dev/null; tools/winedone' EXIT
fresh() { rm -rf "$D"; mkdir -p "$D"; cp build/faultrep.dll "$D/"; cp build/test/crashgame.exe "$D/SecretWorldLegendsDX11.exe"; cp build/test/latecrash.dll "$D/"; }
run() { local t0=$(date +%s%N); (cd "$D" && env -u DISPLAY -u WAYLAND_DISPLAY nice -n 2 timeout -k 2 ${max:-25} "$W/wine" SecretWorldLegendsDX11.exe "$@" > out.txt 2>/dev/null); r=$?; T=$((($(date +%s%N) - t0) / 1000000)); N=$D/swlpad/logs/0.crash.txt; }
fld() { python3 -I -c "import struct,sys; b=open('$D/swlpad/logs/${2:-0}.box','rb').read(); f=dict(zip('size pid started boot alive picture steps end code zone cores asked e v windows loop leaving module offset'.split(), struct.unpack_from('<IIQQIIIIIIIi32s24sIIIII', b, 8))); print(hex(f['$1']) if '$1'=='code' else f['$1'])"; }
whole='tr -d "\r" < $N | grep -q "^that is all of it$"'; its='grep -q "its own handler" $D/out.txt && ! grep -q AGAIN $D/out.txt && grep -q reported $D/out.txt && grep -q "client reported a crash" $D/swlpad.log'
fresh; run fine; ck "a normal end: no note, and marked as closed" '[ $r = 0 ] && [ ! -s $N ] && [ "$(fld end)" = 1 ] && grep -q "the handler before is another one" $D/out.txt; [ $? = 1 ]'
for k in null thread heap loader call two; do fresh; run $k; ck "$k: the note is there and whole" "$([ $k = heap ] && echo 'grep -q "^other threads" $N' || echo "$whole")"; # with the heap locked Windows cannot name the other threads
   ck "$k: marked as a crash, and the program's own way goes on" "$([ $k = two ] && echo 'grep -q reported $D/out.txt' || echo "$its") && [ \"\$(fld end)\" = 2 ]"; echo "     $T ms"; done
fresh; run null; ck "what, where, registers, the way there, DLLs with versions, other threads" 'grep -q "^code c0000005 writing 0" $N && grep -qE "^at SecretWorldLegendsDX11.exe\+[0-9a-f]+" $N && grep -qE "^eax [0-9a-f]+ ebx" $N && grep -qE "^  from .*SecretWorldLegendsDX11.exe\+" $N && grep -qE "^  faultrep.dll [0-9a-f]+ [0-9a-f]+ [0-9a-f]+ version 1,2,0,0" $N && [ "$(grep -c "^thread .* at " $N)" -ge 4 ]'; [ -z "$KEEP" ] || cp $N $D/swlpad.log build/
ck "its own handler gets the real reason" 'grep -q "with the right code" $D/out.txt'; ck "code and time in the box" '[ "$(fld code)" = 0xc0000005 ] && [ "$(fld alive)" -ge 400 ]'
fresh; run call; ck "a jump to nowhere" 'grep -qE "^code c0000005 (running|reading) 10" $N && grep -qE "^at \?10" $N && grep -qE "^  from .*SecretWorldLegendsDX11.exe\+" $N'
fresh; (max=15 run stack); ck "a stack that has run out: Wine ends the thread without asking anybody, with or without us (Windows: the workflow); the sign of life goes on" '[ "$(fld alive)" -ge 3000 ] && [ "$(fld end)" = 0 ] && [ ! -s $N ]'
fresh; run begin; ck "before the program has begun" "$whole"' && [ "$(fld end)" = 2 ]'
fresh; run custom; ck "an exception of its own" "$whole"' && grep -q "^code e06d7363" $N'
fresh; run abort; ck "abort: the program ends itself" "$whole"' && grep -q "^The game ended itself" $N && [ "$(fld end)" = 3 ] && [ $r = 3 ]'
fresh; run caught; ck "it ends another program: nothing of ours" '[ ! -s $N ] && [ "$(fld end)" = 1 ]'
fresh; (max=12 run killed); ck "ended from outside: no note, still marked as running, with its time" '[ ! -s $N ] && [ "$(fld end)" = 0 ] && [ "$(fld alive)" -ge 800 ]'
fresh; run still; ck "stood still, then ended" '[ "$(fld picture)" = 1 ] && [ "$(fld alive)" -ge 9000 ]'
# --- breaking while it closes, and what the launcher asks about
fresh; run quit; ck "a crash after the game was told to end: noted, and known as that" "$whole"' && [ "$(fld end)" = 2 ] && [ "$(fld leaving)" = 1 ] && [ "$(fld offset)" -gt 0 ]'; was=$(fld module)-$(fld offset); run quit; ck "the same place is the same the next time" '[ "$(fld module)-$(fld offset)" = $was ]'; run null; ck "and another crash is not marked as closing" '[ "$(fld leaving)" = 0 ]'
fresh; run fine 0; f=$T; run later 0; ck "a DLL breaks when the process has no other threads any more: noted, without waiting for ours" "$whole"' && [ "$(fld end)" = 2 ] && [ "$(fld leaving)" = 1 ] && [ $T -lt $((f + 2000)) ]'; echo "     $T ms, a normal end $f ms"
fresh; run mended; ck "the program's own handler repairs it and goes on: a normal end" 'grep -q mended $D/out.txt && grep -q ends $D/out.txt && [ "$(fld end)" = 1 ]'
fresh; run judge 0; grep WRONG -A1 $D/out.txt; ck "what is asked about, and what is not" 'grep -q "all judged" $D/out.txt'
# --- the last five starts
fresh; for i in 1 2 3 4 5 6 7; do run $([ $i = 3 ] && echo null || echo fine 0); echo "start $i" >> $D/swlpad.log; done; ck "the logs of the last five starts, the crash with its own" '[ "$(ls $D/swlpad/logs/*.log | wc -l)" = 5 ] && grep -q "start 7" $D/swlpad.log && grep -q "start 6" $D/swlpad/logs/1.log && grep -q "start 2" $D/swlpad/logs/5.log && [ "$(find $D/swlpad/logs -name "*.crash.txt" -size +0 | paste -sd,)" = $D/swlpad/logs/4.crash.txt ] && [ "$(fld end 4)" = 2 ]'
{ echo "the beginning"; yes "a line of a long log with nothing in it" | head -c 3000000; echo; echo "the end"; } > $D/swlpad.log; run fine 1500; ck "a long log keeps its beginning and its end" '[ $(stat -c %s $D/swlpad/logs/1.log) -lt 310000 ] && [ "$(head -1 $D/swlpad/logs/1.log)" = "the beginning" ] && [ "$(tail -1 $D/swlpad/logs/1.log)" = "the end" ]'
fresh; (cd $D; env -u DISPLAY "$W/wine" SecretWorldLegendsDX11.exe fine 5000 > first.txt 2>/dev/null) & sleep 3; run null; ck "a second copy at the same time leaves the first one its files" '[ ! -s $N ] && [ ! -e $D/swlpad/logs/1.box ]'; wait; ck "and the first ends normally" 'grep -q ends $D/first.txt && [ "$(fld end)" = 1 ]'
# --- a folder nobody can write to, and a full disk
fresh; chmod a-w $D; (cd $D; env -u DISPLAY "$W/wine" SecretWorldLegendsDX11.exe null 2>/dev/null) > build/test/crash.txt; chmod u+w $D; ck "a folder that is only for reading: the program's own way goes on" 'grep -q "its own handler" build/test/crash.txt && grep -q reported build/test/crash.txt && [ ! -e $D/swlpad ]'
fresh; ln -s /dev/full $D/swlpad.log; mkdir -p $D/swlpad/logs; run null; ck "a log that cannot be written" 'grep -q reported $D/out.txt'
[ $bad = 0 ] && echo "PASS a crash is noted, and nothing is changed by it"; exit $bad
