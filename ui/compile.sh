#!/bin/bash
# usage: compile.sh <mtasc folder> <output.swf> <mtasc arguments ...>
# mtasc sometimes says only "zlib_deflate..." and leaves 8 bytes: its garbage collector moved the memory of the compression while that was still in use. With a large heap it has no reason to.
# Should it happen all the same, a class that nobody uses changes the moment.
export OCAMLRUNPARAM=s=8M
M=$1; O=$2; shift 2; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for n in 0 40 90 150 230 330 450 610 800 1030 1300; do
  rm -f "$O"; if [ $n = 0 ]; then R=$("$M/bin/mtasc" -swf "$O" "$@" 2>&1); r=$?; else
    python3 -I -c 'import random, sys; random.seed(5); print("class SwlPadFiller {" + "".join("static var p%d:String = \"%030x\"; " % (i, random.getrandbits(120)) for i in range(int(sys.argv[1]))) + "}")' $n > "$T/SwlPadFiller.as"
    R=$("$M/bin/mtasc" -swf "$O" -cp "$T" "$@" "$T/SwlPadFiller.as" 2>&1); r=$?; fi
  case "$R" in zlib_*) continue;; esac
  [ -z "$R" ] || echo "$R"; [ $r = 0 ] && [ -s "$O" ] && [ "$(stat -c %s "$O")" -gt 1000 ]; exit
done
echo "the compiler could not write $O"; exit 1
