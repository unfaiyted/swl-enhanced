# Before the world: login, character list, character creation

How the controller works from the first screen on, and what is known about those screens. "Read" means found in the game's files, "seen" means seen in a log of the real game, "guess" means neither.

## The screens

| Screen | What it is | Keyboard (read) | Controller |
|---|---|---|---|
| Launcher (`ClientPatcher.exe`) | a program of its own, started before the game | layered window, Flash (`Patcher.swf`) | a DLL of its own, `swlpad_launcher.dll`, neither core nor addons; not tried in the real launcher yet, see [client/launcher.md](client/launcher.md) |
| Splash picture, loading | native | nothing known | Cross, Circle, Options send Esc |
| Films, media window | Flash or native | Esc closes the media window; the program has an Esc handler for cinematics | the same |
| Login (`LoginCharacterSelection.swf`, `m_LoginWindow`) | Flash; with a Steam account Play, Settings, Credits, Link, Quit, otherwise two text fields and buttons | Enter and Tab, only in the text fields | marks |
| "Connecting", "Loading the character" and errors (`m_Dialog`) | same clip; one button, Cancel or Ok | none | Circle cancels, Cross only closes an Ok |
| Character list (`m_CharacterSelection`) | same clip | Enter plays or creates; up / down while the list has the focus | marks |
| Delete a character | same clip, dialog with a text field | **Enter confirms** | Circle keeps the character |
| Rename | same clip, three text fields | Enter confirms, Tab goes on | pointer |
| The game's questions (`DialogWindow`, `criteria = true`) | Flash, loaded everywhere | Esc | marks |
| Main menu, options, credits, browser windows | the menu and options are native | Esc | pointer |
| Character creation (`CharacterCreation.swf`) | Flash, not in `Modules.xml`, loaded by the program | the wheel zooms, dragging turns the character; Enter creates and Tab goes on in the name fields | marks, see below |

There is no server or dimension screen: the character list always takes the first dimension. An EULA screen was not found among the game's Flash clips. No film files lie in the folder either; whether a film plays at the start was not seen.

"Quit" in the character list is really a logout that the game's authors replaced because it crashed; it ends the program.

## Why our clip did not load

Read in the client (addresses of the build of December 2026). The client keeps a list of UI modules, first its own from `Gui/Default/Modules.xml`, then every `Modules.xml` found under `Gui/Custom`; modules of the second kind are marked as added (byte 0x4D). It reads both lists seconds before the login screens. Whenever something in a criteria changes, 0x4CCA30 decides anew whether a module is on, and there it says in effect: **if the module is added and `guimode` has `GUIMODEFLAGS_LAUNCHER` (4), it is off**, whatever its criteria says. The login screen and the character list always have that bit. So no criteria can work there, neither "always" nor one naming `login_characterselection_gui` (which would be visible, as it is in the same table as `guimode`). In the restart of 2026-12-27 22:46 the game's own clip with that criteria opened and ours did not, which fits.

Most likely the rule is there to keep foreign clips away from the password field. Character creation has another bit (`GUIMODEFLAGS_CHARCREATE`, 8) and the rule does not look at that one, so there our clip may load by the ordinary way.

## The ways, and which one is used

1. **Our own clip** (`src/early.h`). The one call in that check is led through our DLL, which answers "no login screen" for a module named `SwlPadLogin` and passes every other question on. Nothing else about the check changes, other added clips stay out, and no file is touched. It is in place about three seconds before the client reads its modules. If the client's code is not exactly as expected, nothing is changed. `[Settings] LoginClip`:
   - **2, the standard: on the character list only.** Two things have to agree. The criteria of `SwlPadLogin` asks for `login_state == LoginStateWaitingToEnterGame` (6), a variable the client's own main menu asks for too; and our answer is "no login screen" only while the client's login state is 6. The client writes the state (0x427760) and publishes `login_state` right after it, and a change of a criteria's value makes it decide anew, so the clip comes with the list and is unloaded when state 6 is left, forwards or backwards. The password is entered in state 1, and the game empties its field when Login is pressed. (All read, not seen yet.)
     **The criteria must become false between making a character and the list** (found 2027-01-02: after going back our clip stayed away). On the way back the states are 15, 4, 5, 6. When `GUIMODEFLAGS_LAUNCHER` is set anew, in state 4, the client closes the clip of every module (0x4AB200, from 0x4AA3A0) but leaves the module itself marked as on, and a module is looked at again only when its criteria changes between true and false. Creation still has its own bit then, and it is there until the list comes, so `CHARCREATE || (LAUNCHER && state 6)` was true all the way and nobody opened the clip again. Now creation counts only without `GUIMODEFLAGS_LAUNCHER`: false in state 4, true in state 6. (The closing and the order of the states are read and in the log; that the criteria reports only such changes fits the log, but was not read.) `test/ui/scenes/loginback.mjs` plays these rules with the criteria of `Modules.xml`.
   - 1: on the login screen as well. That is a second module, `SwlPadLogon`, with the same clip for all other states. With 2 it is refused like any other added clip.
   - 0: never. An ini from before 2026-12-28 has this value, as it was the standard then, and it is respected.
