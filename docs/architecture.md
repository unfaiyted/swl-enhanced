# How it works

```
DualSense (HID) / XInput
        |
faultrep.dll      loader: loaded by the game, owns all hooks, rarely changes
        |
swlpad_core.dll   core: pad -> keys and mouse, pointer mode, settings. Hot-swapped
        |  ^
state.xml, bar.xml   |  numbered lines in ClientLog.txt
        v  |
SwlPadBar.swf     Flash UI mod: hotbar, bags, main menu, settings
SwlPadSmall.swf   instead of it when you play without a controller, see native.md
SwlPadDesk.swf    beside that one, our hotbars for mouse and keyboard (instead of the game's bar, or extra ones), on trial, see styles.md
SwlPadMove.swf    beside SwlPadSmall, only while somebody moves things on the screen with the mouse, see native.md
```

## Loader and core (`src/`)

The game imports one function from `faultrep.dll`, so a DLL of that name in its folder is loaded in its place. `loader.cpp` does that, installs the hooks (D3D11 Present, key state, message queue, cursor) and loads `swlpad_core.dll`. When that file changes, it swaps the new core in, and if it cannot be read it is tried again for 5 seconds; a broken build is refused and the current one keeps running. Everything the core puts into the client counts the threads that are inside it: the core is only unloaded once nobody is, and stays loaded otherwise. A core that cannot start takes all of it out again first. `host.h` is the contract between the two. **Changing `loader.cpp` or `host.h` needs a game restart.**

**Present and overlays.** Our entry for Present stands in the table that dxgi has for all swap chains. Steam's overlay hooks another way: after each `CreateSwapChain` it writes a jump over the beginning of the function that stands in that table, unless it has done so there already, and keeps one way to the real function for all (read in its 32-bit DLL of 2026-12-21). When the client made a second swap chain, it found our function in the table and hooked that as well. From then on its "real" Present was ours, ours led to dxgi's, and that one to the overlay: the first picture went round until the stack was full, SWL-210, on Windows only. A second one comes when the client applies other graphics settings, and also when the first came with a success that is not plain 0: then 0xC740D4 tries again ("Trying to find a fallback mode"). So:

- our entries for `CreateSwapChain` and `Present` are out of their tables while a factory or a swap chain is made, and go back in afterwards. If somebody else stands over us in the table, nothing is moved
- should a picture still come back to us out of itself, it goes on through `Present1`, which is another function with a way of its own. The log says so once ("Present leads back to us"), and "Present hooked again" when there was a second swap chain
- `test/twohooks.sh` has an overlay that hooks in the same way. The cost of a picture in the loader is the same as before

