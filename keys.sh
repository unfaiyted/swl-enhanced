#!/bin/bash
# Our additions to the game's keys, in a custom copy of its hotkey file: / opens the chat as Enter does, and the client's own,
# switched-off "previous / next enemy" commands get F6 and F7.
# ./keys.sh [remove]   takes effect at the next start of the game
cd "$(dirname "$0")" || exit 1; . ./where.sh; G="$G/Data/Gui"; O="$G/Custom/Hotkeys.xml"; M="made by swl-controller"
if [ -e "$O" ] && ! grep -q "$M" "$O"; then echo "a custom Hotkeys.xml of someone else is there, leaving it alone"; exit 0; fi
if [ "$1" = remove ]; then rm -f "$O"; exit; fi
python3 -I - "$G/Default/Hotkeys.xml" "$O" "$M" <<'P'
import sys, os, xml.dom.minidom as x
src, out, mark = sys.argv[1:]; s = open(src, encoding='utf-8-sig').read(); a = '<HotKeyGroup label="Hotkeys_Targeting">'; c = '<HotKey id="Chat_Activate" key1="ENTER"'
if s.count(a) != 1 or s.count(c) != 1: print('the hotkey file looks different, keys left as they are'); sys.exit()
label = 'label="&lt;localized token=Hotkeys_Combat_Targetlock /&gt;"'
s = s.replace(a, a + f'\n    <HotKey id="Target_HostilePrevious" key1="F6" {label}/>\n    <HotKey id="Target_HostileNext" key1="F7" {label}/>').replace(c, c + ' key2="SLASH"') + f'<!-- {mark} -->\n'
x.parseString(s.encode())
if not os.path.exists(out) or open(out, encoding='utf-8').read() != s: open(out + '.new', 'w', encoding='utf-8').write(s); os.replace(out + '.new', out); print('keys: / opens the chat, F6 / F7 previous / next enemy (restart the game)')
P