2. **The D-pad jumps** (`Hops` in `src/front.h`). Used on the login screen and while connecting, until our clip speaks, and again while the clip says it sees nothing it knows. The D-pad puts the pointer on the game's own buttons and Cross clicks as before; where they are follows from the size of the picture, by the same sums as the game's layout code. Which screen it is comes from the client's login state (1 login, 6 character list, 2 to 5 and 7 connecting), and whether the Steam buttons are shown from the client's own flag. No key is sent. On a new screen the pointer goes to Play or Next by itself if the controller has been used and no stick has moved since. Deleting, renaming and buying a slot are not on the way; the stick reaches them. Only four characters fit on the screen; a longer list needs L2 / R2 over it.
3. **Pointer only**, as before, when both are refused.

Only one of 1 and 2 acts at a time: a line `front <n> 1` or `2` from the clip puts the second to rest, and from login state 8 on it has no places to jump to. Own keys on the D-pad in `[FrontEnd]` switch it off.

What the logs say, `swlpad.log` in the game folder first:

| Line | Meaning |
|---|---|
| `login way 1, our own clip: ready, waiting for the client to ask` | the check is led through us |
| `login way 1, our own clip: the client has asked, and was told to let it in` | the client was about to refuse our clip and did not |
| `login way 1, our own clip: has the controller, way 2 rests` | the clip runs and speaks |
| `login way 1, our own clip: refused, ...` | not possible, with the reason |
| `login way 2, d-pad to the game's buttons: possible` / `refused, ...` | the login state was found or not |
| `login way 2, d-pad to the game's buttons: in use, state 1, picture ...` | the first jump |
| `login: the client's state is 6` | which screen |

In `ClientLog.txt` the clip says `login screens: started` and `login screens: sees login` (or characters, wait, question, nothing).

All of this was checked against the installed program file and a stand-in, **not yet in the running game**.

`SwlPadLogin.swf` is separate because `SwlPadBar` needs a character. All clips share one space for class names, so `ui/build.sh` gives its copies of the drawing classes other names. It finds the game's clip by name or by a function only that has, and presses buttons by calling what a click calls.

## Who has the pad

`src/front.h`. The UI says where it is with `front <n> <v>` in the log: `SwlPadLogin` 1 (marks), 5 (marks in character creation) or 2 (pointer), 4 (it sees no screen it knows, so the jumps may help out), and 0 when it goes; `SwlPadBar` 0 when it starts and 3 when it goes. The DLL answers with `l` in `state.xml`: 0 world, 1 pointer, 2 marks.

- Until anybody has spoken, it is before the world. The old "controller link is up" line counts as the world.
- If the game keeps putting the pointer in the middle for a second (reticle), it is the world, even without any UI.
- A 0 in login state 1 to 7 comes from the clip going away with the list, not from the world; the DLL then goes on as if the clip saw nothing it knows.
- After 3 the DLL waits three seconds, as `/reloadui` says it too.
- A new core reads the lines of this session again; a log older than the program is ignored.
- A button held over a change does nothing until it is let go.

With marks: D-pad or left stick moves, Cross presses, Circle goes back, Options opens the game's menu. The right stick takes the pointer, the D-pad gives it back. Otherwise, and without the clip: the keys of `[FrontEnd]`. No other section of `swlpad.ini` counts there, so no letters end up in a name field. Without a pointer on the screen Cross is Esc. `[Settings] FrontEnd=0` switches it all off.

## Character creation

