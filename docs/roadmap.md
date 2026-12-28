# Roadmap

## To confirm in the game
- Our own pointer arrow, and switching back to the real mouse
- Quest list, quest window, sending a mission report
- Teleport list, and whether it offers Agartha
- Each main menu entry, above all Character
- The game's ability bar staying hidden after a UI reload
- DualSense over Bluetooth, and an Xbox-style pad

- Tab targeting: whether chosen targets stay and get hit, see targeting.md
- `/` opening the chat, and whether the slash itself lands in it
- Writing with the controller: that one Enter sends the line
- Target menu, minimap settings, HUD layout
- Bank: moving in and out, the cabal bank, whether the server accepts merging
- The game's player menu with the controller (`_root.friendlymenu`)
- Hotkeys while typing
- Typing bar: whether a line can be sent while the game's window is hidden (the first line finds out; the client log says "lines are sent without" or "through")
- Questions marked on the game's own buttons, the smaller target menu
- Chat window: whether lines still arrive while the game's is hidden (the UI tests this itself and shows the game's window again if not), and what the tabs and channels are called
- Talking to the chosen person, and turning towards a vendor
- Cast bars: whether the game reports your casts and those of a friendly target
- Zooming with L1, and how the game looks from further away than it allows
- Hiding the reticle, conversations in the game's window

## Next
- **Player icon on our map** (reported): the same as on the game's minimap; ours looks bad and confuses. Then a cone that shows where the camera looks
- **The D-pad does nothing before login** (reported after a full restart; only the pointer works): find out whether our login movie is loaded at all, and try several ways in
- **Camera and movement as in FFXIV's legacy mode** (wanted, next after the eighth round is tried out): the camera turns freely around the character; the character turns and walks where the stick points, so pulling back turns around and walks towards the screen instead of stepping backwards. As an option, with settings. To find out first: whether the client can move and look separately with aiming off (`Movement_TurnLeft` / `Right`, `ReticuleModeEnabled`, `CurrentMovementMode`), and what abilities then hit. `CameraFollow` = 2 (never) and `camera_mode` are the first things to try
- **A map for the controller** (wanted), as a window like FFXIV's instead of the whole screen: movable and resizable (HUD layout, and with the mouse). Square opens it, or gives it the controller again if it is open without it; Circle closes it while it has the controller; with a target or another thing chosen, Square is that one's menu as now. With the controller: sticks move over the map, L1 + right stick zooms, a cursor shows what is under it; the mouse can hover too. It stays open while walking but turns see-through, and solid again when used. Known so far: the map is native (`RegionMapWindow`, variable `fullscreen_map`), its layout is `Views/MapGUI/RegionMapView.xml` and its place is kept in `RegionMapWindowConfig`. First try to make that window small and movable; a map drawn by us would need the map pictures
- **Blend in with the game** (rule for everything here): where the game has a small window, keep it and mark the controller's choice on it, as with conversations and questions. Next candidates: the region teleport window, shops, loot, the group and trade windows
- **Party list like FFXIV's** (wanted), instead of the game's team window: your number, level, name, health as bar and number, further bars where the game has them, buffs, role, who leads, who is away, dead or out of range. The member chosen with D-pad up / down is marked. Shown in a group, with a setting to show it always, also alone. Movable and resizable in the HUD layout; the game's own window hidden while ours is on
- **Controller from the first screen on** (wanted): choosing and entering with a character, dialogs, options, later character creation. These are Flash too (`LoginCharacterSelection`, `CharacterCreation`) and run under `GUIMODEFLAGS_LAUNCHER`, where our UI does not load yet; a small module of its own would. The pointer mode of the DLL should already work there, to be checked. Account name and password are never read or stored
- More stops for the touchpad
- Controller versions of the other windows: those still opened through hotkeys
- Splitting stacks in the bag window

## Later ideas
- Reading the paths of the game and Proton from Steam instead of assuming the default library
- Merging new default bindings into an existing `swlpad.ini`
