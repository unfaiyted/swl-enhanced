#!/bin/sh
# Edit code, run this: build, run the logic tests, push the core into the running game.
cd "$(dirname "$0")" && ./build.sh test && ./ui/build.sh >/dev/null && ./install.sh && sleep 2 && tail -4 "$HOME/.local/share/Steam/steamapps/common/Secret World Legends/swlpad.log"
