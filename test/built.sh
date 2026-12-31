#!/bin/sh
# Was what lies in build/ made from the sources as they are now? Otherwise the tests of the DLL would try an older one and call it good.
# usage: test/built.sh          the key (the tests that begin with find build themselves, so their files are not in it): all sources of the DLLs, of the addons and of the stand-in game, build.sh, the compiler, and what the problem report knows of our logs (tools/forms.py). build.sh writes it to build/made (the DLLs) and build/test/made (what only the tests need) when it is through
#        test/built.sh check    says so and fails if one of the two is of something else
cd "$(dirname "$0")/.." || exit 1
key() { { echo "$SWL_VERSION"; tools/forms.py; stat -L -c '%n %s %Y' toolchain/bin/i686-w64-mingw32-clang++; { echo build.sh; echo where.sh; find src third_party addons test/addon -type f ! -name '*.md'; find test -maxdepth 1 -type f ! -name '*.md' ! -name '*.sh' ! -name 'find*'; } | LC_ALL=C sort | tr '\n' '\0' | xargs -0 sha1sum; } 2>&1 | sha1sum | cut -c1-16; }
[ "$1" = check ] || { key; exit; }
k=$(key); for f in build/made build/test/made; do [ "$(cat $f 2>/dev/null)" = "$k" ] || { echo "FAILED: build/ was not made from the sources as they are now, run ./build.sh test first"; exit 1; }; done