`ui/SwlPadCreate.as`, a part of the login clip. The game's pages stay as they are; a mark shows where we are, and Cross calls what a click would call. Factions, name fields and the buttons at the bottom get a golden frame. Parts, classes, pictures, sex, clothes and size have shapes of their own, so there the control gets the look it has under the mouse (`setState("over")`, which changes its picture and tells the page nothing) and the picture of Cross: at the right end of a row, on the upper right corner of a hexagon. What is chosen keeps the game's own glow, without a Cross. Colours are too small for that and keep a small box.

| Page | Buttons |
|---|---|
| Faction | Left / Right marks a faction, Cross chooses it, Triangle plays its video, Circle or Cross closes that, Circle goes back to the character list |
| Body, outfit | L1 / R1 the parts (or Up / Down in their list), Cross goes to the pictures, the D-pad moves over pictures and colours without changing anything, Cross chooses. Sex and size are below the parts |
| Class | Up / Down, Square goes on |
| Names | Cross goes into a field and on to the next, Circle or moving away leaves it (the field is told, too: the game's `FocusHandler` ignores it when a text loses the keyboard to nothing, and the field stayed lit), **letters need the keyboard**. Square asks, and Cross or Square a second time creates |
| Barber shop, plastic surgeon | the same code; paying needs a second press |
| Everywhere | Square next page, Circle back, right stick turns the character and raises the camera, L2 / R2 zoom, R3 takes the pointer, D-pad or R3 gives it back, Options the game's menu |

- For this the clip says `front <n> 5`. The DLL then also hands on L1, R1, L2 and R2 and writes the right stick into `z` of `state.xml`. With the pointer everything is as it was, the right stick moves it and L2 / R2 are the keys of `[FrontEnd]`.
- A page whose parts are not found is left to the pointer, as is any window of the game's menu.
- The clip never reads a name. Whether three names are there it sees from the game's own button, which is disabled until then.
- Barber shop and surgeon open in the world. Whether `SwlPadLogin` is loaded there depends on the client's `GUIMODEFLAGS_CHARCREATE` (**guess**); if not, they are used with the pointer as before.

## Deleting, buying, private data

- The DLL never sends Enter there and refuses it in `[FrontEnd]`, because it would confirm a deletion. The mark can reach the Delete button of the list, never by holding a direction, and that opens the game's question. In it our buttons only offer Cancel; the Delete button has to be clicked with the pointer.
- With marks, buying a character slot and quitting need a second press; Circle on the list asks for quitting. With the jumps they are clicks of the pointer: buying is not on the way, Quit is, and quits at once.
- Nothing reads the text fields, and names of characters are neither logged nor stored. The log gets `front` lines, one line at the start, and the kind of screen.
- The typing bar for the chat is switched off there, so nothing typed into the game's fields passes through it.

**Taking a picture of the list.** The director for developers ([showcase.md](showcase.md)) can film the list of characters, and only this screen, never the login. While it does, `e` in `state.xml` is 4 and `SwlPadLoginShoot.as` replaces the names of the characters by invented ones and hides how much Aurum there is; no picture is taken before the clip has said that none of the real names is to be seen. After a press of the player's own, and only once for each press, the clip presses "Play" as a click would, with the character that is chosen or with the one in that place of the list. "Create character" is left out, and nothing else is ever pressed. Nothing of this is in a release without the addon `stage`.

## Shaders that are still being made

With `ready` of Perf on, shaders are made at the login, on the character list and in loading screens. If 20 or more are left when the player presses play, `SwlPadLogin` holds that press back and shows how many are made, how long the rest takes, and a button to go on without waiting. Written on 2026-12-30, **not yet tried in the game**.

- The game's button, Enter and a double click all end in one function of its screen, `NextButtonEventHandler`. The clip puts its own in front of it on that one screen and takes it away again when it goes. When all is made, or the player goes on without, the game's own is called: the very press goes through, later. Nobody is let in who has not pressed.
- Cross, Enter (a second time) or a click on the button: go on without waiting, and it does not wait again until the game is restarted. Circle: back to the list; to play, press again. Choosing another character does the same.
- A new character needs no waiting. Neither does anybody if the numbers are missing or have not moved for 20 seconds, so a fault in Perf cannot lock the player out.
- Perf says the numbers in the environment of the game's own process (`SWLPAD_SHADERS`, "done all seconds"), the DLL writes them as `x` into `state.xml`, only in login state 6. The clip says `data <n> shaderwait=1` while it waits, and Perf leaves out its line at the top.
- It reads no text field and no name, only the number of the chosen character, to see whether it is still the same. It needs `LoginClip` 1 or 2; without the clip there is only the line at the top.

**Between zones: possible, not built.** Read in the client, not seen: after the server has sent everything about the new zone the client is in state 9 (WaitingToSendInPlay). Every fifth turn of its main loop 0x427c40 asks whether the zone is loaded and whether files are still being read (the call at 0x427df2), and tells the server only then that it is in play (state 10); the server answers (state 12). So the client has a place of its own for "not yet", and one more reason there would hold the picture before the server is told, while the loop and the connection go on. Against it: from the client nobody can see whether the character already stands there and can be attacked; the client has a time limit of its own (`FlowControl_PlayfieldLoadingTimeout`, its value is in the game's data) after which it goes in as it is; the server may have one too; a jump inside a zone (state 13) does not pass there; and a group would wait for the player.

## Clothes, weapons and figures that are still missing

On trial, only with `FetchInGame=1`. The same window, alone or with a second bar beside the shaders. While `src/ahead.h` fetches files ([client/loading.md](client/loading.md#before-the-world)), six more numbers stand behind those of the shaders in `x`: MB that are here, MB in all, minutes left and 1 (0: not known), how it goes, files here, files in all. Without shaders the first three are 0.

| How it goes | What the window says | The press goes through by itself |
|---|---|---|
| 1 they come | how many files and MB, how long still; that the press on play waits here | no |
| 5 fewer than five are left | the same, but nobody begins to wait for them | no |
| 2 nothing came for 15 s | "Connection lost": play now, or wait until it is back. Then it counts on | no |
| 3 all there | "All there, here we go", for 1.5 s | **yes** |
| 4 no more will come (disk, another index, half an hour without one) | "No more files come now" | no |
| no numbers, or nothing from the DLL for 5 s | "No news of the files" | no |

The button is there in every state but the third, and Cross or Enter presses it, so no fault locks anybody out. It is called "Play now" and has a golden ring when nothing comes, after five minutes, and when more than ten minutes are left. Circle goes back. Who has gone on is not asked again in this game.

Until 2027-01-01 the press went through as soon as the numbers ended, for whatever reason. On the Deck the Wi-Fi was gone for 47 s, and the player was sent into a loading screen without a connection.

## Waiting for a file that was never asked for

Read in the client and shown in a test; nobody has been seen to meet it. When a picture or font for the interface is opened (0xBC2280), whoever wants it sleeps until the file is there, without a limit (0xBC2470). But of all orders for files the client sends off only about 100 in one frame and parks the rest (0x950450), and only the main thread's own round (0x94A810) sends off what is parked. If the main thread itself is the one that sleeps, nobody does.

`src/parked.h` puts a step before that sleep: parked orders are sent off first, in their order, with the client's own two functions. Nothing is loaded that was not ordered. `swlpad.log` says when it happened ("the game slept for a file while ..."). `test/findparked.sh` runs the client's own functions in a mapped copy: with more than 100 orders before it stands still, with ours it goes on.

It is not the freeze at changing characters of 2026-12-30: there the main thread used no processor time at all, here it wakes up again and again.

## Aiming in character creation

Creation runs with the client's login state 12 (in play). Seen live on 2026-12-28: half a second after it opened, and again after every closing of the game's menu, the client hid the pointer (`swlpad.log`: `pointer mode: off`), so nothing could be clicked. `SwlPadLogin.free()` calls `ExitReticuleMode` while the creation clip is there, as the game's barber shop does. `ClientLog.txt`: `login screens: the game was aiming in character creation, pointer asked for`, with `still aiming` if the client refuses. Why the client aims there is not known.

On the faction page the pointer then came back to the middle by itself (reported live on 2026-12-28, cause not known). The marks do not need it: they call the page's own handlers and never click at a place. While creation is open the DLL writes at most 40 lines like this to `swlpad.log`, one a second and only if something happened: `creation: pointer at 900,562 of 1800x1125, moved 340 (our stick 320), put somewhere by the client 12 times, mouse button 1 (ours), shown 1, confined to 1800x1125 at 0,0, front 2 pointer`. Many times "put somewhere" means that the client holds it in the middle; a small "confined to" means that it is locked in; neither, with a large "moved", means something else moves it back.

In the first live run with this (2026-12-28, marks in use, the mouse moved by hand) all of over 14 lines said 0 times: during that run the client did not put the pointer back.
