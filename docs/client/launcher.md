# Funcom's launcher (ClientPatcher.exe)

Study of 2026-12-30, by reading only: the launcher was not started, its logs were not opened. Program of 2021-02-01 (sha256 begins 1aea150f394134f3), addresses with base 0x400000. Nothing is built yet; the proposal is at the end.

PROVEN: read in the program or in the Flash sources Funcom ships with the game (`Data/Gui/Custom/Flash/Sources/GUI/Patcher`), or seen when `Patcher.swf` ran in Ruffle against stand-in answers. LIKELY: one step of it is a guess. OPEN: only the real launcher can tell.

## The window

- One window, class `ConanPatcherWindow`, 792 x 692, no frame, centred. It has no child windows: all buttons are Flash. PROVEN
- It is a layered window. Each round of the main loop draws Flash with Direct3D 9 into a picture in memory (0x463690), copies it into a bitmap (0x4635A0) and hands that to Windows with `UpdateLayeredWindow` (0x463790, the only call). Nothing is ever presented through Direct3D. So whoever draws into that bitmap just before the call is in the window, without any hook of Direct3D. PROVEN
- Main loop at 0x404DB0: all messages with `PeekMessageW`, a picture, then `MsgWaitForMultipleObjects` for 10 ms at most. PROVEN
- `GUIFramework.swf` is the root, `Patcher.swf` lies in it as `_root.patcher`. The object of the window is at [0xB793FC] (its HWND at +0x110, the bitmap's bits at +0x10C), the Scaleform movie of the root at [0xB84D94]. PROVEN

## Mouse and keys

- Mouse messages count only as "something happened": the place is **not** taken from the message, but from `GetCursorPos` minus the window's corner (0x463AF0, the only call of `GetCursorPos`). Move 0x200, down 0x201 and 0x203, up 0x202, wheel 0x20A; the right button does nothing. PROVEN
- Down and wheel are passed on only if something of Flash lies under that place (`CustomHitTest` of the root). PROVEN
- Keys go to Flash as well. The launcher itself uses only Escape (asks whether to quit). Tab calls a function that does not exist, focus by keyboard is switched off for nearly all buttons. So the launcher cannot be used with keys alone, and sending keys is no way for us. PROVEN

## What there is

| Screen | Controls | Remarks |
|---|---|---|
| Always | Account, Patch notes, Options; minimise, quit; the advertising field below | Account and the advertising field open a web page in the browser |
| Start | Start game | visible only when patching has finished without an error. The game does not start by itself, with one exception, see "The end" |
| Patch notes | text that scrolls, with links | open at the start |
| Options | Repair broken data; language, voice language, resolution, display mode (lists); DirectX 9 / 11; sound, music, full client (ticks); download speed (slider); Reset, Apply | Resolution, DirectX, display mode, sound and voice language apply at once; "Apply" is for the full client and the download speed. DirectX 9 starts `SecretWorldLegends.exe`, a program of its own |
| Licence | text that scrolls; Accept, Decline | only after Start, and only if the launcher asks for it. Accept starts the game, Decline asks whether to quit |
| Questions | Yes, No | quit, language, reset, repair. All are the same clip, 350 x 200, answers along the bottom 45 |
| Windows' own message boxes | OK and the like | already running, `LocalConfig.xml` missing, DirectX out of date, game cannot be started |
| Error reports (dialogs 149, 150) | comment and **an e-mail address** | only after a crash of the launcher |

The Info window and the button of the item shop are left over: no code opens or shows them.

**No login.** There is no field for a name or a password in `Patcher.swf` or in the program's dialogs; the account is entered in the game. The one thing personal is the e-mail address of the error reports, so we keep away from any dialog with a text field. But name, password or a key for the login **can be given to the launcher on its command line or in the variable `ACHAPATCHERCOMMANDLINE`** (0x401560); it keeps them in memory (0x9124D4 and behind) and hands them on, with a key of its own, to the game (0x401DA0). None of these is ever read by us, nor may it get into a log.

## The end

Start sets a mark and closes the window (0x44B180). Then the loop ends, and only then the game is started with `ShellExecuteExW` (0x4033A0, 0x401DA0). If the launcher was itself given something to hand on (mark at 0xB7922F, set at 0x401BB0), it behaves otherwise: when patching is done it closes and **starts the game without any press** (0x44AFC8), and it stays without a window until the game ends. That is Funcom's doing and works the same without us. So we have to let go of the controller when the window is gone, not when the process ends. PROVEN; which of the two happens for this player is OPEN, as neither command line nor logs were looked at.

If the DirectX 11 program cannot be started, it tries the other one.

## Steam

- The overlay draws where a program presents its picture. The launcher never does, so no overlay is to be expected over it. LIKELY
- With Steam Input off, as our README asks, the DualSense should reach the launcher as it reaches the game: same Proton, same prefix, and there the DLL opens it directly. LIKELY
- With Steam Input on, Steam may also move the mouse or send keys with the controller while the launcher is in front. Then a press could count twice. OPEN

## Proposal: the controller

**A DLL of its own, `swlpad_launcher.dll`.** The loader's part is a few lines: if the program is `ClientPatcher.exe` and `Launcher` in `swlpad.ini` is not 0, start a thread that loads this DLL, and nothing else. No core, no addons, no live reload. If the DLL is missing, all is as today. Later versions of it need no new loader.

**Two entries in the launcher's own import table, no change of its code:**

1. `UpdateLayeredWindow`: once a picture, on the main thread, after Flash is done. Here we look at the controller's state, read what is shown, draw our marks into the bitmap and carry out a press.
2. `GetCursorPos`: answers as always, except while we carry out a press. A press is move, down and, one picture later, up, given to the window's own procedure, with the middle of the chosen button as the place. The pointer on the desktop does not move, and the mouse works as before.

**What is shown is read, not guessed.** The launcher's own function for reading a Flash variable (0x515160) tells whether the options, the licence, a question or a list is open and whether a button is off. Only numbers and yes/no are read, no texts.

**Before anything is done:** size and date of the program, the bytes of every function used, class and size of the window, and names and places of all buttons have to be as expected. Otherwise nothing is hooked or drawn, and `swlpad_launcher.log` says what differed. The same if a value makes no sense later on. When the window is gone both entries are put back and the controller is closed.

**Buttons**

| | |
|---|---|
| D-pad, left stick | the next button in that direction |
| Cross | presses it; in a list: takes the line |
| Circle | closes the list, answers No, closes the options; otherwise the launcher's own question whether to quit |
| Square | options |
| Triangle | shaders, see below |
| Right stick | scrolls patch notes and licence |

- A frame around the chosen button and one line with button icons in the empty strip at the bottom. Both appear with the first touch of the controller and go when the mouse is moved.
- Start is chosen once it is there. **Cross counts only if it was let go before, with the launcher in front and the button to be seen for half a second.** So a press meant for Steam starts nothing.
- For the licence nothing is chosen until the player moves. Questions begin at No.
- Only with the launcher's window in front. The controller can be unplugged and plugged in again.
- Message boxes: Cross is Enter, Circle is Escape, only for boxes of the launcher without a text field.
- The controller is read by `hidpad.h` and `dualsense.h` as they are; the few lines for XInput move from `core.cpp` into a file both use.

## Proposal: shaders before the game

**It does not work today.** `swlpad_shaders.exe` only compiles what it is handed. The list, the choice of what is missing and the writing of the files are in the addon, which waits until the running client has said which options count. Whether that can be known without the game is answered in [shaders.md](shaders.md) by another study (not finished when this was written).

If it can:

- The free place left of "Account" gets "Shaders: 3,000 of 66,317 left" and Triangle "Prepare". Nothing starts by itself. While it works: a bar, the number, Triangle "Stop".
- The work is done by the second process, not in the launcher. It gets a mode `prepare` that finds what is missing, makes it and writes it. The launcher only starts it, reads three numbers and says "stop". If it crashes, the launcher does not notice.
- **One at a time.** The addon already opens `shaders.bin` so that only one can write, and a half written entry at the end is overwritten. But if it finds the file taken, it adds nothing for the rest of that session. So:
  - Start (as soon as the window closes) says "stop". The shader in work is finished, which took up to 2 s for the slowest, then the file is closed.
  - The addon asks for the same stop at its start and tries again for some seconds before it gives up. That is new, and needed also for a game started without our launcher part.
  - Continuing while the game runs stays the addon's work, as today; it knows when there is a fight.
- The process must end with the launcher: Steam counts the game as running while anything of it still runs.
- No line at all while Perf or its switch `ready` is off, or the helper is missing.

## What can be tested without the launcher

| | how |
|---|---|
| Places, order of the buttons, lists, questions, what closes what | the installed `Patcher.swf` in Ruffle, offline, with stand-in answers. Tried in this study: options, a list, reset, No, quit all work, and the values we want to read are there |
| Loader, both entries, press, drawing, window in front, unplugging, the end, "not as expected" | a stand-in program with the same class, layered window, loop and `GetCursorPos`, on an invisible screen |
| Bytes and addresses | against the installed file, without running it |
| **Not at all** | reading Flash variables in the real program, whether the controller gets through under Steam, message boxes, the licence, Windows |

So the first start of the real launcher is a trial. If it goes wrong: `Launcher=0`, or delete `swlpad_launcher.dll`.
