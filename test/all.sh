#!/bin/bash
# Every UI scene and every test of the real DLL. What passed is remembered for exactly this state of the files (texts aside), so a run that was stopped goes on where it was.
# What failed gets one more try, by itself and without the others beside it: some of these tests measure real time, and a busy computer can fail them.
# Failing twice is a failure. The end names what needed the second try; a name that keeps turning up there is a bug to look for. usage: test/all.sh [--fresh]
cd "$(dirname "$0")/.." || exit 1; [ -z "$(git status --porcelain)" ] || { echo "commit first: results are kept by what is in it"; exit 1; }
P=build/passed/$(git ls-files -s | grep -v '\.md$' | sha1sum | cut -c1-16); mkdir -p build/passed build/all; [ "$1" != --fresh ] || rm -f "$P"; touch "$P"
ALL=$( (for f in test/ui/scenes/*.mjs; do echo "ui $(basename "$f" .mjs)"; done; for t in headless menu steps light front login loginstd reload chat direct place wells follow addons perf stage pointer mouse dodge autorun fresh escape rumble native launcher; do echo "wine $t"; done) )
left() { grep -vxFf "$P" <<< "$ALL" | sed -n "s/^$1 //p"; }   # an empty file of passed ones leaves all
ui() { [ $# = 0 ] && return; JOBS=${JOBS:-12} test/ui.sh "$@" 2>&1 | tee build/all/ui.txt | sed -un 's/^\([a-z0-9]*\): UI PASS.*/ui \1/p' >> "$P"; }
wine() { for t in "$@"; do test/wine.sh "$t" > "build/all/wine-$t.txt" 2>&1 && echo "wine $t" >> "$P"; done; }
echo "to run: $(grep -cvxFf "$P" <<< "$ALL") of $(wc -l <<< "$ALL")"
ui $(left ui) & wine $(left wine); wait
again="$(left ui | sed 's/^/ui /') $(left wine | sed 's/^/wine /')"; again=$(echo $again)
if [ -n "$again" ]; then echo "second try, alone: $again"; grep -h FAIL build/all/*.txt | sort -u | head -20 | cut -c1-200
  wine $(left wine); JOBS=3 ui $(left ui); fi
bad="$(left ui) $(left wine)"; bad=$(echo $bad)
[ -z "$bad" ] || { echo "FAILED twice: $bad"; exit 1; }; echo "all $(wc -l <<< "$ALL") passed${again:+, after a second try: $again}"
