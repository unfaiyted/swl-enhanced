# Stage: pictures of our screens

A tool for developers, not for playing. The addon `stage` opens our own screens in the running game, moves the marks in them and takes pictures; `tools/stage` tells it what to do. It is not part of a normal install.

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

`look` is no button of a controller. It is one step into a screen where the player would need Cross or Triangle: from the small map to the large one, from the list of addons to the page of Perf, and from the drawing of the hotbar to what can go on a slot (`ui/SwlPadStageLook.as`). It chooses nothing, and nothing can be chosen in there.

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

The director ([showcase.md](showcase.md)) uses the same way, with the commands `shoot on`, `shoot off`, `play`, `card`, `say`, `buzz`, `roll` and `still`, and a second mode, `play`, in which only names are hidden and the stage can open and press nothing.

`STAGE_DIR`, `STAGE_OUT` and `STAGE_WAIT` change the addon's folder, the folder for pictures and how many seconds to wait for a quiet moment.
