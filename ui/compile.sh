#!/bin/bash
# usage: compile.sh <mtasc folder> <output.swf> <mtasc arguments ...>
# mtasc sometimes says only "zlib_deflate..." and leaves 8 bytes: its garbage collector moved the memory of the compression while that was still in use. With a large heap it has no reason to.
# What it wrote is stored unpacked: the client would unpack it at every start and /reloadui, 4 to 6 ms for the large one, and the disk has room.
# Should it happen all the same, a class that nobody uses changes the moment.
export OCAMLRUNPARAM=s=8M
M=$1; O=$2; shift 2; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for n in 0 40 90 150 230 330 450 610 800 1030 1300; do
  rm -f "$O"; if [ $n = 0 ]; then R=$("$M/bin/mtasc" -swf "$O" "$@" 2>&1); r=$?; else
    python3 -I -c 'import random, sys; random.seed(5); print("class SwlPadFiller {" + "".join("static var p%d:String = \"%030x\"; " % (i, random.getrandbits(120)) for i in range(int(sys.argv[1]))) + "}")' $n > "$T/SwlPadFiller.as"
    R=$("$M/bin/mtasc" -swf "$O" -cp "$T" "$@" "$T/SwlPadFiller.as" 2>&1); r=$?; fi
  case "$R" in zlib_*) continue;; esac
  [ -z "$R" ] || echo "$R"; [ $r = 0 ] && [ -s "$O" ] && [ "$(stat -c %s "$O")" -gt 1000 ] && python3 -I - "$O" <<'P'
import sys, zlib, struct
p = sys.argv[1]; d = open(p, 'rb').read()
if d[:3] == b'CWS':
    b = zlib.decompress(d[8:]); assert struct.unpack_from('<I', d, 4)[0] == len(b) + 8, 'wrong length in the header'
    open(p, 'wb').write(b'FWS' + d[3:8] + b)
P
  exit
done
echo "the compiler could not write $O"; exit 1
