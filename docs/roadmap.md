# Roadmap

## To confirm in the game
- Our own pointer arrow, and switching back to the real mouse
- Quest list, quest window, sending a mission report
- Teleport list, and whether it offers Agartha
- Each main menu entry, above all Character
- The game's ability bar staying hidden after a UI reload
- An Xbox-style pad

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
- **Controller in Funcom's launcher**: built, waits for its first trial in the real launcher ([client/launcher.md](client/launcher.md)). Still wanted there: preparing shaders before the game starts, a proposal in the same file
- **Controller from the first screen on** (wanted): choosing and entering with a character, dialogs, options, later character creation. These are Flash too (`LoginCharacterSelection`, `CharacterCreation`) and run under `GUIMODEFLAGS_LAUNCHER`, where our UI does not load yet; a small module of its own would. The pointer mode of the DLL should already work there, to be checked. Account name and password are never read or stored
- **One question instead of two when leaving** (wanted): "Character select" and "Exit game" in our main menu ask once, and then the game asks again in its own window (`_root.logoutwindow`), with our button pictures on its buttons and our line of hints below it, which is one thing too many. Wanted: only our question, and the game's window not needed at all. To find out first: whether `StartQuitGame` and closing the window can go past the game's question, or whether our yes can answer it unseen; and what its countdown is for, as in a fight or a dungeon it may have to stay. If the game's window cannot be avoided, ours is the one to leave out, and the hints stand in one place only
- **"Update automatically"** (wanted, after the update button has proved itself): a checkbox in the launcher's panel and in the settings, off at first. With it on, a new version is installed when the launcher opens, without a click, and the panel says what was done. Never while the game runs, and never holding up Start for long; if it fails, the old version stays and the button is there as before
- **Xbox-style button pictures** (wanted): A, B, X, Y, LB, RB, LT, RT, View and Menu instead of the PlayStation shapes, everywhere we show or name a button: hotbar, lines of hints, windows, launcher, login screens, help and the words we put into the game's own texts. A setting with "by the controller" (the default), PlayStation and Xbox, changed at once while playing. Only the pictures and words change, not what a button does. Such pads have no touchpad: a short press of View (Create on the DualSense) takes its place, as that button does nothing alone today, only held with another one. Held it keeps its layer. What is on the held touchpad (zoom, crafting, agents, challenges, dressing room, auction house) has another way already: L1 + right stick, or the main menu. Also needed for the Steam Deck
- More stops for the touchpad
- Controller versions of the other windows: those still opened through hotkeys
- Splitting stacks in the bag window

## Windows (wanted)

The DLLs are ordinary 32-bit Windows DLLs and the UI is the game's own Flash, so the mod itself should run there. The package and its installer for Windows are built ([release.md](release.md)); the mod in the game has not been tried there and needs somebody with a Windows computer.

1. **Run the workflow by hand** (Actions > Release > Run workflow) after each change to installer or loader. The run of 2026-12-28 passed: the installer in PowerShell 5.1 and 7, and Windows loads our `faultrep.dll`, not its own
2. **The first trial** on somebody's Windows, with mouse and keyboard: [windows-trial.md](windows-trial.md)
3. **A first release** (the licence is MIT)
4. **To find out on a real Windows:**
   - Done: v0.1.0-pre.3 went in with the one line at the first try (2026-12-30)
   - Next, on that same PC: does the small button open addons and settings, and does everything there work with the mouse? What does `/perf` say after some minutes of playing, once its shaders are made?
   - How long making the shaders takes at the first start, whether the computer stays usable meanwhile, and whether it is quick from the second start on. At the first try it kept the PC busy "for a while"
   - The update from pre.3 with the line, then the next one with the launcher's button
   - whether Perf makes the game faster there; then whether `consts` does, which is off on Windows until measured
   - the DualSense read directly over USB, and Xbox controllers through XInput
   - that the shader DLLs are there: Steam runs the game's own `dxwebsetup.exe` at the first start, so our installer only points to it if they are missing
   - what virus scanners and SmartScreen say
   - Funcom's own installation, without Steam: the installer looks for it, but nobody has tried

## Steam Deck (wanted)

Not started; after the first release. The Deck is Linux with Proton, so much of what we have should carry over, and there is one to test on.

- **Install with one line** in the desktop mode, with `get.sh`. To find out: whether everything it needs is there (`curl`, `python3`), as the Deck's system is read-only; the game on a memory card
- **Update by itself or with one press**, also from the gaming mode, where there is no terminal
- **The controller of the Deck:** how it appears to the game with Steam Input on and off. Our DLL reads a DualSense itself and others through XInput, so the Deck's own probably comes as an Xbox-style pad through Steam Input; our advice "Steam Input off" would then be wrong there. Its pictures for the buttons, the back buttons and the touchpads
- **The screen:** 1280x800, 7 inches. Sizes of menus and text for it, as a proposal at the first start
- **Perf there:** another processor, and one memory for processor and graphics card. The switches have to be measured anew; `cores` and those about memory first
- Sleep and waking up, and the game's launcher in the gaming mode

## Without a controller

Built, not yet tried in the game: [native.md](native.md).

- **To confirm in the game:** that the two UIs load and unload by their variables while you play; the pointer and Escape on the small page; that ability bar, chat, reticle, camera, cast bars and team window come back; a relog, another character and a zone change in both modes; `/perf` without the large UI
- **Then:** a fresh install without a controller, on a real Windows with a build from GitHub Actions; removing; a comparison with the game without any of our files. The steps under "Windows" above come after it
- **Performance presets for other computers:** what was measured counts for one laptop under Linux. The switches must be measured on the other computer, too; `cores`, `first` and `query` depend on the system most
- **Three ways to play, with a classic hotbar for the keyboard:** planned with pictures, after the performance work: [styles.md](styles.md). First the core without a controller, a button for the mouse and a window at the first start

## Performance, next

- **Crowded places:** the switch `crowd` of Perf shows only the 12 nearest other players. To be measured and looked at in a busy place; then a number of one's own, and whether hiding at once looks too hard
- **Hitches while running:** they come from the drawing thread, so record that one while running
- **The 2 seconds at the end of each loading screen**, in which the windows are loaded: how much of it is ours
- **Memory over a long evening:** open addresses fell by 660 MB in 90 minutes with many changes of zone, quickly at first, then slowly, also in places visited before. What it is, whose it is, and whether `smallcache` helps
- The first visit to an area: shaders made while you play

## The chat, if drawing less is not enough

Ours is Flash, the game's own is native code. First comes the change that draws only what is seen (scene `chatflood`), measured in a fight. If the chat still costs much, one of these, after a look at what each would take:

- **Keep the lines when new ones come** instead of making the open tab anew: move them up and add only the new one
- **The game's own chat window with a controller:** scrolling, tabs, choosing a line and its links there
- **A chat window of our own in native code**, drawn by our DLL, with everything ours can do now
- **Leave the fighting messages out of our window**, as a setting

## Later ideas
- Merging new default bindings into an existing `swlpad.ini`
