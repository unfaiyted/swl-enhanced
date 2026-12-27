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

## On the hotbar

`TAG<id>` in `swlpad.ini`; `TAG1` is a random mount, `TAG2` a random pet. The DLL reports a press through the item counter with 1073741824 added, which no bag item reaches. `PETS` opens the window.
