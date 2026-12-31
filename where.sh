# Sets G to the game's folder. Sourced by the other scripts. SWL_DIR="/path/to/Secret World Legends" overrides the search.
G="$SWL_DIR"
if [ -z "$G" ]; then
  libraries() { # Steam's own folder (also of the Flatpak and the Snap), what it lists, and then memory cards and other drives: a system update can mount a card elsewhere than Steam has noted
    local r; for r in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam" "$HOME/.var/app/com.valvesoftware.Steam/data/Steam" "$HOME/snap/steam/common/.local/share/Steam"; do [ -d "$r/steamapps" ] || continue; printf '%s\n' "$r"; sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$r/steamapps/libraryfolders.vdf" "$r/config/libraryfolders.vdf" 2> /dev/null || :; done
    for r in "${SWL_MEDIA:-/run/media}"/* "${SWL_MEDIA:-/run/media}"/*/*; do printf '%s\n%s\n' "$r" "$r/SteamLibrary"; done
  }
  G=$(libraries 2> /dev/null | while IFS= read -r l; do [ ! -d "$l/steamapps/common/Secret World Legends/Data" ] || { printf '%s\n' "$l/steamapps/common/Secret World Legends"; break; }; done) || :
fi
[ -d "$G/Data/Gui/Default" ] || { echo "Secret World Legends was not found. Install it in Steam and start it once, or set SWL_DIR to its folder." >&2; exit 1; }
