# Sets G to the game's folder. Sourced by the other scripts. SWL_DIR="/path/to/Secret World Legends" overrides the search.
G="$SWL_DIR"
if [ -z "$G" ]; then
  for r in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
    [ -z "$G" ] && [ -d "$r/steamapps/common/Secret World Legends" ] && G="$r/steamapps/common/Secret World Legends"
    [ -z "$G" ] && [ -f "$r/steamapps/libraryfolders.vdf" ] && G=$(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$r/steamapps/libraryfolders.vdf" | while IFS= read -r l; do [ -d "$l/steamapps/common/Secret World Legends" ] && { printf '%s\n' "$l/steamapps/common/Secret World Legends"; break; }; done)
  done
fi
[ -d "$G/Data/Gui/Default" ] || { echo "Secret World Legends was not found. Install it in Steam and start it once, or set SWL_DIR to its folder." >&2; exit 1; }
