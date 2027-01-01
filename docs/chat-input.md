# Keyboard, mouse and the game's own chat window

What the client does, read from the program itself and from its published UI sources, and what our chat does about it.
Addresses are those of the DX11 client installed in December 2026. Nothing here depends on them.

## Keyboard

- The client imports `PeekMessageA`, `GetAsyncKeyState`, `GetKeyState` and `GetKeyboardState`, and no other way to read keys: no `GetMessage`, raw input,
  DirectInput, hooks or XInput, and it looks none of them up by name either. Its built-in browser (`awesomium.dll`) fetches messages itself; our hook on the queue covers that.
- Its window procedure acts on `WM_KEYDOWN`, `WM_KEYUP` and their `SYS` forms, and ignores `WM_CHAR`. Input methods for Asian languages (`WM_IME_CHAR`) are the only path we leave open.
- A key goes to the focused part of the UI first (0xB1D330) and to the hotkeys only if that did not want it (0x436390). That is how the game's own chat line keeps hotkeys quiet.
  Flash reports a focused text field with `SFClipLoaderBase.FlashKeyboardFocusChanged`. We do not call it: it would silence the controller's keys too, and could get stuck.
- **Who has the keyboard.** The chat line, names of chat tabs and the client's own forms are no Flash: `Selection.getFocus()` stays empty while somebody writes there. The client keeps the window that has the keyboard at 0x26C2160 (a weak reference and the window), and behind it a list of earlier ones (0x26C2168 to 0x26C216C, the last one counts); 0xB42EC0 gives the one in use, and none means that keys go to the hotkeys. All Flash windows together are one such window: 0x26C2068 points to what draws them, which keeps it at +0xDC. (The byte 0x25B13D0 only says that something takes text. The chat line sets it too, at 0xB681EB.) Flash also has the keyboard for a button of a Flash window, hence we ask the UI there.
  `focus.h` only looks at these places. `test/findchat.sh` compares it with the client's own function. Until 0.1.0-pre.11 we relied on the UI alone, and 0.4 s after Enter the letters that are keys of a slot (Q, E, Z and C are, too) were lost in the chat line.
- Hotkeys marked `ignore_modal` bring up the game's chat line: Enter, / and the keypad's /, **R** (answer) and **Ctrl+T** (whisper to the target). With its window hidden that line is
  written into unseen, so all of them open our bar instead. Two things in the game's own windows write there too, links of items and of builds: `share.h` leads them into our bar, see [chat-links.md](chat-links.md).
- The middle and the two side mouse buttons are hotkeys to the client.

## Where a line goes

Until 0.1.0-pre.11 the way ("Say", "Whisper") was looked at again with every key, and the receiver of a whisper was the target at the moment of sending. Without a target the way became Say, and the next press said the whisper in public. The rule since then: **what is in the line never changes its way or its receiver by itself.**

- Each unfinished line has a `SwlPadTo` of its own: the way, for whispers and answers the name, for group, raid and cabal which one it was. All of it is settled when the way is chosen, and shown. The line on the screen's keyboard and the ones in the typing bar do not share one.
- If the receiver is gone (no group, another raid, nobody has whispered), `lost` says so in words. Nothing is sent, the line stays, and only choosing (L1 / R1, Tab, a click) ends that. Nothing falls back to Say. Ways that lead nowhere now are left out when choosing.
- **Answers go to a name.** The game's `/reply` means whoever has whispered last, and that can change while you write. So an answer is sent as a whisper to the name that stood in our window when the line was begun. If the game names nobody, `/reply` is used, and not once another whisper has come.
- **The keyboard's lines have numbers** (`i` in `typed.xml`), as the UI may look late: a line that was begun with the answer key, written and sent during one standstill is still an answer. Each press of Tab belongs to the line in which it was pressed (`e`).
- **A finished line stays with the DLL** (`<S>` in `typed.xml`) until the UI says `chatline <n> <number> done` or `again`. `again` puts it back as an unfinished line, also if the DLL says that it pressed no Enter (`en` in `state.xml`); the UI then empties the game's own line, which has the text already. Just before a line goes to the game its receiver is looked at once more, as it may have waited behind a question.
- **A new UI** (change of area, `/reloadui`) finds where the lines went in `_global`, if that is still there. Otherwise a line from before has no receiver until the player chooses. Lines the old UI had not answered for come back instead of being sent, as they may have gone out already. The way chosen last is kept in `SwlPadChatTo`, as a number without a name.
- Names of receivers are in no log and in no line to the DLL, except for "Whisper to ..." in a menu, which writes `/tell <name>` into the bar as before.

`test/ui/scenes/chatto.mjs` has all of it. Looked at as well, and nothing to repair: the small UI writes nothing of the player's, only `/follow` and the beginning of `/padreport`, into the game's own line; "Show in chat" adds a name to the line that is there; the menus for a player and the cabal write the name out at once. With the game's own chat window shown, writing is the game's.

## Mouse

- The client asks the UI whether a clip *with mouse handlers* is under the pointer (`CustomHitTest`, `Mouse.getTopMostEntity(x, y, false)`). If so, the click or turn of the wheel goes to Flash
  and to nothing else; if not, to the world and the camera. Our chat had no handlers, so it was as good as not there.
- **A clip with handlers hears the mouse only where something is drawn into that very clip**, where a text or a picture (of a library, or loaded) lies in it, or a clip in it that has handlers of its own. What a script drew into a clip *inside* it does not count, however solid it looks.
  So a card whose ground, frame and even see-through "hit" box were clips inside it could be clicked on its words only; beside them the click went to whatever lay below. Alpha 0 is fine, `_visible = false` and `hitTestDisable` are not. A text in a button gives its clicks to the button; one outside takes them only if it can be selected.
  Seen by running the client's own search on made-up clips: `test/findhit.sh`. Therefore: `SwlPadArt.target(clip, x, y, w, h)` into the clip with the handlers, before anything else is drawn into it.
