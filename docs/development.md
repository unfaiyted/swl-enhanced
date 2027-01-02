# Development

`./setup.sh` once, then `./dev.sh`: it builds, runs the logic tests and pushes the result into the running game. The UI reloads itself at the next quiet moment (`AutoReload`, `src/fresh.h`), or with Ctrl+Shift+F1. Look at `swlpad.log` in the game folder (`core: RELOADED`) and at `SwlPad` lines in `ClientLog.txt`.

Needs a game restart: changes to `loader.cpp` / `host.h`, and to `Modules.xml` / `CharPrefs.xml`.

Installing after a change: `tools/ship` in the main checkout builds, runs all tests, installs and pushes; its words are in `build/ship.txt`.

What do the main thread and the drawing thread wait in when both stand still? `tools/waits [seconds]` (Linux, at most 300) looks at the running game from outside: every 10 ms at the working time of the two, and only when both did next to nothing for 40 ms, at the kind of waiting and the return addresses inside the client, also of other threads. It changes nothing, ends by itself, and writes `build/waits.txt`. Of the game's memory it keeps only those addresses. The first addresses count most; later ones can be left from earlier calls.

What does a long frame consist of? Switch on `Watch` in Perf, then `tools/frames frames.csv SecretWorldLegendsDX11.exe` (see [perf-addon.md](perf-addon.md#what-long-frames-are-made-of-watch)). Its test, which stops threads for real, is `test/findwatch.sh`; run it after any change of `addons/perf/watch.h`.

Which texts of the game name a key or a click, and what becomes of them? `node tools/hints.mjs <game folder>` (see [world.md](world.md)). It only reads files. What it prints are texts of the game and must not come into the repository.

## Tests

All are invisible and never touch the desktop's focus or pointer.

| Command | Checks |
|---|---|
| `./build.sh test` | parsing, layers, tap/hold, bridge commands (native, with sanitizers) |
| `test/release/linux.sh`, `test/release/windows.ps1` | the installers of a release, in an invented game folder, see [release.md](release.md) |
| `test/guard.sh` | our part of the launcher crashes, stands still or is slow: does the launcher go on, and is the next start without us? |
| `test/clock.sh` | the game, the launcher and the updater on computers that seem to have been on for 30 and 47 days, and while the clock turns around (`test/uptime.sh` runs any command that way). Times are only compared through `src/due.h`, and `test/clocks.py` looks that nobody does it by hand |
| `test/headless.sh` | the real DLLs in a stand-in game under Proton: exact key sequence |
| `test/reload.sh` | core swaps: a broken file, a core that cannot start and must leave nothing behind, and swaps while threads of the game are inside our code |
| `test/ui.sh xbox` | with an Xbox controller: no text of ours calls a button as on a PlayStation. `XBOX=1 test/ui.sh <scene>` looks for it in any other scene, `SMALL=1` plays one on the Steam Deck's screen with "Sizes for a small screen" on |
| `test/ui.sh smallscreen smallask smallhud` | sizes for a small screen: the question with both of our UIs, the switch, a larger screen, and the HUD at 1280 x 800 |
| `test/ui.sh deckgraphics smalldeck` | the graphics for the Steam Deck: set once on a new installation, the line in the settings with its question and the way back, with both of our UIs |
| `test/ui.sh textmove` | the game's messages moved with the mouse |
| `test/ui.sh setup` | the window of the first start: when it comes and when not, by mouse and controller |
| `test/ui.sh cards` | the mouse takes all of a card, a tick with its words, a row: grids of clicks on three screens. That nothing of ours has places deaf to the client is checked in every scene (`test/ui/Strict.as`) |
| `test/ui.sh places placesdesk` | the usual places: nothing of ours on anything else or on the game's displays, with every weapon, seven sizes, one to five hotbars for keys, and up to 3440 x 1440; what was moved stays. `EVERY=1`: a picture of each ([hud.md](hud.md#the-usual-places)) |
| `test/ui.sh desk` | our hotbars for mouse and keyboard, on trial: one to five in every shape, clicks, dragging, filling, keys, moving them, and that nothing is left of them afterwards |
| `test/ui.sh small` | the button, the settings and the pages of addons with the game's own controls, by mouse and controller |
| `test/ui.sh deskextra` | extra hotbars beside the game's bar: empty and without keys at first, the game's bar never hidden, both ways keep their own, changing over and switching off |
| `test/ui.sh sprint`, `test/ui.sh smallsprint` | sprint by itself: when it asks the game and when not, once, the pauses after a refusal; its slot and those to follow. With the controller, and with mouse and keyboard in both ways |
| `test/bars.sh` | `Mode=1`: keys of our hotbars become the game's own, once, and never while somebody types, with a pointer, or in another style |
| `test/typing.sh` | the keys of our hotbars while somebody writes into the game's own chat line: fast, slowly, with ten pictures a second, a line that opens late, and a client that looks different; and that they are the hotbar's again at once |
| `test/barsmouse.sh` | the mouse in that style: clicks, the pointer, and the view with the right button held |
| `test/classicmouse.sh` | the mouse as in The Secret World with real buttons, on and off, against a stand-in for the client's modes of the mouse |
| `test/desk.sh` | no controller: windows, clicks on the hotbar and keys the UI asks for, and the mouse while a window of ours is open |
| `test/retry.sh` | the core and an addon whose file cannot be read for a moment, or never: tried again, said once, and no frame waits |
| `test/settings.sh` | `swlpad.ini` held, write protected, saved as Unicode, empty, full of zeros, taken away or missing, and two games from one folder |
| `test/bothini.sh` | the game and our part of the launcher change `swlpad.ini` at the same time: nothing lost, never half a file, nobody in a picture waits |
| `test/menu.sh` | the DLL's half of the screens: saving, ignoring foreign lines, opening a window |
| `test/pointer.sh` | the game's cursor is blended pixel-exact at the pointer, the game's own drawing state survives, and the right pointer shows after jumps, focus loss, unplugging and core swaps; about 90 s, or name single cases |
| `test/front.sh`, `test/login.sh` | the screens before the world: who has the buttons; the D-pad jumping to the game's buttons, and our clip, and no other, let past the client's check |
| `test/place.sh` | an ability placed on the ground: its own button or Cross sets it down once, Circle gives it up, and a client that is not as expected is left alone |
| `test/follow.sh` | the addon follow over a stand-in for the game's `/follow`: distance, every way it ends, core swap, switching off, and a client that is not as expected is left alone |
| `test/twohooks.sh` | an overlay that hooks as Steam's does, and a second swap chain: each picture is shown once and nothing goes round in a circle ([architecture.md](architecture.md)) |
| `test/crash.sh`, `test/report.sh`, `test/reportwindow.sh`, `test/reportgame.sh`, `test/diagnose.sh`, `test/diagnoseplay.sh`, `test/logs.sh` | "Report a problem": the note about a crash, what is in a report and what never is, its window, `/padreport`, the scripts that collect by themselves, and whether `tools/diagnose` finds the cause, see [report.md](report.md#tests) |
| `test/addons.sh` | addons are found, switched, reloaded, drawn and fed with data, and stay off after a crash at start |
| `test/rumble.sh` | events and `/rumble test` reach the motors of a stand-in pad, and these stop by themselves, with the addon and with the core |
| `test/clicks.sh` | every press in a menu is felt: quick, in turn, two at once and held; how long after the press; `FRAME=33` for a slow UI |
| `test/feel.sh` | the camera's shake and the landing of a blow in the installed client, with its own code; run it after a game update |
| `test/looks.sh` | the addon looks: how the client takes distances of names and works out its camera for them (`test/findflat.cpp`); its places in the installed client, and the client's own round over a character's animations with it: killed by you, not by you, gone or switched off meanwhile, the longest wait; and another client is left alone |
| `test/perf.sh` | the addon `perf`: its table, switches that are turned on, compared and put back, configurations, and another client |
| `test/stage.sh` | the developer's stage and `tools/stage`: refusals, pictures, clips (with a stand-in recorder), and the end at every touch; `FMT=msaa` or `srgb` for other kinds of back buffer |
| `test/scenes.sh` | the developer's addon `scenes` ([cutscenes.md](cutscenes.md)): its places in the installed client, the recorder from a scene to its lines in the log, and that another client is left alone |
| `test/dev.sh` | `tools/dev`: what is refused, answers at once and late, a fight, and sequences that are put back however they end; pictures, steps of the stage, the page of the small UI, and `reloadui` |
| `test/shoot.sh` | the director, `tools/shoot`, with the real ffmpeg: scenes of the tool and of the player, its buttons and commands, the seconds before a fight, no card in any film, nothing while names could be seen, and an end that leaves nothing behind. `SHEET=<folder>`: also pictures of the card in every state |
| `test/chat.sh` | chat lines are heard, passed on, cleaned and kept over a core swap; the typing bar gets real key presses and the game none of them |
| `test/direct.sh` | `DirectChat=1`: each line goes to the game once, only after a press of send, and not at all in a client that is not as expected |
| `test/wine.sh finds` | everything `src/` and the switches of `addons/perf` look for is still found in the installed client, and the client's own small functions work with our code in front; run it after a game update. Each part is a test of its own, so that one that failed is repeated alone: `findchat` (`src/`), `findperf`, `findperf1` to `3`, `findtogether`, `findbackwards`, `finddownloads` (all `test/findperf.sh`), `findwatch`, `findini` |
| `test/findahead.sh` | `src/ahead.h` in the installed client: the missing clothes and weapons are ordered three at a time, each once, only before the world, and every fault lets the player in. The orders are taken by the test, nothing is downloaded. Two minutes, by hand, after a change to it or a game update |
| `test/moment.sh` | what keeping the last seconds for a mark costs each thread, and that 20 folders stay |
| `test/unpack.sh` | `unpack` of `perf`: the client's own code makes the same textures with and without it, on a real Direct3D (DXVK). By hand, after a change to it or a game update; not part of `finds` |
| `test/stacks.sh` | `stacks` of `perf`: threads of every kind begin and end with it under the installed Proton. No game. By hand, after an update of Proton: `stacks` works only with those in its list, and this prints the line for a new one if all is well with it. `PROTON="<folder>" test/stacks.sh` takes another Proton |
| `test/ui.sh raid raiddesk` | what the interface costs in a fight of 10 and 40 people, for the controller and for the hotbars of mouse and keyboard. `MAKES=1`: also what it makes; `TIMES=<file>`: how long each step takes, the least of all runs kept in that file. `lesscost`, `lessmap` and `lessdesk` check each saving by itself ([performance.md](performance.md#our-interface-in-a-raid-2027-01-01)) |
| `test/ui.sh screens` | our parts of the HUD on a smaller and a larger screen: nothing out of sight, the settings stay, the first step with the D-pad moves what is held at the edge |
| `test/ui/same.sh <commit>` | pictures of the cross hotbar are the same as with the interface of that commit, point by point: after a change that must not be seen |
| `test/ui.sh` | the real SWF in Ruffle against a stand-in game API; screenshots in `build/uitest` |

The Proton tests share `build/test`, so run them one after another; `test/ui.sh` can run alongside. They need gamescope and Proton Experimental. `test/ui.sh` needs chromium, node, ImageMagick and g++.

Ruffle is more forgiving than the game (fonts especially), so look at UI changes in the game too.

The page of the UI tests has its own clock: time passes only in `run(ms)`, frame by frame, so a busy computer makes a test slower but never different, and a check that fails once fails every time. `setTimeout`, `getTimer` and `Date` of the UI follow it, and it starts when the player and the movie are loaded: two runs of a scene write the same log, letter by letter. So never wait for real time in a scene, only with `run()`. Only frames for pictures are drawn; that is about half of the work, so `test/all.sh` runs with `PICTURES=0`, which draws none and changes nothing else. `test/ui.sh gear` runs one scene; `GROUND=bright` (or `busy`, `dark`) takes its pictures over other scenery, painted by `test/ui.sh` itself, and `LIGHT=1` measures in every picture whether each text can be read (`light()` in `drive.mjs`, see [style.md](style.md)); scenes are files in `test/ui/scenes`. Quest scenes trigger game events by setting `Quests.TestEvent`. `test/ui/GameWindows.as` stands in for the game's shop, conversation and question windows; scenes drive it with `fire('shop')`. `test/ui/pointer.mjs` is the real mouse for scenes: click, pull, wheel, and what of a window can be clicked.

## Several pieces of work at once

`./worktree.sh <name>` makes a copy on its own branch in `../swl-controller-wt/<name>`, sharing the downloaded compilers. Install into the game from the main folder only, after merging.

## Adding things

- **A setting:** parse it in `mapper.h` (or read it in the UI only, for `[Bar]` and `[HUD]`), add a row in `SwlPadCfg.as` and its place in `SwlPadMenuRows` (`SETTINGS`, `CONTROLLER` or `LOOK`, see [menus.md](menus.md)) (without one it is under "More"), a default in `src/swlpad.ini`.
- **An action for slots and buttons:** a row in `SwlPadCfg.ACTIONS`.
- **An action for a slot or button:** its key in `mapper.h`, key, name and short word in `SwlPadCfg.ACTIONS`, group and sentence in `SwlPadActions` (without them it is under "More", with no sentence).
- **A main menu entry:** a row in `SwlPadHub.ITEMS`, its picture and sentence in `ABOUT`; see [menus.md](menus.md).
- **A screen:** a class with `show/press/frame/stop`, added to `SwlPadBar.screens`; a pseudo key in `mapper.h` handled in `core.cpp`. `SwlPadList` gives it a scrolling list. If the game opens something by itself, call `host.request(<screen number>)`.
- **More game API in tests:** extend `test/ui/stubs`.

## Rules we keep

- One press, one action. No combat automation.
- No game file is changed; `install.sh remove` undoes everything it installed.
- Funcom's UI source (`Data/Gui/Custom/Flash/Sources` in the game folder) is for reading only. Don't copy it here.
- The game's process command line contains a login session key: never log or print it.
- Add a line to `CHANGELOG.md` for each feature, and its state in [features.md](features.md). The README stays short: what most players need, for every way to play; the rest goes into `docs/` with one link.

`test/wine.sh [test ...]` runs the tests of the real DLL one after another and waits if another copy of the repository is testing. `test/ui.sh` does not wait: all copies share twelve places for scenes, and the longest scenes start first (times in `build/uitimes`). Feature branches live in git worktrees under `.worktrees/`, with `toolchain`, `toolchain-as2`, `vendor` and `ui/api` linked from the main folder. Only the main folder installs into the game.

A function of the client looked up by name (`_global.com.GameInterface.X.f`, or `var o:Object = X`) may be in `XBase` and is then undefined, without any error. Use `SwlPadCfg.lib("X", "f").f(...)`, and give the stand-in in `test/ui/stubs` the class the client has it in.

### Everything, before an install

`test/all.sh` runs all scenes and all tests of the real DLL. What passed is kept in `build/passed/known` together with the state of the files that test depends on (`test/deps.sh` says which), so a stopped run goes on where it was, and after a change only what it can have touched runs again. What failed gets one more try, by itself: tests that measure real time can fail on a busy computer. Twice is a failure. Before the tests of the DLL it looks whether `build/` was made from the sources as they are now (`test/built.sh`: `./build.sh` leaves a key there), and builds if not; `test/wine.sh` alone refuses. The end names what needed the second try; look into a name that keeps coming back.

| Changed | Runs again |
|---|---|
| texts | nothing |
| an addon | the tests that use it; for `perf`: `perf` and those that begin with `find` |
| one scene or one test | that one |
| the DLL (`src/`), the stand-in game | all tests of the DLL |
| the UI | all scenes |
| the settings (`src/mapper.h`, `src/settings.h`, `src/swlpad.ini`) | everything |

`test/all.sh --quick quests bank` runs only those and five that touch everything, to try a small change of the UI in the game sooner; `QUICK="quests bank" tools/ship` installs after that. It says how many tests are still owed. The next full run makes up for them, and before a release there has to be one.

`test/all.sh --near` is the same but finds the tests by itself, from what changed since the last installed state (`origin/main`; `--near <commit>` for another one), and says which and why. `NEAR=1 tools/ship` installs after that. For the UI it goes by what each scene really enters. `test/ui.sh` compiles a copy of the sources with a mark in every function (`test/ui/parts.mjs`; the UI that is installed has none), and a full run writes the result to `test/ui/uses.txt`. Commit that file when the run says it is new; if it conflicts in a merge, take either side.

| Changed | `--near` picks |
|---|---|
| a function | the scenes that enter it |
| a function that every start or most scenes enter: how a window is built, what runs each frame | the scenes that do something of their own with that class; all, if the class is shared (16 others or more speak of it, as of `SwlPadBar`, `SwlPadArt`, `SwlPadCfg`, `SwlPadList`), or if the change touches layers, the stage, signals or variables of the game, or clocks |
| a function that is new or was not measured, a value of a class | the scenes of the functions that mention it; all, if nobody does |
| a new source, the class line, the harness, anything unknown in `ui/` or `test/ui/` | all scenes |
| a scene | that one and those that take something from it |
| the settings (`src/mapper.h`, `src/settings.h`, `src/swlpad.ini`) | all scenes, if what the DLL hands to the UI is different |
| `src/`, an addon, the stand-in game | the tests of the DLL as in the table above |

What it cannot see: that a window puts something in the way of another one without a word about layers, that it changes a value another one reads, or that it costs more time at the start. And `uses.txt` is as old as the last full run: a scene that enters more since then is only known here, in `build/uses`. That is what the full run is for.
