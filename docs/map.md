# The map window

`ui/SwlPadMapWin.as`, screen 18. A small map of our own that stays open while you play.

## Why not the game's map

The game's map (`RegionMapWindow` in `Modules.xml`, variable `fullscreen_map`) is not a Flash clip. The client draws it itself (`RegionMapWindow_c`, `RegionMapRenderer_c`), full screen, and leaves aiming mode for it. ActionScript can open it (`QuestsBase.ShowQuestOnMap`, the M key) but there is no call to zoom, pan, resize, fade, move the cursor or read the selection, and only the mouse works it. Changing its size would mean changing the game's own view files.

What the window needs is reachable without it: the pictures lie in the resource files, and the markers come through `WaypointInterface`. So the window is ours and the game's full map stays where it was (Triangle in the window, M, "Full map" in the main menu). `Map.Use=1` makes the game's map the one everything opens.

## Pictures

`ui/addmaps.py` makes them at build time from the local install, into `build/ui/SwlPad/maps`. Nothing of the game is in the repository. It only reads, and skips the work if nothing changed.

- `RDB/le.idx`: 28 bytes of header (the count at 24), then `count` pairs (type, number), then `count` records of 28 bytes: file, 3 bytes, offset, length, hash. The data is in `RDB/<file>.rdbdata`. File 255: not downloaded yet.
- Type 1010012 lists the tiles of a map, 1010013 holds the tiles, one JPEG after another. The number is the playfield, plus `variant << 24`. Even variants are the painted map, odd ones the plain one; `variant >> 1` is the floor.
- The list is 32 bit words: `MTIL`, 2, ?, levels or `MTI1`, levels; then per level columns, rows, two sizes and (offset, size) for every tile, row by row.
- Level 0 is the whole map in one 512 x 512 picture (the longer side fills it, the rest is black). All others have tiles of 264 pixels, of which 4 at every edge repeat the neighbours.
- The finest level is 4 pixels per metre. So a map is `columns * 64` by `rows * 64` metres. x goes right, z goes up, 0 is the lower left corner. Checked against the places in `Data/Gui/Default/Waypoints/PF*.xml` for Kingsmouth, the Scorched Desert and London: they land on the names in the picture.
- We take the whole picture and the level with 2 pixels per metre, four tiles to a file: about 80 MB. The finest would be four times that.
- Copies of a place (3031 for 3030) often have no data of their own; if a neighbour's data is about the same size, its picture is used.
- A place that was never downloaded has no picture. The window says so and still shows the markers. Build and install again after visiting it.

The pictures are put in small .swf files as they are, because the client's Flash loads those by path. `maps.xml` says what there is.

## Markers

The copy of the game's waypoint display (`_root.waypoints.m_CurrentPFInterface`) is used, or a `WaypointInterface` of our own while that display is off. Read twice a second. Signs are the game's `gfx/WorldmapGUI/minimap_*.tga`, added to the SWF by `ui/addmapicons.py`, in the assignment of `ViewTemplates/GameClasses.xml`.

Not reachable from ActionScript: the markers you set on the game's map by right click cannot be added or removed, and the floor you are on is not told. So the flag is our own (`Map.Flag`), and floors are chosen by hand.

A waypoint does not say which quest it belongs to. `questOf()` tries its number (quest, tier, goal) and then its name. That the number means this is a guess to be confirmed in the game.

## Controls and the DLL

While screen 18 has the pad, `state.xml` carries `z`: left x, left y, right x, right y as 00 to 20 (10 is the middle), then 1 while L1 is held. The left stick belongs to the character: as soon as it is pushed, the DLL gives the pad back, the last digit becomes 2, and the window stays open without the pad (`Menu.sticks`). It is open for at least 150 ms first, so that the UI has seen it. L1 counts when it is let go, unless it was used to zoom. The camera does not see any of it.

`screen <n> 18` is accepted while another screen is open, so any screen can hand over to the map. `MAPWINDOW` can be put on a button.

`SwlPadMapWin.start()` opens the map, `SwlPadMapWin.quest(id)` opens it at a quest; without a marker for that quest in this place it opens the game's map there.
