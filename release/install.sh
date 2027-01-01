#!/bin/bash
# SWL Enhanced for Linux (Steam with Proton).
#   ./install.sh            installs or updates; your settings (swlpad.ini) are kept
#   ./install.sh native     the first time: the game's own controls, without the question in the game. /padmode switches (SWL_MODE=controller ./install.sh: the controller at once)
#   ./install.sh directx    only the three DirectX files of Microsoft that the game needs with Proton. Installing adds them by itself; this is for when that did not work
#   ./install.sh remove     takes everything out again, your settings too. The logs of the last starts stay for a report; "remove all" takes them, too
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
directx) bash tools/directx.sh; exit;;
remove) bash tools/directx.sh remove; SWL_BUILD="$PWD/mod" bash tools/install.sh remove $2; exit;;
esac
sha256sum -c --quiet SHA256SUMS || { echo "these files are damaged, download the zip again"; exit 1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; cp -r mod/. "$T/"
echo "adding the fonts, icons and maps of your game (a few seconds) ..."
bash tools/addgame.sh "$G" "$T/ui/SwlPad" || { echo "that did not work, nothing was changed. Is the game downloaded completely?"; exit 1; }
if [ ! -e "$G/swlpad.ini" ]; then
  if [ "$1" = native ]; then export SWL_MODE=native; fi   # else the game asks: docs/native.md
elif [ "$1" = native ]; then echo "your settings are kept: type /padmode in the game's chat to switch"; fi
SWL_BUILD="$T" bash tools/install.sh
# what the game needs with Proton. Does it not work, all the rest is there
bash tools/directx.sh < /dev/null || echo "Without them menus can stay white and the game stutters. All the rest is installed. To try it again: $([ -n "$SWL_LINE" ] && echo "curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- directx" || echo "./install.sh directx")"
pad="turn Steam Input off for the game in Steam (Properties > Controller)"; ! grep -qs "^ID=steamos" "${SWL_OS:-/etc/os-release}" || pad="leave Steam Input on for the built-in controls and choose a layout template whose name begins with \"Gamepad\" for the game (not tried yet; docs/steam-deck.md on the project's page)"
echo; if grep -q "^Setup=1" "$G/swlpad.ini"; then echo "Done. Start the game. Once you are in the world it asks how you want to play. If you choose the controller, $pad."; exit; fi
if grep -q "^Mode=2" "$G/swlpad.ini"; then echo "Done. Start the game, or restart it once if it is running. For the settings hold Alt and click the small button under the bar at the top, or type /pad in the chat."; exit; fi
echo "Done. With a controller: $pad. Then start the game, or restart it once if it is running."
