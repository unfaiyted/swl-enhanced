# Keyboard, mouse and the game's own chat window

What the client does, read from the program itself and from its published UI sources, and what our chat does about it.
Addresses are those of the DX11 client installed in December 2026. Nothing here depends on them.

## Keyboard

- The client imports `PeekMessageA`, `GetAsyncKeyState`, `GetKeyState` and `GetKeyboardState`, and no other way to read keys: no `GetMessage`, raw input,
  DirectInput, hooks or XInput, and it looks none of them up by name either. Its built-in browser (`awesomium.dll`) fetches messages itself; our hook on the queue covers that.
- Its window procedure acts on `WM_KEYDOWN`, `WM_KEYUP` and their `SYS` forms, and ignores `WM_CHAR`. Input methods for Asian languages (`WM_IME_CHAR`) are the only path we leave open.
- A key goes to the focused part of the UI first (0xB1D330) and to the hotkeys only if that did not want it (0x436390). That is how the game's own chat line keeps hotkeys quiet.
  Flash reports a focused text field with `SFClipLoaderBase.FlashKeyboardFocusChanged`. We do not call it: it would silence the controller's keys too, and could get stuck.
- Hotkeys marked `ignore_modal` bring up the game's chat line: Enter, / and the keypad's /, **R** (answer) and **Ctrl+T** (whisper to the target). With its window hidden that line is
  written into unseen, so all of them open our bar instead.
- The middle and the two side mouse buttons are hotkeys to the client.

## Mouse

- The client asks the UI whether a clip *with mouse handlers* is under the pointer (`CustomHitTest`, `Mouse.getTopMostEntity(x, y, false)`). If so, the click or turn of the wheel goes to Flash
  and to nothing else; if not, to the world and the camera. Our chat had no handlers, so it was as good as not there.
- The wheel then arrives as `onMouseWheel(delta)` on the clip under the pointer or its nearest parent with such a function.
- An invisible clip (`_visible = false`) is not found, a fully transparent one is. Ours is switched off while `CharacterBase.IsInReticuleMode()`.

## The game's chat window

It is shown while `chat_group_windows && !chat_group_windows_force_off && (chat_group_windows_force_on || in play and no cinematic)`. `force_off` starts as false in every session, and these set it back:
our own unloading (each change of area and `/reloadui`), closing the abilities window of the game, and sending a line on clients that need the window for that.
We listen to the variable and hide again on the next frame, hide from the first frame after a reload, and give the window back when the DLL does not confirm the typing bar within 12 seconds.

### Kept unseen while a line is sent

The window is not Flash but a native part of the client (`ChatWindow_c`), so there is no clip to fade, and its opacity settings are the player's own and do not cover tabs and scroll bar.
Its input line only exists while the window is up: `ChatWindowController_c::SetChatInput` (0x5ADF00) returns at once otherwise. So on such a client the UI lifts `force_off` for 1.3 seconds per line,
and `veil.h` makes sure that nothing of it is seen:

- Every part of the screen is drawn by one function (`View::Render`, 0xB3B0E0, called from 0xB1E5FC, 0xB1E7DA and four places in itself) and asked whether the mouse is on it by another
  (`View::HitTest`, 0xB39B80, called from 0xB1C051 and from itself). These eight calls are led through us. For an object whose first word is the table of `ChatWindow_c` nothing is drawn, with everything in it, and nothing is hit,
  so clicks go to what is behind. For everything else the client's function runs untouched.
- The object itself is not changed. It keeps the keyboard and takes Enter, and is back in the next frame when we let go.
- We let go when our chat or `HideGame` is off, the UI unloads (it says `hidden 0`), the world is left, the typing bar is not confirmed, or the core stops. If the window is drawn for more than 4 seconds without a new word from the UI, it is shown too, and the log says so.
- The sites are found by their bytes, the table by its class name. If one of them is not as expected none is touched, and the window shows for a moment as before.

What the player would have read there: messages of channels, whispers and errors in the system channel reach our window through the handler `chat.h` listens to, hidden or not. Some answers do not come that way: "not authorised", talking to a channel one
is not in, answering without a whisper. The client puts those into the tab directly (0x5B4520, entry 7 of the table of `ChatWindowNode_c`) and drops them if the tab has no window. `chat.h` listens there as well and shows them as system lines. Questions are windows of their own and not affected.
