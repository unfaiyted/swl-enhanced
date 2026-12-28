#!/bin/sh
# Compiles the controller UI. In game, /reloadui picks up a new build.
cd "$(dirname "$0")" || exit 1; M=../toolchain-as2/x/usr; G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"; F="$G/Data/Gui/Default/Flash"; mkdir -p ../build/ui/SwlPad; O=../build/ui/SwlPad/SwlPadBar.swf; L=../build/ui/SwlPad/SwlPadLogin.swf
make() { ./compile.sh "$M" "$2" -cp "$M/share/mtasc/std" -cp "$M/share/mtasc/std8" -cp api/flash/src -cp api/secretworldlegends/src -cp "$1" -version 8 -header 800:600:30 -main "$1/$3.as" || return 1; [ "$3" != SwlPadBar ] || python3 -I addicons.py "$F" "$2" || echo "without the game's icons, the UI writes words instead"; python3 -I addfonts.py "$F/gfxfontlib.swf" "$2"; }
make . $O SwlPadBar && python3 -I addmapicons.py "$G/Data/Gui/Default/gfx/WorldmapGUI" $O && python3 -I addmaps.py "$G" ../build/ui/SwlPad/maps || exit 1
# The login screens' own clip. All clips share one space for class names, so its copies of our drawing classes get names of their own: it must never replace those of the world's UI.
S=../build/ui-login; rm -rf $S; mkdir -p $S; for f in Login Create Art Hint Icon Edge; do sed 's/SwlPadCfg\.num("[A-Za-z.]*")/100/g; s/SwlPadArt/SwlPadLoginArt/g; s/SwlPadHint/SwlPadLoginHint/g; s/SwlPadIcon/SwlPadLoginIcon/g; s/SwlPadEdge/SwlPadLoginEdge/g; s/SwlPadCreate/SwlPadLoginCreate/g' SwlPad$f.as > $S/SwlPadLogin${f#Login}.as; done
! grep -ho 'SwlPad[A-Za-z]*' $S/*.as | grep -vE '^SwlPad(Login(Create|Art|Hint|Icon|Edge)?|Bar)?$' || { echo "the login clip may only use its own classes"; exit 1; }
make $S $L SwlPadLogin && cp SwlPad/*.xml ../build/ui/SwlPad/ && echo "ui built: $(stat -c %s $O) and $(stat -c %s $L) bytes"
