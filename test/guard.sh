#!/bin/bash
# The guard of the launcher (src/guard.h) with the real loader: our part crashes, stands or is slow in a stand-in for the launcher, and the next start is as without us. What it decides is tried start by start in test/guard_test.cpp
cd "$(dirname "$0")/.."; T=build/test; LD=$T/swlpad_launcher.dll; LL=$T/swlpad_launcher.log; O=$T/out.txt; B=$T/swlpad/logs/launcher-0.box; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
fresh() { rm -rf "$T/swlpad" "$T/swlpad.log" "$LL" "$O" "$T/mouse.txt" "$T/pad.txt"; cp test/test.ini "$T/swlpad.ini"; cp "$T/fakelauncher.exe" "$T/ClientPatcher.exe"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; cp "$T/launcher_standin.dll" "$LD"; }
run() { FAKE_MS=${ms:-9000} FAKE_MAX=60 FAKE_PAD=n FAKE_EXE=ClientPatcher.exe ./test/headless.sh > /dev/null 2>&1; tools/swlbox.py "$B" > $T/box.txt 2>/dev/null; }
# Where the panel has to come, the stand-in waits for it, for 30 s at most: on a busy computer it is late, and that is no fault. Where it must not come, the time is fixed
see() { FAKE_PANEL=1 ms=30000 run; }
there='grep -q "our panel is there" $O && grep -q "entries as before: yes" $O'; out='! grep -qE "entries taken|something is drawn" $O && grep -q "time is up" $O'
fresh; see; ck "a short start: the panel is there, and nothing is counted" "$there"' && grep -q "our part of the launcher: good, 0 bad" $T/box.txt'; see; ck "and the next" "$there"
FAKE_FAULT=crash run; ck "our part crashes: the box says where" '! grep -q "time is up" $O && grep -q "it ended inside our part: reading the Flash" $T/box.txt && grep -q "tried, 0 bad" $T/box.txt'
V=$T/Data/Gui/Custom/Flash/SwlPad; mkdir -p "$V"; echo "<Chat/>" > "$V/chat.xml"; run; ck "the next start is without us" "$out"' && grep -q "left out, 1 bad" $T/box.txt'; ck "and what a game that crashed has left of the chat goes all the same" '[ ! -e $V/chat.xml ]'; rm -rf "$T/Data"; ck "the log says it, and why" 'grep -q "did not end well (it crashed" $LL && grep -q "left out this time" $LL && head -1 $LL | grep -q "^== run .*, launcher,"'
FAKE_FAULT=crash run; run; ck "a second crash: it stays out" "$out"' && grep -q "left out, 2 bad" $T/box.txt && grep -q "stays out until" $LL'; run; ck "also at the next start" "$out"' && grep -q "left out, 2 bad" $T/box.txt'
game() { rm -f "$T/swlpad.log"; printf '%s' "$1" > "$T/ClientLog.txt"; FAKE_MS=9000 FAKE_EXE=fakegame.exe ./test/headless.sh > /dev/null 2>&1 & H=$!; [ -z "$2" ] || { for i in {1..300}; do grep -q "game focus: 1" "$T/swlpad.log" 2>/dev/null && break; sleep .1; done; sleep 1; printf '%s\r\n' "$2" >> "$T/ClientLog.txt"; }; wait $H; rm -f "$T/ClientLog.txt"; }
game ""; ck "the game says it" 'grep -q "notice: Our panel stays out of the game" $T/swlpad.log'; game "" "[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - command 1 99999 "; ck "once; and /padlauncher lets it in again" '! grep -q "notice: Our panel stays" $T/swlpad.log && grep -q "the panel in the launcher: let in again" $T/swlpad.log'
see; ck "then the panel is back" "$there"' && grep -q "good, 0 bad" $T/box.txt'
FAKE_FAULT=crash run; cat "$LD" > "$T/new.dll"; mv "$T/new.dll" "$LD"; touch -d "2026-01-01" "$LD"; see; ck "another version is tried at once" "$there"
fresh; ms=12000 FAKE_FAULT=hang run; ck "our part stands for 6 s: it lets go, and the launcher goes on" 'grep -q "the launcher stands in our part, place 3" $LL && grep -q "time is up" $O && grep -q "entries as before: yes" $O && grep -q "let go by itself, 0 bad" $T/box.txt && grep -q "SWL-103" $T/box.txt'; run; ck "the next start is without us" "$out"' && grep -q "it stood or was slow" $LL'
fresh; ms=7000 FAKE_FAULT=slow run; ck "70 ms for each picture: it lets go" 'grep -q "our part is too slow here" $LL && grep -q "entries as before: yes" $O && grep -q "let go by itself" $T/box.txt'; F=$(sed -n "s/^frames //p" $O | tr -d '\r'); ck "and the launcher is quick again ($F pictures)" '[ "$F" -gt 200 ]'
fresh; FAKE_UPTIME=4080026 FAKE_FAULT=crash run; FAKE_UPTIME=4080030 run; ck "with Windows up for 47 days" "$out"' && grep -q "left out, 1 bad" $T/box.txt'
fresh; mkdir -p $T/swlpad; touch $T/swlpad/logs; see; ck "no box can be made: as before, without notes" "$there"; rm -f $T/swlpad/logs
fresh; head -c 60000 "$T/launcher_standin.dll" > "$LD"; run; ck "a DLL that does not load: said with its code, and not counted" 'grep -q "SWL-101" $T/box.txt && ! grep -q "bad starts" $T/box.txt'
# --- "Update now" was stopped after it had put itself aside: it goes back to its place. If both are there, the old one is only cleared away
U=$T/swlpad/swlpad_update; fresh; mkdir -p "$T/swlpad"; echo one > $U.old; ms=3500 run; ck "the program that updates is missing, its old one is there: put back" '[ "$(cat $U.exe)" = one ] && [ ! -e $U.old ]'; fresh; mkdir -p "$T/swlpad"; echo one > $U.old; echo two > $U.exe; ms=3500 run; ck "both are there: the old one goes" '[ "$(cat $U.exe)" = two ] && [ ! -e $U.old ]'
# --- each way a launcher can end, docs/client/launcher.md "The guard". counts: our part is left out the next time; not: it comes again, and nothing is counted
calm() { FAKE_FAULT= FAKE_HANDLER= FAKE_ENDS=; }; next() { calm; ms=3500 run; }; back() { calm; see; }; counts() { fresh; ms=${M:-6000} run; cp $T/box.txt $T/was.txt; cp $O $T/was.out; next; ck "counts: $1" "$out"' && grep -q "left out, 1 bad" $T/box.txt && grep -q "SWL-106" $T/box.txt && grep -q "code SWL-106" $LL'; }; not() { fresh; for k in 1 2 ${3:-}; do ms=${M:-5000} run; done; cp $T/box.txt $T/was.txt; back; ck "does not: $1" "$there"' && grep -q "good, 0 bad" $T/box.txt && ! grep -q "SWL-106" $T/box.txt $T/was.txt'; }
export FAKE_FAULT= FAKE_HANDLER= FAKE_ENDS=
for h in report quiet kill dialog caught; do FAKE_FAULT=crash:2500 FAKE_HANDLER=$h; M=9000 counts "our part crashes, and the launcher's own handler ($h) ends it"; done; ck "and the box says where, and the code" 'grep -q "SWL-106" $T/was.txt && grep -q "it ended inside our part: reading the Flash" $T/was.txt'
for h in "" quiet; do FAKE_FAULT=thread:2500 FAKE_HANDLER=$h; counts "a thread of ours crashes (handler: ${h:-none})"; done; for f in abort fast stack; do FAKE_FAULT=$f:2500 FAKE_HANDLER=quiet; counts "our part: $f"; done
for h in "" report quiet dialog caught; do FAKE_FAULT=crash:23000 FAKE_HANDLER=$h; M=30000 counts "our part crashes after 23 s (handler: ${h:-none})"; done; for f in thread abort; do FAKE_FAULT=$f:23000 FAKE_HANDLER=quiet; M=27000 counts "after 23 s: $f"; done
FAKE_ENDS=crash:2500 FAKE_HANDLER=quiet; counts "the launcher's own crash in the first 20 s, as nobody can tell whose it is"; FAKE_ENDS=outside:2500; counts "ended from outside in the first 20 s"; FAKE_ENDS=abort:2500; counts "the launcher gives up by itself in the first 20 s"
# after 20 s the launcher counts as sound, which is in the file about a second later: 21 s on a computer with nothing else to do. 30 s, so that a busy one gets there, too
for e in crash thread abort outside; do FAKE_ENDS=$e:30000 FAKE_HANDLER=quiet; M=34000 not "after 30 s, the launcher's own: $e"; done
for e in exit exit1 self; do FAKE_ENDS=$e:2000; not "an ordinary end, three times within 2 s: $e" x 3; done
printf '#!/bin/sh\n"$1" "$2"; sleep 7\n' > $T/both.sh; chmod +x $T/both.sh; export TOGETHER=./both.sh; FAKE_ENDS=again:2000; not "it starts itself anew, as after an update of it, three times" x 3; unset TOGETHER
fresh; FAKE_FAULT=crash:2500 FAKE_HANDLER=quiet; run; touch -d "2026-02-02" $T/ClientPatcher.exe; back; ck "the launcher was updated after a crash: tried at once" "$there"
# --- /padlauncher while the launcher is still there, without a window: it writes its box once a second. And the launcher is opened again before the old one has gone
fresh; FAKE_FAULT=crash:2000 FAKE_HANDLER=quiet; run; next; FAKE_FAULT=crash:2000 FAKE_HANDLER=quiet; run; FAKE_FAULT= FAKE_HANDLER=; : > $T/ClientLog.txt; cp $T/fakegame.exe $T/SecretWorldLegendsDX11.exe; rm -f $T/swlpad.log
cat > $T/both.sh <<'X'
#!/bin/sh
FAKE_MS=90000 "$1" ClientPatcher.exe > launcher.txt 2>&1 & for i in $(seq 200); do grep -q window launcher.txt && break; sleep .1; done; sleep 2; FAKE_MS=14000 "$1" SecretWorldLegendsDX11.exe; cp swlpad/logs/launcher-0.box after.box; echo SECOND; FAKE_PANEL=1 FAKE_MS=30000 exec "$1" ClientPatcher.exe
X
chmod +x $T/both.sh; (for i in {1..300}; do grep -q "game focus: 1" "$T/swlpad.log" 2>/dev/null && break; sleep .1; done; sleep 1.5; printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - command 1 99999 \r\n' >> $T/ClientLog.txt) & H=$!
rm -f $T/launcher.txt; TOGETHER=./both.sh FAKE_MAX=85 ./test/headless.sh > /dev/null 2>&1; wait $H; tools/swlbox.py $T/after.box > $T/box.txt; ck "/padlauncher while the launcher still runs: seconds later the box still says so" 'grep -q "let in again" $T/swlpad.log && ! grep -qE "left out|[1-9] bad" $T/box.txt'; cp $O $T/was.out; sed -i "1,/^SECOND/d" $O; ck "the launcher opened again at once, the old one still there: the panel is in it" 'grep -q SECOND $T/was.out && ! grep -q "time is up" $T/launcher.txt && '"$there"; back; ck "and the panel is back" "$there"
rm -f "$T/SecretWorldLegendsDX11.exe" "$T/both.sh" "$T/after.box" "$T/launcher.txt" "$T/ClientLog.txt"
# --- no box of its own: our log is held by another launcher, or by a scanner
fresh; FAKE_FAULT=crash:2000 FAKE_HANDLER=quiet; run; next; FAKE_FAULT=crash:2000 FAKE_HANDLER=quiet; run; next; cat > $T/both.sh <<'X'
#!/bin/sh
FAKE_MS=14000 "$1" ClientPatcher.exe > launcher.txt 2>&1 & sleep 4; FAKE_MS=5000 exec "$1" ClientPatcher.exe
X
chmod +x $T/both.sh; TOGETHER=./both.sh FAKE_MAX=40 ./test/headless.sh > /dev/null 2>&1; ck "a second launcher while our part is out: out in both" "$out"' && ! grep -qE "entries taken" $T/launcher.txt && grep -q "No note of this start could be made" $LL'; rm -f "$T/both.sh" "$T/launcher.txt" "$T/was.txt" "$T/was.out"
rm -rf "$T/swlpad" "$T/ClientPatcher.exe" "$LD" "$T/box.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS guard" || { tail -20 "$LL"; exit 1; }
