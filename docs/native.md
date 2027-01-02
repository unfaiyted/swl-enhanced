# Without a controller

`Mode` in `[Settings]` of `swlpad.ini` says who the mod is for. It is one setting for the whole installation.

| Mode | What you get |
| --- | --- |
| 0, or not in the file | Controller: everything as before |
| 1 | With `HotbarTrial=1`: as 2, and our hotbars for keys |
| 2, and `Extra=1` in `[Style1]` | As 2, with hotbars of ours beside the game's bar; also only with `HotbarTrial=1` |
| 2 | The game's own controls: its own screen, keys and mouse. Only the core, the addons, notices and updates of ours are left |

2 with `HotbarTrial=1` and `Extra=1` under `[Style1]`: the same, and extra hotbars of ours beside the game's bar, also on trial. The DLL then also listens to the keys, but takes only those you gave to a slot, and presses the game's own key for a slot if you ask for that; no controller is read.

1 is on trial: mouse and keyboard with our own hotbars, see [styles.md](styles.md). It only counts with `HotbarTrial=1`, which is written when somebody chooses the hotbars; without that it is the same as 2.

## The first start

A first installation starts with `Mode=2` and `Setup=1`: the game's own controls, and the question "How do you want to play?" once somebody has been in the world for some seconds, out of a fight. There are three cards, controller, our hotbars and the game's own look, the last with a tick for extra hotbars; and one question: make the game run better (the addon Perf; yes is chosen, unless it was switched off).

- **Whoever chooses in the launcher, with our button there, has answered as well** and is not asked. The question about Perf is then left out, too; it is on, and `/padsetup` has both
- **Settings of Perf that are there already stay.** Ours begin as recommended, so what is different has been changed by the player. The window says how many there are, and changes them only with the tick below the question (Triangle).
- A cutscene closes the window; it asks again afterwards.
- **Whoever has a `swlpad.ini` already is not asked** and keeps how they play: a file without `Setup` counts as chosen. The installers never write into a file that is there.
- "Done" and "Keep it as it is" write `Setup=0`. Closed with Escape or Circle, it asks again at the next start of the game. `/padsetup` and the button's list open it at any time.
- Mouse and controller both work in it. At the first start, the first press of a controller chooses the controller's card. Triangle is the tick. The keyboard does only Escape: the game would hear the other keys as well, and Enter opens its chat.
- Until then no controller is read, so the character list has to be used with the mouse the first time.
- `SWL_MODE=native` or `SWL_MODE=controller` before `./install.sh` choose at a first installation without the question.

You switch in the settings (their first line, with the controller and with the mouse), with `/padmode`, by picking up a controller, in Funcom's launcher with the button "Play with", or in the file. It works at once, both ways, as often as you like.

## The parts

