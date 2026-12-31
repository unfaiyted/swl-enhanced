#!/bin/bash
# The markers of the client's own map in the real DLL: only the kinds ActionScript is not told about and only what that map draws; written again when something has changed and not else; nothing for another place; and a client that is not as expected is left alone.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
till() { local i=0; until eval "$1" 2>/dev/null || [ $i -ge 70 ]; do sleep .1; i=$((i+1)); done; [ $i -lt 70 ] || { echo "FAIL gave up waiting for: $1"; bad=1; }; }
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$1" >> "$T/ClientLog.txt"; }; pad() { echo "$1 0 0 ${2:-0}" > "$T/p.new"; mv "$T/p.new" "$T/pad.txt"; }
begin() { rm -rf "$T/Data"; mkdir -p "$U"; echo '<marks v="1" p="3140" ok="1"><m k="8"/></marks>' > "$U/marks.xml"; rm -f "$T/swlpad.log" "$T/out.txt" "$T/ClientLog.txt"; cp test/test.ini "$T/swlpad.ini"; cp build/swlpad_core.dll "$T/"; pad 0; FAKE_PAD=front FAKE_DO=$1 FAKE_MS=$2 ./test/headless.sh > /dev/null & H=$!; till 'grep -q "controller 0 connected" $T/swlpad.log'; say "front 1 0"; sleep 1.5; }
v() { sed 's/.* v="\([0-9]*\)".*/\1/' "$U/marks.xml"; }
begin marks 19000; ck "nobody asked: nothing there, also not the file of an earlier session" '[ ! -e $U/marks.xml ] && ! grep -q "marks:" $T/swlpad.log'
say "marks 41 3140"; till 'grep -q "ok=\"1\"" $U/marks.xml'; m=$(grep -o '<m [^>]*/>' "$U/marks.xml")
want='<m k="4" i="77" x="12.0" z="13.0" r="0" s="0" l="One long name that does not fit into sixteen" t="" b="" d="ShowMissionWaypoints"/>
<m k="8" i="3" x="700.5" z="410.0" r="0" s="0" l="" t="&lt;localized id=29867 category=51000 /&gt;" b="minimap_bank.tga" d="ShowShopWaypoints"/>
<m k="61" i="8" x="90.0" z="91.0" r="25" s="1" l="Champion" t="" b="" d=""/>
<m k="65" i="501" x="310.2" z="420.0" r="0" s="0" l="Somebody &amp; &quot;Co&quot;" t="" b="" d="ShowMissionWaypoints"/>'
ck "the four that the map draws and ActionScript does not get: $m" '[ "$m" = "$want" ]'; ck "one whole document" 'python3 -c "import sys, xml.dom.minidom as d; d.parse(sys.argv[1])" $U/marks.xml'
a=$(v); sleep 3; ck "nothing new: not written again" '[ "$(v)" = "$a" ]'; pad 0 1; sleep .15; pad 4000 1; sleep .15; pad 0
if till 'grep -q "giver walks" $T/out.txt'; then till 'grep -q "x=\"410.2\"" $U/marks.xml'; ck "somebody walks: written again, with a new number" '[ "$(v)" -gt "$a" ]'; fi
say "marks 42 3030"; till 'grep -q "p=\"3030\" ok=\"0\"" $U/marks.xml'; ck "another place than the client's: nothing of this one" '! grep -q "<m " $U/marks.xml'; say "marks 43 3140"; till 'grep -q "p=\"3140\" ok=\"1\"" $U/marks.xml'; wait $H
ck "few lines in the log: $(grep -c marks: $T/swlpad.log)" '[ $(grep -c "marks:" $T/swlpad.log) -le 6 ]'
begin nomarks 6000; say "marks 51 3140"; till 'grep -q "p=\"3140\" ok=\"-1\"" $U/marks.xml'; wait $H; ck "another client: said so, and left alone" 'grep -q "marks: this client is not as expected" $T/swlpad.log && ! grep -q "<m " $U/marks.xml'
rm -rf "$T/Data" "$T/ClientLog.txt" "$T/pad.txt"; [ $bad = 0 ] && echo "PASS marks" || { tail -30 "$T/swlpad.log"; exit 1; }
