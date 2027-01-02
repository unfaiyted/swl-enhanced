#!/bin/bash
# The pages of this repository point only to what is there, and release/pages.py finds what is not. usage: test/release/pages.sh
cd "$(dirname "$0")/../.." || exit 1; C=$PWD/release/pages.py; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; fails=0
ck() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=1; fi; }
python3 -I "$C" > "$T/own.txt"; ck "every picture and link of our pages is there" "[ $? = 0 ]"; cat "$T/own.txt"
R=$T/r; mkdir -p "$R/docs/pictures"; git -C "$R" init -q; echo x > "$R/docs/pictures/a.webp"; printf '# One\n![a](docs/pictures/a.webp) [b](docs/b.md#two-words) [c](#one) [d](https://example.org/no) [e](docs)\n`[no](gone.md)`\n```\n[no](gone.md)\n```\n' > "$R/README.md"; printf '# B\n## Two words\n[up](../README.md)\n' > "$R/docs/b.md"
try() { git -C "$R" add -A; python3 -I "$C" "$R" > "$T/o.txt"; }
try; ck "a good set of pages passes; code and the net are not looked at" "[ $? = 0 ]"
wrong() { cp "$R/README.md" "$T/keep"; echo "$2" >> "$R/README.md"; try; ck "refused: $1" "[ $? = 1 ] && grep -qF '$3' $T/o.txt"; cp "$T/keep" "$R/README.md"; }
wrong "a picture that is missing" '![x](docs/pictures/x.webp)' 'docs/pictures/x.webp is not in the repository'; wrong "other capitals" '![x](docs/pictures/A.webp)' 'A.webp is not'
wrong "a page that is missing" '[x](docs/gone.md)' 'docs/gone.md is not'; wrong "a heading that is missing" '[x](docs/b.md#three)' 'no such heading'; wrong "a picture as HTML" '<img src="docs/pictures/y.png" width="3">' 'y.png is not'
echo y > "$R/docs/pictures/new.webp"; echo '![n](docs/pictures/new.webp)' >> "$R/README.md"; python3 -I "$C" "$R" > "$T/o.txt"; ck "refused: a picture that lies there and is not in the repository" "[ $? = 1 ] && grep -q new.webp $T/o.txt"
[ $fails = 0 ] && echo "PASS"; exit $fails
