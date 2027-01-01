# Addons

An addon is a folder with a Lua script or a DLL. It can draw on the screen, read live game data and add chat commands, and it reloads while the game runs.

```
<game>/swlpad/addons/<name>/main.lua     <name>: lower-case letters and digits only
                            addon.dll    instead of main.lua, for what Lua cannot do
                            addon.ini    [Addon] Title=..., and the addon's own [Settings]
                            options.ini  the settings the menu offers (optional)
                            cards.ini    what the menu says about them (optional)
                            saved.ini    written by the addon
```

New addons are off. Switch them on in the main menu under Addons, or in `swlpad.ini` under `[Addons]`. Saving a `.lua` file or `addon.ini`, or replacing `addon.dll`, restarts the addon within a second. Messages go to `swlpad.log`.

## The window

Main menu > Addons, or `/padaddons`. The list shows every addon with a line about it and its state: on, off, "Stopped" after an error, "Kept off" after two starts that ended early. Left and right switch one off or on, Cross opens its page.

A page has the addon's settings by groups, with L1 and R1 between them, and beside them a card about the chosen one: what it is for, what you may notice, what was measured, whether it is recommended, its default, its short name. The right stick scrolls a long card. The small window for mouse and keyboard ([native.md](native.md)) shows the same card, about the line that was pointed at or clicked last. Settings can be changed while the addon is off too. A dot marks what differs from the default; Triangle puts one setting back, and pressed again, after a question, the whole group.

"Use the recommended settings" is there if the addon recommends any. It says how many settings it would change and asks first; Square takes it back while the page is open. Nothing else changes settings of yours, an update neither.

Which kind? **Start with Lua.** It needs no compiler, and a mistake stops the script instead of the game. A DLL is for hooks, calls into the game or Windows, and heavy drawing. **A DLL can do anything the game can, so only install ones you trust.**

## Lua addons

Copy `addons/notes`, the example, into the game's `swlpad/addons/<yourname>`, switch it on, and edit `main.lua` there: every save restarts it. Lua is version 5.4.

```lua
local x = swl.setting("X", 100)                     -- from [Settings]; the default decides the type
swl.command("hello", "says hello", function(all, first) print("Hello " .. first) end)
swl.on("zone", function(now, before) print("Now in " .. now) end)
swl.frame(function(c)
  c:panel(x, 100, 200, 30)
  c:box(0, 0, 200, 30, 0x90101318, 8)               -- colour as 0xAARRGGBB, corner radius
  c:text(10, 6, 14, 0xffffffff, swl.data("target") or "no target")
end)
```

| Call | |
|---|---|
| `swl.data(key)` | game data, see below; nil if unknown |
| `swl.on(key, f)` | `f(now, before)` when that data changes, and once at the start |
| `swl.every(seconds, f)` | repeats, from 0.05 s |
| `swl.frame(f)` | `f(canvas)` every frame; `canvas.width`, `canvas.height` |
| `canvas:panel(x, y, w, h)` | first; `box` and `text` are inside it |
| `canvas:box(x, y, w, h, colour, radius)` | |
| `canvas:text(x, y, size, colour, text, "left" / "middle" / "right")` | |
| `canvas:textwidth(size, text)` | |
| `swl.command(name, help, f)` | `f(all, word1, word2, ...)`; an empty command gives `all == ""` and no words. False if the name is taken |
| `swl.person(text, f, why)` | an entry in the menu for another player: `f(all, kind, number, group)`. With `why` only for members of your group; others see it grey with these words |
| `swl.setting(key, default)` | from `[Settings]` |
| `swl.save(key, value)`, `swl.saved(key, default)` | the addon's own memory; `save(key)` deletes |
| `print(text)` | a line in the chat window, seen only by you |
| `swl.log(text)` | a line in `swlpad.log` |
| `swl.clock()` | seconds since the addon started |
| `swl.stop(f)` | before the addon stops |
| `require("part")` | `part.lua` in the same folder |

