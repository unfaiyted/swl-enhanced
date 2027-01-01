# Plan for 0.1.0-pre.8

Written 2026-12-31, after the first evening with pre.7: hotbars and first start are "a good improvement". This is what the user asked for next. Being built since the same day.

## 1. Keys of the hotbars (first, the others lean on it)

**While our hotbars stand in for the game's bar, the game's keys for its ability bar do nothing.** Seen in the game: a key of the game's bar sets something off, and nothing on the screen says why. The user will try the hotbars in fights only when this and the keys for each slot are there.

- Meant are the keys of "Action Bar" in the game's key settings (at first Q, 1, 2, E, Z, the fourth mouse button), and those for potion, gadget and quick items, whose slots are on ours too
- The DLL keeps the key press from the game; the game's key settings are not changed. So everything is back the moment somebody returns to the game's bar, and also if our mod is taken out or the game ends badly. Our slots send the game's keys themselves, marked as ours, and those still pass
- With the extra hotbars nothing changes: there the game's bar is in use

**A key for each slot, row by row.** One slot alone can have its own key today ("Slots", "Change key"), but that is one click after another and easy to miss.

- "Set the keys of this hotbar": the slots light up one after the other, each takes the next key pressed. Skip, back, no key, stop. The quick choices (1 to =, with Shift, Ctrl or Alt) stay
- A click on the key in the drawing changes that one
- The buttons of the mouse can be keys, too: left, right, middle, fourth, fifth; the wheel if it turns out to be safe

**Keys that the game uses for something else.**

