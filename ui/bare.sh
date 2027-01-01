#!/bin/bash
# Step 1 of the UI: compiles it, with nothing of the game in it. This is what a release contains. usage: ui/bare.sh <output folder>
set -e; [ -n "$1" ] || { sed -n 2p "$0"; exit 1; }; mkdir -p "$1"; O=$(cd "$1" && pwd); cd "$(dirname "$0")"; M=../toolchain-as2/x/usr
make() { ./compile.sh "$M" "$O/$2.swf" -cp "$M/share/mtasc/std" -cp "$M/share/mtasc/std8" -cp api/flash/src -cp api/secretworldlegends/src -cp "$1" -version 8 -header 800:600:30 -main "$1/$2.as"; }
make . SwlPadBar
# The login screens' own clip. All clips share one space for class names, so its copies of our drawing classes get names of their own: it must never replace those of the world's UI.
S=../build/ui-login; rm -rf $S; mkdir -p $S; for f in Login Create Art Hint Icon Edge; do sed 's/SwlPadCfg\.num("[A-Za-z.]*")/100/g; s/SwlPadArt/SwlPadLoginArt/g; s/SwlPadHint/SwlPadLoginHint/g; s/SwlPadIcon/SwlPadLoginIcon/g; s/SwlPadEdge/SwlPadLoginEdge/g; s/SwlPadCreate/SwlPadLoginCreate/g' SwlPad$f.as > $S/SwlPadLogin${f#Login}.as; done
if grep -ho 'SwlPad[A-Za-z]*' $S/*.as | grep -vE '^SwlPad(Login(Create|Art|Hint|Icon|Edge)?|Bar)?$'; then echo "the login clip may only use its own classes"; exit 1; fi
make $S SwlPadLogin
# The small UI for playing without a controller (docs/native.md), in the same way.
S=../build/ui-small; rm -rf $S; mkdir -p $S; for f in Small SmallPage SmallPad SmallData SmallButton SmallSetup SmallFollow SmallDev SmallPick SmallDodge DodgeBar SmallRec Sprint Big Record Finds Offer Theirs Art Hint Icon Edge; do sed 's/SwlPadBig/SwlPadSmallBig/g; s/SwlPadSprint/SwlPadSmallSprint/g; s/SwlPadDodgeBar/SwlPadSmallDodgeBar/g; s/SwlPadFinds/SwlPadSmallFinds/g; s/SwlPadRecord/SwlPadSmallRecord/g; s/SwlPadTheirs/SwlPadSmallTheirs/g; s/SwlPadOffer/SwlPadSmallOffer/g; s/SwlPadCfg\.num("[A-Za-z.]*")/100/g; s/SwlPadArt/SwlPadSmallArt/g; s/SwlPadHint/SwlPadSmallHint/g; s/SwlPadIcon/SwlPadSmallIcon/g; s/SwlPadEdge/SwlPadSmallEdge/g' SwlPad$f.as > $S/SwlPadSmall${f#Small}.as; done
if grep -ho 'SwlPad[A-Za-z]*' $S/*.as | grep -vE '^SwlPad(Small(Page|Pad|Data|Button|Setup|Follow|Dev|Pick|Dodge|DodgeBar|Rec|Sprint|Big|Record|Finds|Offer|Theirs|Art|Hint|Icon|Edge)?|Bar|Move|Mode|Chat|Data|Command|Args|Desk|DeskDo|DeskTarget)?$'; then echo "the small UI may only use its own classes"; exit 1; fi
make $S SwlPadSmall
# Our hotbars for mouse and keyboard (docs/styles.md), beside the small UI and only when that style is chosen. In the same way, and with a copy of what a slot can do.
S=../build/ui-desk; rm -rf $S; mkdir -p $S; for f in Desk DeskRow DeskPage DeskFill DeskCap DeskTags DeskTarget DeskGame DeskKeys Action Sets SetKey Art Hint Icon Edge Sign; do sed 's/SwlPadCfg\.num("[A-Za-z.]*")/100/g; s/SwlPadAction/SwlPadDeskAction/g; s/SwlPadSet/SwlPadDeskSet/g; s/SwlPadArt/SwlPadDeskArt/g; s/SwlPadHint/SwlPadDeskHint/g; s/SwlPadIcon/SwlPadDeskIcon/g; s/SwlPadEdge/SwlPadDeskEdge/g; s/SwlPadSign/SwlPadDeskSign/g; s/SwlPadBar with its/the large one with its/' SwlPad$f.as > $S/SwlPadDesk${f#Desk}.as; done
if sed 's#//.*##' $S/*.as | grep -ho 'SwlPad[A-Za-z]*' | grep -vE '^SwlPad(Small|Desk(Row|Page|Fill|Cap|Tags|Target|Game|Keys|Action|Sets|SetKey|Sign|Art|Hint|Icon|Edge|Do)?)?$'; then echo "the hotbars for mouse and keyboard may only use their own classes"; exit 1; fi
make $S SwlPadDesk
# Moving things on the screen with the mouse (docs/native.md): only loaded while somebody does it. What it shows it puts into the clip of the small UI, which has the game's fonts; so it needs none of its own.
S=../build/ui-move; rm -rf $S; mkdir -p $S; for f in Move MovePart Places Art Hint Icon Edge; do sed 's/SwlPadCfg\.num("[A-Za-z.]*")/100/g; s/SwlPadPlaces/SwlPadMovePlaces/g; s/SwlPadArt/SwlPadMoveArt/g; s/SwlPadHint/SwlPadMoveHint/g; s/SwlPadIcon/SwlPadMoveIcon/g; s/SwlPadEdge/SwlPadMoveEdge/g' SwlPad$f.as > $S/SwlPadMove${f#Move}.as; done
if sed 's#//.*##; s#/\*[^*]*\*/##g' $S/*.as | grep -ho 'SwlPad[A-Za-z]*' | grep -vE '^SwlPad(Small|Desk|Move(Part|Places|Art|Hint|Icon|Edge)?)?$'; then echo "moving things on the screen may only use its own classes"; exit 1; fi
make $S SwlPadMove; cp SwlPad/*.xml "$O/"
