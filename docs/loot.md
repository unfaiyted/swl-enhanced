# Loot

What the game's files say; whatever only the live game can show is marked.

- `GlobalSignal.SignalLootBagOpened` announces a bag, `_root.lootcontroller.m_LootBags[i].m_LootBag` is the window. The F key takes everything while it is open (its own help line says so).
- The module has no "leave the aim" flag, so the client itself seems to do that (inferred). The window closes itself on `SignalCharacterEnteredReticuleMode`: any return to aiming shut it. With the pointer up, Cross was a mouse click, not F.
- We take the window's `CloseLootbag` off that signal and call `SetReticuleMode()` once. Whether the client accepts this has to be seen live. `ClientLog.txt` then shows, in this order: `loot: 2 items, aiming before, pointer now`, `popup: ... going back to aiming`, `popup: half a second later aiming true, window still open`. With `aiming false` a line `popup: the pointer is up, the pad belongs to the window` follows: the pad then drives the window alone until it closes.
- We then close the window ourselves: Circle, the first ability, death, another zone, walking about 4 m further away, our UI being removed. The game's own `SignalClose` still works.
- A double click removes "personal" items from the window before the server has answered. We ask the same way but leave the item there until it is in the bag.
- `AutoLoot` is the game's own option (Options, off by default); the client passes it on with "loot all". Our setting switches it, and asks once itself if the window opens all the same.
- Need, greed and master loot windows: their module is commented out in `Modules.xml` and missing from the compiled `Modules.bxml`, so this version of the game does not show them.
- A bag is opened when it is under the reticle: the crosshair is told about it as `e_Type_GC_LootBag`. Whether the client also accepts one beside the reticle is not known.

## A screen beside the game

`screen <n> 21+` (`SwlPadCfg.askLight`) opens a screen that takes only the D-pad, Cross, Circle and Triangle, and only while no trigger, L1, Create, Options or touchpad is held (`Menu.share` in `settings.h`). Sticks, dodge, sprint and the hotbar stay with the game. `test/light.sh` checks it with the real DLL.

MTASC compiles `a >= b` as "not less than", so it is true for NaN: a loop down from `list.length - 1` never ends when the list is missing.
