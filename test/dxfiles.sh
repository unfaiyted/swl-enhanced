#!/bin/bash
# Whose DirectX files the game uses (src/dxfiles.h), in the stand-in: Wine's own, Microsoft's in the game's folder, and on Windows nothing is said. About 15 s.
cd "$(dirname "$0")/.." || exit 1; T=build/test; L=$T/swlpad.log; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }; F="d3dcompiler_43 d3dx11_43 d3dx9_43"; away() { for n in $F; do rm -f "$T/$n.dll"; done; }; trap away EXIT
run() { cp build/swlpad_core.dll build/faultrep.dll "$T/"; cp test/test.ini "$T/swlpad.ini"; rm -rf "$T/swlpad/logs"; FAKE_DX=1 FAKE_PAD=none FAKE_MS=3500 ./test/headless.sh > /dev/null 2>&1; grep -a "_43.dll" "$T/out.txt"; grep -a "DirectX files\|SWL-404" $L; tools/swlbox.py "$T/swlpad/logs/0.box" > "$T/box.txt"; }
away; run; ck "Wine's own: said, with the code, also in the box" 'grep -q "DirectX files: 3 of 3 are Wine.s own" $L && [ "$(grep -c "code SWL-404: " $L)" = 1 ] && grep -q "SWL-404" $T/box.txt'
SWLPAD_LIKE_WINDOWS=1 run; ck "on Windows: nothing" '! grep -q "DirectX files\|SWL-404" $L'
if [ -f vendor/directx/d3dx11_43.dll ]; then for n in $F; do cp "vendor/directx/$n.dll" $T/; done; run; ck "Microsoft's: said, and no code" 'grep -q "DirectX files: all 3 are Microsoft.s" $L && ! grep -q "SWL-404" $L $T/box.txt'; rm "$T/d3dx9_43.dll"; run; ck "one of them missing" 'grep -q "DirectX files: 1 of 3 are Wine.s own" $L'; else echo "     (Microsoft's: left out, ./setup.sh fetches them)"; fi
rm -f "$T/box.txt"; cp test/test.ini "$T/swlpad.ini"; [ $bad = 0 ] && echo "PASS whose DirectX files" || exit 1
