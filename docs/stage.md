# Stage: pictures of our screens

A tool for developers, not for playing. The addon `stage` opens our own screens in the running game, moves the marks in them and takes pictures; `tools/stage` tells it what to do. It is not part of a normal install. The same addon can run our own chat commands for `tools/dev`, see [below](#commands-from-a-shell-toolsdev).

```
./install.sh stage        once; later installs keep it up to date
                          then in the game: Main menu > Addons > Stage
tools/stage open bags     begins by itself, clean
tools/stage press right 3
tools/stage shot bags     build/showcase/bags.png
tools/stage clip bags 8   build/showcase/bags.mp4, 8 seconds, no sound
tools/stage tour          every screen that can be opened anywhere, about two minutes
tools/stage stop
```

`tools/stage` alone lists all commands. A tour is a list of them, see `tools/tours/all.txt`. The game has to be in front: the tool waits for that, and only `tools/stage focus` brings it there. To take the addon away, switch it off in the settings; `./install.sh remove` deletes it with everything else.

## What it can do

Only what is on two lists: `src/stage.h` in the DLL (screens, and the buttons for each) and `ui/SwlPadStage.as`, which looks again at the page that is really shown. Everything else is refused, whatever the tool asks for. There is no way to press Cross, Square, Triangle, L3, R3, Options or the touchpad, no key or click for the game, no walking and no ability. While it is on, the DLL also ignores every line with which our UI could press a key, send a chat line, turn the view or leave the game.

| Screen | Allowed | Refused, because |
|---|---|---|
| `settings`, `controller` | up, down, L1, R1, L2, R2 | left and right change settings |
| `hotbar` | D-pad, L1, R1, L2, R2, look | on its page "Look" left and right are refused, as they change settings there |
| `bags` | D-pad, L1, R1 | L2 buys slots, R2 changes the order |
| `menu`, `teleport`, `gear`, `abilities` | D-pad, L1, R1 | |
| `quests` | D-pad, L1, R1 | not onto the page with reports, which tells the server |
| `questlist` | up, down | |
| `map` | D-pad, L1, R1, L2, R2, look | nothing while a question is open; on the large map only the D-pad |
| `addons` | up, down, look; on a page also L1, R1 | left and right switch things on and off |
| `lore` | D-pad, L1, R1, L2 | R2 marks as read. Resting on something new does not mark it either while the stage is on |
| `agents` | D-pad, L1, R1; L2, R2 to sort your agents | not while one is being sent |
| `mounts` | D-pad, L1, R1 | L2 and R2 change settings |
| `daily` | D-pad, L1, R1 | only while our window has the page, not the game's |
| `cabal` | D-pad, L1, R1, L2 | clean: not onto the log |
| `crafting` | D-pad; L1, R1 with an empty bench | turning the page would take things off the bench |
| `groupfinder` | D-pad, L1, R1 | not while a trade, a report or a question of the game waits |
| `wardrobe` | D-pad, L1, R1 | shows clothes on you as the dressing room does; nothing is worn, and it is put back |
| `keyboard` | D-pad, L1, R1 | R2 sends. Not opened while an unfinished line or question is in it |
| `chat` | D-pad, L1, R1 | clean: not opened |
| `hud` | L1, R1, L2, R2 | the D-pad moves the HUD |
| `minimap` | up, down | left and right change its settings |

`look` is no button of a controller. It is one step into a screen where the player would need Cross or Triangle: from the small map to the large one, from the list of addons to the page of Perf and from one page to the next, and from the drawing of the hotbar to what can go on a slot (`ui/SwlPadStageLook.as`). It chooses nothing, and nothing can be chosen in there.

Circle closes a screen, and is refused where it would go back or answer. `hold l2` and `hold r2` only light up that half of the hotbar; nothing can be used with them. Shop, conversation, questions, bank, trade, mail, the menus for people and the world map are never opened. `agents`, `lore`, `cabal`, `crafting`, `groupfinder` and `wardrobe` are refused if our screen for them is switched off, as the game's window would open instead.

It ends at once, and closes the screen it had opened, when

- the controller, the keyboard or the mouse is used (the button that ended it does not reach the game; then only `tools/stage start` begins again),
- the game is not in front, or loads,
- a fight begins, or another window of the game opens (that window stays),
- the UI does not answer for 3 seconds, or nothing is asked for 2 minutes.

`tools/stage state` says why.

## Pictures

A shot is a copy of the game's own back buffer, after our UI and before our pointer and the panels of other addons. Nothing else of the desktop can be in it. The addon writes a BMP into its folder, and the tool turns that into a PNG and deletes it.

A clip is recorded from the screen the game fills, or from the place of its window, by `gpu-screen-recorder` or, if that does not run, `wf-recorder`. So whatever lies over the game, such as a notification, **is** in a clip: silence them first. It is thrown away if the game leaves the front or the stage ends meanwhile. At most 60 seconds. `tools/shoot` films in another way, from the game's own picture ([showcase.md](showcase.md)), which is better for anything that is to be shown.

## Names

`clean` is the default (`tools/stage start names` leaves all as it is). In our UI it replaces your own name, your cabal, your group or raid, friends, members of the cabal, ignored people and a targeted player by invented ones, also cut short or as part of a sentence, and the cabal's message by an example. It hides the chat, the game's name tags, its team and target display and its short messages. All of it comes back at the end; no setting is changed. Without our chat window the game's own cannot be hidden, so then it does not start clean. Names are never logged.

**Look at every picture before you publish it.** Not covered:

- people nobody here knows, for example in the group finder, the auction house or a mission, and names in what the game itself draws: subtitles, messages in the middle, its own windows, signs in the world
- names somebody chose: gear sets, ranks of the cabal, agents or pets
- a name that is also a word is replaced everywhere, and a very new name can be seen for one frame: wait a moment before a shot
- what your character looks like, and other players standing near: go to a quiet place
- money, levels, items and where you are

## How it works

`tools/stage` writes `<number> <command>` to `do.txt` in the addon's folder and waits for that number in `done.txt`. No network. The addon passes the command to the core (`AddonStage` in `src/addon.h`, given to no other addon), whose controller thread does it (`stage.h`, `stagehand.h`): it opens the screen as a button would, and marks its presses with 50 more in `k` of `state.xml`, so the UI knows them from yours. `e` in `state.xml` says that the stage is on. The UI answers with `stage` lines, see [architecture.md](architecture.md).

The director ([showcase.md](showcase.md)) uses the same way, with the commands `shoot on`, `shoot off`, `play`, `list` (the list of characters, with invented names), `enter` or `enter 2` (goes into the world, only after a press of the player's for it: [login.md](login.md)), `card`, `say`, `buzz`, `roll` and `still`, and a second mode, `play`, in which only names are hidden and the stage can open and press nothing.

**With mouse and keyboard** the large interface is not there, so `tools/stage` says "only with the controller's interface". The director alone can do something then: `start`, `play`, `stop`, and `page` in place of `open` and `press`. `page open settings|addons|hotbars|setup|slots|move` or the name of an addon, `page tab 2`, `page row 3`, `page card 1` (of "How do you want to play?"), `page part compass` (a display, while things can be moved), `page close`. All of it only opens and marks; `PAGES` in `src/stage.h` and `ui/SwlPadSmallStage.as` are the two lists. The order reaches the small interface through `say.xml`, and it answers with the same `stage` lines. It ends for the same reasons. `mode` in `done.txt` says how somebody plays: 0 controller, 1 our hotbars, 2 the game's own, 3 that with extra hotbars.

`STAGE_DIR`, `STAGE_OUT` and `STAGE_WAIT` change the addon's folder, the folder for pictures and how many seconds to wait for a quiet moment.

## Commands from a shell: `tools/dev`

Runs our own chat commands in the running game and prints their answers, so that nobody has to type them. Made for the developer's assistant, on the same computer. It is **off until the player switches it on**: main menu > Addons > Stage, then on its page "Commands of the assistant".

```
tools/dev perf ab off mine    as typed in the game, without the slash; the answer comes when it is there, here after minutes
tools/dev set perf.cores 1    one setting of perf, looks, watch or status, by its key or its short name
tools/dev list                what is allowed
tools/dev state               zone, fight, window, frames a second, for how many seconds nobody has touched anything
tools/dev wait still 120      until all is calm, 120 seconds at most
tools/dev run measure.txt     a sequence; "-" reads it from the shell
tools/dev shot [name]         the game as it is now, see "Pictures"
tools/dev pair cores          one switch of perf off and on, and where the pictures differ
tools/dev answer              the last answer once more, or go on waiting for it
tools/dev stop                ends what is running
```

What a single command changes stays, as if typed. A sequence puts the settings back:

```
wait still          # measure.txt
perf config load none
wait 20
perf
perf config load mine
wait 20
perf
```

### What it may do

Only what is on the list in `src/dev.h`, in the DLL. The tool, and whatever is in its files, cannot add to it.

| Allowed | |
|---|---|
| `perf`, `perf record`, `perf record stop`, `perf mark <word>`, `perf stop`, `perf shaders`, `perf config`, `watch`, `looks`, `rumble`, `rumble stop`, `pad cost`, `pad cost 60` | whenever a character is in the world |
| `perf ab ...`, `perf try <switch>`, `perf config load <name>`, `perf show`, `set ...`, `status ...`, `watch show`, `rumble test`, `padmode game`, `padmode controller`, `page ...` (small interface), `reloadui` | they change the picture or open something: not in a fight, and not while the game is behind another window, as a fight could not be seen then |
| `perf config save <name>`, `perf shaders clear`, `clear all`, `restore` | they replace or put away something saved: only with `--yes` behind them |

Everything else is refused: every command of the client but `/reloadui`, so nothing is said, sent, bought or used and nobody walks; `/perf heaps`, which can make the game stand still; a note for `/watch`; `/note`, `/padfollow`; our screens, which `tools/stage` opens; the switch for these commands.

- Nothing goes through the chat line, and no key is pressed but for `reloadui`. The addon's own function is called, as the chat does it. Only `pad cost` belongs to our interface and is handed to that, and `padmode` is a line in `swlpad.ini`.
- **`reloadui`** loads our interface anew, and that of the game with it. It waits up to 15 seconds for a calm moment: in front, in the world, no fight, no window of ours or the game's (`SwlPadTheirs.open()` says which; until it has, a pointer counts as one), nobody types, walks or touches anything for three seconds. Then the core presses Ctrl+Shift+F1 once, the client's own key for it, as `AutoReload` does, but also without a controller and with the game's own controls. The answer comes when our interface has reported back, or says why nothing was done. The way that hands a written line to the client (`src/direct.h`) would not be simpler: it is on trial, needs our chat window, and an Enter as well. In a sequence what has to be put back is kept in a file by the core, so a reload does not touch it.
- **What comes back** are the lines this addon writes while the answer is waited for. They are in your chat, too. Lines of the chat are never read, and the state has no names but that of the zone.
- **One answer at a time.** Meanwhile only `perf stop` and `rumble stop` are taken. Each command has its time limit; a comparison gets twice the time it names.
- While the stage is on or somebody is filmed, addons rest or must not be disturbed, and commands are refused. `pad cost` goes with the stage on: so the cost of an open window can be measured.

### Pictures

`tools/dev shot [name] [part=left,top,width,height] [half]` takes the game's own picture as it is at that moment, also while you play: nothing is opened or pressed. It goes to `build/looks/`, which git leaves out, and the tool prints its path and size. `part` is in thousandths of the picture, `half` makes it half as large. The game's drawing thread only copies the picture on the graphics card and hands it over some frames later; the work is done on the addon's thread.

**These pictures are only to look at, on this computer.** Nothing is hidden in them: names over heads, the chat, your notes and whatever the game's windows show can be there. They are for finding out whether a change came out right, never for others. They carry a mark, and a release with one is refused; for the README there are `tools/stage` and `tools/shoot`, which hide the chat and replace names. The chat is never read or written down as text.

It works with the controller and with the game's own controls, also in a fight and with a window open. There is no picture with another window in front, so nothing of the desktop is in one; none without a character in the world, so nothing of the login or the account; and none after `/dev stop`.

Panels of the addons `status` and `watch` and the lines at the top are drawn after the copy, so they are not in it.

`tools/dev pair cores` waits for a quiet moment, then takes `cores-off`, `cores-on` and `cores-again` (off once more) from the same place, puts the setting back and makes `cores-diff`, where the first two differ, six times as bright. It says how much of the picture is different between off and on, and between off and off: people, leaves and clouds move by themselves, so only what is clearly more than that says something. If anybody touches anything meanwhile, there is no result.

### What the player sees

A small line at the top says what was sent, as long as it runs, and some seconds more. **`/dev stop`** in the chat ends it at once, puts back what a sequence has changed and refuses everything until `/dev go`. Switching off the setting or the addon does the same for good.

### A sequence

Before its first command, all settings of `perf`, `looks`, `watch` and `status` and the mode are written into `before.txt` in the addon's folder. They are put back at the end, after an error, Ctrl+C or `/dev stop`, when the tool has said nothing for 15 seconds, and at the next start if the game ended meanwhile. In a fight, or with another window in front, that waits; `tools/dev state` says `back=1` until it is done, and no other command is taken before. **What you change yourself in these addons during a sequence is put back as well.** What cannot be put back, such as `perf show` or saving, is refused in one. The whole file is looked at before anything begins.

Steps of the stage can stand in it, as `stage open bags`, `stage press right 2`, `stage look`, `stage hold l2 1500`, `stage wait 700` (milliseconds), `stage shot bags`, `stage close` and `stage stop`, and `shot now half` for a picture as above. The stage begins by itself, always clean, and is ended before any other command, as addons rest while it is on. Its lists are the same as ever. A window that is refused is left out with what follows it; if the stage ends because somebody touched something, the sequence ends too. However that comes about, what it had opened is closed. Its pictures also go to `build/looks/`.

Ready ones, in `tools/looks/`: `windows.txt` (every window of ours), `addons.txt` (the page of every addon), `perf.txt` (the place where you stand, as it is and without Perf).

`small.txt` is for the game's own controls (`/padmode game`). The stage lives in the large interface and is refused there. The small one for mouse and keyboard has steps of its own: `page open settings`, `page open addons`, `page open perf` (or another addon), `page tab 2`, `page row 4` (marks it, so that its explanation shows) and `page close`. They change no setting (`ui/SwlPadSmallDev.as`). What a sequence has opened there is closed at its end.

Switches of Perf that count only from the start of the game (`steps`, `stacks`, `texts` and others say so) do nothing in a sequence.

### The state

`moving` means that a key for walking or both mouse buttons are down, autorun is on, or you follow somebody. `untouched` is exact for the controller; keys and mouse are only looked at while the tool asks and for two minutes after, so the first answer is 0. Turning the view with the mouse is not noticed. `window` names our screens, or `pointer` when the game shows its pointer, as for one of its windows. `still=1` is what `wait still` waits for: in the world, in front, no fight, no window, nobody types, walks or has touched anything for 3 seconds.

### How it works

`dev do <command>` in the same `do.txt`; the answer is fetched with `dev said <line>`. A file without the end of its line, with odd letters or with an old number is no command. The addon looks at the file 30 times a second for ten seconds after a command and 5 times otherwise, on a thread of its own; without the addon nothing of it runs. `dev shot <name> [part x y wide high] [half]` is the addon's own, with `addons/stage/photo.h` for the cover. `src/dev.h` has the list and knows when an answer is complete, `src/devhand.h` the rest, `ui/SwlPadDev.as` the part for `pad cost`. The release has neither the addon nor the tools (`release/check.py`), and the core offers this to no other addon. Tests: `test/dev.sh`, `build/mapper_test`, scene `meter`.
