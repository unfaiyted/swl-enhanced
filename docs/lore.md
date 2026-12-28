# Lore, achievements and the dressing room: what the client offers

Read from the interface sources that ship with the game and from the names in the client. Points marked (guess) were not seen in the running game.

## Lore and achievements

- Everything is a tree of tags, read with `com.GameInterface.LoreBase`. `GetHeaderNodeId` gives the top for lore, achievements and seasonal ones, `GetTagChildrenIdArray(id, 0)` the next level.
- A piece of lore is a node whose children have no children. Those children have no name of their own: they are its numbered parts, each found separately (`IsLocked`), each with its own text.
- Some lore is told from two sides (`GetTagViewpoint`: 0 Buzzing, 1 Filth). The parts of both sides are mixed in one list.
- An achievement can have steps below it, a counter (`HasCounter`), points and rewards. The seasonal page is shown while the tweak `SeasonalAchievementsActive` is on or you own one; a single holiday while `ShowAchievement_<id>` is on.
- `IsNew` / `MarkAsOld` keep the mark for new entries. `MarkAsOld` is missing from the published interface files but is in the client.
- The voice belongs to the piece of lore, not to its parts: `LoadTagSound` says whether there is one, then `PlayTagSound`, `PauseTagSound` (again to go on), `StopTagSound`. `IsPlayingTagSound` stays true while paused.
- Window: `achievement_lore_window`. It opens at the tag in `achievement_window_focus`; the notice for a find sets that value.
- There is no total to ask for. We count the tree ourselves, 3 ms in each frame, and keep the result; `SignalTagAdded` keeps it right.

## Dressing room

- `com.GameInterface.DressingRoom`: root, kinds of clothing, pieces, colours. In the groups 28101 (weapon skins) and 102 (bundles) the last level holds named things instead of colours.
- `EquipNode` wears a thing, and takes it off if it is worn. It gives no answer, so we look again afterwards. Chest and legs cannot be taken off.
- `PreviewNodeItem` / `ClearPreview` try things on. `PurchaseNode` buys; we never call it.
- Price, source and currency stand on the piece or on a group above it.
- The game's window (`dressingRoom_window`) turns the camera to your character and puts the rest of the screen away while it is open. We keep it open, unseen, behind our list. That its panels can be hidden without losing the camera is a guess.
- The client has no function to turn the character in the world, none to hide headgear (take it off instead), and we found no saved outfits.
