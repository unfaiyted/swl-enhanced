# Looking at another player

Screen 30, `ui/SwlPadInspect.as` (when it comes, what is asked, buttons) and `ui/SwlPadInspectView.as` (drawing, neighbours for the D-pad). `Settings.OurInspect=0` leaves the game's window alone. The gear places are drawn by `SwlPadGearFigure.make` and `fill`, as in the character window.

## What the game does (from the interface sources)

- Everything that wants to look at somebody emits `GlobalSignal.SignalShowInspectWindow(id, name)`. The module `InspectionController` opens a window for each player, but only if `GetDistanceToPlayer()` is above 0, which is how it tells that the client has that character.
- The windows are in `m_InspectionWindows` of its clip, by the text of the id. `SlotCloseInspectionWindow` closes one and tells the client so. Each closes by itself when aiming begins or the character is gone.
- Worn things: `Inventory` of type `e_Type_GC_WeaponContainer` (talismans, weapons, gadget) and `e_Type_GC_WearInventory` (clothes) with the other player's instance.
- Damage is 100 less `e_TriangleHealingRatio` less `e_TriangleHealthRatio`. Item power as a sum (`e_ZebraFactor`) is read by the game for your own character only, so it is not shown.

## What ours does

- Listens to the same signal, hides the game's window but leaves it open, and closes all of them with ours. The newest request wins. If the pad is not given to us after three tries, the game's window is shown instead.
- After a choice has stood for a few frames, the game's tooltip data for it is read once and kept. The comparison is the call the game's own tooltips make, and only when both sides have something there: with nothing on one side the client ends.
- No tooltip is asked for clothes. The game's window offers those to buy if the player is of your sex, the price is above 1 and you do not have them; ours says so and leaves the buying to that window (R3).
- Inventories are asked for anew every 0.7 s, for 18 s at most, while they are empty, since one made before the client has the contents stays empty. After six seconds with nothing the window says that nothing came.
- Player gone, or away for 1.5 s: nothing more is asked of the client, what was seen stays.
- Name and gear of the player are never logged or written to a file.

## Only the game can show

- That the module's clip is `_root.inspectioncontroller`: derived, as for the shop and the dressing room. If it is wrong, the game's window stays visible behind ours.
- That the tooltip of another player's things holds the same fields as for your own.
- How long the client takes to have the gear of somebody it has just seen.

## Scene

`test/ui/scenes/inspect.mjs`, with `InspectStub.as` as the game: players who wear much, little, nothing, who answer late or never, are too far away or leave.