- Today we only know the game's keys as it comes. The game tells its interface the key of each command, also changed ones (`hotkey_short:`): read those instead. This also mends our slots for somebody who has changed the game's ability keys, as we send the usual ones
- If a key is taken, a question says by what, with three answers: use it here (the game's use is switched off while our hotbars are on), use it here and give the game's use another key, or choose another
- A list "Keys taken from the game", each with "Give back", and one for all

## 2. Left and right click without an attack

- Exists as "Clicks do not attack" on the page "Mouse, on trial", off, where nobody finds it. It moves to the keys as a choice for each button: attack as in the game, nothing, or what a slot of ours holds
- What must go on working: clicks on windows, setting down an ability with a circle on the ground, talking and doors, and the right button turning the view if that is on

## 3. Dodge

- The bar of the controller's interface that shows whether the dodge is ready, in the small interface as well. On with our hotbars, a setting otherwise, movable, with or without its label
- "Dodge" as something a slot can hold, so that it can have a key of its own; Shift stays

## 4. Moving everything with the mouse

- The HUD layout of the controller for mouse and keyboard: "Move things on the screen" in the settings and behind the small button. Every part gets a frame with its name; drag moves it, the wheel or a corner changes its size, a right click puts it back; Done, Undo, all back
- Moves the **game's own** displays (health, target, cast bars, compass, weapons, ability bar, ultimate, missions, notices, minimap, PvP score, timers and counters of missions), through the same settings as the game's own layout, and of ours the hotbars, the dodge bar and the small button
- It takes the place of "Move the hotbars", so there is one way to move things
- Loaded only when it is opened, as the small interface has to stay small

## 5. The experience line, as small as it can be

- One thin line without signs, numbers or a second row: the experience, and on it a small orange mark for the next AP and a blue one for the next SP. Signs and numbers were too much and take room; they stay as a choice
- At the highest level: a setting that takes the line away altogether

## 6. Our map shows what the game's big map shows

- The user, 2026-12-31: quest markers and other things of the big map are missing on ours
- Each kind of marker the client draws there, compared with what its `WaypointInterface` hands to us. What it leaves out is fetched as the anima wells are ([map.md](map.md)): people with quests to give first, then the rest

## 7. The group finder, a second pass

- The user, 2026-12-31: "no default dungeons, just elites are listed". They are there, one press of left / right away, and only "1 of 2" says so. All kinds have to be seen at once, as in the game's window
- "Private Team" of the game is our "Own group only": it opens story dungeons that you are too high for. Say so where it is needed, on a dungeon that is closed without it
- Roles with the game's signs (shield, sword, cross), and clear at a glance which are chosen

## 8. One recording of a whole dungeon

- The user, 2026-12-31: a run with a team of five, as much as possible about hitches and about what our interface costs, "that I could start at the beginning of the dungeon and stop when it's finished; I can't be stopping and starting while I'm in there with a group"
- One command to begin, one to end. In between nothing to do: it goes on through loading screens, cutscenes, deaths and a reload of the interface, and what is there is kept if the game ends badly
- At the end a summary in the chat and a file with everything, on one clock: frames and hitches, what the game did then, each part of our interface minute by minute, how many chat lines and signals came, memory, players and enemies near
- The chat under a heavy load, in our tests as well: several times what a fight of one player brings

## 9. Settings that show what they change

- The user, 2026-12-31: the quest list hides behind the settings, so nobody sees what a size does. The display whose setting is chosen is shown, and the window goes aside

## 10. Our own commands on a slot

- The user, 2026-12-31: "special hotbar entries for our internal commands I can trigger while fighting, like perf mark"
- A group "Commands" for the slots of the cross hotbar and of the hotbars for the keyboard, from a fixed list: marks and measurements, following, our windows

## 11. The interface must not make a slow frame slower

- A raid, 2026-12-31 (zone 7720, 100% fight, other programs on 20 of 24 cores): 25 to 36 fps, main thread 21 to 34 ms, drawing thread 22 to 30 ms. 38% of the looks at the main thread in the slow frames were in the scripts of the interface, the game's and ours together
- The interface moves 60 times a second; after a long frame up to three steps run in one (`docs/client/uicode.md`, E1). Below 60 fps this makes slow frames slower. A limit for all is out: it was looked into (E1), and warnings and cast bars of the game would come late in the fights that are slow already. What can be done: our own interface does no work in a step that only makes up for time, except for presses. Built, see `ui/SwlPadMadeUp.as`. Asking for `state.xml` less often was looked at again and stays as it is: it would delay every press by up to 17 ms

## 12. New items in the bags can be seen

- The user, 2026-12-31: "the first time we open it after collecting a new item we haven't seen before, can we put something around those items, some effect that makes it clear these are new items in the bag, so I know where to look"
- An item that came since the bags were last looked at gets a soft glowing edge and a small dot; it goes when the item was chosen, or with the next opening. Our controller bags; sorted by "New first" as well if that is simple

## Order

Part 1 first in the DLL, then 2 and 3 beside its windows; part 4 is on its own and runs at the same time. Then as always: a review by somebody who did not write it, all tests, release tests, installation, the tag.

# Left from 0.1.0-pre.7

What was built for pre.7 is in the [change list](../CHANGELOG.md). All of it passed its tests; what follows can only be seen in the game.

## To try in the game

- **The hotbars in fights**, and once the extra ones beside the game's bar. The first try and the first start were fine (2026-12-31). "On trial" goes from their name after part 1 of the plan above
- **Picking up a controller while playing with the mouse** ([styles.md](styles.md))
- **Tab and clicks for targets** ([targeting.md](targeting.md)): whether Shift+Tab also dodges, and which way of keeping an enemy is best
- **The agents' window after a contract:** ours, on the missions
- Seen and fine (2026-12-31): the free camera, used for some time, and the launcher starting the game by itself. Still open: Shift held to stop that
- **Four switches of Perf that are off:** `keeppics`, `resting`, `foresee`, `beside` ([trials.md](trials.md)). `beside` can only help on real Windows
- Seen: what our interface costs in a fight, 1.33 ms a step, less than half of before; the chat hardly counts ([client/uicode.md](client/uicode.md)). So a native chat window is not needed for speed

## Open

- With a key with Alt on a hotbar, holding Alt no longer shows the pointer
- The hotbars instead of the game's bar and the extra ones keep separate contents. One set for both?
- Somebody who plays with our hotbars and turns the controller off in the launcher comes back to the game's own look
- Hitches that are left: a quest handed in, a change of zone (mostly the game's own work), pointer mode
- The Steam Deck, the recordings for the README, the finished 0.1.0
