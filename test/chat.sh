#!/bin/bash
# The chat in the real DLL: heard, passed on, cleaned, kept over a reload of the core, and the game's own line brought up for Enter and /.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/press.txt" "$T/go.txt" "$T/closed.txt"; echo '<Chat><L n="900" w="Old" c="" f="" t="yesterday"/></Chat>' > "$U/chatall.xml"; cp "$U/chatall.xml" "$U/typed.xml"; cp "$U/chatall.xml" "$U/chat.xml.new"; cp test/test.ini "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; sleep 1.1
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 120 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 120 ] || { echo "gave up waiting for: $1"; tail -5 "$T/swlpad.log"; kill $H; wait $H 2>/dev/null; exit 1; }; }; key() { echo "$1" > "$T/p.new"; mv "$T/p.new" "$T/press.txt"; }
FAKE_DO=chat FAKE_MS=36000 FAKE_MAX=55 ./test/headless.sh > /dev/null & H=$!
Y="$U/typed.xml"; till 'grep -q "line 4" $U/chat.xml'; cp "$U/chat.xml" "$T/chat.first"; cat "$U"/typed.xml* "$U"/chat*.new >> "$T/chat.first" 2>/dev/null; key 0D; sleep .5; none=$(grep -c 'v="1"' "$Y")
say "front 0 0" "hidden 1 2"; till 'grep -q "w=\"[26]\"" $U/state.xml'; sleep .5; : > "$T/closed.txt"; key "0D 148 49 58 08"; till 'grep -q "v=\"1\".*a=\"Hi\" b=\"\"" $Y'; till 'grep -q "w=\"[37]\"" $U/state.xml'; key "25 41 09 0D"; till 'grep -q "v=\"0\" c=\"1\" s=\"1\" a=\"\" b=\"\"" $Y && grep -q "<S n=\"1\" .* h=\"-\" e=\"1\" l=\"Hai\"/>" $Y'; till 'grep -q "w=\"[26]\"" $U/state.xml'
say "enter 2 now"; sleep .4; key "BF 53 26 1B"; till 'grep -q "v=\"0\" c=\"1\" s=\"1\"" $Y && [ ! -e $T/press.txt ]'; sleep .7; kept=$(grep -c 'l="Hai"' "$Y"); I=$(sed -n 's/.*<S n="1" i="\([0-9]*\)".*/\1/p' "$Y")
say "chatline 2 $I again"; till 'grep -q " d=\"$I\"" $Y && ! grep -q Hai $Y'; key 0D; till 'grep -q "v=\"1\".*a=\"Hai\".* i=\"$I\"" $Y'; key 0D; till 'grep -q "<S n=\"2\" i=\"$I\" .*Hai" $Y'; say "chatline 2 $I done"; till '! grep -q "Hai\|<S" $Y'; gone=1; key "47"; sleep .3
till 'grep -q "line 6" $U/chat.xml'; cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till '[ $(grep -c "chat: listening" $T/swlpad.log) -ge 2 ]'; : > "$T/go.txt"; till 'grep -q "line 12" $U/chat.xml'; sleep .3; rm "$T/closed.txt"; sleep .4; say "hidden 2 1"; till 'grep -q "w=\"[04]\"" $U/state.xml'; sleep .4; say "hidden 3 3"; till 'grep -q "w=\"[26]\"" $U/state.xml'; sleep .4; : > "$T/closed.txt"; key BF; till 'grep -q "v=\"1\".*a=\"/\"" $Y'; key 1B; till 'grep -q "v=\"0\"" $Y'; say "type 4 /tell Ann "; till 'grep -q "v=\"1\".*a=\"/tell Ann \"" $Y'; key 1B; till 'grep -q "v=\"0\"" $Y'
# the keys that would bring up the game's own chat line, the mouse, and the controller in our window
S="$U/state.xml"; on() { till "grep -q 'v=\"1\".*$1' \$Y"; }; shut() { till 'grep -q "v=\"0\"" $Y && [ ! -e $T/press.txt ]'; }
say "chatfocus 5 2" "chatarea 6 0 0 5000 5000"; sleep .3; key 52; on 'o="r"'; key "48 75 7A 1B"; shut; key 454; on 'o="t"'; key 41; on 'a="a"'; say "type 7 /tell "; on 'a="/tell a"'; key 1B; shut; key 0D; on 'a=""'; key 41; on 'a="a"'; say "insert 7 [Old Lamp]"; on 'a="a \[Old Lamp\] "'; key 42; on 'a="a \[Old Lamp\] b"'; key 1B; shut; say "insert 8 [Old Lamp]"; on 'a="\[Old Lamp\] "'; key 1B; shut
# the game's own links while its window is hidden, and once more when it is not
link() { printf %s "$1" > "$T/l.new"; mv "$T/l.new" "$T/link.txt"; till '[ ! -e $T/link.txt ]'; sleep .2; }; R='7,8,9,20,1,1,1,2,3,4,10,11,12,13,4294967295,0,0,0'
link i; on 'a="\[Old Lamp\] ".* m="\[Old Lamp\]" k="1;i,10,10,177919,'"$R"'"'; key 41; on 'Lamp\] a"'; link b; on 'a="\[Old Lamp\] a \[My set\] ".* m="\[My set\]" k="2;b,8,8,177919,My set/0aZ+="'; link x; key 1B; shut
say "hidden 18 0"; till 'grep -q "w=\"[04]\"" $S'; sleep .3; link i; link b; say "hidden 19 2"; till 'grep -q "w=\"[26]\"" $S'; sleep .3
say "chatfocus 8 3"; sleep .3; key "BF 4A"; sleep .5; field=$(grep -c 'v="1"' "$Y"); say "chatfocus 9 0"; sleep .3; key 52; sleep .4; say "chatfocus 10 open"; on 'a=""'; key 4B; on 'a="k"'; key "1032032 801 802"; sleep .6; inside=$(grep -c 'v="1"' "$Y"); key "11F412C 801 802"; shut; key 0D; on 'a="k"'; key 1B; shut
say "screen 11 15"; till 'grep -q "m=\"15\"" $S'; key 47; on 'a="g"'; till 'grep -q "m=\"00\"" $S'; key 1B; shut; sleep .5; say "screen 12 15"; till 'grep -q "m=\"15\"" $S'; key "70 1B"; till 'grep -q "m=\"00\"" $S'; bar=$(grep -c 'v="1"' "$Y")
# a line of ours while a screen is open: only where Enter cannot answer anything
say "screen 13 10"; till 'grep -q "m=\"10\"" $S'; say "enter 14 now"; sleep .6; say "press 15 NONE"; till 'grep -q "m=\"00\"" $S'; sleep .4; [ -d "/proc/$H" ] && say "screen 16 02"; till 'grep -q "m=\"02\"" $S'; say "enter 17 now"; sleep .6
till '[ $(grep -c "<L " $U/chatall.xml) = 17 ] && grep -q "line 12 of" $U/chat.xml'; cp "$U/chatall.xml" "$T/chat.all"; say "set 20 Settings.Mode=2"; till '! ls $U | grep -q "^chat"'; say "set 21 Settings.Mode=0"; till 'grep -q "line 12 of" $U/chatall.xml && grep -q "line 12 of" $U/chat.xml'; cmp -s "$U/chatall.xml" "$T/chat.all"; same=$?
alive=$([ -d "/proc/$H" ] && command ls "$U" | grep -cE "^(chat|chatall|typed).xml$")
wait $H; bad=0; L="$T/swlpad.log"; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
ck "heard, with tab, channel and sender" 'grep -q "w=\"General\" c=\"Say\" f=\"Ann\" t=\"line 1 of the talk\"" $T/chat.first && grep -q "w=\"Combat\" c=\"Combat\" f=\"\" t=\"You hit Zombie for a rather long 1234 points\"" $T/chat.first'
ck "markup is gone, letters are right" 'grep -q "t=\"a &lt;b> &amp; c grüß é\"" $T/chat.first'
ck "an item in a line is passed on as numbers, over a reload too, and nothing else is a link" '[ $(grep -c "t=\"line 4 .Old Lamp. of the talk here\" h=\"[0-9:]*\" k=\"i,27,10,177919,7,8,9,20,1,1,1,2,3,4,10,11,12,13,4294967295,0,0,0\"" $T/chat.all) = 1 ] && [ $(grep -c " k=" $T/chat.all) = 1 ] && ! grep -q "itemref\|http" $T/chat.all'
ck "every message still reaches the game" 'grep -q "chat passed on 16" $T/out.txt'
ck "an answer of the game that is no message is heard, and passed on" '[ $(grep -c "w=\"Answers\" c=\"System\" f=\"\" t=\"You are not in that channel\"" $T/chat.all) = 1 ] && grep -q "answers passed on 1" $T/out.txt'
V=$(tr -d "\r" < "$T/out.txt" | sed -n "s/^chat window //p" | paste -sd";"); ck "the game's window: seen, unseen while hidden, seen when it is given back, unseen while open for sending ($V)" '[ "$V" = "drawn, takes the mouse;unseen, lets clicks through;drawn, takes the mouse;unseen, lets clicks through" ]'
ck "the game's window: everything else is drawn and hit every frame" '[ "$(tr -d "\r" < $T/out.txt | sed -n "s/^others drawn \([0-9]*\) hit \([0-9]*\),.*/\1 \2/p" | awk "{ print (\$1 > 100 && \$1 == \$2) }")" = 1 ]'
ck "what an earlier run left is dropped" '! grep -q yesterday $T/chat.first $T/chat.all'
ck "the game closes: nothing that was said or written stays in its folder, and until then it is there ($alive)" '[ "$alive" = 3 ] && ! ls $U | grep -qE "^(chat|typed)" && [ -e $U/state.xml ]'
ck "the game's own controls: the files are gone, and back with everything afterwards" '[ $same = 0 ]'
ck "history survives a reload of the core, nothing twice" '[ $(grep -c "line 1 of" $T/chat.all) = 1 ] && [ $(grep -c "line 12 of" $T/chat.all) = 1 ] && [ $(grep -c "<L " $T/chat.all) = 17 ]'
ck "no message is in the log" '! grep -q "of the talk\|Zombie" $L && grep -q "tab .General." $L'
K=$(tr -d "\r" < "$T/out.txt" | grep -E "^(key|polled)" | sed "s/ ext.//" | grep -v "polled Esc\|key BC\|key 65\|key 21\|key C0\|key 1B\|key 4D\|key 11" | paste -sd,); E=$(tr -d "\r" < "$T/out.txt" | grep -c "^key 1B"); Z=$(tr -d "\r" < "$T/out.txt" | grep -E "^(key|up|polled)" | awk '/^polled Esc/ { n++; if (was !~ /^key 1B/) far = 1 } { was = $0; if (/^key 1B/ && far == 1 && n == 1) far = 0 } END { print far ? "no" : n + 0 }')
ck "typing bar: left alone while the game shows its window" '[ $none = 0 ]'
ck "typing bar: the game sees only the Enter before, the one that sends, keys that are its own, and the Enter for a line while the bags are open, but none while a question is ($K)" '[ "$K" = "key 0D,key 0D,key 47,key 7A,key BF,key 4A,key 52,key 0D" ]'
ck "typing bar: Esc does not reach the game (only the pad's, $E, asked for next to it: $Z)" '[ $E = 1 ] && [ "$Z" = 1 ]'
P=$(tr -d "\r" < "$T/out.txt" | grep -E "^up (48|49|58|08|25|41|09|BF|53|26|10)" | paste -sd,)
ck "typing bar: letting go of a typed key does not reach the game either ($P)" '[ "$P" = "up BF" ]' # that one went to the text field
ck "typing bar: the message queue is covered" 'grep -q "typing: ready" $L'
M=$(tr -d "\r" < "$T/out.txt" | grep -E "^(click|middle)" | sed "s/ [0-9]*,/ /" | paste -sd" ")
ck "a text field of the game keeps the keyboard" '[ $field = 0 ]'; ck "mouse: a click on our window leaves the bar open, one beside it closes it and keeps the line" '[ $inside = 1 ]'
ck "mouse: the game gets every click, but not the middle button over our window ($M)" '[ "$M" = "click 50 click 300 middle 300 middle up 300" ]'
ck "a finished line stays in the file until the UI says what became of it: not sent, it waits in the bar; sent, it is gone" '[ $kept = 1 ] && [ "$gone" = 1 ]'
ck "controller in the chat: Esc leaves it, without opening the bar" '[ $bar = 0 ]'
X=$(tr -d "\r" < "$T/out.txt" | sed -n "s/^into the game's line: .*\[\(.*\)\].*/\1/p" | paste -sd,); ck "links of the game's own: into our bar while its window is hidden, into its line when it is not ($X)" '[ "$X" = "Old Lamp,My set" ] && ! grep -q "frame is broken" $T/out.txt'
ck "links of the game's own: its function always cleans up and goes on" 'tr -d "\r" < $T/out.txt | grep -q "^link b: made 5, freed 5, after it 2"'
ck "nothing typed is in the log" '! grep -q "Hai\|Lamp\|My set" $L'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/chat.first" "$T/chat.all" "$T/press.txt" "$T/go.txt" "$T/closed.txt" "$T/link.txt"; [ $bad = 0 ] && echo "PASS chat" || { cat "$L"; tr -d '\r' < "$T/out.txt" | tail -20; exit 1; }
