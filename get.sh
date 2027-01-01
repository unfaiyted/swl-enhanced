#!/bin/bash
# SWL Enhanced for Linux (Steam with Proton): gets the newest version from GitHub and runs the installer in it. The same line again updates; your settings are kept.
#   curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash
# With something to choose:  ... | bash -s -- pre
#   pre              test versions too, from now on, also when you update with the short line; stable ends that
#   version 0.1.0    this version, also an older one
#   native           the first time: the game's own controls, without the question in the game
#   directx          if the game stutters badly: adds three shader DLLs of Microsoft, fetched from Microsoft (96 MB)
#   remove           takes everything out again, your settings too; the logs of the last starts stay for a report, "remove all" takes them as well (downloads the version you have, for what removes it is in there)
# If the game is not found: put SWL_DIR="/path/to/Secret World Legends" before "bash".
# It needs curl and python3, and no administrator. On a Steam Deck: in the desktop mode, docs/steam-deck.md. It writes into the game's folder and a temporary one. What it downloads is one file of a release and its checksum; nothing about you, the computer or the game is sent.
main() {
  set -e -o pipefail; local S="${SWL_SOURCE:-https://api.github.com/repos/unfaiyted/swl-enhanced}" tests= said= want= do= all= T G=
  while [ $# -gt 0 ]; do case "$1" in pre) tests=1 said=1;; stable) tests=0 said=0;; version) want="${2#v}"; shift || true;; native|remove|directx) do=$1;; all) all=all;; *) echo "not known: $1. There are: pre, stable, version <number>, native, directx, remove, remove all"; exit 1;; esac; shift || true; done
  for p in curl python3 sha256sum; do command -v $p > /dev/null || { if grep -qs "^ID=steamos" /etc/os-release; then echo "$p is missing. SteamOS should bring it along, and nothing can be added to its system without unlocking it, which we do not ask for. Please tell us."; else echo "please install $p first"; fi; exit 1; }; done
  T=$(mktemp -d); trap "rm -rf '$T'" EXIT
  G="$SWL_DIR"
  if [ -z "$G" ]; then # the same search as in the package's tools/where.sh, which is not here yet: only to read what is installed. If it finds nothing, the installer says so
    G=$(libraries 2> /dev/null | while IFS= read -r l; do [ ! -d "$l/steamapps/common/Secret World Legends/Data" ] || { printf '%s\n' "$l/steamapps/common/Secret World Legends"; break; }; done) || :
  fi
  [ -d "$G/Data/Gui/Default" ] || { echo "Secret World Legends was not found. Install it in Steam and start it once, or put SWL_DIR=\"/path/to/Secret World Legends\" before \"bash\"."; exit 1; }
  export SWL_DIR="$G"; local have=; [ ! -f "$G/swlpad_core.dll" ] || have=$(cat "$G/swlpad.version" 2> /dev/null || echo "?")
  [ -n "$tests" ] || { grep -q '^TestVersions=1' "$G/swlpad.ini" 2> /dev/null && tests=1 || tests=0; }
  [ "$do$all" != removeall ] || { rm -rf "$G/swlpad/logs"; rmdir "$G/swlpad" 2> /dev/null || :; }
  if [ "$do" = remove ] || [ "$do" = directx ]; then [ -n "$have" ] || { echo "it is not installed"; exit 0; }; [ "$have" = "?" ] || want="${want:-$have}"; [ -n "$want" ] || tests=1; fi
  local url="$S/releases/latest"; [ "$tests" != 1 ] || url="$S/releases?per_page=30"; [ -z "$want" ] || url="$S/releases/tags/v$want"
  local code; code=$(curl -sSL -A swl-enhanced --max-time 30 -o "$T/answer" -w '%{http_code}' "$url") || { echo "GitHub could not be reached. Nothing was changed."; exit 1; }
  case "$code" in 200) ;; 404) if [ -n "$want" ]; then echo "There is no version $want. Nothing was changed."; else echo "There is no finished version yet, only test versions or none at all. The word pre takes the newest test version. Nothing was changed."; fi; exit 1;; 403|429) echo "GitHub answers no more questions from this connection for now. Try again in an hour. Nothing was changed."; exit 1;; *) echo "GitHub answered with an error ($code). Try again later. Nothing was changed."; exit 1;; esac
  # the newest of what is there, and how it compares with what is installed; versions are ordered as in install.ps1 and src/updates.h
  python3 -I - "$T/answer" "$have" > "$T/found" <<'P'
import json, re, sys
def key(v):
    a, _, b = v.partition('-'); return [int(x) for x in a.split('.')], not b, [(0, int(x), '') if x.isdigit() else (1, 0, x) for x in b.split('.')] if b else []
