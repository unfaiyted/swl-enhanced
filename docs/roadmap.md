# Roadmap

What comes next, part by part: [next.md](next.md).

## To confirm in the game
- Our own pointer arrow, and switching back to the real mouse
- Quest list, quest window, sending a mission report
- Teleport list, and whether it offers Agartha
- Each main menu entry, above all Character
- The game's ability bar staying hidden after a UI reload
- An Xbox-style pad: its button pictures (A, B, X, Y, LB, RB, LT, RT, View, Menu) on the hotbar, in the windows, at doors and people, on the login screens and in the launcher; plugging one in while a DualSense was used, and back; View pressed alone as the touchpad, and never when it was held with another button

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
- **AP and SP in the experience line**: built as two short lines below it, waits for a look in the game ([hud.md](hud.md)): do they agree with the numbers the game's bar shows under the mouse, do they begin anew when a point is earned, and what do they show with the most points you can keep?
- **One experience bar with marks for AP and SP** (wanted 2026-12-31, for the next release), as Funcom's own bar has it: one bar, and on it a mark where the next ability point comes and one where the next skill point comes, counted from the experience you have now.
  - The marks are not the lines that divide the bar into sections, and must not look like them: AP orange, SP light blue, higher than the bar, with the game's signs
  - A point that comes only after the next level has no mark, as in the game (`GUI/HUD/XpBar.as`, [hud.md](hud.md)); it appears after the level is reached
  - A setting: one bar with marks (the default), three lines as today, or experience only
  - To solve: two marks in the same place; the highest level, where the game shows no marks and says the numbers only. Can be tried on both: one character below the highest level and others at it
- **Player icon on our map** (reported): the same as on the game's minimap; ours looks bad and confuses. Then a cone that shows where the camera looks
- **The D-pad before login**: built, waits for a try in the game (docs/login.md)
- **Camera and movement as in FFXIV's legacy mode** (wanted, next after the eighth round is tried out): the camera turns freely around the character; the character turns and walks where the stick points, so pulling back turns around and walks towards the screen instead of stepping backwards. As an option, with settings. To find out first: whether the client can move and look separately with aiming off (`Movement_TurnLeft` / `Right`, `ReticuleModeEnabled`, `CurrentMovementMode`), and what abilities then hit. `CameraFollow` = 2 (never) and `camera_mode` are the first things to try
- **A map for the controller** (wanted), as a window like FFXIV's instead of the whole screen: movable and resizable (HUD layout, and with the mouse). Square opens it, or gives it the controller again if it is open without it; Circle closes it while it has the controller; with a target or another thing chosen, Square is that one's menu as now. With the controller: sticks move over the map, L1 + right stick zooms, a cursor shows what is under it; the mouse can hover too. It stays open while walking but turns see-through, and solid again when used. Known so far: the map is native (`RegionMapWindow`, variable `fullscreen_map`), its layout is `Views/MapGUI/RegionMapView.xml` and its place is kept in `RegionMapWindowConfig`. First try to make that window small and movable; a map drawn by us would need the map pictures
- **Blend in with the game** (rule for everything here): where the game has a small window, keep it and mark the controller's choice on it, as with conversations and questions. Next candidates: the region teleport window, shops, loot, the group and trade windows
- **Party list like FFXIV's** (wanted), instead of the game's team window: your number, level, name, health as bar and number, further bars where the game has them, buffs, role, who leads, who is away, dead or out of range. The member chosen with D-pad up / down is marked. Shown in a group, with a setting to show it always, also alone. Movable and resizable in the HUD layout; the game's own window hidden while ours is on
- **Controller in Funcom's launcher**: built, waits for its first trial in the real launcher ([client/launcher.md](client/launcher.md)). Still wanted there: preparing shaders before the game starts, a proposal in the same file
- **Controller from the first screen on** (wanted): choosing and entering with a character, dialogs, options, later character creation. These are Flash too (`LoginCharacterSelection`, `CharacterCreation`) and run under `GUIMODEFLAGS_LAUNCHER`, where our UI does not load yet; a small module of its own would. The pointer mode of the DLL should already work there, to be checked. Account name and password are never read or stored
- **One question instead of two when leaving**: built, and in the game "Character select" and "Exit game" ask once (2026-12-31, [menus.md](menus.md)). Still to see: once in a fight
- **The agents' window after a new contract** (reported 2026-12-31, for the next release): after accepting, the game opens its own window with the active missions, and the controller cannot use it. Ours has to come instead, on that page, and for every other way the game opens it. Read in the sources: the game opens it by the variable `agentSystem_window`, which is not in `SwlPadRota.VARS`, so nothing of ours notices. Most likely the same repair as for the group finder's door; R3 still leads to the game's own. To check: that the page with the active missions is the one that opens, and the scene with accepting a contract up to our window
- **The launcher starts the game by itself** (wanted, for a later release): as soon as Start can be pressed, our part presses it, each time.
  - Shift held for a few seconds while the launcher gets ready switches that off for this run only. Our panel then says so at the bottom ("Autostart is off this time"), and the game waits for Start
  - A setting for it, in the panel and in both settings pages. To decide: on or off for somebody new, and a button on the controller that does the same as Shift
  - It waits while a new version is being installed, or updates would never go in ("Update automatically" waits for Start to be ready, too). It never answers the licence or a question, and does nothing after an error or with DirectX 9 chosen
  - Until now our part never pressed Start; this setting is what allows it
- **"Update automatically"**: built, off until switched on, not tried in the real launcher ([release.md](release.md#update-automatically)). To see there: whether it is done before you press Start, on an ordinary connection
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

Prepared by reading only; nobody has run it there. The steps for the first trial, and what is not known: [steam-deck.md](steam-deck.md).

- **Install with one line** in the desktop mode, with `get.sh`: it needs no administrator, and looks for the game on memory cards too. To confirm: that SteamOS has `curl` and `python3`
- **Update by itself or with one press**, also from the gaming mode: built for all systems, to confirm there
- **The controller of the Deck:** we expect it only through Steam Input, as an Xbox-style pad, so there Steam Input stays on. To confirm, also in the launcher. Then: the back buttons and the touchpads
- **The screen:** 1280x800, 7 inches. Sizes of menus and text for it, as a proposal at the first start
- **Perf there:** another processor, and one memory for processor and graphics card. The switches have to be measured anew; `cores` and those about memory first
- Sleep and waking up, and the game's launcher in the gaming mode

## Without a controller

Built, not yet tried in the game: [native.md](native.md).

- **To confirm in the game:** that the two UIs load and unload by their variables while you play; the pointer and Escape on the small page; that ability bar, chat, reticle, camera, cast bars and team window come back; a relog, another character and a zone change in both modes; `/perf` without the large UI
- **Then:** a fresh install without a controller, on a real Windows with a build from GitHub Actions; removing; a comparison with the game without any of our files. The steps under "Windows" above come after it
- **Performance presets for other computers:** what was measured counts for one laptop under Linux. The switches must be measured on the other computer, too; `cores`, `first` and `query` depend on the system most
- **Three ways to play, with a classic hotbar for the keyboard:** planned with pictures, after the performance work: [styles.md](styles.md). The core without a controller, the button, the first start, and one to five hotbars with their keys are built; the hotbars are on trial and off. Next: the half hour in the game (its steps are in that file), then choosing a target with click and Tab, and changing the style with the controller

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
