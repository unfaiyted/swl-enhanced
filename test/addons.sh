#!/bin/bash
# Addons in the real DLL: found, listed, switched on and off, reloaded, drawn, told about the game, and kept off after a crash.
cd "$(dirname "$0")/.."; T=build/test; U="$T/Data/Gui/Custom/Flash/SwlPad"; A="$T/swlpad/addons"; rm -rf "$T/swlpad" "$T/Data"; mkdir -p "$U" "$A"/{test,plain,broken,crashy,"Bad Name"}; rm -f "$T/swlpad.log"
for n in test plain crashy "Bad Name"; do cp "$T/testaddon.dll" "$A/$n/addon.dll"; done; echo junk > "$A/broken/addon.dll"; touch "$A/crashy/starting"
printf '[Addon]\nTitle=Test & more\n[Settings]\nWord=moin\n' > "$A/test/addon.ini"; cp test/test.ini "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"
say() { printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - %s\n' "$@" >> "$T/ClientLog.txt"; }
till() { local i=0; until n=$(grep -c -- "$1" "$T/swlpad.log" 2>/dev/null); [ "${n:-0}" -ge "${2:-1}" ] || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; }
FAKE_MS=10000 ./test/headless.sh > /dev/null & H=$!
till "Present hooked"; till "game focus: 1"; for i in {1..40}; do grep -q Addons.test "$U/bar.xml" 2>/dev/null && break; sleep .1; done; sleep .5; early=$(grep -c "\[test\]" "$T/swlpad.log"); cp "$U/bar.xml" "$T/bar.first"
say "set 1 Addons.test=1" "set 2 Addons.crashy=1" "set 3 Addons.broken=1" "set 4 Addons.plain=1" "data 5 zone=Kingsmouth Town"; till "zone is" 2; till "cannot load"; till "did not survive"
say "set 6 Addons.plain=0"; till "\[plain\] goodbye"; [ -e "$A/test/starting" ] && young=1; cp "$T/testaddon.dll" "$A/test/addon.new"; mv "$A/test/addon.new" "$A/test/addon.dll"; till "\[test\] hello" 2
cp build/swlpad_core.dll "$T/c.new"; mv "$T/c.new" "$T/swlpad_core.dll"; till "\[test\] hello" 3
wait $H; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; L="$T/swlpad.log"
ck "found, but off until switched on" '[ "$early" = 0 ] && grep -q "addons: 4 found" $L'
ck "listed with a title" 'grep -q "k=\"Addons.test\" v=\"0\" t=\"Test &amp; more\"" $T/bar.first && ! grep -q "Bad" $T/bar.first && grep -q "Addons.test\" v=\"1\"" $U/bar.xml'
ck "reads its settings and saves" 'grep -q "\[test\] hello moin" $L && grep -q "Runs=yes" $A/test/saved.ini'
ck "told about the game" 'grep -q "\[test\] zone is Kingsmouth Town" $L'
ck "switched off" 'grep -q "addon plain: stopped" $L && ! grep -A99 "addon plain: stopped" $L | grep -q "\[plain\]"'
ck "reloaded with its file, and with the core" '[ $(grep -c "\[test\] hello" $L) = 3 ] && [ $(grep -c "\[test\] goodbye" $L) = 2 ]'
ck "a broken file is refused" 'grep -q "addon broken: cannot load" $L'
ck "stays off after a crash at start" 'grep -q "addon crashy: the game did not survive" $L && ! grep -q "\[crashy\]" $L'
ck "a good start is not taken for a crash" '[ ! -e $A/test/starting ]'
ck "the game's own drawing is untouched" 'grep -q "state kept 1" $T/out.txt && grep -q "resize 00000000" $T/out.txt'
python3 -I - "$T/frame.ppm" <<'P' || bad=1
import sys
d = open(sys.argv[1], 'rb').read(); W, H = map(int, d.split(None, 3)[1:3]); d = d[d.index(b'255\n') + 4:]; at = lambda x, y: tuple(d[(y * W + x) * 3:(y * W + x) * 3 + 3])
near = lambda a, b: all(abs(p - q) <= 2 for p, q in zip(a, b)); bg = at(W - 1, 0); r = 0
for what, ok in (('box where asked', near(at(101, 51), (0, 255, 0)) and near(at(179, 109), (0, 255, 0)) and at(98, 51) == bg and at(181, 80) == bg), ('see-through box on top', near(at(140, 80), (128, 127, 0))),
                 ('text drawn', 100 < sum(at(x, y) != bg for x in range(300, 420) for y in range(50, 80)) < 2500)): print('ok  ' if ok else 'FAIL', what, '' if ok else (at(101, 51), at(140, 80), bg)); r |= not ok
sys.exit(r)
P
command -v magick > /dev/null && magick "$T/frame.ppm" "$T/frame-addons.png"
rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt" "$T/bar.first"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS addons" || { cat $L; exit 1; }
