#!/bin/bash
# Are the pictures of scenes the same as before a change that must not be seen? usage: test/ui/same.sh <commit> [scene ...]   (default: slots core hotbar)
# Draws them with the interface of that commit, in a copy of its own, and with the one here, both by the tests of here, and compares the pictures point by point. Two runs of a scene are equal, so any difference is ours.
cd "$(dirname "$0")/../.." || exit 1; C=$1; shift; git rev-parse -q --verify "$C^{commit}" > /dev/null || { sed -n 3p "$0" >&2; exit 2; }; [ $# -gt 0 ] || set -- slots core hotbar
W=$PWD/build/same; O=$W/tree; rm -rf "$W"; mkdir -p "$O/build/uitest" "$W/old" "$W/new"; git archive "$C" | tar -x -C "$O"; rm -rf "$O/test"; cp -r test "$O/"
for l in toolchain toolchain-as2 vendor ui/api; do [ -e "$O/$l" ] || ln -s "$(realpath "$l")" "$O/$l"; done
draw() { touch "$W/mark"; sleep 1; (cd "$1" && test/ui.sh "${@:3}") | grep -E "FAILED|passed"; find "$1/build/uitest" -maxdepth 1 -name '*.png' -newer "$W/mark" | grep -E '/[0-9H][^/]*\.png$' | while read -r f; do cp "$f" "$W/$2/"; done; }
draw "$PWD" new "$@"; draw "$O" old "$@"; bad=0; n=0
for f in "$W"/new/*.png; do [ -f "$f" ] || break; b=$(basename "$f"); n=$((n + 1)); [ -f "$W/old/$b" ] || { echo "only here: $b"; bad=$((bad + 1)); continue; }
  d=$(magick compare -metric AE "$W/old/$b" "$f" "$W/diff-$b" 2>&1); if [ "${d%% *}" = 0 ]; then rm -f "$W/diff-$b"; else echo "differs: $b, $d points, $W/diff-$b"; bad=$((bad + 1)); fi; done
echo "$n pictures, $bad of them differ"; [ "$n" -gt 0 ] && [ $bad = 0 ]
