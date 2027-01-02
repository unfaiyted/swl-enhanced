#!/bin/bash
# Every test of a release on this computer, one after the other, with one line and the seconds for each. What they say is in build/release-all/<name>.txt. Goes on after a failure and names all at the end.
# usage: test/release/all.sh [name ...]     without names all, in this order (about how long, on a computer with nothing else to do):
#   pages (a second: every picture and link of the pages is there)     package (1 min)     build (1.5 min)     logs, linux, directx, older, online, psonline, windows, same (half a minute each at most)     update (5 min)     mixed (5 min)     pairs (1.5 min, needs build)     launcher (6 min)     near (test/all.sh --near: depends on what changed)
# "package" and "build" replace what lies in build/, so they come first: all but launcher and near need the package, and all need "build" after it. Everything must be committed.
# VERSION: the number for the package (0.1.0-pre.4). OLD: the zip of an older version, for older, mixed and pairs (build/keep/pre3/*.zip). PWSH: PowerShell 7 (pwsh, or build/keep/pwsh/x/pwsh). Without them those tests are named as left out
cd "$(dirname "$0")/../.." || exit 1; V=${VERSION:-0.1.0-pre.4}; R=build/release/swl-enhanced-$V; M=build/release-test; O=build/release-all; mkdir -p $O
OLD=${OLD:-$(command ls build/keep/pre3/*.zip 2> /dev/null | head -1)}; PWSH=${PWSH:-$(command -v pwsh || command ls build/keep/pwsh/x/pwsh 2> /dev/null)}; N=$(basename "$OLD" .zip); bad=; left=
[ -z "$(git status --porcelain)" ] || { echo "commit first"; exit 1; }
go() { local n=$1 s=$SECONDS; shift; "$@" > "$O/$n.txt" 2>&1; local r=$?; echo "$([ $r = 0 ] && echo PASS || echo FAIL) $n, $((SECONDS - s)) s"; [ $r = 0 ] || { bad="$bad $n"; grep -A3 '^FAIL' "$O/$n.txt" | head -12 | cut -c1-300; }; }
ps() { [ -n "$PWSH" ] || { echo "LEFT OUT $1: no PowerShell"; left="$left $1"; return; }; local n=$1; shift; go "$n" "$PWSH" -NoProfile -File "$@"; }
old() { [ -n "$OLD" ] || { echo "LEFT OUT $1: no older version"; left="$left $1"; return; }; go "$@"; }
older() { rm -rf build/older; python3 -I test/release/older.py "$OLD" "${N#swl-enhanced-}" "$R.zip" "$V" $M build/older ${PWSH:+"$PWSH"}; }
mixed() { [ -e build/test/dxgi.dll ] || test/headless.sh > /dev/null; OLD="$OLD" test/release/update.sh "$R.zip"; } # headless.sh puts the DLLs for graphics there
for t in ${@:-pages package build logs linux directx older online psonline windows same update mixed pairs launcher near}; do case $t in
  pages) go pages test/release/pages.sh;;
  logs) go logs test/logs.sh ${PWSH:+"$(realpath "$PWSH")"};;
  package) go package release/package.sh "$V";; linux) go linux test/release/linux.sh "$R";; directx) go directx test/release/directx.sh "$R";; older) old older older;; online) go online test/release/online.sh "$R.zip";;
  psonline) ps psonline test/release/online.ps1 -Zip "$R.zip" -Made $M;; windows) ps windows test/release/windows.ps1 -Package "$R" -Made $M;;
  build) go build ./build.sh test;; same) go same test/release/same.sh "$R" $PWSH;; update) go update env -u OLD test/release/update.sh "$R.zip";; mixed) old mixed mixed;; pairs) old pairs test/release/pairs.sh "$OLD";;
  launcher) go launcher test/wine.sh launcher; go launcherui test/wine.sh launcherui;; near) go near test/all.sh --near;; *) echo "FAIL there is no test $t"; bad="$bad $t";; esac; done
[ -z "$left" ] || echo "left out:$left"; [ -z "$bad" ] || { echo "FAILED:$bad"; exit 1; }; echo "PASS, $SECONDS s, $(git rev-parse --short HEAD)"