- The browser player of the UI tests counts drawings in inner clips, which is why no test had noticed. `test/ui/Strict.as` now follows the client: before each press the driver asks it, and with each picture every clip of ours with handlers is gone over point by point.
- The wheel then arrives as `onMouseWheel(delta)` on the clip under the pointer or its nearest parent with such a function.
- An invisible clip (`_visible = false`) is not found, a fully transparent one is. Ours is switched off while `CharacterBase.IsInReticuleMode()`.

## The game's chat window

It is shown while `chat_group_windows && !chat_group_windows_force_off && (chat_group_windows_force_on || in play and no cinematic)`. `force_off` starts as false in every session, and these set it back:
our own unloading (each change of area and `/reloadui`), closing the abilities window of the game, and sending a line on clients that need the window for that.
We listen to the variable and hide again on the next frame, hide from the first frame after a reload, and give the window back when the DLL does not confirm the typing bar within 12 seconds.

### Kept unseen while a line is sent

The window is not Flash but a native part of the client (`ChatWindow_c`), so there is no clip to fade, and its opacity settings are the player's own and do not cover tabs and scroll bar.
Its input line can only be written while the window is up: `ChatWindowController_c::SetChatInput` (0x5ADF00) returns at once otherwise. So on such a client the UI lifts `force_off` for 1.3 seconds per line,
and `veil.h` makes sure that nothing of it is seen:

- Every part of the screen is drawn by one function (`View::Render`, 0xB3B0E0, called from 0xB1E5FC, 0xB1E7DA and four places in itself) and asked whether the mouse is on it by another
  (`View::HitTest`, 0xB39B80, called from 0xB1C051 and from itself). These eight calls are led through us. For an object whose first word is the table of `ChatWindow_c` nothing is drawn, with everything in it, and nothing is hit,
  so clicks go to what is behind. For everything else the client's function runs untouched.
- The object itself is not changed. It keeps the keyboard and takes Enter, and is back in the next frame when we let go.
- We let go when our chat or `HideGame` is off, the UI unloads (it says `hidden 0`), the world is left, the typing bar is not confirmed, or the core stops. If the window is drawn for more than 4 seconds without a new word from the UI, it is shown too, and the log says so. "Drawn" means that the client would have: it offers hidden parts to `View::Render` as well, which turns them away at once (more than 0 at 0xB8), and those do not count.
- The sites are found by their bytes, the table by its class name. If one of them is not as expected none is touched, and the window shows for a moment as before.

What the player would have read there: messages of channels, whispers and errors in the system channel reach our window through the handler `chat.h` listens to, hidden or not. Some answers do not come that way: "not authorised", talking to a channel one
is not in, answering without a whisper. The client puts those into the tab directly (0x5B4520, entry 7 of the table of `ChatWindowNode_c`) and drops them if the tab has no window. `chat.h` listens there as well and shows them as system lines. Questions are windows of their own and not affected.

### Without the window: the direct way (`DirectChat=1`, off by default)

What happens to a line in the client, once Enter is pressed in the game's chat line:

1. The key goes to 0x438BB0, which offers it to the windows first (call of 0xB1D330 at 0x438C0C; the key is the third value, 1 in `al` means that a window took it) and then to the hotkeys.
2. The chat view (0xF7B010) drops an empty line and hands any other to its tab: `ChatWindowNode_c::OnInput` (0x5B4470, the tab in `ecx`, the text on the stack). Taken from the edit box as it is; no check, change or limit in between was found.
3. `OnInput` gives it to the commands' interpreter (0x5A8520). What that does not know as a command goes to the tab's channel. Rights, channels, text in brackets, flood limits: all of that is in here, or on the server.

`direct.h` joins at step 2, on the same thread and as deep in the client as a real Enter:

- The UI calls `Chat.SetChatInput("/swlpaddirect <number> <line>")` and asks for one Enter as before. The call from there to `ChatWindowController_c::SetChatInput` (at 0xBF314D) is led through us. We take a marked line, everything else goes on untouched.
  If the mark ever got through, the game would see a command it does not know, and nobody would read it.
- The call at 0x438C0C is led through us too. An Enter for which a line waits is taken, and the line goes to `OnInput` of the tab in use (0x5ADD10, or 0x5AE850, the first fitting one, if none is).
- **Once**: the line is taken away and reported as sent before the call; a number is not accepted twice; a line waits 1.5 seconds for its Enter at most and is then dropped.
- **Only what the player wrote**: a line is refused unless send was pressed for it, on the keyboard or on the on-screen one, and unless it begins with `/`, as all lines of our bar do. The exception is `/padecho`, a command of ours that does nothing.
- The answer is `q` in `state.xml`: the number times ten, plus 1 ready, 2 sent, 3 not taken; 0 is off. After 3 the UI sends the line through the window. Without any answer it does **not** send it again, tells the player, and uses the window from then on.
- Before the first line `/padecho` goes ahead this way. If it does not come back, the window is used, and the log says so.
- Every place is found by its bytes and checked; if one is not as expected nothing is touched.

`test/findchat.sh` runs the installed client's own `OnInput` and its search for the tab in use on made-up objects, with recorders in place of the interpreter; `test/direct.sh` runs the whole way in the real DLL. What neither can show is the interpreter and the server
at the other end, and whether a tab counts as "in use" while the window is hidden. That is why it is off until somebody has tried it in the game.
