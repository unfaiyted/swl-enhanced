#!/bin/bash
# SWL Enhanced for Linux (Steam with Proton): gets the newest version from GitHub and runs the installer in it. The same line again updates; your settings are kept.
#   curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash
# With something to choose:  ... | bash -s -- pre
#   pre              test versions too, from now on, also when you update with the short line; stable ends that
#   version 0.1.0    this version, also an older one
#   native           the first time: the game's own controls, without the question in the game
#   directx          only the three DirectX files of Microsoft that the game needs with Proton. They come by themselves when installing, from Steam's own package on your disk or else from Microsoft (96 MB); this is for when that did not work
#   remove           takes everything out again, your settings too; the logs of the last starts stay for a report, "remove all" takes them as well (downloads the version you have, for what removes it is in there)
#   logs             something does not work: one zip with our notes on your desktop, for a report. Nothing is downloaded, changed or sent
# If the game is not found: put SWL_DIR="/path/to/Secret World Legends" before "bash".
# It needs curl and python3, and no administrator. On a Steam Deck: in the desktop mode, docs/steam-deck.md. It writes into the game's folder and a temporary one. What it downloads is one file of a release and its checksum; nothing about you, the computer or the game is sent.
main() {
  set -e -o pipefail; local S="${SWL_SOURCE:-https://api.github.com/repos/unfaiyted/swl-enhanced}" tests= said= want= do= all= T G=
  while [ $# -gt 0 ]; do case "$1" in pre) tests=1 said=1;; stable) tests=0 said=0;; version) want="${2#v}"; shift || true;; native|remove|directx|logs) do=$1;; all) all=all;; *) echo "not known: $1. There are: pre, stable, version <number>, native, directx, remove, remove all, logs"; exit 1;; esac; shift || true; done
  for p in curl python3 sha256sum; do command -v $p > /dev/null || { if grep -qs "^ID=steamos" /etc/os-release; then echo "$p is missing. SteamOS should bring it along, and nothing can be added to its system without unlocking it, which we do not ask for. Please tell us."; else echo "please install $p first"; fi; exit 1; }; done
  T=$(mktemp -d); trap "rm -rf '$T'" EXIT
  G="$SWL_DIR"
  if [ -z "$G" ]; then # the same search as in the package's tools/where.sh, which is not here yet: only to read what is installed. If it finds nothing, the installer says so
    G=$(libraries 2> /dev/null | while IFS= read -r l; do [ ! -d "$l/steamapps/common/Secret World Legends/Data" ] || { printf '%s\n' "$l/steamapps/common/Secret World Legends"; break; }; done) || :
  fi
  [ -d "$G/Data/Gui/Default" ] || { echo "Secret World Legends was not found. Install it in Steam and start it once, or put SWL_DIR=\"/path/to/Secret World Legends\" before \"bash\"."; exit 1; }
  [ "$do" != logs ] || { collect "$G"; exit; }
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
    if [ "$newer" = 0 ] && lacks "$G"; then echo "That is the newest one. Only the DirectX files that the game needs with Proton are missing."; do=directx
    elif [ "$newer" = 0 ]; then echo "That is the newest one. Nothing to do."; else echo "Version $v is the newest to be had, and yours is newer. It stays. To go back all the same: version $v"; fi
    channel "$said"; [ "$do" = directx ] || exit 0   # who was updated by the launcher's window has the newest version, but not these files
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
  if deck; then summary "$G"; fi
}
deck() { case "${SWL_PRODUCT-$(cat /sys/devices/virtual/dmi/id/product_name 2> /dev/null)}" in Jupiter|Galileo) return 0;; esac; return 1; } # as in install.sh
summary() { # on a Steam Deck: what is set, as the files say it now, and what nobody can do but the player
  local i="$1/swlpad.ini"; has() { grep -q "^$1=$2" "$i" 2> /dev/null; }; echo; echo "For this Steam Deck:"
  if has DeckGraphics 2; then echo "  - Graphics: set to what we recommend, near 60 fps, the first time you are in the world"; elif has DeckGraphics 1; then echo "  - Graphics: set to what we recommend"; elif grep -q DeckGraphics "$1/swlpad_core.dll" 2> /dev/null; then echo "  - Graphics: yours stay as they are. Our settings in the game have a line for what we recommend"; fi
  if has SmallScreen 1; then echo "  - Larger letters and windows for the small screen"; elif ! has SmallScreen 0; then echo "  - Larger letters and windows: you are asked in the game"; fi
  if lacks "$1"; then echo "  - Microsoft's three DirectX files are still missing, so menus will be white. The same line with the word directx tries again"; else echo "  - Microsoft's three DirectX files, without which menus are white"; fi
  ! has SkipDriverQuestion 1 || echo "  - The game's question about graphics drivers does not come"
  ! has FetchExtras 1 || echo "  - Clothes and weapons are fetched before you play, if \"Full client\" is ticked in the launcher's options"
  echo "Still to do, in the gaming mode: on the game's page the controller symbol, then a layout whose name begins with \"Gamepad\". Leave Steam Input on."
}
collect() { # the same zip that "Report a problem" makes (docs/report.md), for when neither the launcher nor the game can be reached. Names of ours and a few sentences about the connection, by the same rules as in install.ps1: a list of what may go in
  python3 -I - "$1" <<'P'
import datetime, glob, os, re, shutil, socket, sys, zipfile, hashlib, platform
OPEN = [ # made by tools/forms.py lists
  'addon .{0,80}?: options\\.ini, cannot read ',
  'config: too many layers, skipping ',
  'addon .{0,80}?: .{0,80}? could not be set to ',
  '\\[.{0,80}?\\] not a usable command name: ',
  'UI map: no quest for a marker: ',
  'UI sprint: the game says: ',
  'config: unknown section ',
  'config: unknown setting ',
  'config: unknown button ',
  'config: unknown source ',
  'stopped by an error: ',
  'config: unknown key ',
  '\\[.{0,80}?\\] chat command /',
  '\\[.{0,80}?\\] no room for ',
  'config: ignoring ',
  'dev, no picture: ',
  'Perf: marked as ',
  'the UI refuses: ',
  '\\[follow\\] start ',
  'dev, refused: ',
  'the recording ',
  'addon .{0,80}?: .{0,80}?=',
  'menu: .{0,80}?\\..{0,80}?=',
  'chat: tab ',
  'UI loot: ',
  'game ui: ',
  'refused: ',
  'unknown: ',
  'config: ',
  'notice: ',
  'NOTE: ',
  'dev: ',
  'mark ',
]
SAY = [
  'A report is being made already\\.',
  'A report is open already, in a window of',
  'An update was stopped half way before, a',
  'An update was stopped half way before\\. W',
  'Asking GitHub for the newest version \\.\\.\\.',
  'Checked\\. Adding the fonts, icons and map',
  'DXGI factory hooked',
  "DirectX files: [-+0-9a-fx. ]{1,20} of [-+0-9a-fx. ]{1,20} are Wine's own, so m",
  "DirectX files: all [-+0-9a-fx. ]{1,20} are Microsoft's",
  'Downloading version ',
  'DualSense disconnected',
  'DualSense opened directly \\(',
  'Escape: closes ours \\([-+0-9a-fx. ]{1,20}',
  'Everything is ready\\.',
  'Installing version ',
  'Making a report\\. It is a file on your co',
  'NOT everything could be put back',
  'Present hooked',
  'Present leads back to us, and there is n',
  'Present leads back to us: another progra',
  'SendInput failed, error [-+0-9a-fx. ]{1,20}',
  'Start is free again, and the rest is fet',
  'Start is pressed',
  'The copy of it, swlpad\\.ini\\.bak, counts',
  "The name of the game's folder is too lon",
  'The program that updates \\(swlpad\\\\swlpad_',
  'The program that updates did not run, or',
  'The report could not be made: swlpad/swl',
  'The report could not be made\\. In the lau',
  'The report takes very long\\. When it is r',
  'The virus scanner of this computer has s',
  'Version ',
  'What was read before goes on',
  'Windows [-+0-9a-fx. ]{1,20}\\.[-+0-9a-fx. ]{1,20}\\.[-+0-9a-fx. ]{1,20}',
  'Windows did not start the program that u',
  'Wine ',
  '\\[(?:follow|looks|perf|rumble|scenes|stage|status)\\] ',
  '\\[(?:notes|remind|sprint|watch)\\] (?:chat command /|no room for |not a usable )',
  'a button of the controller was pressed: ',
  'a click on ',
  'a click talks and opens doors, and does ',
  'a controller is there\\. Only its buttons ',
  'a controller plays',
  'a fault of the test: this thread says no',
  'a report: its window opens',
  'a report: swlpad_update\\.exe did not star',
  'addon (?:follow|looks|notes|perf|remind|rumble|scenes|sprint|stage|status|watch): ',
  'addons: [-+0-9a-fx. ]{1,20} found',
  'addons: a file hangs, so they are stoppe',
  'after [-+0-9a-fx. ]{1,20} s: [-+0-9a-fx. ]{1,20} pictures, the last [-+0-9a-fx. ]{1,20} ms ago, n',
  'an update is running',
  'an update was not finished',
  'another game has the files of this folde',
  'another game runs from this folder: this',
  'another launcher, nothing is done here: ',
  'another version of the launcher \\([-+0-9a-fx. ]{1,20}\\): noth',
  'another window',
  'as the game has it',
  'as the game has them',
  'asked for ',
  'asked or said: ',
  'at most 8 Lua addons at a time',
  'autorun: ',
  'bar: page [-+0-9a-fx. ]{1,20}',
  'before the world: login screens',
  "buttons: the game's commands are given d",
  "buttons: the game's commands go by their",
  'chat command /',
  'chat: Enter for a line of ours',
  "chat: a link of the game's went into our",
  'chat: a name in brackets is not a link h',
  'chat: answers the game puts into a tab d',
  'chat: line [-+0-9a-fx. ]{1,20} was not taken, so it goes th',
  'chat: line [-+0-9a-fx. ]{1,20} went straight to the game, o',
  'chat: listening',
  'chat: no Enter for a line of ours',
  'chat: no thread for its files, so our ch',
  'chat: our window covers [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} to [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} of 10000',
  "chat: tab '",
  'chat: the direct way could not be switch',
  'chat: the direct way is off',
  'chat: the direct way is ready, the UI tr',
  'chat: the direct way was not found in th',
  'chat: the game had a link for its hidden',
  "chat: the game's chat handler was not fo",
  "chat: the game's own links could not be ",
  "chat: the game's own links were not foun",
  "chat: the game's window can be seen agai",
  "chat: the game's window cannot be kept u",
  "chat: the game's window could not be mad",
  "chat: the game's window is kept unseen, ",
  "chat: the game's window stays open, so i",
  'classic: ',
  "clean-up of the UI's memory: [-+0-9a-fx. ]{1,20} objects lo",
  'clicks: ',
  'client reported a crash',
  'clothes and figures, pressed: ',
  'clothes and figures: ',
  'code SWL-[-+0-9a-fx. ]{1,20}: ',
  'code [-+0-9a-fx. ]{1,20}, after [-+0-9a-fx. ]{1,20} s',
  'config loaded: [-+0-9a-fx. ]{1,20} layers',
  'config: ',
  'controller [-+0-9a-fx. ]{1,20} connected',
  'controller [-+0-9a-fx. ]{1,20} disconnected',
  'controller [-+0-9a-fx. ]{1,20} is there, too, and not used',
  'controller mode',
  'controller: ',
  'core: ',
  'could not be moved up by [-+0-9a-fx. ]{1,20}',
  'creation: pointer at [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} of [-+0-9a-fx. ]{1,20}x[-+0-9a-fx. ]{1,20}, moved [-+0-9a-fx. ]{1,20} \\(our',
  'dev: a picture',
  'dev: a sequence begins',
  'dev: before\\.txt is damaged and is left o',
  'dev: everything is as it was before the ',
  'dev: reloading the UI',
  'dev: the sequence is over, ',
  'dodge: ',
  'dressing room: asked for [-+0-9a-fx. ]{1,20} m away, [-+0-9a-fx. ]{1,20} m up,',
  'dressing room: our camera',
  'dressing room: the camera could not be l',
  'dressing room: this client is not as exp',
  'each button as it was chosen',
  'exit game: asked the window to close',
  'exit game: no window found',
  "extra hotbars, the game's bar and its ke",
  'files ahead: ',
  'for a window of ours',
  'game focus: [-+0-9a-fx. ]{1,20}',
  'given up, the launcher does not follow',
  'gone: asked for the inventory of a chara',
  'gone: could not be switched on \\([-+0-9a-fx. ]{1,20}\\)',
  'gone: ready',
  'gone: this client is not as expected, no',
  'held off for this time',
  'hotbar: a key for slot .[-+0-9a-fx. ]{1,20}',
  'hotbar: keys let go, ',
  'hotbar: no click sent, the mouse is not ',
  'import ',
  'in the game its own controls',
  'in the game the controller',
  'in the world',
  'is not possible now',
  'is possible',
  'it crashed',
  'it did not work \\([-+0-9a-fx. ]{1,20}\\), the old version stay',
  'it ended itself after an error',
  'it is installed',
  'it is made in the background',
  'it is there and checked',
  'it stood or was slow',
  'its Flash is another kind',
  'its Flash is not there',
  'its Flash was not looked for',
  'its own window',
  'its window opens',
  'keep: ',
  'let go',
  'let in again',
  'level: place, turn, vanity, water, shake',
  'listens to the controller only',
  'listens to the mouse as well',
  'login way 1, our own clip: has the contr',
  'login way 1, our own clip: ready for the',
  'login way 1, our own clip: ready, waitin',
  'login way 1, our own clip: refused, no a',
  'login way 1, our own clip: refused, only',
  'login way 1, our own clip: refused, the ',
  'login way 1, our own clip: switched off',
  'login way 1, our own clip: the client ha',
  "login way 2, d-pad to the game's buttons",
  "login: the client's state is [-+0-9a-fx. ]{1,20}",
  'look: [-+0-9a-fx. ]{1,20} frames with the stick held still',
  'look: only you tilt the camera',
  'look: the game may tilt the camera',
  'look: the game shakes the picture \\(',
  'look: the place where the camera is turn',
  'look: the pointer had moved up or down w',
  'look: the right stick rests at [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} and tur',
  'look: the right stick tilted the view by',
  'look: the tilt could not be kept \\([-+0-9a-fx. ]{1,20}\\)',
  'look: the tilt was moved without you by ',
  'look: this client is not as expected, so',
  "loot: a bag opened the game's way",
  'loot: a bag opened, aiming goes on',
  'loot: could not be switched on \\([-+0-9a-fx. ]{1,20}\\)',
  'loot: off',
  'loot: ready',
  'loot: this client is not as expected, so',
  "marks: [-+0-9a-fx. ]{1,20} on the client's map that its int",
  'marks: the client has no map of place [-+0-9a-fx. ]{1,20} n',
  "marks: the client's list of map markers ",
  'marks: this client is not as expected, s',
  'menu closed',
  'menu opened \\([-+0-9a-fx. ]{1,20}',
  'menu: ',
  'message box: ',
  'mouse: ',
  'move: attack, facing the middle of the s',
  'move: byte check at \\+[-+0-9a-fx. ]{1,20} failed',
  'move: could not be switched on \\([-+0-9a-fx. ]{1,20}\\)',
  'move: dodge, the character still had [-+0-9a-fx. ]{1,20} to',
  'move: free camera off',
  'move: free camera on',
  'move: stick [-+0-9a-fx. ]{1,20}, character [-+0-9a-fx. ]{1,20} off, walked [-+0-9a-fx. ]{1,20} m ',
  'move: this client is not as expected, so',
  'moved up by [-+0-9a-fx. ]{1,20}, so that the taskbar does n',
  'network error [-+0-9a-fx. ]{1,20}',
  'never ask',
  'new UI: not now, ',
  'new UI: reloading',
  'new enough',
  'news at the start: ',
  'no XInput available',
  'no answer about newer versions \\([-+0-9a-fx. ]{1,20}\\)',
  'no controller',
  'no panel: the mouse cannot be kept off t',
  'no stand-in',
  'none that we know',
  'not now',
  'not understood, so the usual key counts:',
  'nothing has looked at the buttons in the',
  'notice: ',
  'off, as the game has it',
  'on, from the next time',
  'one that was under way has come after al',
  'opened ',
  "our arrow \\(the game's cursor is not read",
  'our button: ',
  'our check, fine: ',
  'our hotbars for mouse and keyboard',
  'our part is not loaded: Windows refuses ',
  'our part is not loaded: its copy in swlp',
  'our part is not loaded: swlpad_launcher\\.',
  'our part is too slow here, place [-+0-9a-fx. ]{1,20}: it le',
  'our part needed [-+0-9a-fx. ]{1,20}\\.[-+0-9a-fx. ]{1,20} ms at most for a pictu',
  'our part stays out, as Launcher=0 in swl',
  'our part stays out, as at the start befo',
  'overlay: [-+0-9a-fx. ]{1,20}x[-+0-9a-fx. ]{1,20} ctx1=[-+0-9a-fx. ]{1,20} rtv=[-+0-9a-fx. ]{1,20}',
  'parked: could not be switched on \\([-+0-9a-fx. ]{1,20}\\)',
  'parked: ready',
  'parked: the game slept for a file while ',
  'parked: this client is not as expected, ',
  'place: Circle could not give it up',
  'place: a circle is up, from ',
  'place: given up with Circle',
  'place: it is still up',
  'place: set down',
  'place: the circle is gone, after [-+0-9a-fx. ]{1,20} ms',
  'place: this client is not as expected, s',
  'pointer mode: ',
  'pointer: ',
  'pressed where ',
  'programs inside of this one: ',
  'put back as it was',
  'quit, ',
  'quit: [-+0-9a-fx. ]{1,20} downloads are still open: ',
  'quit: this client is not as expected, so',
  'quit: two later places of the client are',
  'report: ',
  'rumble: the controller takes no orders \\(',
  'rumble: to try it',
  'settings: not saved after [-+0-9a-fx. ]{1,20} tries: ',
  'settings: not saved: ',
  'settings: saved with try [-+0-9a-fx. ]{1,20}, after [-+0-9a-fx. ]{1,20} ms',
  'settings: swlpad\\.ini can be read again',
  'settings: swlpad\\.ini is much shorter tha',
  'settings: swlpad\\.ini is too long, only i',
  'settings: swlpad\\.ini: ',
  'so our part is left out this time, and t',
  'so our part stays out until there is ano',
  'somewhere else',
  'stage: off',
  'stage: on',
  'start by itself: ',
  'started by hand',
  'started by the launcher, after a click',
  'started by the launcher, by itself',
  'still waiting after 10 s: ',
  'stopped by an error: ',
  'swlpad in the launcher \\(built ',
  'swlpad loaded in ',
  'swlpad\\.ini cannot be replaced \\([-+0-9a-fx. ]{1,20}\\), so it ',
  'swlpad\\.ini could not be changed',
  'swlpad\\.ini was not changed: ',
  'swlpad_update\\.exe did not start',
  'test: the disk answers again',
  "the UI's memory is cleaned up while you ",
  "the UI's memory: a clean-up was asked fo",
  "the UI's memory: the place of the full c",
  "the UI's memory: this client is not as e",
  'the buttons in the Flash cannot be read',
  'the client stood still for [-+0-9a-fx. ]{1,20} ms, [-+0-9a-fx. ]{1,20} s after',
  'the controller has said nothing yet, in ',
  'the controller is let go, everything is ',
  'the game before this one is still closin',
  'the game takes the graphics driver for ',
  "the game's cursor",
  "the game's own controls are set: no cont",
  "the game's own controls: no controller i",
  "the game's question about old graphics d",
  'the keys of the game are known',
  'the last game did not close properly: as',
  'the last start of the launcher with our ',
  'the launcher could not be started \\([-+0-9a-fx. ]{1,20}\\)',
  'the launcher did not stay open',
  'the launcher has drawn nothing',
  'the launcher is as expected',
  'the launcher is open again',
  'the launcher stands in our part, place [-+0-9a-fx. ]{1,20}:',
  "the launcher's own numbers for it: at [-+0-9a-fx. ]{1,20}, ",
  "the launcher's window is there",
  'the line could not be copied',
  'the line is copied',
  'the line is offered',
  'the main thread has used [-+0-9a-fx. ]{1,20} of the [-+0-9a-fx. ]{1,20} KB of ',
  'the other button',
  'the other game has ended or does not ans',
  'the panel in the launcher: ',
  'the press was dropped',
  'the program that updates could not be st',
  'the question about the last game: ',
  'the reticle is on another, yours kept',
  'the reticle left your target, still kept',
  'the small window is closed: the controll',
  'the taskbar',
  'the window is at [-+0-9a-fx. ]{1,20}, [-+0-9a-fx. ]{1,20}; the screen is free ',
  'there is an advertisement in the field b',
  'there is no note to change',
  'they are fetched',
  'this game is at its end, and the next on',
  "this is the game's DirectX 9 program: no",
  'this launcher is not as expected \\(',
  'this one needs the button',
  'three seconds',
  'typing: ',
  'update automatically: ',
  'update: all is there and checked, the la',
  'update: its window has ended \\([-+0-9a-fx. ]{1,20}\\), nothing',
  'update: its window is open',
  'update: the program could not be started',
  'using ',
  'version ',
  'was not left out',
  'wells: [-+0-9a-fx. ]{1,20} found in this place, travelling ',
  'wells: handed to the game, which asks be',
  "wells: that one is not in the client's l",
  "wells: the client's list and its way to ",
  'wells: the game does not allow travellin',
  "wells: the game's thread cannot be reach",
  "wells: the game's thread did not answer",
  'wells: the map was told so',
  'wells: this client is not as expected, s',
  'would open ',
  'your target is gone or was changed by th',
  'zoom: from [-+0-9a-fx. ]{1,20} to [-+0-9a-fx. ]{1,20}, the camera is at [-+0-9a-fx. ]{1,20}',
  'zoom: limit [-+0-9a-fx. ]{1,20} instead of [-+0-9a-fx. ]{1,20}',
  "zoom: the camera's limit was not found, ",
]
SAYUI = [
  'The game does not take a search right no',
  'This one has to be bought first\\. R3: use',
  'You do not have enough: ',
  'a scene, something was open: made anew a',
  'abilities: ',
  'agents: nothing came of ',
  'agents: the game opened its window, ours',
  'away: you walked away \\(',
  'bank: contents there, look ',
  'bank: the game shows us no contents',
  'buttons: ',
  'buy: asked for one ',
  'buy: no answer yet',
  'cabal: ',
  'camera: the game does not move it any mo',
  'chat: a line was not sent, ',
  'chat: a line without words was not sent',
  'chat: command ',
  'chat: lines are sent ',
  'chat: lines go ',
  'chat: no word about a line, so it is not',
  'chat: no word about an Enter, so its lin',
  'chat: sent ',
  'chat: the game brought its window back, ',
  'chat: the typing bar does not answer, so',
  "chat: works without the game's window",
  'claim: takes ',
  'controller: not now, ',
  'craft: ',
  "daily: ours instead of the game's ",
  'dodge: recharges for ',
  'dressing room: ',
  'finds: ',
  'follow: asked the game',
  'follow: no, ',
  'found: ',
  'gains: ',
  'gear: AddItem to ',
  'gear: rank ',
  'gear: the upgrade window did not open',
  'group: a trade began',
  'group: scenario ',
  'group: signing up for ',
  'group: the game did not keep the roles',
  'group: the game opened its group finder,',
  "group: the game's group finder is not th",
  'group: trade cancelled here',
  'group: trade ended, ',
  'group: trade, ',
  'hint: opens ',
  'hotbars: not wanted any more',
  'hotbars: started, fonts: ',
  'hotbars: the game does not say its keys ',
  'leaving: ',
  'login screens: goes on, ',
  'login screens: sees ',
  'login screens: started, fonts: ',
  'login screens: the files ',
  'login screens: the game was aiming in ch',
  'login screens: waits for shaders, ',
  'loot: left behind',
  'loot: something similar came, but not th',
  "loot: the game's window is not as expect",
  'map: camera looks ',
  'map: no quest for a marker: ',
  "map: the game's own sign for you is miss",
  'maps\\.xml not readable: the map has no pi',
  'message: opens ',
  'minimap: the wheel cannot zoom it, ',
  "mode: the game's own controls, ",
  'mode: the small UI is not known yet, the',
  'moved: a text of the game, letters ',
  'moved: subtitles are found by ',
  'notes: ',
  'notice: opens ',
  'opened: ',
  'person: aiming again',
  'person: closed, ',
  'person: no aiming, so it takes the pad',
  'person: no screen for the menu',
  'pets: the game offers no place to keep ',
  'pointing at the group: as it was',
  'pointing at the group: on',
  'popup: ',
  'quests: ',
  'quick items: ',
  "shop: the game's window was not found, l",
  'sizes for a small screen: ',
  'slots: buying for the ',
  'slots: the game offers for the ',
  'small: asks about sizes for a small scre',
  'small: command ',
  'small: started, fonts: ',
  'small: the large UI takes over',
  'small: the question about sizes waits, ',
  'sprint: a fight begins ',
  'sprint: asked the game, after ',
  'sprint: ended at once ',
  'sprint: ended by you, so it rests until ',
  'sprint: ended, not by you: it starts aga',
  'sprint: no answer, quick try ',
  'sprint: not now: ',
  'sprint: on, answered in ',
  'sprint: on, not by us',
  'sprint: refused ',
  'sprint: the fight has ended it',
  'sprint: the fight is over',
  'sprint: the game says: ',
  'started, potion icon ',
  "talk: the game's window was not found, l",
  'talk: you walked away \\(',
  'target: ',
  'teleport: no usable price for ',
  'teleport: picture ',
  'trade: a search is not possible, categor',
  'trade: selling is not as expected',
  'trade: taking out answered ',
  'trade: the game named no categories',
  'watch: MARK ',
  'watch: loaded ',
  'watch: our screen ',
  'watch: unloaded ',
  'world: ',
]
NET = [
  ('HandleRead Error: The network connection was aborted by the local system', 'the connection was ended from this side', False),
  ('HandleRead Error: ', 'the connection broke', False),
  ('HandleWrite Error: ', 'the connection broke while sending', False),
  ('Connecting to TerritoryManager at ', 'asks for the server of a zone', False),
  ('DisconnectTerritoryManager() called', 'leaves the server of a zone', False),
  ('Connecting to the Universe Manager at ', 'asks for the server of the login', False),
  ('Lost connection to the territory manager', 'the connection to the server of the zone is lost', False),
  ('Lost connection to the Territory Manager', 'the connection to the server of the zone is lost', False),
  ('Lost connection to server', 'the connection to the server is lost', False),
  ('Failed to connect to game server', 'the server cannot be reached', False),
  ('Failed to connect to ', 'a server cannot be reached', False),
  ('Login timed out', 'the login took too long', False),
  ('Playfield loading timed out', 'the server was too slow with a zone', False),
]
PATCHER = [
  ('Patch server nslookup (exitcode: ', 'looked up the server for updates, result', True),
  ('Patch server nslookup: error', 'could not look up the server for updates', False),
  ('failed with cURL error ', 'a download failed, number', True),
  ('Fatal Error: Could not connect to patch server', 'the server for updates cannot be reached', False),
  ('Fatal Error: Failed to download ', 'a file that is needed could not be downloaded', False),
  ('Failed to download RDBHashes', "the list of the game's files could not be downloaded", False),
  ('FileTree initialized', "the list of the game's files is there", False),
]
SETTINGS = 'AbilityBar|About|Addon|Addons|After|Agents|Ahead|Alone|Anew|AnewAll|AnewBack|Areas|Arrive|AskReport|Asked|AutoLoot|AutoReload|AutoRun|AutoStart|AutoUpdate|Back|Backdrop|Bar|BarPages|Big|BigStyle|Block|Blocks|Blows|BlowsStrength|Bones|Box|Buffs|ButtonHints|ButtonPictures|Buttons|Calls|CameraFollow|Cast|CastTarget|Casts|Chat|Checks|Clock|Cold|Colours|Commands|Compass|Cone|Consts|Copies|CopiesEarly|Cores|Cursor|Day|DeckGraphics|DirectChat|DirectCommands|Distance|Distances|Dodge|DodgeTwice|Downloads|DpadDown|DpadLeft|DpadRight|DpadUp|Drop|EachBlock|EachPairs|Effects|Empty|Energy|EvenCamera|Every|Fade|Falls|Fetch|FetchExtras|FetchInGame|FindsStrength|First|Flag|Flat|Follow|Foresee|Fps|FreeCamera|FreeMouse|FrontEnd|Gather|GivenUp|Glow|Group|Groups|Grow|HUD|HandIn|Hash|Health|Height|Held|HideGame|Hits|HitsStrength|HoldBack|HoldLT|HoldRT|HoldStart|HoldTime|HoldTouch|HotbarTrial|Idle|IgnoreMouseButtons|Instance|InvertX|InvertY|JobStacks|KeepBlocks|KeepPics|KeepScene|KeepTarget|KeepTilt|KeepUi|Key|L|LB|LT|LateSweep|Latent|Launcher|LauncherNews|Least|LetGo|Limit|LimitFps|Lists|LoadCount|LoadSign|LoadWait|LockWait|Log|LogWait|LoginClip|Longer|Longest|LookCrowd|LookCurve|LookDeadzone|LookDetail|LookFar|LookGrass|LookLampFar|LookLamps|LookPeople|LookRange|LookSmall|LookSpeedX|LookSpeedY|LookStraight|LookSunGlow|LookTide|LookWater|Loot|Low|LowAt|Lumps|Map|MapBack|Marks|Math|Max|Measured|Menu|MenuSize|MenuStrength|Minutes|Missions|Mode|Money|Most|MouseButton|MoveDeadzone|Moved|Name|News|NoFreeze|Notice|Notices|Odds|OnceOnly|OneSweep|Opacity|Open|Options|Others|OurAgents|OurBank|OurCabal|OurClaims|OurCraft|OurDaily|OurGroups|OurInspect|OurLoot|OurLore|OurPerson|OurPopups|OurPrompts|OurShop|OurTalk|OurTrade|OurWardrobe|OurWorld|Outside|Overlay|PETS|PadWelcome|Pairs|Party|Passes|Physics|PickUp|Ping|Pointer|PointerMode|PointerSpeed|Points|Query|Quests|R|RB|RT|Reads|Ready|Recommended|Record|ReplyKeys|RestFps|RestHidden|Resting|Rewards|Scale|Scratch|Session|Settings|Setup|Shade|ShaderRoom|Shakes|ShakesStrength|Shipped|Show|ShowMouse|SideBySide|Size|SkipDriverQuestion|Slow|SmallCache|SmallScreen|SmoothUI|Sort|SoundRoom|Sounds|Source|Sparks|Splash|Spot|Spread|Stacks|Start|Starts|State|Steps|Store|StoreMb|Strength|Style|TabTarget|TalkClear|TapLength|Target|TargetNpcs|TargetPlayers|TestVersions|TexKeep|TexKeepMb|TexLod|Text|TextSize|Texts|Time|Tips|Title|Told|Top|TopMenu|Touch|Tree|TriggerThreshold|Trim|TryBlows|TryFinds|TryHits|TryMenu|TryShakes|Twice|Unpack|Updates|Use|Views|Walk|Watch|WeaponEnergy|WeaponGauges|WheelRepeat|Width|Windows|XP|Xp|Zone|Zoom|ZoomOut|ZoomStick|auto|perf|status'
FILES = '(?:[0-9]{1,10}\\.box|[0-9]{1,10}\\.crash\\.txt|[0-9]{1,10}\\.log|about\\.txt|about\\.version|addon\\.dll|addon\\.ini|addon\\.xml|anew\\.bin|bar\\.xml|before\\.txt|card\\.txt|cards\\.ini|charprefs\\.bxml|charprefs\\.xml|chat\\.xml|chatall\\.xml|clientlog\\.txt|clientpatcher\\.exe|crash\\.txt|d3d11\\.dll|d3dcompiler_43\\.dll|d3dcompiler_47\\.dll|d3dx11_43\\.dll|d3dx9_43\\.dll|directx|do\\.txt|done\\.txt|downloads\\.csv|dxgi\\.dll|events\\.csv|extras\\.bin|extras\\.txt|faultrep\\.dll|files_[0-9]{1,10}\\.bin|follow\\.lua|frames\\.bin|frames\\.csv|frames\\.old\\.csv|fullclient\\.txt|gameoverlayrenderer\\.dll|gfxfontlib\\.swf|hang\\.txt|heaps\\.csv|heaps\\.old\\.csv|hitches\\.csv|hotkeys\\.xml|kernel32\\.dll|launcher-[0-9]{1,10}\\.box|launcher-[0-9]{1,10}\\.log|launcher\\.lua|looks\\.lua|made\\.txt|main\\.lua|mainmenuwindow\\.swf|maps\\.xml|marks\\.bin|marks\\.xml|memory\\.csv|memory\\.old\\.csv|missed\\.txt|modules\\.bxml|modules\\.xml|names\\.bin|notes\\.lua|ntdll\\.dll|nvapi\\.dll|ole32\\.dll|options\\.ini|parts\\.csv|perf\\.csv|perf\\.lua|perf\\.old\\.csv|plan|powrprof\\.dll|remind\\.lua|report\\.txt|results\\.csv|results\\.txt|rumble\\.lua|said\\.txt|saved\\.ini|say\\.xml|scenes\\.lua|scripts\\.bin|seconds\\.csv|secretworldlegends\\.exe|secretworldlegendsdx11\\.exe|shaders\\.bin|spikes\\.csv|spikes\\.old\\.csv|sprint\\.lua|stage\\.lua|started\\.txt|starting|state\\.xml|status\\.lua|steps\\.csv|swlpad\\.ini|swlpad\\.log|swlpad\\.version|swlpad_[0-9]{1,10}_[0-9]{1,10}\\.dll|swlpad_core\\.dll|swlpad_follow_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_launcher\\.dll|swlpad_launcher\\.log|swlpad_launcher_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_launcher_[0-9]{1,10}_[0-9a-f]{1,16}_0\\.dll|swlpad_looks_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_notes_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_perf_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_remind_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_rumble_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_scenes_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_shaders\\.exe|swlpad_sprint_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_stage_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_status_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpad_update\\.exe|swlpad_watch_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\\.dll|swlpadbar\\.swf|swlpaddesk\\.swf|swlpadlogin\\.swf|swlpadmove\\.swf|swlpadsmall\\.swf|test01\\.swf|typed\\.xml|update-[0-9]{1,10}\\.log|update\\.log|update\\.txt|user32\\.dll|variants\\.bin|watch\\.log|watch\\.lua|watch\\.old\\.log|ways\\.csv|wells\\.xml|wevtapi\\.dll|winhttp\\.dll|xinput1_3\\.dll|xinput1_4\\.dll|xinput9_1_0\\.dll)(?:\\.new|\\.old|\\.bak|\\.bak\\.new|\\.damaged|\\.older)?'
ADDONS = 'follow|looks|notes|perf|remind|rumble|scenes|sprint|stage|status|watch' # until here
G = sys.argv[1]; J = lambda *a: os.path.join(G, *a); HEAD = r'== run \d{6}-\d{6}-\d\d, (?:launcher|game|update|report), version (?:\d+\.\d+\.\d+(?:-pre\.\d+)?|own build), \d{4}-\d\d-\d\d \d\d:\d\d:\d\d, UTC[+-]\d\d:\d\d, (?:Wine as )?Windows [\d.]+, up \d+\.\d days$'; now = datetime.datetime.now(); missed = []
ours = re.compile('(?:%s|\\d\\d:\\d\\d:\\d\\d\\.\\d{3} (?:%s))' % (HEAD, '|'.join(SAY))); update = re.compile('(?:%s|%s)' % (HEAD, '|'.join(SAY))); inside = re.compile(r'\[[^\]]{1,40}\] \[ID:\d+\] WARNING: Scaleform\.SwlPad - ((?:%s).*)' % '|'.join(SAYUI)); opened = re.compile(r'((?:\d\d:\d\d:\d\d\.\d{3} )?(?:\[[a-z0-9]+\] )?(?:%s))(.+)$' % '|'.join(t for t in OPEN if not t.startswith('UI '))); openedUi = re.compile('(%s)' % '|'.join(t[3:] for t in OPEN if t.startswith('UI '))); private = re.compile(r'name\s*=|user|account|passw|session|token|cookie|ticket|command ?line|argument|chat|whisper|@', re.I)
def read(p):  # of a giant one the first MB and the last six
    try:
        with open(p, 'rb') as f:
            n = os.fstat(f.fileno()).st_size; b = f.read(7 << 20) if n <= 7 << 20 else f.read(1 << 20).rsplit(b'\n', 1)[0] + b'\n' + (f.seek(n - (6 << 20)), f.read(6 << 20))[1].split(b'\n', 1)[-1]
    except OSError: return []
    return [l for l in b.decode('utf-8-sig', 'replace').splitlines() if l and len(l) < 2000]
names = {os.environ.get(k, '') for k in ('USER', 'LOGNAME', 'HOSTNAME')} | {socket.gethostname(), os.path.basename(os.path.expanduser('~'))}
for d in glob.glob(glob.escape(os.path.dirname(os.path.dirname(G))) + '/compatdata/*/pfx/drive_c/users/*/AppData/Local/Funcom/SWL/Prefs'):  # folders called like accounts and characters: read only to take their names out
    for a in sorted(glob.glob(glob.escape(d) + '/*/') + glob.glob(glob.escape(d) + '/*/*/'))[:400]: names.add(os.path.basename(a.rstrip('/')))
names = sorted((n for n in names if len(n) > 1 and n.lower() not in ('user', 'users', 'default', 'deck', 'steamuser', 'localhost')), key=len, reverse=True); names += [k[:6] + '~' for k in (re.sub('[ .]', '', n) for n in names) if len(k) >= 4]; either = lambda l: '|'.join(map(re.escape, l)) or '(?!)'; known = re.compile(r'(?:%s)|(?<!\w)(?:%s)(?!\w)' % (either([n for n in names if len(n) >= 4]), either([n for n in names if len(n) < 4])), re.I); words = set(re.findall('[a-z]{2,}', ' '.join(SAY + SAYUI + OPEN + [FILES]).lower()))
def name_(m):  # four letters and more also inside of another word, except in a whole one of ours ("loading" with a Load around): as src/sieve.h
    s, a, b = m.string, m.start(), m.end()
    while a and re.match('[A-Za-z]', s[a - 1]): a -= 1
    while b < len(s) and re.match('[A-Za-z]', s[b]): b += 1
    return m[0] if b - a > len(m[0]) and s[a:b].lower() in words else '(name)'
def hide(s):
    m = re.search(r'(?<![A-Za-z0-9_])(?:[A-Za-z]:[\\/]|\\\\)|(?:(?<=^)|(?<=[ "\'=(]))/[^/ "]+/', s)
    if m: last = re.split(r'[\\/]', s)[-1]; w = re.match(r'[^ "\'),;]*', last)[0]; s = s[:m.start()] + '<folder>/' + (last if re.search(r'\.\w+$', w) else last[last.index('"'):] if '"' in last else '')
    s = re.sub(r'[\w.+-]+@[\w-]+(\.[\w-]+)+', '(mail)', known.sub(name_, s)); s = re.sub(r'(?<![\d.])\d{1,3}(\.\d{1,3}){3}(?![\d.])', '(address)', s); return re.sub(r'(?<![\w.])(\d{7,}|[0-9a-fA-F]{16,})(?![\w.])', '(number)', s)
def cut(s):
    m = opened.match(s); return m[1] + '<text>' if m and not re.fullmatch(r'-?\d{1,9}(\.\d{1,9})?\s*', m[2]) else s
note = re.compile(r"^(?:The game (?:crashed|ended itself after an error)|when \d{4}-\d\d-\d\d \d\d:\d\d:\d\d|after \d+ s, last picture at \d+ s, zone \d+|code [0-9a-f]+(?: (?:reading|writing|running) [0-9a-f]+)?|thread [0-9a-f]+(?: at (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+)?|at (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+|eax(?: (?:e[a-z]{2}|flags)? ?[0-9a-f]+)+|  from (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+(?: (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+)*|modules|other threads|  no more time|that is all of it|  [A-Za-z0-9_.-]{1,40} [0-9a-f]+ [0-9a-f]+ [0-9a-f]+(?: version [\d,]+)?)\s*$")  # our own note of a crash (src/crashnote.h)
def select(lines, good, most):
    o = [hide(cut(l)) for l in lines if good.match(l) and (not private.search(l) or re.match(r'\S+ (chat: our window|addon |swlpad loaded)', l))]; n = len(o)
    if n > most: o = o[:most // 4] + ['... %d lines ...' % (n - most)] + o[n - most + most // 4:]
    return o + ['(%d lines of other kinds are left out)' % (len(lines) - n)] if lines else []
def theirs(lines, table, who, level):  # a sentence of ours in place of the game's: no names and no addresses of servers
    head = re.compile(r'\[\d{4}-\d\d-\d\d (\d\d:\d\d:\d\d)(Z?)[^\]]{0,20}\] \[ID:\d+\] ' + level); o = []
    for l in lines:
        m = head.match(l); p = m and next((p for p in table if l[m.end():].startswith(p[0])), None)
        if p: k = re.match(r'\d{1,9}', l[m.end() + len(p[0]):]); o.append('%s%s %s: %s%s' % (m[1], m[2], who, p[1], ' ' + (k[0] if k else 'not known') if p[2] else ''))
        u = inside.match(l) if who == 'net' else None
        if u and not private.search(u[1]): w = openedUi.match(u[1]); o.append('ui: ' + (w[1] + '<text>' if w else hide(u[1])))
    return o[:200] + ['... %d lines ...' % (len(o) - 700)] + o[-500:] if len(o) > 700 else o
def newest(*of): return next((J(f) for f in of if os.path.isfile(J(f))), J(of[0]))
out = {}
def save(n, l): out.__setitem__(n, l) if l else missed.append(n + ': nothing there')
for i in range(6):
    save('logs/%d.log' % i, select(read(J('swlpad/logs/%d.log' % i) if i else newest('swlpad.log', 'swlpad/logs/0.log')), ours, 800 if i else 1500)); save('logs/launcher-%d.log' % i, select(read(J('swlpad/logs/launcher-%d.log' % i) if i else newest('swlpad_launcher.log', 'swlpad/logs/launcher-0.log')), ours, 400 if i else 800)); save('crash/%d.txt' % i, [known.sub(name_, l) for l in read(J('swlpad/logs/%d.crash.txt' % i))[:2000] if note.match(l)])
    for b in ('%d.box' % i, 'launcher-%d.box' % i):
        try: v = open(J('swlpad/logs', b), 'rb').read(1248)
        except OSError: continue
        if v.startswith(b'SWLBOX1\0'): out['boxes/' + b] = v
save('logs/update.log', select(read(newest('swlpad/update.log', 'swlpad/logs/update.log')), update, 300)); [save('logs/update-%d.log' % i, select(read(J('swlpad/logs/update-%d.log' % i)), update, 300)) for i in (1, 2, 3)]; save('launcher.txt', theirs(read(J('Patcher.log')), PATCHER, 'launcher', r'\[\w{1,30}\] (?:: )?'))
for i, p in enumerate([p for p in [J('ClientLog.txt')] if os.path.isfile(p)] + sorted(glob.glob(glob.escape(J('OldLogs')) + '/ClientLog*.txt'), key=os.path.getmtime, reverse=True)[:4]): save('client-%d.txt' % i if i else 'client.txt', theirs(read(p), NET, 'net', r'(?:ERROR|IMPORTANT|WARNING|FATAL|INFO): [\w.]{1,40} - '))
save('settings/swlpad.ini', [l for l in read(J('swlpad.ini')) if re.fullmatch(r'(\[(?:%s)\d{0,3}\]|(?:%s)\d{0,3}=-?[\d.]{1,9})\s*' % (SETTINGS, SETTINGS), l)])
have = ''.join(read(J('swlpad.version'))[:1]).strip(); r = ['SWL Enhanced: problem report, format 2, collected by get.sh. Made on this computer, sent nowhere', 'made: ' + now.strftime('%Y-%m-%d %H:%M'), 'from: get.sh logs', 'version: ' + (have if re.fullmatch(r'\d+\.\d+\.\d+(-pre\.\d+)?', have) else 'own build' if os.path.isfile(J('swlpad_core.dll')) else 'not installed'), '', '== This computer']
osr = dict(re.findall(r'^(\w+)="?([^"\n]*)', '\n'.join(read('/etc/os-release')), re.M)); r.append('system: %s %s, Linux %s' % (osr.get('ID', 'Linux'), osr.get('VERSION_ID', ''), platform.release())); mem = dict(re.findall(r'^(\w+): +(\d+) kB', '\n'.join(read('/proc/meminfo')), re.M)); cpu = next((l.split(':', 1)[1].strip() for l in read('/proc/cpuinfo') if l.startswith('model name')), 'not known')
r += ['processor: %s, %s threads' % (cpu, os.cpu_count()), 'memory: %d MB, %d MB free' % (int(mem.get('MemTotal', 0)) // 1024, int(mem.get('MemAvailable', 0)) // 1024), 'the computer is on for %d minutes' % (float((read('/proc/uptime') or ['0'])[0].split()[0]) / 60)]; d = shutil.disk_usage(G); r.append('disk of the game: %d GB free of %d GB' % (d.free >> 30, d.total >> 30))
for p in glob.glob('/sys/class/drm/card*/device/uevent')[:4]: r += ['graphics: ' + l for l in read(p) if re.match(r'(DRIVER|PCI_ID)=[\w:-]+$', l)]
for p in glob.glob(glob.escape(os.path.dirname(os.path.dirname(G))) + '/compatdata/*/version')[:40]:
    if os.path.isdir(os.path.dirname(p) + '/pfx/drive_c/users/steamuser/AppData/Local/Funcom/SWL'): r += ['Proton: ' + hide(l)[:40] for l in read(p)[:1]]
r += ['', '== Programs']
for f in ('SecretWorldLegendsDX11.exe', 'ClientPatcher.exe', 'faultrep.dll', 'swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad/swlpad_update.exe'): r.append('%s: %d bytes, of %s, %s' % (f, os.path.getsize(J(f)), datetime.datetime.fromtimestamp(os.path.getmtime(J(f))).strftime('%Y-%m-%d'), hashlib.sha256(open(J(f), 'rb').read()).hexdigest()[:16]) if os.path.isfile(J(f)) else f + ': NOT there')
r += ['', "== Files of ours, and other changes of the game's windows"]; others = {}; mine = re.compile(r'(?:swlpad/(?:(?:addons/(?:%s)|logs|updating|run)/)?|Data/Gui/Custom/Flash/SwlPad/)%s|Data/Gui/Custom/Hotkeys\.xml' % (ADDONS, FILES), re.I)
for top in ('swlpad', 'Data/Gui/Custom'):
    for w, ds, fs in os.walk(J(top)):
        ds[:] = [x for x in ds if not (top == 'swlpad' and x == 'reports' or x in ('Sources', 'maps'))]
        for f in sorted(fs)[:1000]:
            q = os.path.relpath(os.path.join(w, f), G); e = os.path.splitext(f)[1].lower()
            if mine.fullmatch(q) and q.isascii(): r.append('%s: %d bytes' % (q, os.path.getsize(os.path.join(w, f))))
            else: k = '%s, not ours: %s' % (top, '*' + e if re.fullmatch(r'\.[a-z]{1,4}', e) else 'other files'); others[k] = others.get(k, 0) + 1
r += ['%s, %d' % x for x in sorted(others.items())] + ['', "== Other DLLs in the game's folder"] + (['%s, %d bytes' % (f, os.path.getsize(J(f))) for f in sorted(os.listdir(G)) if re.fullmatch(r'(dxgi|d3d11|d3d9|dinput8|version|winmm|opengl32|reshade)\.(dll|ini|asi)', f, re.I)] or ['none']) + ['', '== What is not in here'] + missed; out['report.txt'] = r
desk = next((d for d in (os.path.expanduser('~/Desktop'), G + '/swlpad/reports', os.path.expanduser('~')) if os.path.isdir(d) and os.access(d, os.W_OK)), os.getcwd()); name = 'swl-report-' + now.strftime('%Y-%m-%d-%H%M%S'); to = os.path.join(desk, name + '.zip')
with zipfile.ZipFile(to, 'x', zipfile.ZIP_DEFLATED) as z: [z.writestr(name + '/' + k, v if isinstance(v, bytes) else '\n'.join(v) + '\n') for k, v in sorted(out.items())]
print('Done: ' + to); print('Nothing was sent. Give this file to whoever helps you. Passwords, accounts and chat are not in it.')
P
}
libraries() { # Steam's own folder (also of the Flatpak and the Snap), what it lists, and then memory cards and other drives: a system update can mount a card elsewhere than Steam has noted
   local r; for r in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam" "$HOME/.var/app/com.valvesoftware.Steam/data/Steam" "$HOME/snap/steam/common/.local/share/Steam"; do [ -d "$r/steamapps" ] || continue; printf '%s\n' "$r"; sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$r/steamapps/libraryfolders.vdf" "$r/config/libraryfolders.vdf" 2> /dev/null || :; done
   for r in "${SWL_MEDIA:-/run/media}"/* "${SWL_MEDIA:-/run/media}"/*/*; do printf '%s\n%s\n' "$r" "$r/SteamLibrary"; done
}
lacks() { local f; for f in d3dcompiler_43 d3dx11_43 d3dx9_43; do [ -n "$(find "$1/" -maxdepth 1 -iname "$f.dll" -print -quit)" ] || return 0; done; return 1; } # is one of Microsoft's three files missing? directx.sh in the package knows the rest
running() { local p; for p in $(pgrep '^(SecretWorldLege|ClientPatcher|swlpad_update)' 2> /dev/null); do [ "/proc/$p/cwd" -ef "$1" ] && return 0; done; return 1; } # by the names of programs, and only one that runs in this folder
main "$@"
