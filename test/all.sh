#!/bin/bash
# Every UI scene and every test of the real DLL. What passed is remembered together with the files that test depends on (test/deps.sh), so only what a change can have touched runs again, and a run that was stopped goes on where it was.
# What failed gets one more try, by itself and without the others beside it: some of these tests measure real time, and a busy computer can fail them.
# Failing twice is a failure. The end names what needed the second try; a name that keeps turning up there is a bug to look for.
# usage: test/all.sh [--fresh]            all; --fresh forgets what passed
#        test/all.sh --quick [name ...]   a small change to try out: a few that touch everything, and the tests and scenes named. Says how many others are still owed; the next full run makes up for them
#        test/all.sh --near [commit]      the same, but it finds the tests itself: those that what changed since then (origin/main, the last installed state) can have touched, and says why (test/ui/near.mjs)
# A full run also writes down which scene enters what (test/ui/uses.txt, for --near). Commit that file when it says so; no result depends on it.
cd "$(dirname "$0")/.." || exit 1; [ -z "$(git status --porcelain | grep -v ' test/ui/uses\.txt$')" ] || { echo "commit first: results are kept by what is in it"; exit 1; }
P=build/passed/known; mkdir -p build/passed build/all; [ "$1" != --fresh ] || rm -f "$P"; touch "$P"
ALL=$(test/deps.sh); [ "$(grep -c '^ui ' <<< "$ALL")" -gt 50 ] || { echo "FAILED: the list of tests is not whole"; exit 1; }; EVERY=$ALL
if [ "$1" = --quick ]; then shift; for n in "$@"; do grep -qE "^(ui|wine) $n " <<< "$ALL" || { echo "FAILED: there is no test $n"; exit 1; }; done
  ALL=$(grep -E "^(ui (core|native)|wine (headless|reload|addons)$(printf '|(ui|wine) %s' "$@")) " <<< "$ALL")
elif [ "$1" = --near ]; then c=${2:-origin/main}; git rev-parse -q --verify "$c^{commit}" > /dev/null || { echo "FAILED: there is no commit $c"; exit 1; }
  N=$(node test/ui/near.mjs pick "$c" 2> build/all/near.txt) || { cat build/all/near.txt; echo "FAILED: could not choose the tests"; exit 1; }; cat build/all/near.txt; ALL=$(awk 'NR == FNR {n[$1" "$2] = 1; next} ($1" "$2) in n' <(echo "$N") - <<< "$ALL"); fi
keyed() { sed -un "s/^\([a-z0-9]*\): UI PASS.*/ui \1/p" | while read -r n; do grep "^$n " <<< "$ALL"; done; }
left() { grep -vxFf "$P" <<< "$ALL" | sed -n "s/^$1 \([^ ]*\) .*/\1/p"; }   # an empty file of passed ones leaves all
ui() { [ $# = 0 ] && return; JOBS=${JOBS:-12} PICTURES=${PICTURES:-0} test/ui.sh "$@" 2>&1 | tee build/all/ui.txt | keyed >> "$P"; }
wine() { for t in "$@"; do test/wine.sh "$t" > "build/all/wine-$t.txt" 2>&1 && same "$t" && grep "^wine $t " <<< "$ALL" >> "$P"; done; }
same() { [ "$(test/built.sh)" = "$MADE" ] && [ -z "$(git status --porcelain -- src test addons third_party build.sh | grep -v ' test/ui/uses\.txt$')" ] && test/deps.sh | grep -qxF "$(grep "^wine $1 " <<< "$ALL")"; }   # if its files changed while it ran, nobody knows what passed
start=$SECONDS; MADE=$(test/built.sh) # what the DLL is made from: if that changes while this runs, nothing more is recorded
rm -f build/all/*.txt; echo "to run: $(grep -cvxFf "$P" <<< "$ALL") of $(wc -l <<< "$ALL")"
if [ -n "$(left wine)" ] && ! test/built.sh check > /dev/null; then echo "build/ is not from these sources: building"; ./build.sh test > build/all/build.txt 2>&1 || { tail -5 build/all/build.txt; echo "FAILED: does not build"; exit 1; }; fi
ui $(left ui) & wine $(left wine); wait
again="$(left ui | sed 's/^/ui /') $(left wine | sed 's/^/wine /')"; again=$(echo $again)
if [ -n "$again" ]; then rm -rf build/first; cp -r build/all build/first; for t in $(left wine); do cp "build/$t.out" build/first/ 2>/dev/null || true; done; echo "second try, alone: $again (what the first one said: build/first)"; grep -h FAIL build/all/*.txt | sort -u | head -20 | cut -c1-200
  wine $(left wine); JOBS=3 ui $(left ui); fi
bad="$(left ui) $(left wine)"; bad=$(echo $bad)
[ -z "$bad" ] || { echo "FAILED twice: $bad"; exit 1; }; echo "all $(wc -l <<< "$ALL") passed${again:+, after a second try: $again}, $((SECONDS - start)) s"
[ "$ALL" != "$EVERY" ] || node test/ui/near.mjs write
ALL=$EVERY; owed=$(left ui; left wine); [ -z "$owed" ] || echo "NOT RUN since their files changed: $(wc -l <<< "$owed") of $(wc -l <<< "$EVERY")"
