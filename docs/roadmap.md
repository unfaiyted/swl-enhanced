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
- Chat window: whether lines still arrive while the game's is hidden (the UI tests this itself and shows the game's window again if not), and what the tabs and channels are called
- Talking to the chosen person, and turning towards a vendor
- Cast bars: whether the game reports your casts and those of a friendly target
- Zooming with L1, and how the game looks from further away than it allows
- Hiding the reticle, conversations in the game's window

## Next
- **Camera and movement as in FFXIV's legacy mode** (wanted, next after the eighth round is tried out): the camera turns freely around the character; the character turns and walks where the stick points, so pulling back turns around and walks towards the screen instead of stepping backwards. As an option, with settings. To find out first: whether the client can move and look separately with aiming off (`Movement_TurnLeft` / `Right`, `ReticuleModeEnabled`, `CurrentMovementMode`), and what abilities then hit. `CameraFollow` = 2 (never) and `camera_mode` are the first things to try
- **Party list like FFXIV's** (wanted), instead of the game's team window: your number, level, name, health as bar and number, further bars where the game has them, buffs, role, who leads, who is away, dead or out of range. The member chosen with D-pad up / down is marked. Shown in a group, with a setting to show it always, also alone. Movable and resizable in the HUD layout; the game's own window hidden while ours is on
- **Controller from the first screen on** (wanted): choosing and entering with a character, dialogs, options, later character creation. These are Flash too (`LoginCharacterSelection`, `CharacterCreation`) and run under `GUIMODEFLAGS_LAUNCHER`, where our UI does not load yet; a small module of its own would. The pointer mode of the DLL should already work there, to be checked. Account name and password are never read or stored
- More stops for the touchpad
- Controller versions of the other windows: those still opened through hotkeys
- Splitting stacks in the bag window

## Later ideas
- Reading the paths of the game and Proton from Steam instead of assuming the default library
- Merging new default bindings into an existing `swlpad.ini`
