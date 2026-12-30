#!/bin/bash
# The line "Preparing shaders" of Perf in the real DLL, drawn into a game of ours without a window: is it there, in the middle, two thirds full? The picture stays in build/test/frame-progress.png.
cd "$(dirname "$0")/.."; T=build/test; A="$T/swlpad/addons/progress"; rm -rf "$T/swlpad" "$T/Data"; mkdir -p "$A" "$T/Data/Gui/Custom/Flash/SwlPad"; rm -f "$T/swlpad.log"
toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -shared -Isrc -o "$A/addon.dll" test/addon/progress.cpp -luser32 || exit 1
cp test/test.ini "$T/swlpad.ini"; : > "$T/ClientLog.txt"; cp build/swlpad_core.dll "$T/"; FAKE_MS=9000 ./test/headless.sh > /dev/null & H=$!
i=0; until grep -q "game focus: 1" "$T/swlpad.log" 2>/dev/null || [ $i -ge 80 ]; do sleep .1; i=$((i+1)); done; sleep .5; printf '[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - set 1 Addons.progress=1\n' >> "$T/ClientLog.txt"; wait $H; bad=0
python3 -I - "$T/frame.ppm" <<'P' || bad=1
import sys
d = open(sys.argv[1], 'rb').read(); W, H = map(int, d.split(None, 3)[1:3]); d = d[d.index(b'255\n') + 4:]; at = lambda x, y: tuple(d[(y * W + x) * 3:(y * W + x) * 3 + 3]); near = lambda a, b: all(abs(p - q) <= 3 for p, q in zip(a, b)); bg = at(W - 1, 0); x = (W - 300) // 2; r = 0; print('    ', W, H)
for what, ok in (('a dark ground in the middle, and nothing beside it', at(x + 20, 50) != bg and at(x - 4, 46) == bg and at(x + 304, 46) == bg), ('the bar is two thirds full', near(at(x + 20, 58), (0x9f, 0xb2, 0xcc)) and near(at(x + 190, 58), (0x9f, 0xb2, 0xcc)) and near(at(x + 202, 58), (0x2a, 0x33, 0x40)) and near(at(x + 284, 58), (0x2a, 0x33, 0x40))),
                 ('the text fits and stands in the middle', (lambda c: c and c[0] > x + 8 and c[-1] < x + 292 and abs(c[0] + c[-1] - W) <= 6)([i for i in range(x, x + 300) if any(sum(at(i, y)) > 450 for y in range(28, 52))]))): print('ok  ' if ok else 'FAIL', what); r |= not ok
sys.exit(r)
P
command -v magick > /dev/null && magick "$T/frame.ppm" "$T/frame-progress.png"; rm -rf "$T/swlpad" "$T/Data" "$T/ClientLog.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS progress" || { cat "$T/swlpad.log"; exit 1; }
