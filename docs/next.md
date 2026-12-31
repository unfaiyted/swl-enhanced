# Plan for 0.1.0-pre.7

Written 2026-12-31. Work begins when 0.1.0-pre.6 is out. Each part has a branch of its own; then they are put together, reviewed by somebody who did not write them, tested as a whole and released as a pre-release.

The first try of the hotbars in the game (2026-12-31): "a pretty solid start". What it lacks is part 1 and 2.

## 1. The hotbars (`bars7`)

- **Two ways to use them**, chosen when they are switched on and later in their window:
  - **Instead of the game's bar**, as today
  - **Extra hotbars, the game's bar stays**: for mounts, pets, items, emotes. They begin empty, with one bar and no keys, nothing of the game's bar is hidden or moved, and its keys stay the game's. Also with one bar only
- **The window "Hotbars and keys" gets the design of the controller's Hotbar window**: a drawing of the bars with their icons, a slot chosen by a click, what goes on it from groups with icons (abilities, potion and quick items, items, mounts, pets, emotes), its key as a small key picture, "press a key" in the same place, and what the key did before
- Known faults: the numbers are hard to read while moving; the tooltip covers the bar above; the game's bar is seen beside ours at the start for up to 30 frames
- No longer "on trial" in name when both ways have been seen in the game. Until then the word stays

## 2. How do you want to play? (`styles7`)

- **The first start offers three cards with a small picture each**: controller; mouse and keyboard with our hotbars; the game's own look. Extra hotbars are a tick on the third
- **The same choice at the top of the settings in every style**, no chat command needed. `/padmode hotbar` works from the controller, too
- **One settings window for the mouse**: settings, addons and hotbars as its tabs, with the card on the right
- **Picking up a controller asks** whether to change over, with "always"; and back. Never in a fight, a cast, a cutscene or while typing

## 3. Targets with mouse and keyboard (`target7`)

- Tab is the next enemy, a click on somebody makes them the target; both are settings, on with our hotbars and off with the game's own look
- Clicks that do not attack, and the right button that turns the view: settings of their own in plain words. Off until tried in the game

## 4. Windows and displays (`ui7`)

- The agents' window after a new contract is ours, on the active missions
- One experience bar with marks for AP and SP, as the game has it; a setting for three lines or experience only
- Splitting stacks in the bags: was there already (Square, Split; also in the bank), in the game's own way. Its tests pass
- The player on our map as on the game's minimap, with a cone for where the camera looks: was there already, both the game's sign and the cone ([map.md](map.md)). Its tests pass

## 5. Launcher (`launch7`)

- The game starts by itself when it is ready; Shift held for some seconds, or a button held on the controller, stops that for this run, and the panel says so. Off for somebody new
- What it takes to prepare shaders before the game starts: a study with a recommendation, and built only if it is safe

## 6. Hitches and frames (`hitch7`)

- Quest handed in: 102 to 119 ms. Change of zone: up to 239 ms. Pointer mode on: 135 to 149 ms
- What the chat and our interface cost at rest and in a fight; closed windows go sooner

## 7. New ideas for performance (`ideas7`)

- A fresh look for what was missed, in the client and in our own code. What is worth it is built as a switch of Perf, off, with its measurement

## Movement as in FFXIV (`legacy7`)

- The character runs where the stick points, the camera stays free. First whether the client allows it; then as a setting, off

## Afterwards

1. Each part is reviewed by an agent that did not write it; faults are repaired
2. Put together, all tests, release tests, pictures looked at by eye
3. Installed on the first computer, then the tag `v0.1.0-pre.7`

**Only the players can do:** the half hour with the hotbars, `/pad cost 60` in a fight, the first start on the second computer, the Steam Deck, and the recordings for the README.
