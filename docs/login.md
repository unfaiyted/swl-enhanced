# Before the world: login, character list, character creation

How the controller works from the first screen on, and what is known about those screens. "Read" means found in the game's files, "seen" means seen in a log of the real game, "guess" means neither.

## The screens

| Screen | What it is | Keyboard (read) | Controller |
|---|---|---|---|
| Launcher (`ClientPatcher.exe`) | a program of its own, started before the game | not looked at | **not covered**: our DLL is loaded by the game only |
| Splash picture, loading | native | nothing known | Cross, Circle, Options send Esc |
| Films, media window | Flash or native | Esc closes the media window; the program has an Esc handler for cinematics | the same |
| Login (`LoginCharacterSelection.swf`, `m_LoginWindow`) | Flash; with a Steam account Play, Settings, Credits, Link, Quit, otherwise two text fields and buttons | Enter and Tab, only in the text fields | marks |
| "Connecting", "Loading the character" and errors (`m_Dialog`) | same clip; one button, Cancel or Ok | none | Circle cancels, Cross only closes an Ok |
| Character list (`m_CharacterSelection`) | same clip | Enter plays or creates; up / down while the list has the focus | marks |
| Delete a character | same clip, dialog with a text field | **Enter confirms** | Circle keeps the character |
| Rename | same clip, three text fields | Enter confirms, Tab goes on | pointer |
| The game's questions (`DialogWindow`, `criteria = true`) | Flash, loaded everywhere | Esc | marks |
| Main menu, options, credits, browser windows | the menu and options are native | Esc | pointer |
| Character creation (`CharacterCreation.swf`) | Flash, not in `Modules.xml`, loaded by the program | the wheel zooms, dragging turns the character | pointer |

There is no server or dimension screen: the character list always takes the first dimension. An EULA screen was not found among the game's Flash clips. No film files lie in the folder either; whether a film plays at the start was not seen.

"Quit" in the character list is really a logout that the game's authors replaced because it crashed; it ends the program.

## Can our UI load there?

`guimode` has a bit for these screens, `GUIMODEFLAGS_LAUNCHER`, and one for creation, `GUIMODEFLAGS_CHARCREATE`. The game's own login clip is an ordinary module with a criteria on the first, so `ui/SwlPad/Modules.xml` has a second module, `SwlPadLogin`, on both. On the first try in the game (2026-12-27) the client compiled the entry before the login screen, yet the clip never said a word; the criteria was `guimode & (LAUNCHER | CHARCREATE)` then. It now names `login_characterselection_gui`, as the game's own entry does. Not confirmed yet. It has no variable, as some of the game's modules (`TradeController`), so it does not depend on settings that belong to a character. That the client reads added modules before the login is a **guess** until tried; if it does not, everything below marked "without the clip" still works.

`SwlPadLogin.swf` is separate because `SwlPadBar` needs a character. All clips share one space for class names, so `ui/build.sh` gives its copies of the drawing classes other names. It finds the game's clip by name or by a function only that has, and presses buttons by calling what a click calls.

## Who has the pad

`src/front.h`. The UI says where it is with `front <n> <v>` in the log: `SwlPadLogin` 1 (marks) or 2 (pointer), and 0 when it goes; `SwlPadBar` 0 when it starts and 3 when it goes. The DLL answers with `l` in `state.xml`: 0 world, 1 pointer, 2 marks.

- Until anybody has spoken, it is before the world. The old "controller link is up" line counts as the world.
- If the game keeps putting the pointer in the middle for a second (reticle), it is the world, even without any UI.
- After 3 the DLL waits three seconds, as `/reloadui` says it too.
- A new core reads the lines of this session again; a log older than the program is ignored.
- A button held over a change does nothing until it is let go.

With marks: D-pad or left stick moves, Cross presses, Circle goes back, Options opens the game's menu. The right stick takes the pointer, the D-pad gives it back. Otherwise, and without the clip: the keys of `[FrontEnd]`. No other section of `swlpad.ini` counts there, so no letters end up in a name field. Without a pointer on the screen Cross is Esc. `[Settings] FrontEnd=0` switches it all off.

## Deleting, buying, private data

- The DLL never sends Enter there and refuses it in `[FrontEnd]`, because it would confirm a deletion. The mark can reach the Delete button of the list, never by holding a direction, and that opens the game's question. In it our buttons only offer Cancel; the Delete button has to be clicked with the pointer.
- Buying a character slot and quitting need a second press.
- Nothing reads the text fields, and names of characters are neither logged nor stored. The log gets `front` lines and one line at the start.
- The typing bar for the chat is switched off there, so nothing typed into the game's fields passes through it.
