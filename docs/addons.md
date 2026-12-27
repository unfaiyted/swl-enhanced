# Addons

An addon is a 32-bit Windows DLL in its own folder. It can draw on the screen and read live game data, and it reloads while the game runs.

```
<game>/swlpad/addons/<name>/addon.dll    <name>: lower-case letters and digits only
                            addon.ini    [Addon] Title=..., and the addon's own [Settings]
                            saved.ini    written by the addon
```

New addons are off. Switch them on under Settings > Addons, or in `swlpad.ini` under `[Addons]`. Replacing `addon.dll` or saving `addon.ini` restarts the addon within a second. Messages go to `swlpad.log`.

**Addons are native code and can do anything the game can. Only install ones you trust.**

## Making one

Copy `addons/status`, the example, to `addons/<name>`; `./build.sh` builds every folder there and `./install.sh` installs them. An existing `addon.ini` in the game is kept. `src/addon.h` is the whole interface:

- `swlpad_addon(host)` is called at the start and returns the addon: title, `frame` and `stop`.
- `frame(canvas)` runs every frame on the game's drawing thread, so no files, network or waiting there. Above 3 ms a frame the log says so. Call `panel` first, then `box` and `text` inside it. Panels are repainted only when their content changes, so keep them small.
- `host->data(host, key, ...)` reads game data; `setting`, `save` and `saved` handle the addon's own values.
- `stop` must end every thread and undo every hook the addon made.

Positions are in units of a screen at least 900 high, so they fit every resolution.

## Game data

`name`, `level`, `health`, `healthmax`, `combat` (0 or 1), `target` + `name` / `level` / `health` / `healthmax` (for example `targethealth`), `zone`, `latency` (ms), `quest` (the tracked one).

`ui/SwlPadData.as` sends these through the game's log while an addon is on, about four times a second and only when they change. They are for display: too slow and too coarse for anything else. Add new ones there.

## If an addon crashes

A crash takes the game with it. If it happens within the first 120 frames, the addon stays off at the next start, until you switch it off and on or replace it. After that point, switch it off by hand: set it to 0 under `[Addons]` in `swlpad.ini`.

## Limits

The server decides damage, cooldowns and loot, so addons change how the game looks and feels, not its rules. This project does not include automated play: one press, one action.
