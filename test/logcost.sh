#!/bin/bash
# Does anybody who logs ever wait? The times of a line and of a step for the caller, before and now, also with a slow disk; and that no line is lost without being counted. Without a window.
cd "$(dirname "$0")/.."; D=build/test/logcost; bad=0; ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
W="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental/files/bin"; export WINEPREFIX="${TESTPFX:-$PWD/build/test/pfx}" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; mkdir -p "$WINEPREFIX"; trap '"$W/wineserver" -k 2>/dev/null; tools/winedone' EXIT
rm -rf $D; mkdir -p $D; cp build/test/logcost.exe $D/; (cd $D && env -u DISPLAY -u WAYLAND_DISPLAY timeout -k 2 120 "$W/wine" logcost.exe > out.txt 2> /dev/null); r=$?; tr -d '\r' < $D/out.txt; ck "it ran to its end" '[ $r = 0 ]'
python3 -I - $D/new.log <<'P'; ck "each line is whole, in its order, and what is missing was counted" '[ $? = 0 ]'
import re, sys
l = open(sys.argv[1], 'rb').read().decode().split('\r\n'); assert l.pop() == ''; stamp = re.compile(r'\d\d:\d\d:\d\d\.\d{3} '); assert all(stamp.match(x) for x in l); l = [x[13:] for x in l]
lost = sum(int(m[1]) for x in l if (m := re.match(r'(\d+) lines were dropped here', x))); said = [x for x in l if 'were dropped here' not in x]
print('     %d lines written, %d dropped and counted' % (len(said), lost)); assert len(said) + lost == 3000 + 3000 + 2000 + 12000 + 2, len(said) + lost
assert l[-1] == 'the last one' and set(l[-2]) == {'x'} and lost > 1000
for t in range(4):
    n = [int(x.split()[-1]) for x in said if x.startswith('thread %d ' % t)]; assert n == sorted(set(n))
P
[ $bad = 0 ] && echo "PASS who logs never waits"; exit $bad
