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
- The menu for a player (`_root.friendlymenu`): ours with the game's entries, whether the game's ever flashes up, and the game's own after R3
- Players with D-pad left / right: whether strangers can be targeted from there and stay chosen, and how it feels in Agartha
- Hotkeys while typing
- Typing bar: whether a line can be sent while the game's window is hidden (the first line finds out; the client log says "lines are sent without" or "through")
- Questions marked on the game's own buttons, the smaller target menu
- Links in the chat: the five points "To try in the game" of [chat-links.md](chat-links.md), a whisper to yourself first
- Chat window: whether lines still arrive while the game's is hidden (the UI tests this itself and shows the game's window again if not), and what the tabs and channels are called
- Talking to the chosen person, and turning towards a vendor
- Cast bars: whether the game reports your casts and those of a friendly target
- Zooming with L1, and how the game looks from further away than it allows
- Hiding the reticle, conversations in the game's window

## Next
- **Performance**: analysed, first a measuring addon, then one thing at a time ([performance.md](performance.md))
- **Pictures and clips for the README**: planned scene by scene, with a card in the game that says what to do and commands to record ([showcase.md](showcase.md)); when there is an evening for it
- **AP and SP in the experience line** (wanted): all three grow from the same experience, and the game's own bar shows how far the next ability point and the next skill point are. Our line under the hotbar shows only the level. Marks or thin lines of their own, in the colours the game uses for AP and SP
- **Player icon on our map** (reported): the same as on the game's minimap; ours looks bad and confuses. Then a cone that shows where the camera looks
- **The D-pad before login**: built, waits for a try in the game (docs/login.md)
- **Camera and movement as in FFXIV's legacy mode** (wanted, next after the eighth round is tried out): the camera turns freely around the character; the character turns and walks where the stick points, so pulling back turns around and walks towards the screen instead of stepping backwards. As an option, with settings. To find out first: whether the client can move and look separately with aiming off (`Movement_TurnLeft` / `Right`, `ReticuleModeEnabled`, `CurrentMovementMode`), and what abilities then hit. `CameraFollow` = 2 (never) and `camera_mode` are the first things to try
- **A map for the controller** (wanted), as a window like FFXIV's instead of the whole screen: movable and resizable (HUD layout, and with the mouse). Square opens it, or gives it the controller again if it is open without it; Circle closes it while it has the controller; with a target or another thing chosen, Square is that one's menu as now. With the controller: sticks move over the map, L1 + right stick zooms, a cursor shows what is under it; the mouse can hover too. It stays open while walking but turns see-through, and solid again when used. Known so far: the map is native (`RegionMapWindow`, variable `fullscreen_map`), its layout is `Views/MapGUI/RegionMapView.xml` and its place is kept in `RegionMapWindowConfig`. First try to make that window small and movable; a map drawn by us would need the map pictures
- **Blend in with the game** (rule for everything here): where the game has a small window, keep it and mark the controller's choice on it, as with conversations and questions. Next candidates: the region teleport window, shops, loot, the group and trade windows
- **Party list like FFXIV's** (wanted), instead of the game's team window: your number, level, name, health as bar and number, further bars where the game has them, buffs, role, who leads, who is away, dead or out of range. The member chosen with D-pad up / down is marked. Shown in a group, with a setting to show it always, also alone. Movable and resizable in the HUD layout; the game's own window hidden while ours is on
- **Controller in Funcom's launcher** (wanted): start the game, and reach the launcher's other buttons, without a mouse. `ClientPatcher.exe` loads our `faultrep.dll` already, draws its window with Scaleform (class `PatcherScaleformGUI`) and reads messages with `PeekMessageW`. First step: a small part of its own in the loader, without core and addons, that reads the controller, marks the chosen button and clicks it with Cross. To find out: where the buttons are, when Start can be pressed, how its other dialogs (`DialogBoxParamW`) behave. Never press Start by itself
- **Controller from the first screen on** (wanted): choosing and entering with a character, dialogs, options, later character creation. These are Flash too (`LoginCharacterSelection`, `CharacterCreation`) and run under `GUIMODEFLAGS_LAUNCHER`, where our UI does not load yet; a small module of its own would. The pointer mode of the DLL should already work there, to be checked. Account name and password are never read or stored
- More stops for the touchpad
- Controller versions of the other windows: those still opened through hotkeys
- Splitting stacks in the bag window

## Windows (wanted)

The DLLs are ordinary 32-bit Windows DLLs and the UI is the game's own Flash, so the mod itself should run there. The package and its installer for Windows are built ([release.md](release.md)); the mod in the game has not been tried there and needs somebody with a Windows computer.

1. **Run the workflow once by hand** (Actions > Release > Run workflow): the first real test of the installer in Windows PowerShell 5.1, and of whether Windows loads our `faultrep.dll`
2. **A first release** (the licence is MIT)
3. **To find out on a real Windows:**
   - whether the game loads our `faultrep.dll` from its folder there; that name is also a DLL of Windows itself
   - the DualSense read directly over USB, and Xbox controllers through XInput
   - that the shader DLLs are there: Steam runs the game's own `dxwebsetup.exe` at the first start, so our installer only points to it if they are missing
   - whether virus scanners complain about a DLL that installs hooks
   - writing into the game's folder if it lies under `Program Files`

## Without a controller

Built, not yet tried in the game: [native.md](native.md).

- **To confirm in the game:** that the two UIs load and unload by their variables while you play; the pointer and Escape on the small page; that ability bar, chat, reticle, camera, cast bars and team window come back; a relog, another character and a zone change in both modes; `/perf` without the large UI
- **Then:** a fresh install without a controller, on a real Windows with a build from GitHub Actions; removing; a comparison with the game without any of our files. The steps under "Windows" above come after it
- **Performance presets for other computers:** what was measured counts for one laptop under Linux. The switches must be measured on the other computer, too; `cores`, `first` and `query` depend on the system most
- **Our windows with mouse and keyboard:** what is missing, and in which order, is at the end of native.md

## Performance, next

- **Crowded places:** the switch `crowd` of Perf shows only the 12 nearest other players. To be measured and looked at in a busy place; then a number of one's own, and whether hiding at once looks too hard
- **Hitches while running:** they come from the drawing thread, so record that one while running
- **The 2 seconds at the end of each loading screen**, in which the windows are loaded: how much of it is ours
- **Memory over a long evening:** open addresses fell by 660 MB in 90 minutes with many changes of zone, quickly at first, then slowly, also in places visited before. What it is, whose it is, and whether `smallcache` helps
- The first visit to an area: shaders made while you play

## Later ideas
- Merging new default bindings into an existing `swlpad.ini`