good = lambda v: re.fullmatch(r'\d{1,5}\.\d{1,5}\.\d{1,5}(-[0-9A-Za-z]{1,12}(\.[0-9A-Za-z]{1,12}){0,3})?', v)
a = json.load(open(sys.argv[1])); a = a if isinstance(a, list) else [a]; a = [(re.sub('^v', '', r['tag_name']), r) for r in a if not r.get('draft')]; a = [x for x in a if good(x[0])]
if not a: sys.exit()
v, r = max(a, key=lambda x: key(x[0])); f = {x['name']: x['browser_download_url'] for x in r['assets']}; have = sys.argv[2]
print(v); print((key(v) > key(have)) - (key(v) < key(have)) if good(have) else 1); print(f.get('swl-enhanced-%s.zip' % v, '')); print(f.get('SHA256SUMS', ''))
P
  local v= newer= zip= sums=; { read -r v; read -r newer; read -r zip; read -r sums; } < "$T/found" || true
  [ -n "$v" ] || { echo "There is no version to download yet. Nothing was changed."; exit 1; }
  [ -z "$have" ] || echo "installed: version $have"
  channel() { [ -f "$G/swlpad.ini" ] && [ -n "$1" ] || return 0; if grep -q '^TestVersions=' "$G/swlpad.ini"; then sed -i "s/^TestVersions=[0-9A-Za-z]*/TestVersions=$1/" "$G/swlpad.ini"; else sed -i "0,/^\[Settings\]/s/^\[Settings\].*/&\nTestVersions=$1/" "$G/swlpad.ini"; fi; }
  if [ -z "$want$do" ] && [ "$newer" != 1 ]; then
    if [ "$newer" = 0 ]; then echo "That is the newest one. Nothing to do."; else echo "Version $v is the newest to be had, and yours is newer. It stays. To go back all the same: version $v"; fi
    channel "$said"; exit 0
  fi
  if running "$G"; then
    [ -t 1 ] || { echo "The game, its launcher or the window that updates the mod is open. Close them and start this again. Nothing was changed."; exit 1; }
    echo "The game, its launcher or the window that updates the mod is open. Close them when it suits you, then this goes on by itself. (Ctrl+C: stop here, nothing is changed.)"; while running "$G"; do sleep 2; done; sleep 2
  fi
  [ -n "$zip" ] && [ -n "$sums" ] || { echo "Version $v has nothing to download yet. Try again in a few minutes. Nothing was changed."; exit 1; }
  echo "getting version $v ..."; local N="swl-enhanced-$v"
  curl -fsSL -A swl-enhanced --max-time 600 -o "$T/$N.zip" "$zip" && curl -fsSL -A swl-enhanced --max-time 60 -o "$T/SHA256SUMS" "$sums" || { echo "The download did not work. Nothing was changed."; exit 1; }
  grep -q "^[0-9a-f]\{64\}  $N\.zip$" "$T/SHA256SUMS" && (cd "$T" && grep "  $N\.zip$" SHA256SUMS | sha256sum -c --quiet > /dev/null 2>&1) || { echo "What came is not what was published: its checksum is wrong. Try again; if it stays like that, tell us. Nothing was changed."; exit 1; }
  python3 -I -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$T/$N.zip" "$T/unpacked"; chmod +x "$T/unpacked/$N/"*.sh "$T/unpacked/$N/tools/"*.sh
  SWL_LINE=1 bash "$T/unpacked/$N/install.sh" $do $all < /dev/null   # with bash before it: also where nothing may be started from the folder for temporary files
  [ "$do" != directx ] || exit 0
  rm -rf "$G/swlpad/updating"   # versions up to 0.1.0-pre.3 do not know this and the next line's files
  [ "$do$all" != removeall ] || rm -rf "$G/swlpad/logs"
  [ "$do" != remove ] || { rm -f "$G/swlpad/"{update.log,swlpad_update.exe,swlpad_update.old}; rmdir "$G/swlpad" 2> /dev/null || :; local u="$G/Data/Gui/Custom/Flash/SwlPad"; rm -f "$u/"{SwlPadDesk,SwlPadMove}.swf; rmdir "$u" 2> /dev/null || :; rm -rf "$G/swlpad/addons/"{sprint,remind}; rmdir "$G/swlpad/addons" "$G/swlpad" 2> /dev/null || :; } # and what a newer version had brought before somebody went back to one that does not know it
  [ "$do" != remove ] || exit 0
  channel "$said"; echo "Version $v is installed. The same line again looks for a newer one."
}
libraries() { # Steam's own folder (also of the Flatpak and the Snap), what it lists, and then memory cards and other drives: a system update can mount a card elsewhere than Steam has noted
   local r; for r in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam" "$HOME/.var/app/com.valvesoftware.Steam/data/Steam" "$HOME/snap/steam/common/.local/share/Steam"; do [ -d "$r/steamapps" ] || continue; printf '%s\n' "$r"; sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$r/steamapps/libraryfolders.vdf" "$r/config/libraryfolders.vdf" 2> /dev/null || :; done
   for r in "${SWL_MEDIA:-/run/media}"/* "${SWL_MEDIA:-/run/media}"/*/*; do printf '%s\n%s\n' "$r" "$r/SteamLibrary"; done
}
running() { local p; for p in $(pgrep '^(SecretWorldLege|ClientPatcher|swlpad_update)' 2> /dev/null); do [ "/proc/$p/cwd" -ef "$1" ] && return 0; done; return 1; } # by the names of programs, and only one that runs in this folder
main "$@"