| File | Job |
|---|---|
| `hidpad.h`, `dualsense.h` | read the DualSense directly, since Steam creates no virtual pad for this game |
| `mapper.h` | parses `swlpad.ini`; turns buttons into actions: layers, tap/hold, `[Cursor]` |
| `settings.h` | menu state, ini writing, both halves of the bridge |
| `store.h`, `plaintext.h` | `swlpad.ini` and the files for the UI are read and written here, on a thread of its own ([below](#the-settings-file)) |
| `pointer.h` | reads and resizes the game's cursor, draws it |
| `copies.h` | where the copies of our DLLs that run lie (`<game>/swlpad/run`), and clearing away what earlier games left |
| `session.h`, `crashnote.h` | how the last games ended and the logs of the last five; a note about a crash ([report.md](report.md)) |
| `tell.h`, `report.h`, `sieve.h`, `pack.h` | "Report a problem": `/padreport` in the game; the rest runs in `swlpad_update.exe`: gathering, what may go in, the zip ([report.md](report.md)) |
| `launcher.cpp`, `launch.h` | `swlpad_launcher.dll`: the controller in Funcom's launcher. Loaded by the loader there, and only there ([client/launcher.md](client/launcher.md)) |
| `luaaddon.h`, `third_party/lua` | runs addons written in Lua 5.4 |
| `addon.h`, `addons.h` | what addons see, and the host that loads, reloads and draws them ([addons.md](addons.md)) |
| `cards.h` | reads what an addon says about its settings (`cards.ini`) |
| `rumble.h`, `motors.h` | the controller's motors: mixing, stopping, and the service for addons ([rumble.md](rumble.md)) |
| `keymap.h`, `desk.h` | the keys of our hotbars for mouse and keyboard: the rules, and the thread of the client they are asked on ([styles.md](styles.md)) |
| `noattack.h` | a click that talks and opens doors but does not attack, one of two ways for our hotbars with the mouse |
| `click.h` | which presses in our screens are felt, and what the UI corrects about it |
| `stage.h`, `stagehand.h` | the developer's stage: what it may open and press and when it ends, and the mode in which the player plays and is filmed; its Windows side ([stage.md](stage.md)). The director's camera and card are in `addons/stage` ([showcase.md](showcase.md)) |
| `dev.h`, `devhand.h` | our own chat commands for `tools/dev`: the list, when an answer is complete, and putting back after a sequence; its Windows side ([stage.md](stage.md#commands-from-a-shell-toolsdev)) |
| `front.h`, `early.h` | the screens before the world, and what the client does there ([login.md](login.md)) |
| `core.cpp` | pad thread, input injection, sticks, pointer mode, test display |
| `circle.h`, `place.h` | abilities placed on the ground: which button does what (testable), and the client's side of it |

Special bindings: `MENU`, `BAGS`, `MAINMENU`, `QUESTS`, `TRACKER`, `TELEPORT` open our screens, `ITEM<id>` uses a bag item, `OVERLAY` toggles the test display, `NONE` does nothing.

## The bridge

Flash mods cannot see our DLL, and injected F13/F14 keys never reach Flash. So:

**DLL to UI.** `bar.xml` holds all settings. `state.xml` is polled every frame: `s` in front goes up with every writing, so that the UI (`SwlPadState`) can leave the rest alone while it stays the same, `t` held trigger, `m` screen (0 none, 1 settings, 2 bags, 3 main menu, 4 quests, 5 quest list, 6 teleport, 7 gear, 8 abilities, 9 shop, 10 dialogue, 11 minimap, 12 target menu, 13 HUD layout, 14 keyboard, 15 chat; the later ones up to 32, the addons, 34, the hotbar, 35, the controller, and 36, the currencies, stand in `SwlPadBar.start`), `c` settings version, `n` number of presses, `k` the last 8 buttons, `u`/`i` item-use counter and item id, `v` the three ids before that one, oldest first, 0 for none or older than a second, since two can come between two looks of the UI (1 to 9 are actions such as targeting and following, 40 to 46 our own commands on a slot, see `ui/SwlPadOwn.as`), `o` newest addon line in `say.xml`, `h` newest chat line in `chat.xml`, `p` presses on the cross hotbar (a count times 16 plus the place), `y` changes of the typing bar, `w` 1 while it is open plus 2 while the game's chat window is hidden, plus 4 while the keyboard or mouse was used last, `g` the number of this opening while a screen has the whole pad (0 otherwise), `d` the same number for the menu for a person beside the game (0 otherwise), `e` 1 while the developer's stage is on 2 if it also hides names, 3 while the player plays for a film and only names are hidden, `mk` the number of `marks.xml` that is there, 00000 for none ([map.md](map.md)), `b` the buttons to draw (1 PlayStation, 2 Xbox) ([stage.md](stage.md), [showcase.md](showcase.md)). It has a fixed length and is overwritten in place, so a half-written read cannot be misparsed.

**UI to DLL.** The UI logs through the game's logger; the DLL reads new lines of `ClientLog.txt`:

- `set <n> Section.Key=Value` saves a setting
- `screen <n> <number>` asks for the pad because the game opened something we have a screen for
- `data <n> key=text` tells addons about the game
- `addon <n> <name>` asks for the page of an addon; the DLL writes it to `addon.xml` with the same number `n`: settings, groups and texts
- `command <n> <number> words` passes on a chat command of an addon (see addons.md)
- `hidden <n> 0|1|2|3` says whether the game's chat window is hidden: 2 if our typing bar stands in for it, 3 while it is open for a moment to send a line, which `veil.h` keeps from being seen
- `chatline <n> <number> done|again` says what became of a finished line of the typing bar: it went to the game, or it was not sent and waits in the bar
- `enter <n> now` sends the line the UI has put into the game's chat input. `en` in `state.xml` is that number times ten, plus 1 if Enter was pressed and 2 if not; only then the UI says `chatline`. A line in `typed.xml` is proof enough that somebody wrote it, for three Enters and for as long as it is there; otherwise a press of the last 10 seconds is needed (`pressed.h`). `probe <n> now` goes before the Enter with which the UI tries the way, so that it uses up no press. With `DirectChat=1` (`direct.h`) such a line is marked and goes to the client without its chat window; `q` in `state.xml` says what became of it, see chat-input.md
- `type <n> /tell Somebody ` opens the typing bar with this in it
- `look <n> <dx> <dy>` turns the view a little towards the chosen person, `look <n> use` then presses the use key; only with tab targeting on and no screen open
- `deep <n> <opening> 0..3` says whether the open screen has a step to go back from (1), and whether it wants the left stick itself in `z` instead of as a D-pad (2, a screen with `analog()`; the right stick is in `z` for every full window, where `SwlPadScroll` passes it on to the screen's `roll(lines)`); `back <n> <opening> <press>` that the UI has dealt with Circle, which was that press
- `now <n> <opening> <screen>` says that the UI went to another of its screens by itself; 256 is added for one beside the game. Chat, map and screens beside the game are handled differently in the DLL, so it must know. It answers by changing `m`, which `SwlPadBar.onState` recognises as an echo. If the DLL closes a screen within 0.6 s of the game opening another one over it, the UI asks for the new one again
- `beside <n> 0|1` says whether our map window is open beside the game, so that Escape has something to close
- `stage <n> <screen> <deep> <names hidden> <last press> <let through>` tells the stage how things are, twice a second and on every change; `stage <n> no <screen> <why>` refuses a screen, `stage <n> stop <why>` ends it. `stage <n> play <names hidden> <what goes on> <reports handed in>` is said instead while the player plays for a film: 1 a fight, 2 a loot window, 4 a conversation, added up. Sent only while it is on
- `dev <n> <job> ok`, `no <why>` or `over` answers what `tools/dev` asked of the UI: a line `<D n= i= c="cost 60"/>`, or for the small UI `c="page open perf"`, in `say.xml`, between those for the chat ([stage.md](stage.md#commands-from-a-shell-toolsdev))
- `press <n> <key>` closes the screen and taps that key once (`NONE` only closes)

`<n>` counts up because the game merges identical consecutive lines. The line prefix must match exactly, so chat text cannot pass. `set` accepts only known sections and plain values. `press` refuses Alt and Ctrl, except Ctrl+R (send mission report) and Ctrl+Shift+F1 (reload the UI).

`swlpad.ini` is the only place settings are stored.

## The settings file

`store.h` has a thread of its own for it, with low priority. The controller's thread also turns the keys of the hotbars, so it reads and writes none of these files: it hands over what is to be saved (`want`), and looks in each round whether there is a new text (`news`). `number` gives one setting as it is now, also while it still waits to be written.

- The file is looked at twice a second. It is opened in such a way that nobody can be writing it meanwhile. Saved as Unicode it is understood, and the next change writes UTF-8.
- A change is written to `swlpad.ini.new`, which then takes the place of the old file. If that does not work it is tried every 50 ms for 2 seconds. Then the player is told (`troubles` in `core.cpp`), whatever `Notices` says, and the UI gets the values of the file again.
- Empty or damaged for a second: the text that was read last goes back, what was there is kept as `swlpad.ini.damaged`. Taken away while the game runs, it stays away.
- `swlpad.ini.bak` is the file as it was when the game was started. It is made once in a game, never from a damaged file, and it is what counts if the file is damaged or missing at the next start. If the file has become less than half as long, somebody has shortened it or it was cut off; nobody can tell, so what was in the copy goes to `swlpad.ini.older` first. By hand: close the game, delete `swlpad.ini`, rename the copy.
- `bar.xml`, `say.xml` and `addon.xml` are written by the same thread. `c` and `o` in `state.xml` go up only when the file they speak of is there.
- Of two games from one folder only the first writes: both interfaces read the same `state.xml`. So do the files for what is typed and said, the wells and the marks. A place in shared memory says who has them and when that one last said that it lives, which it does twice a second while its window is there (`first.h`). After 15 seconds of silence, and 3 more to be sure, the other takes over: a game that hung when it was closed can lie there for hours. If it wakes up after all it is the second. A game that is over never costs the next one that time (`holder.h`): at its end, in a crash and when it ends itself the loader notes that it is over, and the next one also sees a process that is gone or told to end, a number that belongs to a younger program by now, and a window that is gone (a second after the last sign of life).
- If a file hangs while the core is replaced, its hooks and its addons go all the same, and only its code stays loaded. Its thread writes nothing any more when it wakes up. The addons get 35 seconds to go, as Perf needs up to 30 to put everything back; the loader's thread waits for that, none of the game's.

What is saved while somebody plays is not flushed to the disk, as that can hold up the whole disk. Only the copy is, at the start.

## The chat

`chat.h` puts itself in front of the handler each tab of the game's chat window has for new messages. It finds that handler by the class name the compiler left in the program, checks that it looks as expected, and passes every message on. If it finds nothing, our window stays empty and the game's stays visible. Each tab keeps its latest 120 lines (`history.h`), of which those of a fight go first. All of them go to `chatall.xml`, and what came since that was written, but at least the latest 40, to `chat.xml`, both only on this computer. The client's thread hangs a line onto a list and never waits; a thread of ours with lower priority sorts the lines in and writes the files, and the one that reads the controller only wakes it ([why](performance.md#the-chats-files-2027-01-01)). `chatfiles.h` takes the files away when the game ends or starts and when the launcher starts ([what is there how long](problems.md#is-my-chat-kept-on-the-disk)); a new core still finds them. The log gets names of tabs and channels, never messages. A line said in the fraction of a second in which the core is being replaced is missed.

**Links** (`links.h`): items and shared builds in a line go to the UI as numbers with their place in the text, everything else is plain text; see [chat-links.md](chat-links.md). `insert <n> [Name]` puts the name of an item into the typing bar. A link the game itself makes while its window is hidden (`share.h`) goes there as well; the UI hears of it in `typed.xml`: `m` is the name, `k` a count and the numbers as in `chat.xml`.

The UI hides the game's window only after two test lines: one with it visible, one without.

**Typing** (`typing.h`): the client gets keys from `PeekMessageA` and asks `GetAsyncKeyState`, `GetKeyState` and `GetKeyboardState`. The core wraps those four imports. While the typing bar is open, keys from the keyboard become text and the game sees none of them; keys the pad presses carry our tag and pass. A `WH_GETMESSAGE` hook sees messages fetched by other modules too. The game has hotkeys that act on key-up, so a key whose press was taken is kept from it until it is up. The text goes to the UI in `typed.xml` (number `y` in `state.xml`). A finished line goes to `Chat.SetChatInput`, then the UI asks for one Enter (`enter <n> now`). The first line of a session is preceded by `/padecho`, a command of ours that does nothing, to learn whether this works with the game's window hidden. Typed text is not logged.

## The camera's limit

`zoom.h` finds the code that reads `Camera_MaxZoom` in the running program, and through it the table of the client's constants and the camera's own copy of the limit. About once a second it makes sure both hold the wanted value, and puts them back when the core stops. A limit the game has set itself, for scenes that force a view, is left alone. If the place is not found, nothing is changed. This is the only game value we write.

## The mouse pointer

In pointer mode the core blanks the game's pointer (`cursor.h` wraps the client's `SetCursor` and `ShowCursor` imports) and draws the game's current cursor picture (`pointer.h`) at `GetCursorPos` in the finished frame, alpha blended, with a pipeline state of its own swapped in and out so the game's is untouched. An unreadable cursor becomes an arrow made in code; a device that refuses our shaders gets a simple ClearView arrow. Blanking does not change `CURSOR_SHOWING`, so detection keeps working. While you aim it is the other way round, the client hides its pointer and we may keep the real one visible, see [movement.md](movement.md). The real mouse takes over after several small movements, not after one jump.

## UI (`ui/`)

ActionScript 2, drawn entirely in code.

| File | Job |
|---|---|
| `SwlPadBar.as` | entry point: hotbar, link to the DLL, screen switching, hiding game displays |
| `SwlPadBag.as`, `SwlPadHub.as`, `SwlPadMenu.as` | bags, main menu, the menus Settings and Controller |
| `SwlPadAction.as` | what stands in the slots of a hotbar: pictures, counts, cooldowns, range, for any number of slots; `SwlPadBar` says where they are and how they are lit |
| `SwlPadHotbar.as`, `SwlPadCross.as` | the Hotbar window, and the bar as a drawing in it ([menus.md](menus.md)) |
| `SwlPadPicker.as`, `SwlPadSide.as`, `SwlPadActions.as` | choosing what a slot or button does: the list, its column of groups, and what there is with a sentence for each |
| `SwlPadRows.as`, `SwlPadMenuRows.as` | rows of settings in a window, and which setting is shown where |
| `SwlPadQuests.as`, `SwlPadTrack.as`, `SwlPadQuestData.as` | quest window, quest list on the HUD, and the quest facts both use |
| `SwlPadGear.as`, `SwlPadGearFigure.as`, `SwlPadGearStats.as` | character screen: what it does, the drawn sheet (figure, main stats, name), all stats |
| `SwlPadBuilds.as`, `SwlPadBuildView.as`, `SwlPadBuildFacts.as` | the page of saved builds, the same one in the character screen and in the abilities window: what it does, the drawn preview, and what is in a build and differs from now |
| `SwlPadSetKey.as` | a saved build in a slot of a hotbar, part of `SwlPadAction`: its picture, whether it is worn, putting it on, saving a new one. The slot holds `TAG` and a number made of the name (from 10,000,000 on, far above the game's own) |
| `SwlPadSets.as` | the game's saved builds: whether its list can be believed, names, places, refusals |
| `SwlPadClaim.as` | delivered items and rewards from PvP ([hud.md](hud.md)) |
| `SwlPadInspect.as`, `SwlPadInspectView.as` | what another player wears: when it comes and what is asked of the client, and the drawing ([inspect.md](inspect.md)) |
| `SwlPadPlace.as` | the line above the hotbar while such an ability waits for its place |
| `SwlPadSkills.as`, `SwlPadSkillsView.as` | abilities window: rules and buttons, and the window around the trees ([abilities.md](abilities.md)) |
| `SwlPadSkillTree.as`, `SwlPadSkillNode.as`, `SwlPadSkillPanel.as`, `SwlPadSkillFacts.as` | its trees with lines and cursor, one picture in them, the side panel, and the names, levels and texts |
| `SwlPadAnima.as`, `SwlPadAnimaView.as`, `SwlPadAnimaMath.as` | anima allocation, a tab of the abilities window: rules and buttons, drawing, arithmetic; see [anima.md](anima.md) |
| `SwlPadShop.as` | vendors |
| `SwlPadCraft.as` | crafting: the bench and the buttons; `SwlPadCraftFacts` its rules, `SwlPadCraftView` and `SwlPadCraftPanes` the drawing, see [crafting.md](crafting.md) |
| `SwlPadBuy.as` | the game's instant purchase as a list that any window can open |
| `SwlPadTalk.as`, `SwlPadTalkAsk.as` | the controller in the game's conversation window, and the yes / no questions of the game |
| `SwlPadTravel.as` | teleport list |
| `SwlPadPoints.as` | the next ability and skill point on the experience line ([hud.md](hud.md)) |
| `SwlPadLeave.as` | leaving the game with one question instead of two ([menus.md](menus.md)) |
| `SwlPadCfg.as` | list of settings, defaults and actions; sends changes |
| `SwlPadAddons.as`, `SwlPadAddonData.as` | the window of the addons: list, page and card; and the page as the DLL sends it, or from `bar.xml` if it does not answer |
| `SwlPadTo.as` | where a line of the chat goes, fixed when it is chosen ([chat-input.md](chat-input.md#where-a-line-goes)) |
| `SwlPadWrite.as`, `SwlPadChat.as` | chat keyboard; chat commands, and lines of addons for the chat window (`say.xml`) |
| `SwlPadLog.as`, `SwlPadSend.as`, `SwlPadCast.as`, `SwlPadDodge.as` | chat window, how a finished line gets to the game, cast bars, whether your dodge is ready |
| `SwlPadMouse.as` | clicks of the real mouse on our displays, see [movement.md](movement.md) |
| `SwlPadSpot.as`, `SwlPadSpots.as`, `SwlPadSpots2.as`, `SwlPadSpots3.as` | the real mouse in our windows: rows, grids, tabs and drawn buttons of any window; and what single screens have besides |
| `SwlPadMapMouse.as`, `SwlPadMiniMouse.as`, `SwlPadMouseTag.as` | the mouse on our map and on the game's minimap, and the name beside it, see [map.md](map.md) |
| `SwlPadHint.as` | help lines with button pictures: write "Cross: open", get the picture. The one place that knows PlayStation from Xbox, see "Buttons" |
| `SwlPadEdge.as` | a text with a dark edge, for places without a ground of their own |
| `SwlPadData.as`, `SwlPadFeel.as` | live game data for addons; hits and other events for the rumble addon |
| `SwlPadTouch.as` | tells the core which presses in a menu led nowhere, were refused or worked, for how they feel |
| `SwlPadArt.as` | shapes, text, font choice |
| `bare.sh` | compiles the UI with nothing of the game in it, as a release has it |
| `addgame.sh` | then adds fonts, icons, map signs and maps from the local install (`addfonts.py`, `addicons.py`, `addmapicons.py`, `addmaps.py`); `addgame.cs` is the same for Windows |

A screen has `show(bool)`, `press(button)`, `frame()` and `stop()` (disconnect game signals), and sits in `SwlPadBar.screens` at its `m` number. The DLL owns opening and closing; the UI may switch between screens by itself.

**The mouse in a window.** `SwlPadSpot` walks the clips of the open window once and finds what it knows: `SwlPadList` (`mc.list`), `SwlPadCells` (`mc.cells`), tab strips (`base.tabs`), buttons in a help line (`btn` on the picture) and loose key pictures. A new screen made of these needs nothing more. A click is a press of the controller's button: to choose a row the cursor is put beside it and moved there with the D-pad, so the screen does all that belongs to it. `mc.modal = this` (or `true`) on a small window over the screen: while it is visible only what is in it reacts. Anything else goes into `SwlPadSpots["s" + number]`, or into a method of the screen itself: `spot(px, py)`, in coordinates of `_root`, answers undefined or `{key, box or rect, left, right, wheel(notches), drag(px, py)}`, all functions optional. `key` tells places apart; with `""` there is no frame, only nothing behind it reacts. `left` comes at the press, `drag` with every movement until the button is let go. `roll(lines)`: the wheel over a screen with a long text.

**Escape on the keyboard.** While anything of ours is open, `typing.h` keeps that press from the game, down and up. The DLL closes the screen, however deep, and pushes the button 99, which no screen gets: `SwlPadBar.escaped` then closes what waited under a question of the game, with the game's window behind it, and the map beside the game. Each goes through its `show(false)`, the same way out as Circle on its first page, so a question is never answered with yes. Typing comes first: in our typing bar, the on-screen keyboard and a text field of the game beside ours, Escape only leaves that. The controller's own Escape carries our mark and is not touched. `test/escape.sh`, scene `escape`.

**Buttons.** Everywhere in the code, in texts and in `btn` for the mouse, a button has its PlayStation name. Whether Xbox pictures are drawn is decided by the DLL (`pad::pictures` in `mapper.h`, from `ButtonPictures` and the kind of controller) and told in `b` of `state.xml`; only `SwlPadHint` knows it. For pictures use `SwlPadHint`, `SwlPadArt.key` or `SwlPadArt.glyph` (in a clip of its own): these remember what they show, and `SwlPadHint.repaint` draws them again when it changes. In a line of help a shape in the middle of a sentence is written `{Cross}`. In a plain text field that is the name instead, through `SwlPadHint.words` where the text is made, or `SwlPadArt.named` for a label that is written only once.

**Options, and Circle held,** close a screen however deep as well, and push the button 98 for the same reason. The map beside the game stays.

**Circle.** A screen with inner steps (a question, a sub-page, a small menu, something being carried) also has `deep()`, true while there is a step to go back from, and `back()`, which leaves exactly one and draws the screen again. `SwlPadBar` asks `deep()` every frame and tells the DLL when it changes. While it is true the DLL hands Circle to the UI, which calls `back()` and answers; otherwise Circle closes the screen without asking. Nobody can be trapped: Options closes at once, holding Circle for 0.7 seconds closes, and so does a Circle that gets no answer within half a second (the log says which). The lines carry the number of the opening from `state.xml`, so a late one about an earlier screen changes nothing; the flag is also forgotten when a screen opens or closes and when the UI starts anew. Screens beside the game (`askLight`) keep the old rule, Circle closes them.

**The menu for a person beside the game** (screen 12, `Menu::share` and `SwlPadTargetMenu`) is the one exception: it has steps, so its opening has a number too, in `d` of `state.xml` while `g` stays 0, and `SwlPadBar.steps` is whichever of the two there is. `g` alone still means "the whole pad is ours". It also takes less than the others: Triangle is never its own, and Cross only after the D-pad was used in this opening (`picked`), which the UI shows by marking no row until then (`list.cold`). The DLL ends it when a slot of the hotbar is used and when the player walks on for 4 seconds after his last choice, at once and in the same round, so that no Cross in between can count; the UI ends it for everything only it knows (`over()`: a fight, another target, a window of the game, 10 seconds without a press). `call()` decides between the two ways: beside the game only while the player aims and no window of ours has the pad. If the client ends aiming because of its own menu, `keep()` gives it back once, and asks for the whole pad if the client refuses within half a second. Which windows are full and which are not is a question of what a wrong press costs: questions of the game stay full and wait while you aim, see popups.md. Tests: `test/light.sh`, scenes `people` and `target`.

## Bag items

The DLL cannot use items. For an `ITEM<id>` slot it raises the counter, and the UI calls the game's `UseItem` once, only if the game allows that item on a shortcut bar.
