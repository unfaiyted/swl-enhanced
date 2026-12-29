# Loot

What the game's files say; whatever only the live game can show is marked.

- `GlobalSignal.SignalLootBagOpened` announces a bag, `_root.lootcontroller.m_LootBags[i].m_LootBag` is the window. The F key takes everything while it is open (its own help line says so).
- The module has no "leave the aim" flag, so the client itself seems to do that (inferred). The window closes itself on `SignalCharacterEnteredReticuleMode`: any return to aiming shut it. With the pointer up, Cross was a mouse click, not F.
- Seen live (2026-12-27): the client refused, `half a second later aiming false`. Its aim controller (`ActionModeController`) has a list of "something is open" bytes (shop +45, media +46, puzzle +47, computer +48, character selection +49, logout +4A, death +4B, loot bag +4C, creation +4D, dialog +4E, script window +4F, inspection +50) and does not aim while one is set. The function at 0x4a8550 sets +4C and leaves the aim. `src/loot.h` skips both if the bag was opened with the pad while aiming (`swlpad.log`: `loot: a bag opened, aiming goes on`). What follows is the fallback.
- We take the window's `CloseLootbag` off that signal and call `SetReticuleMode()` once. Whether the client accepts this has to be seen live. `ClientLog.txt` then shows, in this order: `loot: 2 items, aiming before, pointer now`, `popup: ... going back to aiming`, `popup: half a second later aiming true, window still open`. With `aiming false` a line `popup: the pointer is up, the pad belongs to the window` follows: the pad then drives the window alone until it closes.
- We then close the window ourselves: Circle, the first ability, death, another zone, walking about 4 m further away, our UI being removed. The game's own `SignalClose` still works.
- A double click removes "personal" items (those with an `m_ACGItem`) from the window before the server has answered. We ask the same way but leave the item there until it is certain that it was taken: it has left the loot bag, or, for personal items, which the loot bag does not strike off, exactly this thing (template, level, pips) has become more in your bags by just this much. All other items the game takes out itself. If two of the same were asked for and only one came, both rows stay: a row too many is harmless, a hidden one is a lost item. One case cannot be told apart: the very same thing reaches the bags from elsewhere in the second in which the game refuses it here.
- `AutoLoot` is the game's own option (Options, off by default); the client passes it on with "loot all". Our setting switches it, and asks once itself if the window opens all the same.
- Need, greed and master loot windows: their module is commented out in `Modules.xml` and missing from the compiled `Modules.bxml`, so this version of the game does not show them.
- A bag is opened when it is under the reticle: the crosshair is told about it as `e_Type_GC_LootBag`. Whether the client also accepts one beside the reticle is not known.

## A screen beside the game

`screen <n> 21+` (`SwlPadCfg.askLight`) opens a screen that takes only the D-pad, Cross, Circle and Triangle, and only while no trigger, L1, Create, Options or touchpad is held (`Menu.share` in `settings.h`). Sticks, dodge, sprint and the hotbar stay with the game. `test/light.sh` checks it with the real DLL.

MTASC compiles `a >= b` as "not less than", so it is true for NaN: a loop down from `list.length - 1` never ends when the list is missing.

## The list of what you got (`ui/SwlPadGains.as`, `[Loot]`)

- It does not listen to the loot window, which auto loot may never open, but compares what you have (bags and worn, by name and rarity) before and after a change. The comparison waits 300 ms after the last signal, but never longer than 0.9 s, and is also made every 1.5 s without any signal: in the real game something looted was once missed, and the log could not say whether no signal came or too many. A smaller number counts only after 2.5 s, as a thing being moved is in neither place for a moment. So moving, sorting, putting on and taking off are no gain. `ClientLog.txt` says `gains: 1 new in the bags, 3 signals` or `found without a signal`.
- It is a summary: one line for each thing, currency and for experience (`e_XP`, looked at six times a second), added up until nothing new has come for `Time` seconds. Then the whole list clears.
- Not counted: 8 seconds after the UI starts or you enter another place, when the client announces everything anew; more than 14 kinds at once; anything while shop, bank, auction house or crafting are open. Money comes from `SignalTokenAmountChanged`.
- Some things come into no bag: clothes from a present (they go to the wardrobe), and a Lump of Coal, which the bags did not show in the real game. The game names them in the channel `ChatgroupLootItems`, "You received [Lump of Coal]". `SwlPadLog.take` hands such lines to `SwlPadGains.word`, and what the bags have not shown after 1.2 s goes on the list from there; if the bags show it later, that line is replaced. Lines read from before the UI started, and lines with the name of somebody in your group, are left out. This works only while our chat window is on.
- Only a live game can show whether 8 seconds are enough after a long loading screen, and whether auto loot sends the same signals. `ClientLog.txt` has the first five as `gains: an item, 1 on the list`.

## What came out of a present (`ui/SwlPadOpened.as`)

The client gives no signal that ties a used item to what it gave. So using anything but gear from our bag window or the hotbar notes items, money, `e_XP`, the wardrobe (`e_Type_GC_StaticInventory`), new lore tags and effects, and 3.5 s later says what changed, if the item itself has become fewer. Whatever else happens in those seconds, such as a kill, is counted too. From the hotbar only a gain is mentioned, as potions would talk all the time. Using an item in the game's own bags is not noticed.
