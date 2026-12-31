# The way tools/stage and tools/dev talk to the addon "stage": a command goes into do.txt, the answer comes in done.txt. ME: the name of the tool. TRIES: how long to wait, in twentieths of a second.
D="${STAGE_DIR:-$HOME/.local/share/Steam/steamapps/common/Secret World Legends/swlpad/addons/stage}"
die() { echo "$ME: $*" >&2; exit 1; }
answer=""; get() { sed -n "s/^$1=//p" <<< "$answer" | head -1; }
send() { # one command; false if the addon says no. Only one at a time, also from two terminals
    [ -e "$D/addon.dll" ] || die "the addon is not installed: ./install.sh stage, then switch it on in the settings under Addons"
    [ -e "$D/done.txt" ] || die "the addon does not run: start the game and switch on Stage in the settings under Addons"
    exec 7> "${XDG_RUNTIME_DIR:-/tmp}/swlpad-stage.lock"; flock -w 60 7 || die "another command does not come to an end"
    local n; n=$(( $(date +%s%3N) % 4000000000 )); [ "$(cut -d' ' -f1 "$D/do.txt" 2>/dev/null)" != "$n" ] || n=$((n+1)); echo "$n $*" > "$D/do.new"; mv "$D/do.new" "$D/do.txt"
    for ((i = 0; i < ${TRIES:-500}; i++)); do answer=$(cat "$D/done.txt" 2>/dev/null); case "$answer" in "$n "*) break;; esac; sleep .05; done; flock -u 7
    case "$answer" in "$n ok"*) return 0;; "$n no"*) return 1;; esac; answer="text=no answer. Is the game running, and is it drawing?"; return 1
}
