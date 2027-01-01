# The map window

`ui/SwlPadMapWin.as`, screen 18. A small map of our own that stays open while you play.

## Why not the game's map

The game's map (`RegionMapWindow` in `Modules.xml`, variable `fullscreen_map`) is not a Flash clip. The client draws it itself (`RegionMapWindow_c`, `RegionMapRenderer_c`), full screen, and leaves aiming mode for it. ActionScript can open it (`QuestsBase.ShowQuestOnMap`, the M key) but there is no call to zoom, pan, resize, fade, move the cursor or read the selection, and only the mouse works it. Changing its size would mean changing the game's own view files.

What the window needs is reachable without it: the pictures lie in the resource files, and the markers come through `WaypointInterface`. So the window is ours and the game's full map stays where it was (R3 on the large map, M, "Full map" in the main menu). `Map.Use=1` makes the game's map the one everything opens.

## Pictures

`ui/addmaps.py` makes them at build time from the local install, into `build/ui/SwlPad/maps`. Nothing of the game is in the repository. It only reads, and skips the work if nothing changed.

- `RDB/le.idx`: 28 bytes of header (the count at 24), then `count` pairs (type, number), then `count` records of 28 bytes: file, 3 bytes, offset, length, hash. The data is in `RDB/<file>.rdbdata`. File 255: not downloaded yet.
- Type 1010012 lists the tiles of a map, 1010013 holds the tiles, one JPEG after another. The number is the playfield, plus `variant << 24`. Even variants are the painted map, odd ones the plain one that the minimap shows (see "Two sets of pictures"); `variant >> 1` is the floor.
- The list is 32 bit words: `MTIL`, 2, ?, levels or `MTI1`, levels; then per level columns, rows, two sizes and (offset, size) for every tile, row by row.
- Level 0 is the whole map in one 512 x 512 picture (the longer side fills it, the rest is black). All others have tiles of 264 pixels, of which 4 at every edge repeat the neighbours.
- The finest level is 4 pixels per metre. So a map is `columns * 64` by `rows * 64` metres. x goes right, z goes up, 0 is the lower left corner. Checked against the places in `Data/Gui/Default/Waypoints/PF*.xml` for Kingsmouth, the Scorched Desert and London: they land on the names in the picture.
- We take the whole picture and the level with 2 pixels per metre, four tiles to a file: about 80 MB. The finest would be four times that.
- Copies of a place (3031 for 3030) often have no data of their own; if a neighbour's data is about the same size, its picture is used.
- A place that was never downloaded has no picture. The window says so and still shows the markers. Build and install again after visiting it.

The pictures are put in small .swf files as they are, because the client's Flash loads those by path. `maps.xml` says what there is.

### Two sets of pictures

The player chooses which set lies under our map: `Map.Style` for the small one, `Map.BigStyle` for the large one, 0 painted, 1 the minimap's. Until the player chooses, the small map has the minimap's and the large one is painted. L3 on the map changes that of the map that is open; for the mouse it is the folded map in the head of the small map, and in the line of buttons of the large one. `SwlPadMapLook` does all of it.

What the game's own maps show, read from the installed program file (DX11 client, base 0x400000):

