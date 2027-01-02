# Mounts, pets and emotes

What `ui/SwlPadPets.as` relies on, read in the game's own UI source. Not tried in the live game yet unless noted.

- All three are lore tags below `e_HeaderMounts`, `e_HeaderPets` and `e_HeaderEmotes`; emotes sit one level deeper, below their kind. `LoreBase.IsLocked(id)` means "not yours".
- `SpellBase.SummonMountFromTag(id)`, `SummonPetFromTag(id)` (returns a Boolean), `CastEmoteFromTag(id)`. `SummonMountFromTag()` without a number is what the game's sprint button calls.
- `GetTagMountType` is 1 or 2 for mounts (sprint, classic). For emotes the same call gives another tag that must be unlocked before the emote is shown at all.
- The game tweaks `HidePet_<id>` and `HideMount_<id>` hide entries.
- Pictures: `rdb:<e_RDB_FlashFile>:<GetIcon(id)>`, the parent's if there is none. The game shows none for emotes.
- Riding or sprinting is one of six buffs in `m_InvisibleBuffList`, one for each speed.

## Where favourites are kept

In the archives of the game's own windows, reached with `GUIModuleIF.FindModuleIF("PetInventory")` and `("Emotes")`, `LoadConfig` and `StoreConfig`; per character. Entries: `Favorites` (numbers), `CheckUnowned` / `Unowned` (show what you do not have), `EquipStyle` (what sprinting uses: 0 the selected one, 1 random, 2 favourite), `SelectedMount`. We change one entry and leave the rest. The game's window writes its own copy when it closes, so ours closes it first.

## The sprint

Its six levels are feats, named by the game tweaks `SprintTier1Feat` to `SprintTier6Feat`; `FeatInterface.m_FeatList[feat].m_Trained` says which are yours. The speeds (150, 162.5, 175, 200, 225 and 250 %) stand in the game's own UI, nowhere in its data. The first level is free (`TrainFeat`), the others are bought: item templates offered through the instant purchase, which is `ui/SwlPadBuy.as` here (see [crafting.md](crafting.md)). `SprintFeat` in the archive of the pet window is the speed in use.

- Nothing is offered while one of the six is missing in the list: it could be one you have.
- Whether the bought item is learned at once or lies in the bags is not known, as nobody has bought one with our window yet. Both are taken as done; in the second case the window says that the item has to be used.
- After an upgrade bought here the new speed is used, as the game's window does it.

## Sprint by itself

The addon `sprint`, off by default. `ui/SwlPadSprint.as` does it in both UIs; `addons/sprint` is only its line, switch and setting in the addons window. Used in the game; the rules after a fight and about who has ended the sprint are newer and wait for a trial.

- **When it starts:** outside a fight, once you have run (2 m/s or more) for `After` seconds: 2 by default, 0.3 to 10 in steps of a tenth. Your place is looked at about ten times a second, so that is as fine as it gets: it starts a tenth or two late, never early, a little later still at a low frame rate. Two looks are too rough to tell walking from running, so the average of the last 0.4 s has to be a run as well, and one slow look (a long frame) changes nothing. It calls `SummonMountFromTag()`, so it is the sprint or mount you have chosen, as with the game's button. That call switches on and off, so the six buffs are read right before.
- **When not:** in a fight; during a cast and 1 s after it (0.2 s in the first 10 s after a fight); while you talk, trade, or use a shop, the bank or the auction house; while one of our windows has the controller; while you follow somebody; and when `PetsSprints_Allowed` is false.
- **After a fight:** `SignalToggleCombat` tells the end, and the next look (a tenth of a second at most) asks at once. Whether you run is followed during the fight too, so `After` is over already for somebody who never stopped. If there is no answer, it asks again after 0.5, 1, 2 and 3 s. These quick tries hold for 10 s after the fight and do not count as refusals. A longer pause from before the fight is forgotten.
- **You ended the sprint yourself:** it leaves it alone until you stand still, sprint again yourself or switch the addon on with its slot. It counts as yours only if it is known: the DLL sees the game's sprint key on the keyboard and the mouse, and our buttons and slots that stand for it (use 47 in `state.xml`); our mounts window and mount slots say it themselves. Not known: a click on the game's own sprint button or in its own pet window; and, with the game's own controls, a sprint key that was changed in the game, as only our hotbars and the large UI tell the DLL the keys.
- **It ended for another reason** (a hit, a door, water): it starts again once you have run for `After` seconds, with the same quick tries. If a fight begins within 2 s after the end, the fight was the cause, whatever was pressed. A sprint that ends within 3 s, twice in a row, makes pauses as refusals do.
- **The server:** away from fights asked once, then 4 s for the answer. The game gives no answer to the function itself; a refusal is that the buff does not come. Each refusal makes the next pause longer: 10 s, 30 s, 1, 2, 5 minutes. A sprint that works sets that back. Standing still does not.
- **Another place, a jump, a cutscene, death:** everything starts over, and you have to run by yourself again.
- **On and off:** the addons window, the slot "Sprint by itself: on / off", or `/padsprint` (also `on`, `off`). With the game's own controls there are no slots of ours, so the window and the command. Switched off, a sprint under way goes on.
- It logs `sprint: ` with the end of each fight, each request, answer, refusal and end, for a minute after a fight with the seconds since then, and what keeps it from asking (`not now: `, at most 12 lines for each fight). While it waits for an answer it also writes the first short message that the game shows (`the game says: `), which should be why not.

## On the hotbar

`TAG<id>` in `swlpad.ini`; `TAG1` is a random mount, `TAG2` a random pet. The DLL reports a press through the item counter with 1073741824 added, which no bag item reaches. `PETS` opens the window.
