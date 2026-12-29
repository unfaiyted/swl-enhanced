# Without a controller

`Mode` in `[Settings]` of `swlpad.ini` says who the mod is for. It is one setting for the whole installation.

| Mode | What you get |
| --- | --- |
| 0, or not in the file | Controller: everything as before |
| 2 | The game's own controls: its own screen, keys and mouse. Only the core, the addons, notices and updates of ours are left |

1 is kept free for "our windows with mouse and keyboard", see the end of this page.

You switch in the menu (Controls), with `/padmode`, or in the file. It works at once, both ways, as often as you like.

## The parts

- **The DLL** reads `Mode` with all other settings, once a second. With 2 it acts as if every setting that touches the game were off (`onlyNative` in `src/mapper.h`), closes the controller and does not look for one. It takes only four kinds of lines from the UI: `set`, `command`, `data` and `front`. Everything that would press a key, move the mouse or open a window is refused.
- **The large UI** (`SwlPadBar.swf`) is not loaded.
- **The small UI** (`SwlPadSmall.swf`) is loaded in its place: chat commands, the lines addons write into the chat, what addons want to know about the game, and one page of settings for the mouse. It draws nothing unless that page is open.

Which of the two UIs is loaded is up to the game: `Modules.xml` asks for the variables `SwlPadBar` and `SwlPadSmall`. The game keeps those for each character, but `Mode` is for all. So each UI compares them when it starts and whenever the settings change, and hands over to the other if it is the wrong one. That is what makes a crash, a relog and another character come out right.

## Switching to the game's own controls

1. `Mode=2` is written. The DLL lets go of every key it holds, stops the rumble, closes the controller, our windows and the typing bar, and puts camera, mouse, zoom, targets, loot and login screens back to the game's own ways.
2. The large UI sees it in `bar.xml`, closes its windows and puts back every value of the game it had noted (below).
3. It stops: the game's chat, team window, messages, windows and key names come back, and what it kept hidden is shown.
4. It switches the small UI on and itself off.

Back again: the small UI stops, switches the large one on and itself off. The DLL looks for a controller again within a second. The large UI notes the game's values anew before it changes them.

## The game's values we change

| Value | What for |
| --- | --- |
| `ability_bar_visibility`, `left_energy`, ... (the rows of "The game's own displays") | hidden while ours are shown |
| `player_cast_bar`, `target_cast_bar` | hidden while ours are shown |
| `CameraFollow` | the game does not turn the camera |
| `CrosshairType` | a kind that draws nothing, if the reticle is hidden |
| `AutoLoot` | only if you set it in our menu |

Before one is changed, `SwlPadKept` notes the player's own value and ours, in a variable of its own that the game saves together with the others for each character. If the value is no longer the one we set, the player has changed it, and that is then the player's own. Someone who used the mod before there were notes gets the game's default for what is hidden, as nobody knows the earlier value.

What we only hide on the screen (`_visible`) is shown again directly. Moving the game's own windows with our layout screen is the player's choice and stays.

## When something goes wrong

- **Crash:** the notes and the changed values are saved together, or lost together. `Mode` is in our file. The next start compares again.
- **`/reloadui`, zone change:** the game loads the same UI again. The large UI does not put back the values then, as before; only the switch does.
- **Relog, another character:** if that character still has the other UI, it loads, sees `Mode`, and hands over. For a moment you may see it.
- **New files, game not restarted:** the game does not know `SwlPadSmall` yet. The large UI then stays, says so in the chat and sets `Mode` back to 0.
- **Removing the mod:** switch to the game's own controls first. That puts everything back.
