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
