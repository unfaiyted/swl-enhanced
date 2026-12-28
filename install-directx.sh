#!/bin/sh
# Microsoft's own shader DLLs (June 2010 DirectX runtime): Proton's built-in compiler can't build this game's shaders.
# ./install-directx.sh | ./install-directx.sh remove
cd "$(dirname "$0")" || exit 1; . ./where.sh; cd vendor/directx || exit 1
for f in *.dll; do
  if [ "$1" = remove ]; then cmp -s "$f" "$G/$f" && rm "$G/$f" && echo "removed $f"
  elif [ -e "$G/$f" ]; then echo "$f already there, left alone"
  else cp "$f" "$G/$f" && echo "installed $f"; fi
done
