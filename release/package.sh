#!/bin/bash
# Builds everything and makes the download for players: build/release/swl-enhanced-<version>.zip and SHA256SUMS. usage: release/package.sh <version, e.g. 0.1.0>
# Nothing of the game goes in, and the game need not be installed here; check.py refuses the package otherwise. See docs/release.md.
set -e; V="${1#v}"; [[ "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { sed -n 2p "$0"; exit 1; }
cd "$(dirname "$0")/.."; N="swl-enhanced-$V"; O=build/release; P="$O/$N"
python3 -I release/pages.py   # first: a page that points to nothing is never published
SOURCE_DATE_EPOCH=$(git log -1 --format=%ct); export SOURCE_DATE_EPOCH   # what the DLLs give as their time of building
SWL_VERSION="$V" ./build.sh; rm -rf build/bare; ui/bare.sh build/bare; rm -rf "$O"; mkdir -p "$P/mod/ui" "$P/tools" "$P/licences"
cp build/faultrep.dll build/swlpad_core.dll build/swlpad_launcher.dll build/swlpad_update.exe build/swlpad.ini build/swlpad.version "$P/mod/"; cp -r build/bare "$P/mod/ui/SwlPad"
mkdir "$P/mod/addons"; for a in addons/*/; do case $a in addons/stage/|addons/scenes/) continue;; esac; cp -r "build/addons/$(basename "$a")" "$P/mod/addons/"; done
cp install.sh keys.sh where.sh release/directx.sh ui/addgame.sh ui/addgame.cs ui/addfonts.py ui/addicons.py ui/addmapicons.py ui/addmaps.py "$P/tools/"
cp release/install.sh install.ps1 release/remove.ps1 CHANGELOG.md "$P/"; python3 -I release/line.py "$P" "$V"; sed "s/@VERSION@/$V/" release/README.txt > "$P/README.txt"; cp build/swlpad.version "$P/VERSION"
cp release/licences/*.txt "$P/licences/"; cp LICENSE "$P/licences/swlpad.txt"; sed -n '/^\* Copyright (C)/,/SOFTWARE\.$/s/^\* \{0,1\}//p' third_party/lua/LICENSE > "$P/licences/lua.txt"
(cd "$P" && find . -type f ! -name SHA256SUMS | sed 's#^\./##' | LC_ALL=C sort | xargs -d '\n' sha256sum > SHA256SUMS)
python3 -I release/check.py "$P"
# the same input gives the same zip: files in order, all with the time of the commit
python3 -I - "$O" "$N" "$SOURCE_DATE_EPOCH" <<'P'
import sys, os, time, zipfile
out, name, when = sys.argv[1:]; t = time.gmtime(int(when))[:6]
with zipfile.ZipFile(os.path.join(out, name + '.zip'), 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in sorted(os.path.join(d, f) for d, _, n in os.walk(os.path.join(out, name)) for f in n):
        i = zipfile.ZipInfo(os.path.relpath(p, out), t); i.create_system = 3; i.compress_type = zipfile.ZIP_DEFLATED
        i.external_attr = (0o100755 if p.endswith('.sh') else 0o100644) << 16; z.writestr(i, open(p, 'rb').read())
P
(cd "$O" && sha256sum "$N.zip" > SHA256SUMS); echo "$O/$N.zip: $(stat -c %s "$O/$N.zip") bytes"
