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

The addon `sprint`, off by default. `ui/SwlPadSprint.as` does it in both UIs; `addons/sprint` is only its line, switch and setting in the addons window. Written from the sources above, not tried in the game yet.

- **When it starts:** outside a fight, once you have run (2 m/s or more) for `After` seconds: 2 by default, 0.3 to 10 in steps of a tenth. Your place is looked at about ten times a second, so that is as fine as it gets: it starts a tenth or two late, never early, a little later still at a low frame rate. Two looks are too rough to tell walking from running, so the average of the last 0.4 s has to be a run as well, and one slow look (a long frame) changes nothing. It calls `SummonMountFromTag()`, so it is the sprint or mount you have chosen, as with the game's button. That call switches on and off, so the six buffs are read right before.
- **When not:** in a fight and 5 s after it; during a cast and 1 s after it; while you talk, trade, or use a shop, the bank or the auction house; while one of our windows has the controller; while you follow somebody; and when `PetsSprints_Allowed` is false.
- **You ended the sprint yourself:** it leaves it alone until you stand still or switch the addon on with its slot. It sees only that the buff is gone without a fight, a cast or a new place, so an end by the game for another reason counts as yours.
- **The server:** asked once, then 4 s for the answer. Each refusal makes the next pause longer: 10 s, 30 s, 1, 2, 5 minutes. A sprint that works sets that back. Standing still does not.
- **Another place, a jump, a cutscene, death:** everything starts over, and you have to run by yourself again.
- **On and off:** the addons window, the slot "Sprint by itself: on / off", or `/padsprint` (also `on`, `off`). With the game's own controls there are no slots of ours, so the window and the command. Switched off, a sprint under way goes on.
- It logs `sprint: ` with each request, success, refusal and end.

## On the hotbar

`TAG<id>` in `swlpad.ini`; `TAG1` is a random mount, `TAG2` a random pet. The DLL reports a press through the item counter with 1073741824 added, which no bag item reaches. `PETS` opens the window.
