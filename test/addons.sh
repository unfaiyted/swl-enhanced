#!/bin/bash
# Addons in the real DLL: found, listed, switched on and off, reloaded, drawn, told about the game, and kept off after a crash.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; rm -rf "$T/swlpad" "$T/Data"; mkdir -p "$U" "$A"/{watch,test,plain,broken,crashy,once,"Bad Name",lua,loop,late,old,future}; rm -f "$T/swlpad.log"
for n in test plain crashy once "Bad Name"; do cp "$T/testaddon.dll" "$A/$n/addon.dll"; done; cp "$T/testaddon6.dll" "$A/old/addon.dll"; cp "$T/testaddon99.dll" "$A/future/addon.dll"; cp test/addon/lua/*.lua "$A/lua/"; cp build/addons/watch/* "$A/watch/"; sed -i "s/^Every=.*/Every=10/" "$A/watch/addon.ini"; cp -r build/addons/notes "$A/"; printf '[Settings]\nWord=4\nFlag=0\n' > "$A/lua/addon.ini"; echo "while true do pcall(function() while true do end end) end" > "$A/loop/main.lua"; echo "local n = 0 swl.frame(function(c) n = n + 1 if n == 5 then error('on purpose') end end)" > "$A/late/main.lua"; echo junk > "$A/broken/addon.dll"; echo 2 > "$A/crashy/starting"; touch "$A/once/starting"; rm -rf "$T/Scripts"; mkdir "$T/Scripts"; echo "/say hello" > "$T/Scripts/mine"; printf '/setoption SwlPadArgs "x"\n' > "$T/Scripts/stale"; printf '[Options]\nWord=A word|n|5|0|10|1\nBad=x\n' > "$A/test/options.ini"
printf '[Addon]\nAbout=One line & more\nGroups=First, Second\nNew=1\n[Word]\nGroup=Second\nName=word\nAbout=What <it> does\nMeasured=1 %% here\nState=nogain\nRecommended=6\nLater=x\n' > "$A/test/cards.ini"
printf '\nDoit=Do it|c|tester do it now\n' >> "$A/test/options.ini"
printf '[Addon]\nTitle=Test & more\n[Settings]\nWord=moin\n' > "$A/test/addon.ini"; cp test/test.ini "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
till() { local i=0; until n=$(grep -c -- "$1" "$T/swlpad.log" 2>/dev/null); [ "${n:-0}" -ge "${2:-1}" ] || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; }
FAKE_MS=20000 ./test/headless.sh > /dev/null & H=$!
till "Present hooked"; till "game focus: 1"; for i in {1..40}; do grep -q Addons.test "$U/bar.xml" 2>/dev/null && break; sleep .1; done; sleep .5; early=$(grep -c "\[test\]" "$T/swlpad.log"); cp "$U/bar.xml" "$T/bar.first"
say "set 45 Addons.watch=1" "set 48 Addons.old=1" "set 49 Addons.future=1"; say "set 1 Addons.test=1" "set 2 Addons.crashy=1" "set 3 Addons.broken=1" "set 4 Addons.plain=1" "set 41 Addons.lua=1" "set 44 Addons.notes=1" "set 42 Addons.loop=1" "set 43 Addons.late=1" "data 5 zone=Kingsmouth Town"; till "zone is" 2; till "cannot load"; till "did not survive"
id=$(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/tester" | tr -d "\r"); cp "$T/Scripts/tester" "$T/script.seen"; ls "$T/Scripts" > "$T/scripts.on"; say "watch: loaded bank, 3 in all" "chat: private words" "command 20 $id do it now" "command 21 9999 no"; till "typed <do it now>"; for i in {1..40}; do [ -e "$T/Scripts/luacmd" ] && break; sleep .1; done; say "command 22 $(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/luacmd" | tr -d "\r") one two"; till "cmd <one two>"; say "command 23 $(sed -n "s/.*SwlPadCommand //p" "$T/Scripts/note" | tr -d "\r") buy potions"; till "on purpose"; for i in {1..30}; do grep -q "said" "$U/say.xml" 2>/dev/null && break; sleep .1; done; cp "$U/say.xml" "$T/say.seen"; for i in {1..30}; do grep -q "Addons.late.*r=\"2\"" "$U/bar.xml" && break; sleep .1; done; for i in {1..40}; do grep -q "Addons.broken.*r=\"2\"" "$U/bar.xml" && break; sleep .1; done; cp "$U/bar.xml" "$T/bar.on"; e() { sed -n "s/.*<E e=\"\([0-9]*\)\" w=\"[12]\" t=\"$1\".*/\1/p" "$T/bar.on" | tail -1; }; say "command 24 $(e Wave) 50000 42 0" "command 25 $(e "Lua greets") 50000 43 1"; till "greets 50000"; page() { say "addon $1 $2"; for i in {1..30}; do grep -q "n=\"$1\"" "$U/addon.xml" 2>/dev/null && break; sleep .1; done; cp "$U/addon.xml" "$T/page.$2"; }; page 71 test; page 72 watch; page 75 notes; say "addon 73 ../test" "addon 74 nobody"
echo 'return {word = "new"}' > "$A/lua/part.lua"; say "set 6 Addons.plain=0" "set 46 Addons.once=1"; till "\[once\] hello"; say "set 47 Addons.crashy=1"; till "\[crashy\] hello"; till "lua hello new"; till "\[plain\] goodbye"; [ -e "$A/test/starting" ] && young=1; cp "$T/testaddon.dll" "$A/test/addon.new"; mv "$A/test/addon.new" "$A/test/addon.dll"; till "\[test\] hello" 2
cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till "\[test\] hello" 3; till "game focus: 1" 2; sleep .6; say "set 7 Addon.test.Word=11" "set 8 Addon.test.Other=1" "set 12 Addon.test.Doit=1" "set 9 Addon.test.Word=7"; till "\[test\] hello 7"; chmod a-w "$A/test/addon.ini"; say "set 10 Addon.test.Word=3"; till "Word could not be set to 3"; chmod u+w "$A/test/addon.ini"; say "set 11 Addon.test.Word=7"; ls "$T/Scripts" > "$T/scripts.late"
wait $H; mv "$T/swlpad.log" "$T/first.log"; cp "$U/bar.xml" "$T/bar.one"; ls "$T/swlpad/run" | grep _test_ > "$T/run.seen"; printf 'Other=A box|b|1\n[Windows]\nWord=6\n' >> "$A/test/options.ini"; cp "$A/test/addon.ini" "$T/addon.one"; sed -i '/^Word=/d' "$A/test/addon.ini" # and once more, as on real Windows
SWLPAD_LIKE_WINDOWS=1 FAKE_MS=6000 ./test/headless.sh > /dev/null & H=$!; till "\[test\] hello"; wait $H; mv "$T/swlpad.log" "$T/windows.log"; ls "$T/swlpad/run" > "$T/run.then"; mv "$T/first.log" "$T/swlpad.log"; cp "$T/bar.one" "$U/bar.xml"; mv "$T/addon.one" "$A/test/addon.ini"
bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; L="$T/swlpad.log"
ck "another default for real Windows" 'grep -q "\[test\] hello 6" $T/windows.log && ! grep -q "hello 6" $L'
ck "copies run from the game's folder, and the next start clears them away" '[ -s $T/run.seen ] && ! grep -qxFf $T/run.seen $T/run.then'
ck "found, but off until switched on" '[ "$early" = 0 ] && grep -q "addons: 12 found" $L'
ck "listed with a title" 'grep -q "k=\"Addons.test\" v=\"0\" t=\"Test &amp; more\"" $T/bar.first && ! grep -q "Bad" $T/bar.first && grep -q "Addons.test\" v=\"1\"" $U/bar.xml'
ck "reads its settings and saves" 'grep -q "\[test\] hello moin" $L && grep -q "Runs=yes" $A/test/saved.ini'
ck "told about the game" 'grep -q "\[test\] zone is Kingsmouth Town" $L'
ck "chat command: only free and proper names" 'grep -q "\] commands 10000" $L && [ "$(cat $T/Scripts/mine)" = "/say hello" ]'
ck "chat command: script written, stale one gone" 'grep -q "^/setoption SwlPadArgs \"%1 %2 %3 %4 %5 %6 %7 %8 %9\"" $T/script.seen && grep -qx pad $T/scripts.on && ! grep -qx stale $T/scripts.on && grep -q "<C n=\"tester\" h=\"a test\"/>" $T/bar.on'
ck "chat command: reaches the addon with its words" '[ $(grep -c "typed <do it now>" $L) = 1 ]'
ck "menu for a player: entries listed, changed and taken away, four at most" 'grep -q "\[test\] entries 10111101" $L && grep -q "<E e=\"[0-9]*\" w=\"1\" t=\"Wave\" h=\"\"/>" $T/bar.on && grep -q "w=\"2\" t=\"Late &amp; &quot;more&quot;\" h=\"only &lt;friends>\"" $T/bar.on && ! grep -q "t=\"\(Early\|Three\|Five\)\"" $T/bar.on'
ck "menu for a player: the entry hears who, in Lua too" '[ $(grep -c "person <50000 42 0>" $L) = 1 ] && grep -q "\[lua\] greets 50000+43+1" $L'
ck "addons built for interface 6 go on working, those for a later one are refused" 'grep -q "\[old\] asked with 6" $L && grep -q "addon old: started" $L && grep -q "addon future: made for another version" $L && ! grep -q "\[future\] asked" $L'
ck "options: listed, broken line reported" 'grep -q "k=\"Addon.test.Word\" v=\"moin\" t=\"A word\" y=\"n\" d=\"5\" a=\"0\" b=\"10\" s=\"1\"" $T/bar.on && grep -q "cannot read Bad" $L'
ck "options: only allowed values are saved, the addon restarts" 'grep -q "^Word=7" $A/test/addon.ini && ! grep -q Other $A/test/addon.ini && grep -q "\[test\] hello 7" $L && ! grep -q "hello 11" $L && grep -qx tester $T/scripts.late'
ck "a row that does something: on the page with its command, never a setting" 'grep -q "<O k=\"Doit\" y=\"c\" a=\"0\" b=\"0\" s=\"0\" v=\"\" d=\"tester do it now\" t=\"Do it\"" $T/page.test && ! grep -q "Addon.test.Doit" $U/bar.xml $T/bar.first && ! grep -q Doit $A/test/addon.ini'
ck "options: a file that cannot be written: the log says so, and nothing is said to be set" 'grep -q "addon test: Word could not be set to 3" $L && ! grep -q "addon test: Word=3" $L'
ck "one line about an addon is listed, its long texts are not" 'grep -q "Addons.test\" v=\"1\" t=\"Test &amp; more\" r=\"1\" i=\"One line &amp; more\"/>" $T/bar.on && ! grep -q "What &lt;it" $T/bar.on'
ck "the page of an addon: groups, cards, commands" 'grep -q "<Addon n=\"71\" k=\"test\" r=\"1\" t=\"Test &amp; more\" i=\"One line &amp; more\" g=\"First|Second\">" $T/page.test && grep -q "<O k=\"Word\" y=\"n\" a=\"0\" b=\"10\" s=\"1\" v=\"moin\" d=\"5\" t=\"A word\" g=\"Second\" n=\"word\" i=\"What &lt;it> does\" m=\"1 % here\" z=\"nogain\" e=\"6\"/>" $T/page.test && grep -Eq "<C n=\"note\" d=\"1[0-9][0-9]\" h=" $T/page.notes && grep -q "<O k=\"Slow\"" $T/page.watch && [ "$(python3 -c "import sys,xml.dom.minidom as m;print(len(m.parse(sys.argv[1]).getElementsByTagName(sys.argv[2])))" $T/page.watch O)" = 5 ]'
ck "the settings are still there for the UI after addons have come and gone" 'grep -q "k=.Settings.PointerMode" $T/bar.on && grep -q "k=.Bar.Scale" $T/bar.on && grep -q "k=.Bar.Scale" $T/bar.one'
ck "state is shown" 'grep -q "Addons.test\" v=\"1\".*r=\"1\"" $T/bar.on && grep -q "Addons.broken\" v=\"1\".*r=\"2\"" $T/bar.on'
ck "switched off" 'grep -q "addon plain: stopped" $L && ! grep -A99 "addon plain: stopped" $L | grep -q "\[plain\]"'
ck "reloaded with its file, and with the core" '[ $(grep -c "\[test\] hello moin" $L) = 3 ]'
ck "a broken file is refused" 'grep -q "addon broken: cannot load" $L'
ck "stays off after a crash at start" 'grep -q "addon crashy: the game did not survive" $L && ! sed "/addon crashy: turned on again/,\$d" $L | grep -q "\[crashy\]"'
ck "and the player is told, and can turn it on again" 'grep -q "notice: The game ended early twice, so these addons stay off: crashy" $L && grep -q "Addons.crashy\" v=\"1\".*r=\"3\"" $T/bar.on && grep -q "\[crashy\] hello" $L'
ck "one start that was cut short is tried again" 'grep -q "addon once: its last start was cut short" $L && grep -q "\[once\] hello" $L && [ ! -e $A/once/starting ]'
ck "a good start is not taken for a crash" '[ ! -e $A/test/starting ]'
ck "Lua: settings, saving, other files" 'grep -q "\[lua\] lua hello part 5 false 0" $L'
ck "Lua: restarts when any of its files changes" 'grep -q "\[lua\] lua goodbye" $L && grep -q "\[lua\] lua hello new 5 false 1" $L'
ck "Lua: no files, programs or foreign code" 'grep -q "\[lua\] shut nil,nil,nil,nil,nil,nil,nil,nil,nil" $L && grep -q "\[lua\] no way out false" $L'
ck "Lua: game data and timers" 'grep -q "\[lua\] zone nil to Kingsmouth Town" $L && grep -q "\[lua\] third tick" $L'
ck "Lua: chat command with words, and an answer in the chat" 'grep -q "\[lua\] cmd <one two> one+two" $L && grep -q "t=\"said &lt;one>\"" $T/say.seen'
ck "Lua: the notes example keeps a note" 'grep -q "^Note1=buy potions" $A/notes/saved.ini && ! grep -q "\[notes\] stopped" $L'
ck "Lua: an endless loop is stopped" 'grep -q "\[loop\] stopped by an error.*took too long" $L'
ck "Lua: an error stops only that script, and the menu knows" 'grep -q "\[late\] stopped by an error: main.lua:1: on purpose" $L && grep -q "Addons.late\" v=\"1\".*r=\"2\"" $T/bar.on'
cp "$A/watch/watch.log" "$T/watch.seen"; ck "watch: memory, frames and what the UI does, but no typed words" 'grep -q "memory: [1-9][0-9]* MB free (largest gap [1-9]" $T/watch.seen && grep -q "ui: watch: loaded bank" $T/watch.seen && ! grep -q "private\|do it now" $T/watch.seen'
ck "the game's own drawing is untouched" 'grep -q "state kept 1" $T/out.txt && grep -q "resize 00000000" $T/out.txt'
python3 -I - "$T/frame.ppm" <<'P' || bad=1
import sys
d = open(sys.argv[1], 'rb').read(); W, H = map(int, d.split(None, 3)[1:3]); d = d[d.index(b'255\n') + 4:]; at = lambda x, y: tuple(d[(y * W + x) * 3:(y * W + x) * 3 + 3])
near = lambda a, b: all(abs(p - q) <= 2 for p, q in zip(a, b)); bg = at(W - 1, 0); r = 0
for what, ok in (('box where asked', near(at(101, 51), (0, 255, 0)) and near(at(179, 109), (0, 255, 0)) and at(98, 51) == bg and at(181, 80) == bg), ('see-through box on top', near(at(140, 80), (128, 127, 0))),
                 ('drawn by Lua', near(at(530, 70), (0, 0, 255))),
                 ('text drawn', 100 < sum(at(x, y) != bg for x in range(300, 420) for y in range(50, 80)) < 2500)): print('ok  ' if ok else 'FAIL', what, '' if ok else (at(101, 51), at(140, 80), bg)); r |= not ok
sys.exit(r)
P
command -v magick > /dev/null && magick "$T/frame.ppm" "$T/frame-addons.png"
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/bar.first" "$T/bar.on" "$T/say.seen" "$T/Scripts" "$T"/scripts.* "$T/script.seen" "$T/bar.one" "$T/windows.log" "$T"/run.* "$T/watch.seen" "$T"/page.*; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS addons" || { cat $L; exit 1; }
