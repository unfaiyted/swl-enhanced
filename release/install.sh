#!/bin/bash
# SWL Controller for Linux (Steam with Proton).
#   ./install.sh            installs or updates; your settings (swlpad.ini) are kept
#   ./install.sh native     the first time: only the addons, for mouse and keyboard. In the game /padmode switches
#   ./install.sh directx    adds three shader DLLs of Microsoft that the game needs with Proton
#   ./install.sh remove     takes everything out again, your settings too
# If the game is not found: SWL_DIR="/path/to/Secret World Legends" ./install.sh
set -e; cd "$(dirname "$0")"
case "$1" in ''|native|directx|remove) ;; *) sed -n '2,7s/^# //p' "$0"; exit 1;; esac
command -v python3 > /dev/null || { echo "please install python3 first"; exit 1; }
if [ ! -f mod/faultrep.dll ] || [ ! -f tools/where.sh ]; then echo "files are missing here: unpack the whole zip"; exit 1; fi
. tools/where.sh; echo "game: $G"
if [ ! -f "$G/SecretWorldLegendsDX11.exe" ] && [ ! -f "$G/SecretWorldLegends.exe" ]; then echo "this is not the folder of Secret World Legends"; exit 1; fi
[ -f "$G/RDB/le.idx" ] || { echo "the game is not downloaded completely, start it once"; exit 1; }
[ -w "$G" ] || { echo "you may not write in the game's folder"; exit 1; }
export SWL_DIR="$G"
case "$1" in
directx) tools/directx.sh; exit;;
remove) tools/directx.sh remove; SWL_BUILD="$PWD/mod" tools/install.sh remove; exit;;
esac
sha256sum -c --quiet SHA256SUMS || { echo "these files are damaged, download the zip again"; exit 1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; cp -r mod/. "$T/"
echo "adding the fonts, icons and maps of your game (a few seconds) ..."
tools/addgame.sh "$G" "$T/ui/SwlPad" || { echo "that did not work, nothing was changed. Is the game downloaded completely?"; exit 1; }
if [ ! -e "$G/swlpad.ini" ]; then
  W=y; if [ "$1" = native ]; then W=n; elif [ -t 0 ]; then read -r -p "Do you play with a controller? With n you get only the addons, and the game keeps its own controls. [Y/n] " W || W=y; fi
  case "$W" in [Nn]*) export SWL_MODE=native;; esac
elif [ "$1" = native ]; then echo "your settings are kept: type /padmode in the game's chat to switch"; fi
SWL_BUILD="$T" tools/install.sh
[ -e "$G/d3dcompiler_43.dll" ] || echo "If the game stutters badly: ./install.sh directx fetches Microsoft's shader compiler (96 MB, checked), Proton's own cannot build this game's shaders."
echo; echo "Done. In Steam turn Steam Input off for the game (Properties > Controller), then start it, or restart it once if it is running."
