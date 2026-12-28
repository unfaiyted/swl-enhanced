#!/bin/bash
# Everything from a fresh copy to an installed mod: ./start.sh      also brings an installed one up to date
set -e; cd "$(dirname "$0")"
miss=; for t in git curl bsdtar python3 sha256sum; do command -v $t > /dev/null || miss="$miss $t"; done
[ -z "$miss" ] || { echo "please install first:$miss   (bsdtar is in libarchive, on Debian and Ubuntu in libarchive-tools)"; exit 1; }
. ./where.sh; echo "game: $G"
./setup.sh; ./build.sh; ./ui/build.sh; ./install.sh; ./install-directx.sh
echo; echo "Done. In Steam turn Steam Input off for the game (Properties > Controller), then start it, or restart it once if it is running."
