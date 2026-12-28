#!/bin/sh
# Compiles the controller UI. In game, /reloadui picks up a new build.
cd "$(dirname "$0")" || exit 1; M=../toolchain-as2/x/usr; G="$HOME/.local/share/Steam/steamapps/common/Secret World Legends"; F="$G/Data/Gui/Default/Flash"; mkdir -p ../build/ui/SwlPad; O=../build/ui/SwlPad/SwlPadBar.swf; L=../build/ui/SwlPad/SwlPadLogin.swf
compile() { # the compiler cannot write files of certain sizes and says only "zlib_deflate_end": then a class that nobody uses makes it a little larger
  R=$("$M/bin/mtasc" -cp "$M/share/mtasc/std" -cp "$M/share/mtasc/std8" -cp api/flash/src -cp api/secretworldlegends/src -cp "$1" -version 8 -header 800:600:30 -main -swf "$2" "$1/$3.as" 2>&1); r=$?
  if [ "$R" = zlib_deflate_end ]; then mkdir -p ../build/filler; python3 -I -c 'import random; random.seed(5); print("class SwlPadFiller {" + "".join("static var p%d:String = \"%s\"; " % (i, "%030x" % random.getrandbits(120)) for i in range(150)) + "}")' > ../build/filler/SwlPadFiller.as; R=$("$M/bin/mtasc" -cp "$M/share/mtasc/std" -cp "$M/share/mtasc/std8" -cp api/flash/src -cp api/secretworldlegends/src -cp ../build/filler -cp "$1" -version 8 -header 800:600:30 -main -swf "$2" "$1/$3.as" ../build/filler/SwlPadFiller.as 2>&1); r=$?; fi
  [ -z "$R" ] || echo "$R"; [ $r = 0 ] && [ "$(stat -c %s "$2")" -gt 1000 ]; }
make() { compile "$@" || return 1; [ "$3" != SwlPadBar ] || python3 -I addicons.py "$F" "$2" || echo "without the game's icons, the UI writes words instead"; python3 -I addfonts.py "$F/gfxfontlib.swf" "$2"; }
make . $O SwlPadBar && python3 -I addmapicons.py "$G/Data/Gui/Default/gfx/WorldmapGUI" $O && python3 -I addmaps.py "$G" ../build/ui/SwlPad/maps || exit 1
# The login screens' own clip. All clips share one space for class names, so its copies of our drawing classes get names of their own: it must never replace those of the world's UI.
S=../build/ui-login; rm -rf $S; mkdir -p $S; for f in Login Art Hint Icon; do sed 's/SwlPadCfg\.num("HUD\.MenuSize")/100/; s/SwlPadArt/SwlPadLoginArt/g; s/SwlPadHint/SwlPadLoginHint/g; s/SwlPadIcon/SwlPadLoginIcon/g' SwlPad$f.as > $S/SwlPadLogin${f#Login}.as; done
! grep -ho 'SwlPad[A-Za-z]*' $S/*.as | grep -vE '^SwlPad(Login(Art|Hint|Icon)?|Bar)?$' || { echo "the login clip may only use its own classes"; exit 1; }
make $S $L SwlPadLogin && cp SwlPad/*.xml ../build/ui/SwlPad/ && echo "ui built: $(stat -c %s $O) and $(stat -c %s $L) bytes"
