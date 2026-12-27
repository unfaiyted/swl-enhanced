#!/bin/sh
# Microsoft's own shader DLLs (June 2010 DirectX runtime): Proton's built-in compiler can't build this game's shaders.
# ./install-directx.sh | ./install-directx.sh remove
cd "$(dirname "$0")/vendor/directx" || exit 1
G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"
for f in *.dll; do
  if [ "$1" = remove ]; then cmp -s "$f" "$G/$f" && rm "$G/$f" && echo "removed $f"
  elif [ -e "$G/$f" ]; then echo "$f already there, left alone"
  else cp "$f" "$G/$f" && echo "installed $f"; fi
done
