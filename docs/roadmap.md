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
- **Pictures and clips for the README**: planned scene by scene for every way to play, with a card in the game that says what to do ([showcase.md](showcase.md)); when there is an evening for it
- **One experience bar with marks for AP and SP**: built, the default, with two more lines or experience only as a setting ([hud.md](hud.md)). To see in the game, below the highest level and at it: do the marks stand where the game's bar has them, do they move on when a point is earned, and do the numbers at the highest level agree with those the game shows under the mouse
- **The D-pad before login**: built, waits for a try in the game (docs/login.md)
- **Camera and movement as in FFXIV's legacy mode**: built as "Free camera" (`FreeCamera`), off, waits for its first try in the game. The client can move and look separately, and the server is told nothing new: [movement.md](movement.md#can-it-move-and-look-separately). To find out there: what abilities hit, how it looks to others, and whether the dodge goes the stick's way. Then: on for everybody, or not
- **Our own map**: built and in use, as a window that moves and grows ([features.md](features.md)). What is still to see about it is in [trials.md](trials.md)
- **Blend in with the game** (rule for everything here): where the game has a small window, keep it and mark the controller's choice on it, as with conversations and questions. Next candidates: the region teleport window, shops, loot, the group and trade windows
- **Our own party list**: built and in use, moved and sized like every part of the screen ([hud.md](hud.md))
- **Controller in Funcom's launcher**: built, waits for its first trial in the real launcher ([client/launcher.md](client/launcher.md)). Preparing shaders before the game starts was studied, and is not recommended for now: the same file
- **Controller from the first screen on**: the login screens and the character list work in the game ([login.md](login.md)); making a character is built, and waits for a try in the game
- **One question instead of two when leaving**: built, and in the game "Character select" and "Exit game" ask once (2026-12-31, [menus.md](menus.md)). Still to see: once in a fight
- **The agents' window after a new contract**: built, ours comes instead, on the active missions ([agents.md](agents.md)). To see in the game: once with a real contract. If the game's window stays, its clip has another name than `agentsystem`
- **The launcher starts the game by itself**: built, off until switched on, not tried in the real launcher ([client/launcher.md](client/launcher.md#start-by-itself)). To see there: that it counts down and starts, that Shift and L1 held for two seconds stop it, and that a game closed within a minute is not started again
- **"Update automatically"**: built, off until switched on, not tried in the real launcher ([release.md](release.md#update-automatically)). To see there: whether it is done before you press Start, on an ordinary connection
- **Moving the quest list without a quest**: the mode for moving parts of the screen does not show the quest list while there is no quest, so it cannot be moved then. It should show a stand-in, as should every other part that happens to be empty ([hud.md](hud.md))
- More stops for the touchpad
- Controller versions of the other windows: those still opened through hotkeys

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
5. **Updates with a signature, in a later version.** The checksum comes from the same place as the zip, so it finds a damaged download but not a forged one; a signature made with a key that is not on GitHub would find that too

## Steam Deck (wanted)

Installed there on 2027-01-01, and the controls work with a "Gamepad" layout. Playing is still to be tried: [steam-deck.md](steam-deck.md).

- **Install with one line** in the desktop mode, with `get.sh`: it needs no administrator, and looks for the game on memory cards too. Worked
- **Update by itself or with one press**, also from the gaming mode: built for all systems, to confirm there
- **The controller of the Deck:** works through Steam Input as an Xbox-style pad, with a "Gamepad" layout. Later, if wished: a layout of our own with the back buttons and the touchpads
- **The screen:** 1280x800, 7 inches. Sizes of menus and text for it, as a proposal at the first start
- **Perf there:** another processor, and one memory for processor and graphics card. The switches have to be measured anew; `cores` and those about memory first
- Sleep and waking up, and the game's launcher in the gaming mode

## Without a controller

Built, not yet tried in the game: [native.md](native.md).

- **To confirm in the game:** that the two UIs load and unload by their variables while you play; the pointer and Escape on the small page; that ability bar, chat, reticle, camera, cast bars and team window come back; a relog, another character and a zone change in both modes; `/perf` without the large UI
- **Then:** a fresh install without a controller, on a real Windows with a build from GitHub Actions; removing; a comparison with the game without any of our files. The steps under "Windows" above come after it
- **Performance presets for other computers:** what was measured counts for one laptop under Linux. The switches must be measured on the other computer, too; `cores`, `first` and `query` depend on the system most
- **Three ways to play, with a classic hotbar for the keyboard:** built: [styles.md](styles.md). The core without a controller, the button, the first start, and one to five hotbars with their keys are built; the hotbars are on trial and off. Next: the half hour in the game (its steps are in that file), then changing the style with the controller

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

## For pre.14

Not in pre.13, decided on 2027-01-01:

- **Updates with a signature** (see "Windows" above)
- **German texts**

## Later ideas
- Merging new default bindings into an existing `swlpad.ini`