- **The DLL** reads `Mode` with all other settings, once a second. With 2 it acts as if every setting that touches the game were off (`onlyNative` in `src/mapper.h`), closes the controller. Only with `PickUp` it still looks whether a button of one is pressed, and tells the UI (docs/styles.md, C). From the UI it takes only settings, chat commands, what addons want to know, where the game is, and questions about an addon. Everything that would press a key, move the mouse or open a window of the large UI is refused.
- **One exception for the controller:** while a window of the small UI is open (`screen 33`), the DLL looks for a controller and hands its presses to that window. The game hears nothing of them. Once the window is closed and all is let go of, the controller is closed again.
- **The large UI** (`SwlPadBar.swf`) is not loaded.
- **The small UI** (`SwlPadSmall.swf`) is loaded in its place: chat commands, the lines addons write into the chat, what addons want to know about the game, a small button for the mouse, and the settings it opens.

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
| `LeftWeaponStatusScale`, `RightWeaponStatusScale` | the size of "Size of everything", with the place that goes with it, only while nobody has moved them ([hud.md](hud.md#the-usual-places)). Back at 100 the game finds their places itself |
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
- **Moving things, and the game ends:** what was moved before is kept as far as the game saved its settings. If our clip is loaded at the next start, it sees that nobody asked and goes. The game does not know a new clip before it is restarted: the chat says so.
- **Our hotbars, on trial:** they hide the game's ability bar only on the screen and write nothing into its settings or keys. After a crash, or without our files, the game's own bar and keys are there.
- **Removing the mod:** switch to the game's own controls first. That puts everything back.
- **`/` opens the chat, F6 and F7 choose enemies:** these keys of ours are in the game's `Custom/Hotkeys.xml` and are read when the game starts. The switch does not touch them, and they are installed with the game's own controls, too: they take no key away, and a later change to the controller then needs no restart. `./keys.sh remove` takes them out.

## What is left of us with the game's own controls

| Part | |
|---|---|
| `faultrep.dll`, `swlpad_core.dll` | loaded, 0.5 and 1.4 MB. Their places in the game stay taken (picture, keys, mouse pointer), and pass everything on |
| The core's thread | looks every 4 ms whether something has changed and does its small work ten times a second. With `PickUp` it looks for a controller every 3 seconds, and reads its buttons if there is one |
| `SwlPadSmall.swf` | 0.15 MB, instead of `SwlPadBar.swf` with 1.8: the button and, once opened, its windows |
| `SwlPadLogin.swf` | 0.15 MB, at the login, the character list and character creation, in every style; the DLL tells it nothing |
| Addons | those switched on, above all Perf, as ever |
| Not there | the hotbar, our windows, chat, quest list, party list, their pictures; controller, rumble; every key and mouse movement of ours |

## What the small UI offers

**The button:** small and dark, under the game's bar at the top. Alt gives you the game's pointer; a click opens a list: Addons, Settings, Move things on the screen, How do you want to play?, Help. Drag it anywhere; its place is `MouseButtonX` and `MouseButtonY` in `[HUD]`, in thousandths of the screen. `MouseButton=0` switches it off.

**The settings:** also `/pad`, `/padsettings`, and `/padaddons` for the addons. A click changes a value, the wheel scrolls, Escape or Close ends it. At the right is a card, always there: about the line that was pointed at or clicked last (what it is for, what you may notice, what was measured, default, short name), and before that about the page. The wheel over it, or the right stick, scrolls it if it is long. The line below the list says what was just done, or what is asked. It has three pages, settings, addons and hotbars. The first line of the settings is "How do you want to play?"; then come the sizes of our windows and of their letters (`MenuSize` and `TextSize` in `[HUD]`, the same two as with the controller; hotbars, dodge and the game's displays have sizes of their own), the button, what happens when a controller is picked up, the lines about updates and `SmoothUI`. The page Hotbars switches them on, beside the game's bar or instead of it, and leads to the window for their slots. With our hotbars in place of the game's bar, the settings for targets and mouse (`SwlPadDeskTarget.rows()`) stand there, too. Every addon has a page of its own with its groups, explanations, defaults and the recommended settings, also while it is switched off. A controller works in it as in the large UI: D-pad, Cross, Circle, L1 and R1. `/padmode` switches, `/padhelp` lists what works. Commands of addons, such as `/perf`, work as always. `/padhud`, `/padtarget` and `/padchat` say that they need the controller.

A new version of our UI does not load by itself here, as that needs a key press: type `/reloadui`. A new core and new addons do.

**Moving things on the screen** (built 2026-12-31, not tried in the game yet): in the settings, in the button's list, in the window of our hotbars ("Shape and place"), or `/padhud`.

- Every display of the game and what is ours (hotbars, dodge, small button) has a frame with its name. Drag it; turn the wheel over it or pull its corner for its size, 50 to 200 %; right click puts it back. Undo goes back 50 steps, "Everything back" is one of them. What is not on the screen now is in a list: a click shows an example of it, which can be placed all the same ([hud.md](hud.md#examples-while-you-move-things))
- Done, Escape, aiming again, an attack or a cutscene ends it. What was moved is kept
- Also a loading screen and another way of playing end it. If the button is let go outside of the game, the next click in it puts the thing down first
- The mouse is only for this meanwhile: no click reaches the game. Keys still do. The windows of the game lie above it and go on working, and a wheel turned in one of them changes nothing here
- The two sets of the game's places are one: what is moved here is also there for the controller, and the other way round
- When the resolution changes, the game itself puts all its displays back to their usual places, with or without us. Ours stay where they are, in thousandths of the screen. Undo then begins anew. Without us, the game's lock at the top right moves its displays, and its own reset of the interface puts them back
- If the file is missing, the chat says so after five seconds
- "Ultimate ability" is only in the list if the game loads that display. It has switched it off for everybody (`Modules.xml`)
- In code: `SwlPadMove.swf`, loaded with the value `SwlPadMove` and gone afterwards. It draws in the clip of `SwlPadSmall`, because that one has the game's fonts; so it needs no part of the game itself, and an older updater can bring it. `SwlPadMovePart` is one thing that can be moved. The list of the game's displays, `SwlPadPlaces`, is the one the controller's layout uses, too
- The game's displays are moved through the game's own settings (`CompassX`, `CompassY`, `CompassScale` and so on), as its own unlocked interface does it, so they stay there without us. That edit mode is on meanwhile, so that empty displays show a placeholder; only its frames do not take the mouse. Afterwards it is as the game's own lock says
- The game forgets all places at a login when `CustomGUIResolution` is not the present resolution. After something of the game was moved we set it to the present one, or the places would be lost again
- The compass lies in a layer of the game above ours. Its name stands beside it for that reason
- The game's messages are there, too: subtitles, short messages, mission progress, hints, rewards, achievements and lore, and the line shown with the pointer. They are seldom on the screen just then, so click them in the list of our panel first; the frame shows about where they come. Hints, rewards, achievements and lore have no size. Once one of them is moved, `SwlPadSmallTexts` looks after it in every frame ([hud.md](hud.md)); while none is, nothing is done

The addon Sprint works here, too: switch it on in the addons window or with `/padsprint` ([pets.md](pets.md#sprint-by-itself)). A slot for it needs our hotbars.

The addon Follow is started by you, with "Follow" in the game's menu for a player of your group or with `/padfollow`, and then walks for you as always ([follow.md](follow.md)). The rumble has nothing to shake.

**For pictures:** while the director runs ([showcase.md](showcase.md)), and only then, the small UI hides names and the chat, and opens its pages to show them (`SwlPadSmallStage.as`). Nobody else can ask for that; without the director the core refuses it. Nothing of it costs anything otherwise.

## Our windows with mouse and keyboard (not built)

Mode 1 would be: our hotbar, windows, chat and quest list for somebody without a controller. Looked at on 2026-12-29. The plan since then, with a hotbar for keys and the game's own windows: [styles.md](styles.md).

**Works today:** clicks, wheel and Escape in all our windows, the typing bar, R and Ctrl+T for whispers, the quest list, the party list. The game's bar can be shown beside ours, or instead of it, with two settings: "Ability bar" (`HUD.AbilityBar`) and "Show the cross hotbar" (`Bar.Show`).

**Missing:**

- **The core without a controller: built on 2026-12-30, not yet tried in the game.** In controller mode the core now also opens our windows, taps the keys and carries out the clicks when no controller is connected (`desk` in `core.cpp`). While one of our windows is open the game does not hear the mouse, as beside a controller. What stays: the client uses abilities only while it aims, so a click on one of them needs the pretended pointer, and that is there only with a controller or with a window open. The keyboard works as ever
- **Opening windows with the game's keys.** I, N, J, M and the others open the game's own windows. Ours would have to take their place, as they do now for vendors and the bank
- **The hints** at the bottom of every window name buttons. They can be clicked, but a keyboard has no Triangle. Each needs a key, and a word for it
- **The hotbar** is a cross with L2 and R2, one page at a time. For the keyboard it would need the key written on each slot, and a plain row is easier to read
- **The camera settings** have to stay the game's: free mouse, ignored mouse buttons and the crosshair are meant for the sticks

**Recommendation:** not as a third mode now. Only the first point is small; the hints and a hotbar for keys touch every window. Somebody with mouse and keyboard is served better by the game's own screen, and that works. If it is wanted, build it in this order: the core without a controller, the game's keys for bags, map and quests, then the hints. Each of these is of use alone, also to people who put the controller down for a moment.