The standard `string`, `table`, `math`, `utf8`, `coroutine` and the time functions of `os` are there. Files, programs, the network, `load`, `debug` and prepared bytecode are not, and memory is limited to 32 MB. An error, or a call that takes too long (0.1 s per frame), stops the script; the reason is in the chat, the menu and the log. One gap: a single slow library call, such as a badly built search pattern on a very long text, cannot be interrupted. At most 8 Lua addons run at a time, with 16 commands each.

A script can read, draw and answer. It cannot press buttons or use abilities, on purpose: one press, one action.

## Native addons

Copy `addons/status`, the example, to `addons/<name>`; `./build.sh` builds every folder there and `./install.sh` installs them. An existing `addon.ini` in the game is kept. `src/addon.h` is the whole interface:

- `swlpad_addon(host)` is called at the start and returns the addon: title, `frame` and `stop`. Addons built for interface 6 go on working with a newer core; older ones are refused, and so are those for an interface newer than the core. Build them again.
- `frame(canvas)` runs every frame on the game's drawing thread, so no files, network or waiting there. Above 3 ms a frame the log says so. Call `panel` first, then `box` and `text` inside it. Panels are repainted only when their content changes, so keep them small.
- `host->data(host, key, ...)` reads game data; `setting`, `save` and `saved` handle the addon's own values.
- `host->print` writes a line to the chat window.
- `host->stage` belongs to our developer's tool for taking pictures and running our commands from a shell ([stage.md](stage.md)) and returns null for every other addon. It came with interface 4.
- `host->rest(host, time)`, from `frame` only: this frame is shown no sooner than at that `QueryPerformanceCounter` time, at most 100 ms later. The core waits, after all addons have drawn. It came with interface 6.
- `host->rumble(host, steps, count)` lets the controller rumble, for example `AddonRumble s[] = {{200, 80, 90}, {60, 0, 60}};`: strong motor, light motor, milliseconds. 2 seconds at most; several at once are mixed. It came with interface 6, see [rumble.md](rumble.md).
- `host->feel(host, what, steps, count)` says how a button in our own screens feels: a step (`FEEL_MOVE`), each further one while held (`FEEL_HELD`), another button (`FEEL_PRESS`), back (`FEEL_BACK`), nothing more in that direction (`FEEL_END`, not used yet), refused, done. The core plays it itself at the press. Under 35 ms little is felt. Null and 0 take it back. It came with interface 8.
- `host->person(host, text, who, otherwise, run)` puts an entry into the menu for another player, see [below](#entries-in-the-menu-for-a-player). It came with interface 7.
- `stop` must end every thread and undo every hook the addon made.

Positions are in units of a screen at least 900 high, so they fit every resolution.

## Chat commands

```cpp
static void command(const char* words) { if (!strcmp(words, "reset")) ...; }
host->command(host, "status", "what it does, for /padhelp", command);   // in swlpad_addon
```

Typing `/status reset` calls `command("reset")`, up to nine words. It never runs at the same time as `frame`, so the two can share data. Names are up to 20 lower-case letters and digits; `command` returns false if the name is taken. The command disappears when the addon stops.

Under the hood the core writes a chat script to `<game>/Scripts/<name>`, which sets a variable the UI watches. Scripts of your own with the same name are never overwritten.

## Entries in the menu for a player

Our menu for another player (Square on a target, a name in the chat, a friend, the group list) shows what the game offers, and after its first group the entries of addons:

```cpp
#include <stdio.h>
#include "addon.h"
static const AddonHost* host;
static void wave(const char* person) { // "50000 1234567 1": the two halves of the game's id for them, and 1 if they are in your group or raid
    unsigned kind, number; int group; if (sscanf(person, "%u %u %d", &kind, &number, &group) == 3) host->print(host, group ? "You wave to a friend" : "You wave");
}
static const Addon addon = {ADDON_ABI, "Wave", 0, 0};
SWLPAD_ADDON {
    ::host = host; host->person(host, "Wave", FOR_ANYBODY, 0, wave); return &addon;
}
```

- `FOR_GROUP` instead of `FOR_ANYBODY`: only for members of your group or raid. The fourth argument is what all others are told: they see the entry grey, with these words under it. Null leaves it out for them.
- `run` is called once for each press, never at the same time as `frame`.
- Calling `person` again with the same `run` changes the entry, with a text of null it goes away. Four for each addon, 40 letters each. They all go away with the addon.
- The game's own menu (`OurPerson=0`, or R3) does not show them.
- No names are passed on, and none should be written to a log. In Lua: `swl.person("Wave", function(all, kind, number, group) print("You wave") end)`; an entry counts as one of the 16 commands.

## Settings in the menu

List them in `options.ini`, and they appear on the addon's page:

```ini
[Options]
Clock=Clock|b|1                     ; on / off: title, b, default
X=Left / right|n|12|0|3000|10       ; number: title, n, default, least, most, step
Forget=Forget all notes|c|notes clear ; does something: title, c, a chat command of this addon with its words, without the slash
```

(Without the comments.) The value goes to `[Settings]` in `addon.ini` and the addon restarts, so reading settings once at the start is enough. The default stands only here: a setting that `addon.ini` does not name is as `options.ini` has it, for `swl.setting` and `host->setting` as well. So leave settings out of the `addon.ini` you ship, and a new default reaches everybody who has not chosen for himself. Up to 100 settings.

A section `[Windows]` with lines like `X=0` names another default for real Windows, not Wine or Proton. If the setting has a recommended value, that default takes its place there. For tests under Wine the variable `SWLPAD_LIKE_WINDOWS` has it read, too.

A row with `c` is no setting: Cross asks first, then runs the command, as if it had been typed (up to 39 characters). The addon has to be running and to have registered the command. Nothing is written into `addon.ini`.

## What the menu says about them

`cards.ini` beside it holds the texts, in UTF-8. All of it is optional, unknown lines are passed over, and an addon without the file works as before: one page without tabs, with titles and defaults.

```ini
[Addon]
About=A small display with the clock and the zone.
Groups=What it shows, Place

[Clock]
Group=What it shows
Name=clock
About=Shows the time of your computer.
Notice=Nothing else changes.
Measured=Not tested.
State=recommended
Recommended=1
```

| Line | |
|---|---|
| `[Addon]` `About` | one line for the list, up to 200 bytes |
| `Groups` | the tabs in their order, up to 8, with commas between them. A setting without a group, or with one that is not named here, goes to the last tab |
| `[X]` | the setting `X` of `options.ini`. Their order on a tab is that of `options.ini` |
| `Name` | a short name, shown small at the bottom of the card. Only if commands or the log use it |
| `About`, `Notice`, `Measured` | what it does; what you may notice or lose; what was found, with the place and the date. One line each, up to 900 bytes |
| `State` | `recommended`, `nogain`, `untested` or `testing` (only for measuring) |
| `Recommended` | the value "Use the recommended settings" gives it. Without this line it is left as it is: right for matters of taste |

Write for people who play and know nothing of how a game is made, and whose first language may be another one:

- **The name** says what somebody gets, or what the setting is about: "Smoother arrival of other players", not "Finished models checked less often". If nothing can be promised, say simply what it is: "Uses less memory: sound". No two may sound alike. Room, also with the largest text: 44 letters, 36 for a number, 16 for a group.
- **The first sentence** of `About` says why somebody would want it, or when to switch it off. How it works comes after, short.
- Nothing is promised that was not measured. Say where, when and how often something was.
- The same words everywhere: fps, stutter or hitch, loading, memory, and "from the next start of the game".
- Keep the key and the short name when a name changes: saved settings, commands and the log go by them.

The core reads the file when the page of the addon opens and sends that page alone, as `addon.xml`; nothing of it is read or kept while you play, except the line for the list.

## Game data

`name`, `level`, `health`, `healthmax`, `combat` (0 or 1), `target` + `name` / `level` / `health` / `healthmax` (for example `targethealth`), `zone`, `zoneid`, `latency` (ms), `quest` (the tracked one), `uistart` (another number after each start of the UI).

`ui/SwlPadData.as` sends these through the game's log while an addon is on, about four times a second and only when they change. They are for display: too slow and too coarse for anything else. Add new ones there.

The core answers four more by itself, at the moment you ask: `input`, a number that goes up with every button of the controller and every use of the left stick (not L1, L2, R2 or the right stick); `screen`, the number of our screen that has the buttons, or 0; `pointer`, 1 while the game shows its mouse pointer; `world`, 0 before the world and while a zone loads. And while the addon `follow` is on there is `fallen`: 1 you are dead, 2 the one you follow is.

## If an addon crashes

A crash takes the game with it. If it happens within the first 120 frames, the addon stays off at the next start, until you switch it off and on or replace it. After that point, switch it off by hand: set it to 0 under `[Addons]` in `swlpad.ini`.

## Rumble

`addons/rumble` lets the controller rumble at each press in our menus, when you are hit, low on health, dodge, find something rare, finish a quest, and, if you want, when your blows land and when the game shakes the picture. `/rumble test` plays all patterns. Everything about it: [rumble.md](rumble.md).

## Limits

The server decides damage, cooldowns and loot, so addons change how the game looks and feels, not its rules. This project does not include automated play: one press, one action.

## Follow

`addons/sprint` is the other way round: a script that does nothing, because our UI does the work ([pets.md](pets.md#sprint-by-itself)). It is an addon so that it has a switch, a page and a card like the others.

`addons/follow` watches over the game's own `/follow`: see [follow.md](follow.md). The core knows it by its name: while it says `[follow] 1`, Circle only ends it.

## Reminder

`addons/remind` says things you would like to know in time, in one quiet line where the game shows its own notices. It only tells: it casts, buys and collects nothing. Off at first, and like Sprint a script that does nothing, because our UI does the work (`ui/SwlPadRemind.as`), with the controller and with mouse and keyboard.

| Switch | It says | When |
| --- | --- | --- |
| Effects | "... ends in 2 minutes" | An effect you gave yourself that lasts 10 minutes or longer. `Minutes`: how early, 1 to 9 |
| Agents | "An agent is back from a mission" | Once for each mission |
| Money | "...: nearly as much as you can keep" | From 90 % of the limit, and again only after you were below 80 % |
| Day | "Daily challenges and login rewards start over in ..." | Once, in the last half hour before 07:00 UTC |

Never in a fight, while you are dead, or while a window of ours is open: then it waits. It looks every 2.5 seconds at one of the four in turn, so at each every ten seconds, and not at all while the addon is off. What it has said is kept until you leave the game. Keys for dungeons are left out on purpose. Whether the game still tells its limits for currencies only the game can show ([trials.md](trials.md)); without them `Money` says nothing.

## Looks

`addons/looks` is for things that look wrong though the game counts them right. **Enemies that you kill fall over when your blow lands**, not as soon as the server says they are dead. The game already waits like this with the damage numbers. Only the start of the fall waits, up to `Longest` (600 ms, at most 700); health, target, collision, loot and experience are as quick as ever, and nothing is sent. Players, bosses, finishing moves, and what others or lasting effects kill fall as before, with two small exceptions that [client/deaths.md](client/deaths.md) names, as it does everything else about it.

- `Falls`, off at first: the falls wait.
- `Log`, off at first: a line in `swlpad.log` for each of your kills, with times and reasons and without names, 400 at most. With `Falls` off it only watches.
- `/looks`: deaths seen, falls that waited, how long on average and at most, and why others did not.

- `Flat`, "Fight text and names never fill the screen", off at first, and `Big`, "Note when a name or number is far too big", on at first: see below.

With `Falls`, `Log`, `Flat` and `Big` off nothing in the client is touched. If its places are not found in the client, the addon says so and does nothing. Its test is `test/looks.sh`; run it after a game update.

### Too big on the screen

Now and then a name, a fight number or the sign of an object suddenly fills the screen. What is known about it: [findings.md](findings.md), "Names and signs that fill the screen".

**When you see it:** mark the moment while it is still there: `/perf mark big`, or the slot action "Mark this moment", which needs no typing in a fight. With the controller, put it on a slot once: main menu, Hotbar, choose a slot, group "Pages, commands", "Mark this moment". The chat answers how many names, numbers and signs were written down. It works with Perf off and in all three ways to play. If it is gone already, mark all the same: what the client drew before stays in the counts.

Two kinds of lines go into `swlpad.log`. They hold no name, no text and no number of a character, so a problem report can take them as they are: every line that goes on with `big <count> ` or `[looks] big view ` right after the time (`hh:mm:ss.mmm `). Words are always in this order and separated by one space; `-` is "there is none", `nan` "not a number".

1. From our interface (`ui/SwlPadBig.as`), which looks at the game's own clips four times a second. `Big` switches it; without the addon Looks it is on. Six lines a minute at most, each clip once for each reason; for a mark one line about all and up to 20 more, the largest first.

`big <count> <kind> <why> own=<x>,<y> holder=<n> screen=<x>,<y> size=<w>x<h> z=<n> away=<n> at=<x>,<y> side=<n> alpha=<n> age=<ms> moves=<0|1> fixed=<0|1> res=<n> stage=<w>x<h> zone=<n> gap=<ms> there=<plates>,<numbers>,<signs>`

`big <count> all mark modules=<plates>,<numbers>,<sign> root=<n> res= stage= zone= gap= there=`

| Word | What it is |
|---|---|
| kind | `plate` a name, `hit` a fight number, `buff` the text of an effect, `sign` the sign of an object |
| why | `nan` a size or place that is no number, `z` a distance below 0 or above 10,000, `scale` above what the game makes itself (145 % a name, 305 % a number, 101 % a sign), `stuck` a number still above 160 % after a second, `parent` the module around it is too big, `size` the drawing is wider than 70 % of the screen; `mark` marked and nothing wrong, `mark-<why>` marked and wrong |
| own, holder | its own scale and that of the clip around it, in percent |
| screen, size | the same with everything around it, and width and height on the screen |
| z, away | the distance the client was given, and the one the plate knows, in metres |
| at, side | place on the screen; side: -1 left edge, 0 middle, 1 right edge, which stands for the angle to the camera |
| age, moves | since we first saw it; whether it is still changing its size |
| fixed | put back to its usual size |
| res, gap | the game's interface scale; time since the look before, about 250 |

2. From the addon, which sees how the client draws: `[looks] big view <mark|wild|odd> now= least= most= worst= cams= looks= wild= mended= kept= set= odd= z= flat= frame= longest=`. `now`, `least`, `most` and `worst` are how large the client's camera draws, 1 is right; `wild` how often it was below 0.3 or above 2.5; `odd` distances that make no sense; `frame` and `longest` the last frame and the longest of the last 60, in ms.

How to read a mark: sizes in 1 are wrong: the game's scripts did it. Sizes in 1 are right and `most` or `worst` is far from 1: the client's camera did it, and `Flat` is the cure. Both are right though the picture was huge: it is neither, look further in the drawing.

`Flat` does two things. The client is not told distances any more, so names and signs are drawn like the rest of the interface, and a camera that fits another picture is worked out again. And our interface gives whatever has a wrong size its usual one back; it never hides anything, and leaves `parent` and `size` alone. Critical hits still begin at 300 %.

## Watch, the debug log

`addons/watch` writes `watch.log` in its folder (and `watch.old.log` once that is over 3 MB): every 30 seconds the memory and frame rate, and as they happen slow frames, our screens, which of the game's UI windows are loaded and unloaded, and what our UI reports. Chat text and typed words are left out, except a note given to `/watch` itself.

The number to look at is **MB free**. The game is a 32-bit program and can use 4096 MB of addresses, however much memory the computer has. With less than 300 MB free, or 64 MB in one piece, for three measurements in a row it says so in the chat (while a zone loads it is short for a moment, and recovers).

## Perf

`addons/perf` measures how the game runs and compares changes to it, see [perf-addon.md](perf-addon.md).
