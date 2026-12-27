#!/bin/bash
# The chat in the real DLL: heard, passed on, cleaned, kept over a reload of the core, and the game's own line brought up for Enter and /.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; rm -rf "$T/Data"; mkdir -p "$U"; rm -f "$T/swlpad.log" "$T/press.txt" "$T/go.txt"; echo '<Chat><L n="900" w="Old" c="" f="" t="yesterday"/></Chat>' > "$U/chatall.xml"; cp test/test.ini "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll build/faultrep.dll "$T/"; sleep 1.1
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 120 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 120 ] || { echo "gave up waiting for: $1"; tail -5 "$T/swlpad.log"; kill $H; wait $H 2>/dev/null; exit 1; }; }; key() { echo "$1" > "$T/p.new"; mv "$T/p.new" "$T/press.txt"; }
FAKE_DO=chat FAKE_MS=17000 ./test/headless.sh > /dev/null & H=$!
Y="$U/typed.xml"; till 'grep -q "line 4" $U/chat.xml'; cp "$U/chat.xml" "$T/chat.first"; key 0D; sleep .5; none=$(grep -c 'v="1"' "$Y")
say "hidden 1 2"; till 'grep -q "w=\"2\"" $U/state.xml'; key "0D 148 49 58 08"; till 'grep -q "v=\"1\".*a=\"Hi\" b=\"\"" $Y'; till 'grep -q "w=\"3\"" $U/state.xml'; key "25 41 09 0D"; till 'grep -q "v=\"0\" c=\"1\" s=\"1\" a=\"\" b=\"\" l=\"Hai\"" $Y'; till 'grep -q "w=\"2\"" $U/state.xml'
say "enter 2 now"; sleep .4; key "BF 53 26 1B"; till 'grep -q "v=\"0\" c=\"1\" s=\"1\"" $Y && [ ! -e $T/press.txt ]'; sleep .7; key "47"; sleep .3
till 'grep -q "line 6" $U/chat.xml'; cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till '[ $(grep -c "chat: listening" $T/swlpad.log) -ge 2 ]'; : > "$T/go.txt"; till 'grep -q "line 12" $U/chat.xml'; sleep .3; say "hidden 2 1"; till 'grep -q "w=\"0\"" $U/state.xml'; say "hidden 3 2"; till 'grep -q "w=\"2\"" $U/state.xml'; key BF; till 'grep -q "v=\"1\".*a=\"/\"" $Y'; key 1B; till 'grep -q "v=\"0\"" $Y'; say "type 4 /tell Ann "; till 'grep -q "v=\"1\".*a=\"/tell Ann \"" $Y'; key 1B; till 'grep -q "v=\"0\"" $Y'
wait $H; bad=0; L="$T/swlpad.log"; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
ck "heard, with tab, channel and sender" 'grep -q "w=\"General\" c=\"Say\" f=\"Ann\" t=\"line 1 of the talk\"" $T/chat.first && grep -q "w=\"Combat\" c=\"Combat\" f=\"\" t=\"You hit Zombie for a rather long 1234 points\"" $T/chat.first'
ck "markup is gone, letters are right" 'grep -q "t=\"a &lt;b> &amp; c grüß é\"" $T/chat.first'
ck "every message still reaches the game" 'grep -q "chat passed on 16" $T/out.txt'
ck "what an earlier run left is dropped" '! grep -q yesterday $T/chat.first $U/chatall.xml'
ck "history survives a reload of the core, nothing twice" '[ $(grep -c "line 1 of" $U/chatall.xml) = 1 ] && [ $(grep -c "line 12 of" $U/chatall.xml) = 1 ] && [ $(grep -c "<L " $U/chatall.xml) = 16 ]'
ck "no message is in the log" '! grep -q "of the talk\|Zombie" $L && grep -q "tab .General." $L'
K=$(tr -d "\r" < "$T/out.txt" | grep -E "^(key|polled)" | sed "s/ ext.//" | grep -v "key BC\|key 65\|key 21\|key C0\|key 1B\|key 4D\|key 11" | paste -sd,); E=$(tr -d "\r" < "$T/out.txt" | grep -c "^key 1B")
ck "typing bar: left alone while the game shows its window" '[ $none = 0 ]'
ck "typing bar: the game sees only the Enter before, the one that sends, and the key after ($K)" '[ "$K" = "key 0D,key 0D,key 47" ]'
ck "typing bar: Esc does not reach the game (only the pad's, $E)" '[ $E = 1 ]'
P=$(tr -d "\r" < "$T/out.txt" | grep -E "^up (48|49|58|08|25|41|09|BF|53|26|10)" | paste -sd,)
ck "typing bar: letting go of a typed key does not reach the game either ($P)" '[ -z "$P" ]'
ck "typing bar: the message queue is covered" 'grep -q "typing: ready" $L'
ck "nothing typed is in the log" '! grep -q "Hai" $L'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/chat.first" "$T/press.txt" "$T/go.txt"; [ $bad = 0 ] && echo "PASS chat" || { cat "$L"; tr -d '\r' < "$T/out.txt" | tail -20; exit 1; }
