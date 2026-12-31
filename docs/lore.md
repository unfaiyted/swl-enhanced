# Lore, achievements and the dressing room: what the client offers

Read from the interface sources that ship with the game and from the names in the client. Points marked (guess) were not seen in the running game.

## The notice for a find

The game announces lore and achievements with "(L) to view". `SwlPadKeys.view` puts the touchpad there instead, and a click opens this window at that entry (`SwlPadKeys.open`), as long as the notice stands and three seconds more. It needs tab targeting and the setting for button hints; without them the game's text stays and the touchpad does what it always does. While our window is open the notice can lie over it.

## Lore and achievements

- Everything is a tree of tags, read with `com.GameInterface.LoreBase`. `GetHeaderNodeId` gives the top for lore, achievements and seasonal ones, `GetTagChildrenIdArray(id, 0)` the next level.
- A piece of lore is a node whose children have no children. Those children have no name of their own: they are its numbered parts, each found separately (`IsLocked`), each with its own text.
- Some lore is told from two sides (`GetTagViewpoint`: 0 Buzzing, 1 Filth). The parts of both sides are mixed in one list.
- An achievement can have steps below it, a counter (`HasCounter`), points and rewards. The seasonal page is shown while the tweak `SeasonalAchievementsActive` is on or you own one; a single holiday while `ShowAchievement_<id>` is on.
- `IsNew` / `MarkAsOld` keep the mark for new entries. `MarkAsOld` is missing from the published interface files but is in the client.
- The voice belongs to the piece of lore, not to its parts: `LoadTagSound` says whether there is one, then `PlayTagSound`, `PauseTagSound` (again to go on), `StopTagSound`. `IsPlayingTagSound` stays true while paused.
- Window: `achievement_lore_window`. It opens at the tag in `achievement_window_focus`; the notice for a find sets that value.
- There is no total to ask for. We count the tree ourselves, 3 ms in each frame, and keep the result; `SignalTagAdded` keeps it right.

### Our window

| File | What it does |
|---|---|
| `SwlPadLore.as` | the list, the buttons, and taking the place of the game's window |
| `SwlPadLoreView.as` | the right half: overview, region or group, piece of lore, achievement |
| `SwlPadLoreMarks.as` | padlock, tick, wheel, mark for new ones and reward, from the game's `Achievement.swf` (see [icons.md](icons.md)) or drawn; the bars |
| `SwlPadLoreIcons.as` | the pictures of achievements in the list: only for rows that can be seen, after 0.17 s without a move, two in one frame. The clips go along with their rows, so one step down loads one picture |
| `SwlPadLoreNear.as` | "Closest to done" and "Found last" |

- The first row of every page is the overview. Its lists need the page to be counted. "Closest to done" is looked for a little in every frame while the overview is open, and again after a minute or a find. The client keeps no dates, so "Found last" is what was found since the UI started, and what has not been read.
- The marks above a piece of lore are its parts by number: blue for the Buzzing, green for the Filth, a padlock where one is missing, a white frame around the one at the top of the text. There are at most 34 marks; the last one then says how many more.
- An achievement that is not done is dark with a padlock, or bright with a wheel once its counter or one of its steps has begun, as in the game. The game adds its own rule for icons: a tag without one has that of the tag above it.
- Icons and pictures are fitted to their place after loading, whatever their own size is.
- Left out of what the game's window has: colours per category for the bar at the top (`GetBackgroundGradientFrom` and so on), the tooltip of a reward, and italic grey letters for the Filth, which are hard to read from the couch.

## Dressing room

- `com.GameInterface.DressingRoom`: root, kinds of clothing, pieces, colours. In the groups 28101 (weapon skins) and 102 (bundles) the last level holds named things instead of colours.
- `EquipNode` wears a thing, and takes it off if it is worn. It gives no answer, so we look again afterwards. Chest and legs cannot be taken off.
- `GetChildren` fills the client's log: for every node it returns for the first time in a session the client looks up a name (`LDB: (55801:<node>) not found.` for each colour, as those have none) and sometimes an item (`resource data ...:0 not valid`). About 1000 lines for headgear, 1900 for the weapon skins of all weapons (seen on 2026-12-28; no line came twice). `NodeOwned` and `NodeEquipped` write nothing. So we ask for the colours of pieces that are yours, for another one when you choose it, and for one kind of weapon skins at a time. The first list (headgear) the game's own window reads completely when it opens, so that part cannot be avoided; there we compare `NodeOwned` of a piece with that of its colours, and if they ever differ, every list is read completely as before (`told apart from their colours` in the log).
- `PreviewNodeItem` / `ClearPreview` try things on. `PurchaseNode` buys. We call it only after Cross on the question with the price, and look first whether you have enough, as the game's window does.
- Price, source, picture (`rdb:1000624:<m_Icon>`), discount and currency stand on the piece or on a group above it.
- The game's window (`dressingRoom_window`) turns the camera to your character and puts the rest of the screen away while it is open. We keep it open, unseen, behind our list. That its panels can be hidden without losing the camera is a guess.
- The client has no function to turn the character in the world, none to hide headgear (take it off instead), none to hide the weapons, and it does not say since when a piece is yours, so there is no list of new ones.
- It has no saved outfits either. Ours are kept as one line of text in the character's preferences (`SwlPadLooks` in `CharPrefs.xml`), with the favourites: at most 20 looks. The game reads the names of such values only when it starts, so after the update that brings it the game has to be started once; until then the window says that it was not kept. A look is every kind of clothing but weapon skins and bundles. Wearing it calls `EquipNode` once for each thing that is different, one every four frames, and then looks what the game has done; what is not yours is left out and counted.
- **The window** is `SwlPadWardrobe` (lists and buttons), `SwlPadPiece` (the lower part), `SwlPadLooks` and `SwlPadMirror` (the view).
- **The camera** is placed by the DLL (`src/dress.h`, the call at 0x4D724A), as the client's own turns with your character and stands where our window is. It keeps the client's camera, with its look for walls and its way back, and only writes another point to look at, distance, angle and tilt ([movement.md](movement.md) says where). The window sends `view <n> <opening> <v>` (0: the client's again; otherwise 1 + part + 10 x how far right you should stand, in hundredths of half the picture's height) and for the mouse `move`. The heights of head, legs and feet are guesses until somebody has seen it in the game.
- **One thing in a frame.** Making the window, asking the client for a list, sorting, each part of the drawing and each thing to be put back afterwards have a frame of their own; what repeats stops after 1 to 3 ms. `test/ui.sh dressopen` measures it, `MEASURE=1` also judges the time.