| | |
| --- | --- |
| PROVEN | Minimap and full map are the same class (`RegionMapRenderer`) and load from the same two types. `hud="true"` in `Views/HUDMapView.xml` becomes the byte at +0x438 (0xAD77E1). 0xAD86EC to 0xAD87EE makes the number of the picture: floor * 2, plus 1 if that byte is set **and** the option `UseAlternateMaps` is off. Without that byte nothing is added. |
| PROVEN | That option is off unless the player switches it on (`CharPrefs.xml`; it is in the game's options). So the minimap shows the odd pictures: dark, with streets, houses and water, and no names. The full map shows the even, painted ones. |
| PROVEN | If a picture is missing, both take the one of the other set (0xAD8803 to 0xAD8890). Many dungeons have only the odd ones. Ours did not do that and stayed empty there; it does now. |
| PROVEN | Both sets are equally large: 63 pictures exist in both on the computer this was read on, and all levels have the same number of tiles. The places of `PF3030.xml` lie on the same streets, bridges and buildings in both. Comparing the edges of both pictures by computer gives the same place to within 2 of 512 pixels for 59 of the 63 and to within 4 for one. The other three are works of art with little to compare (4100, 5000 and 5060, one floor each): in two of them the drawn part fits by eye, 4100 is only stars. |
| LIKELY | The minimap adds nothing but see-through: `view_alpha` 0.6 in its view, and the option `MinimapOpacity` (60 at first). No fog and no tint was seen in what was read. Our `Map.Opacity` does the same. |
| PROVEN | `gfx/RegionMaps` holds one made-up map for testing (`default`), `gfx/WorldMap` only buttons and a box. There is no third set. |

So nothing had to be added to the scripts: `addmaps.py`, `addgame.cs` and `src/gameparts.h` have always taken both sets, and all three leave out a picture whose size does not fit the other. Of about 84 MB the painted ones are 67 and the minimap's 17. Only the pictures of the set that is shown are loaded; changing it lets go of the others first. Unpacked, a piece takes 1 MB in either set.

If the wanted set has no picture of a place, the other one is shown and a line on the map says so, as long as the map has the pad.

## Markers

The copy of the game's waypoint display (`_root.waypoints.m_CurrentPFInterface`) is used, or a `WaypointInterface` of our own while that display is off. Read twice a second. Signs are the game's `gfx/WorldmapGUI/minimap_*.tga`, added to the SWF by `ui/addmapicons.py`, in the assignment of `ViewTemplates/GameClasses.xml`.

Numbers inside a SWF must be unique. `addmapicons.py` and `addicons.py` once both began at 61000, so 105 parts had the number of another one: your own arrow, shops and the rest showed pieces of currency icons. Fonts now have 60001 on, icons 61000 to 64000, map signs 64001 on, and the `map` scene measures the arrow.

At the edge of the window, quest goals, your group and the place where you died turn into the game's small arrows (`dir_arrow` in the same file), pointing to where they are. All signs have the size of their picture, one pixel to one, as on the game's minimap at 100 %.

Not reachable from ActionScript: the markers you set on the game's map by right click cannot be added or removed (they are shown, see below), and the floor you are on is not told. So the flag is our own (`Map.Flag`), and floors are chosen by hand.

A waypoint does not say which quest it belongs to, see the next part.

**What the client leaves out on the way to ActionScript** (`SwlPadMapMarks`, `src/marks.h`). Read from the installed program file (DX11 client, base 0x400000).

The client keeps one list of markers for the place you are in, and its big map draws all of it. `WaypointInterface` looks each kind up in a table (0x100CC2C, from kind 2 on; 1 is "leave out") and hands over less than half. So the people with quests were never missing on our map by a fault of ours: nobody told us. The table:

| Kind (number) | When the client has it | Its picture | Told to ActionScript | On our map |
| --- | --- | --- | --- | --- |
| Your group (2), players in PvP (48 to 50) | they are in your group or raid; PvP | player | yes | yes, People |
| Goals of your quests (34 to 44, 57) | the quest has a goal here | questlocation, in the colour of its kind, with its area | yes | yes, Quests |
| Where you died (14), PvP places (6, 45 to 47, 51 to 56), scenarios (58 to 60), signals (62) | as named | one each | yes | yes, Everything. 6 was missing in our list |
| **People with a quest for you (4), one you never did (65)** | they are near enough for the client to know them, you can talk to them, and they have a quest you can take now | missiongiver, missiongiver_new | no | new, Quests |
| **Things with a quest for you (64), one you never did (66)** | the same | missionitem, missionitem_new | no | new, Quests |
| **Shops (3)** | a merchant is near | shop | no | new, Services |
| **Fixed places (8)**, from the game's file for this place (`Gui/Default/Waypoints/PF<place>.xml`): shops, banks, mission boards, ways to other places, dungeons, Agartha | always | the one in that file | no | new, Services; mission boards under Quests |
| **Names of places** (8 with the picture `poi`) | always | an empty one: only the name shows, when you point there | no | new: only the name, under the cursor |
| **Champions (61), defeated ones (67)** | the client's own list for this place | boss, boss_grey | no | new, Everything |
| **Your markers (9)** | you set them on the game's map by right click | marker | no | new, Everything. Setting them still needs the game's map |
| **What you track (12), energy (63)** | as named | tracking, energy_cybernetic | no | new, Everything. 12 would be somebody you follow (0xEF6EC0); nothing in this client ever sets who. Should it come after all, it is called "Tracked": the DLL leaves the name out, as it can be a player's |
| Anima wells (7, 28) | you have found them | resurrectionpoint | no | yes, Services, by `src/wells.h` (below) |
| You (1) | always | arrowself | no | yes, our own reading |
| Others (10, 11, 15 to 19, 26, 27, 29, 31 to 33) | the client has code for some of them (0x6A1990 for places with resources, 0xAED860 for large PvP areas); none was seen in this game | mostly files that do not exist | no | no: the DLL does not read them either |

When the client's map draws one of them (0xADB410, 0xADBC70), and so do we:

- Its state is not 2 (hidden). State 1 (inactive) is drawn, unless `ShowActiveQuestOnly` is on. Ours are fainter then.
- The setting it names is on. These are the check boxes on the game's map: `ShowMissionWaypoints`, `ShowShopWaypoints`, `ShowRegionWaypoints`, `ShowDungeonWaypoints`, `ShowCustomWaypoints`, `ShowNPCWaypoints`. ActionScript can read them, so what is switched off there is off on ours too. The wells are not: ours always show them. A setting the game does not know counts as off, on theirs and on ours.
- It belongs to all floors (+0x1B8 is 10000). The game also draws those of the floor you are looking at; ours leaves them out, and the game's files have none.
- No zoom hides a marker, on theirs or on ours. The filter (L1 / R1) does, and "one quest" on the large map leaves only that quest.
- At the edge of the small map there are only arrows for quest goals, your group and the place where you died, as before.

How they come here:

- 0x270B318 points to the list's owner; +0x48 is its place, +0x50 the tree, walked as in 0xAD897F. Of a marker we copy kind, number, place, width, state, name (+0x34), title (+0x50, for fixed places a `<localized id=.. category=.. />`, which the UI looks up), picture (+0xA4) and the name of its setting (+0x114). Only the kinds of this table that are new on our map are taken, and only if the client's own table leaves them out. So nothing can be there twice, and nobody who plays is ever read.
- The UI writes `marks <n> <place>` when the map opens and every 30 seconds while it is open. The DLL then reads the list about every two seconds, on the thread of the game's window, and stops when the map closes (`marks <n> 0`) or 45 seconds after the last request. The thread of the controller does not wait for it (`typing::later`). `marks.xml` is written only when something differs, with a new number in `v` (five digits). The same number stands in `mk` of `state.xml`, which the UI takes in anyway: it reads `marks.xml` once when the number is a new one, in the same step, and never else, as taking the file apart makes some hundred objects each time. So a marker that changes by itself, such as a champion, shows after the two seconds of the DLL. A DLL that does not say `mk`: the UI looks every two seconds, and after three looks with nothing new every ten.
- What it costs: one reading 0.01 ms with 80 markers and 0.03 with 250 (the most we take), measured outside the game. `marks.xml` is then 14 and 43 KB, written by the controller's thread in 0.2 to 0.3 ms. The search for the places in the client takes about 35 ms, so it is done once when the DLL starts and not when the map opens: a press would wait for it. The UI looks up and makes at most 12 new signs a step, and those that did not change cost next to nothing. In Ruffle the longest step was 9 ms with 60 signs and 24 with 250, and is now 3 and 7 (`test/ui.sh marksload`).
- Nothing is called and nothing changed in the client. All places are found by their bytes, and what is read must be of the place that was asked for. If one byte differs, nothing is read, `swlpad.log` says `marks: this client is not as expected`, and the map is as it was before. `test/wine.sh findchat` tries it on the installed client.
- The strings `e_RMWPQuestGiverItem`, `...NPCNew` and `...ItemNew` are in the client, but it never puts them into `Enums.WaypointType`. So 64 to 66 stand in our code as numbers.

People with quests are known to the client only while they are near you. That is the same on the game's map, and ours shows no more than that one.

**Anima wells** (`SwlPadMapWells`, `src/wells.h`). Read from the installed program file (DX11 client, base 0x400000):

- The client makes a marker of kind 7 for each well in the list of its character (+0x390 to +0x394, 0x28 bytes each: place at +0x10, number at +0x1C, +0x25 for killers of players; loop at 0xEF809E). `WaypointInterface` drops that kind: 0x100C300 looks every kind up in a table (0x100CC2C), and 7 is among those left out. So ActionScript never sees one.
- The name is text 270 (0x10E) with the well's number.
- A click on a well in the client's map (0xAD968F) asks for the character's part at +0x448, whether its byte +0x16C allows travelling, and calls 0x9DE2A0 with {7, number}. That shows "ReallyFastTravel" with the price of 0x9FC300 (tweak `FastTravelCost_<place>`), an ordinary question, so `SwlPadTalkAsk` answers it. After "yes" the client looks at money (currency 10, members pay nothing) and combat.
- The UI writes `wells <n> <place>` when the map opens and every 30 seconds while it is open; the DLL answers in `wells.xml` with the same n. `travel <n> <well>` calls 0x9DE2A0, on the game's own thread, and only for a well in that list.
- The thread of the controller hands both over and never waits (`typing::later`). The list may take 2.5 seconds, a journey one: after that it is given up and does not happen later. Only one journey is under way at a time, and the same well not twice within a second. The search in the client is made once, when the DLL starts.
- All places are found by their bytes. If one differs, the map has no wells, and `swlpad.log` says so.

**Areas** (`Map.Areas`, `SwlPadMapSigns.area`): `m_Radius` of a waypoint is in metres. The client draws `gfx/WorldmapGUI/quest_region.tga` (FF9292, half see-through) for every marker with a radius above 0, whatever its state (0xADB54E calls 0xAF19C0), with the width 2 * radius * scale (0xAF207B). So on the game's map all areas are the same pale red, and only the small sign in the middle has the colour of the mission's kind. Ours were red for that reason. They are drawn, not that picture, with an edge that shows on the painted maps, on a layer of their own below the signs, so they stay when a sign turns into an arrow at the edge. Fainter for the state "inactive".

**Colours** (`Map.Colours`, `SwlPadMapSigns.HUES`). The client has one colour for each kind of mission on its map: 0xAEDD30 looks up a name for the kind of the marker, and the names are in `Data/Gui/Default/TextColors.xml`:

| Kind | Name there | Colour |
| --- | --- | --- |
| Story | `mission_story` | 00E7FF light blue |
| Action | `mission_action` | F91611 red |
| Sabotage | `mission_sabotage` | FFF400 yellow |
| Investigation | `mission_investigation` | 61DB0D green |
| Side quest (item) | `mission_item` | 00B692 blue-green |
| Group; dungeon, which has none of its own | `mission_group` | FF40FE pink |
| Lair | `mission_lair` | 569DFF blue |
| Raid | `mission_raid` | 9D87FF violet |
| Scenario | `mission_scenario` | E4732D orange |
| Massacre | `mission_massacre` | E4660F orange |
| PvP | `mission_pvp` | FF9F00 orange |

- Circles, signs, the list beside the large map (a little lighter there, as letters) and the list of colours in its upper right corner all use these. That list shows only the kinds that are on the map.
- There is no kind for events or for missions of an area: 0xAEDC40 turns the type of a mission into the kind of its marker and makes an action mission of everything it does not know. So they are red, on the game's map and on ours.
- One mission has one kind everywhere on our map: circle, small picture, sign, name, the picture in the list and on the card, and the list of colours all take it from `SwlPadMapSigns` (`ofType` is 0xAEDC40: types 1 to 12 and 26 have a kind of their own, all others are action missions). The game's journal chooses its pictures by the type itself (`MissionTypeToString`), so there a mission of an area has the picture of a side quest, and daily and weekly ones have their own. A marker is not taken for the tracked quest if that is of another kind.
- Massacre, scenario and PvP are nearly the same orange in the game, and red and green are hard to tell apart for some. So a circle of 18 pixels or more carries the small picture of its kind on its edge, each kind at another place, and on the large map a goal without a circle has it at its sign.
- The tracked quest has a white line inside its circle and a stronger ground. On the small map that is the marker the game shows on the screen, on the large one the quest is known.
- Off: all circles are red, signs have the colour that the client sends with the marker (`m_Color`), and the list has the softer colours of our quest window.

## The large map

Triangle on the small map, or "Show on the map" in the quest window (`SwlPadMapWin.quest`). It is the same window and the same screen 18, over most of the screen, with `ui/SwlPadMapGoals.as` at its right side. The game's own full map cannot be used for this: the client draws it, ActionScript can only open it, for a quest too (`ShowQuestOnMap`), and nothing can be put on it, moved or chosen with the controller. R3 opens it.

- One row for each marker of a quest: the tracked quest first (its markers have a white ring), then as in the quest window, the nearest first. Then the quests without a marker here, which say "not here".
- Up / down goes from row to row. The chosen marker stays chosen even if others lie on it, until the cursor is moved. Left / right shows one quest only. Cross tracks; on the tracked quest it opens the quest window. Square has the rest, Triangle goes back to you, Circle back to the small map (or the quest window it came from).
- Walking makes it small again. The DLL gives the pad back as always.
- Only the place you are in is shown. The client gives markers for that one; whether it has those of your quests in other places is not known, and `Quest` does not name a place. So nothing is guessed: such a quest has no marker, and the small menu offers the game's map if `m_CanLocateOnMap` says that it can show it.
- Which quest: `hit()` compares the marker's number with quest, tier and goal, then its name with those of quests and goals, then its kind if you have exactly one quest of that kind (for a marker without a name of its own, and for "Story quest" always), and last takes an active marker that is drawn on the screen for the tracked quest. What would fit two quests goes to the tracked one or to nobody. That the number means this is still a guess. `ClientLog.txt` says once per opening `map: 5 quest goals, known by number 3, by name 1, by kind 0, as the tracked one 1, not known 0`.
- The quests are read once when it opens and again only after a signal about a quest. The list is drawn only when something in it differs.

## A quest marker on the small map

With the cursor on it (or the mouse), the lower edge shows the picture of the quest's kind, its name, how far it is, and what is to be done there. Cross tracks the quest; if it is tracked already, Cross opens it in the quest window. It uses the same `hit()`; the quests are read again when another marker is chosen and once a second or two while one stays chosen.

A marker whose quest is not found keeps the game's words. `ClientLog.txt` then says once for each marker `map: no quest for a marker: Quest_Story, number ..., name "..."; quests: quest/tier/kind ...`.

## You, and where the camera looks

Read from the installed program file (DX11 client, base 0x400000), as the minimap is not a Flash clip:

- The sign for you is `clientchar` in `GameClasses.xml`: `minimap_arrowself.tga`, 32 x 32, turned around its middle. `minimap_playerposition.tga` is only for the edge of the map (0xAF23D9 turns that one towards its target).
- The minimap turns it by atan2(x, z) of the character's forward axis (0xEF7480 to 0xEF74B5): with the clock, 0 is up.
- **`GetRotation()` counts the other way** (0xB8B350: minus twice the arc sine of the quaternion's y), so the sign is turned by `-GetRotation()`. The game's own surgery camera uses it the same way. Before, the direction was guessed from the first steps: until then, east and west could be swapped, and sidestepping confused it.
- `com.GameInterface.Game.Camera.m_AngleY` is made by the same arithmetic from the camera's rotation (0xBF3CF0), the one the client copies into the character while aiming (0xA2F2E1). So the camera looks along `-m_AngleY`. The game's compass agrees: north is in its middle at 0 and moves right as the angle grows.
- The client fills `m_AngleY` and `m_Pos` once somebody has called `RequestCameraPosRotUpdates(true)`. `Compass.swf` is always loaded and does so. There is one timer for all, so we ask when the map opens and never switch it off.

**Coordinates** (`Map.Spot`, `SwlPadMapSpot`): metres from the lower left corner, x and z of `GetPosition()`, in the upper left corner of the map: you, and the cursor, the mouse or the chosen sign. That players count the same way is to be compared in the game.

The cone (`Map.Cone`) is 60 degrees wide. The real field of view is not told to the UI; 60 is what the game sets for its own scenes. It is hidden while the angle is missing or the camera is more than 60 m away from you, as in scenes. Once per session `ClientLog.txt` says `map: camera looks 40, you are 41 from it, facing 90`: the first two must be about the same, because the camera stands behind you.

The window looks where you are every third frame, and every frame while something changes. Turning only turns the arrow and the cone; the rest is drawn when you move, when a marker changes or when the view does.

The cursor is four golden corners with an open middle, there only while the map has the pad.

## The line of buttons

`SwlPadMapHelp` writes the line at the lower edge. All buttons always work; this is only about what is shown.

- **Small map, at rest:** one line with Cross (only with a marker under the cursor, and what it does to it), Square, Triangle and Circle, and at the right end L1 "more". A name has a line above it only while the cursor is on something. The dark ground is as high as its lines and lies over the map, which does not move.
- **While L1 is held** for more than 150 ms the line shows the others: zoom, the other map, back to you, next marker, and the floor where there are several. The DLL takes L1 for the filter only if it was let go within `HoldTime` (300 ms) and no other button was pressed meanwhile, so looking does not change the filter.
- **With the mouse** (the keyboard or a mouse button was used last, or the mouse was moved over the window after the last press of the controller) the line has words to click: Large map, Next floor, Back to you, Play on. The other map and the cross are in the head, zooming is the wheel, a click on the map is Cross, a right click goes back to you.
- **Room:** `fit` takes the first way of saying it that fits: shorter words, then pictures without words. Words are never cut. With L1 two lines are allowed. At the smallest size (260 x 180) Cross keeps its word and the other buttons are pictures. Larger letters are used as far as they need no more lines, as in all our lines of help.
- **Large map:** the same with all its buttons, in one line where the screen is wide enough.

## The mouse

`SwlPadMapMouse.as` for our window, `SwlPadMiniMouse.as` for the game's minimap, `SwlPadMouseTag.as` for the words beside the pointer. `SwlPadMouse` asks both by `spot(px, py)` (in `_root`), which says what is there: `{key, box or rect, left, right, wheel, drag, name}`. With a pointer of the game, Flash handlers on our window ask the same `spot()`.

**Size of its letters and signs** (`Map.Scale`, 70 to 200 %, times "Size of everything on the screen"): the clip is scaled and the window in it is made smaller by as much, so on the screen it keeps its width and height and shows less of the place. It never goes so far that less than 240 x 170 is left inside. The large map goes with "Size of all menus" instead.

**Our window.** A press takes hold of the map, the head or the corner; the rest happens in `always()` until the button is up. Less than 5 pixels of movement is a click, at the place of the press. If the DLL stops telling where the mouse is, it is none. A click puts the cursor there and is Cross. Pointing leaves the controller's cursor alone while the map has the pad and shows the name beside the mouse; without the pad, the lower edge shows it. A right click goes back to you. After the mouse has moved the small map it follows you again (`Map.Follow`) once you walk.

**The minimap** is no Flash clip either: the client draws it (`HUDMapView`, `Views/HUDMapView.xml`), and it has no ActionScript functions except `MoveMinimap` and `ForceShowMinimap`. With a pointer the client deals with it as ever and we stay out. While you aim we work out where it is (`SwlPadLayout.area`) and do the same by other ways. Read from the installed program file (DX11 client, base 0x400000):

- Its buttons, from the left, 20 x 21 each in the lower right corner, unless `ShowMinimapButtons` is off: map (0x110B730 sets `fullscreen_map`; we press M), group (0x110B640 sets `groupFinder_window`; we open our own group finder), zoom out (0x110B540) and in (0x110B450).
- The zoom is 0 to 2 in halves, kept in the object only (renderer +0x420, there +0x49C). The destructor (0x110B080) writes it as `map_scale` into the setting `HUDMapConfig`, the constructor reads it (0x110AF46, 1 if missing). So the wheel puts -7 there, switches `hud_map_window` off, waits until the client has written the real number, puts the new one there and switches it on again. The minimap is gone for a few frames. If nothing is written within 40 frames, or the setting cannot be written, it comes back, `ClientLog.txt` says `minimap: the wheel cannot zoom it`, and it is not tried again before the next start.
- Names need the zoom: the scale is 0.1 to 1 by powers of two (0xB9C060, `RegionMapRenderer.xml`), of the finest picture with 4 pixels per metre. It is known from that setting at the start and after each turn of the wheel. Once a pointer was on the zoom buttons it is unknown, and no names are shown until the wheel has been used.

Not seen in the game yet, only against a stand-in (`MiniStub.as`): whether ActionScript may write `HUDMapConfig`, that you are always in the middle of the minimap, its scale, and the place of the buttons to the pixel. Changing the zoom without the short gap needs the DLL: 0x110B450 and 0x110B540 with the `HUDMapView` in ecx, in the client's main thread.

## Controls and the DLL

While screen 18 has the pad, `state.xml` carries `z`: left x, left y, right x, right y as 00 to 20 (10 is the middle), then 1 while L1 is held. The left stick belongs to the character: as soon as it is pushed, the DLL gives the pad back, the last digit becomes 2, and the window stays open without the pad (`Menu.sticks`). It is open for at least 150 ms first, so that the UI has seen it. L1 counts when it is let go, unless it was used to zoom, was held for longer than `HoldTime`, or another button was pressed meanwhile. The camera does not see any of it.

`screen <n> 18` is accepted while another screen is open, so any screen can hand over to the map. `MAPWINDOW` can be put on a button.

`SwlPadMapWin.start()` opens the map, `SwlPadMapWin.quest(id)` opens the large map at a quest; without a marker for that quest in this place it opens the game's map there.
