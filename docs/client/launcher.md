# Funcom's launcher (ClientPatcher.exe)

Study of 2026-12-30, by reading only: the launcher was not started, its logs were not opened. Program of 2021-02-01 (sha256 begins 1aea150f394134f3, time stamp 0x60184D21, size in memory 0x7FD000), addresses with base 0x400000. What was built from it stands below, under "The controller"; its first run in the real launcher is under "Tried in the real launcher". The part about shaders is a proposal only.

PROVEN: read in the program or in the Flash sources Funcom ships with the game (`Data/Gui/Custom/Flash/Sources/GUI/Patcher`), or seen when `Patcher.swf` ran in Ruffle against stand-in answers. LIKELY: one step of it is a guess. OPEN: only the real launcher can tell.

## The window

- One window, class `ConanPatcherWindow`, 792 x 692, no frame, centred. It has no child windows: all buttons are Flash. PROVEN
- It is a layered window. Each round of the main loop draws Flash with Direct3D 9 into a picture in memory (0x463690), copies it into a bitmap (0x4635A0) and hands that to Windows with `UpdateLayeredWindow` (0x463790, the only call). Nothing is ever presented through Direct3D. So whoever draws into that bitmap just before the call is in the window, without any hook of Direct3D. PROVEN
- Main loop at 0x404DB0: all messages with `PeekMessageW`, a picture, then `MsgWaitForMultipleObjects` for 10 ms at most. PROVEN
- `GUIFramework.swf` is the root, `Patcher.swf` lies in it as `_root.patcher`. The object of the window is at [0xB793FC] (its HWND at +0x110, the bitmap's bits at +0x10C), the Scaleform movie of the root at [0xB84D94]. PROVEN

- **The Flash is stretched in height, 1.025 times.** The program asks the framework for `Patcher.swf` to fill the window, and the framework (`GUIFramework/SFClipLoader`, `UpdateClipSize`) puts it at 0, 0 and sets its width and height to those of the window. But the width and height of a clip are those of what is painted in it, not of its stage: there are 675 of 692 lines painted, the last 17 are empty. So 675 become 692. Across nothing changes, as all 792 are painted. Start's middle is not at 474 but at 486, the lower buttons not at 526 but at 540. PROVEN: read in the sources; the same three lines done to the installed `Patcher.swf` in Ruffle give 102.55 %; and a picture of the real launcher, laid over that of Ruffle, fits best at 1.0006 across and 1.0250 in height with shifts under half a pixel
- All `_x` and `_y` inside `_root.patcher` stay as they are, also what `_xmouse` and `_ymouse` say there, so nothing inside it tells that it is stretched. The framework does it again whenever the window's size changes, from what is painted then. PROVEN

## Mouse and keys

- Mouse messages count only as "something happened": the place is **not** taken from the message, but from `GetCursorPos` minus the window's corner (0x463AF0, the only call of `GetCursorPos`). Move 0x200, down 0x201 and 0x203, up 0x202, wheel 0x20A; the right button does nothing. PROVEN
- Down and wheel are passed on only if something of Flash lies under that place (`CustomHitTest` of the root). PROVEN
- Keys go to Flash as well. The launcher itself uses only Escape (asks whether to quit). Tab calls a function that does not exist, focus by keyboard is switched off for nearly all buttons. So the launcher cannot be used with keys alone, and sending keys is no way for us. PROVEN

## What there is

| Screen | Controls | Remarks |
|---|---|---|
| Always | Account, Patch notes, Options; minimise, quit; the advertising field below | Account opens Funcom's account page (`account.secretworldlegends.com`) in the browser. Whether that page still works we have not looked at; the button stays. The advertising field opens whatever page came with the advertisement |
| Start | Start game | visible only when patching has finished without an error. The game does not start by itself, with one exception, see "The end" |
| Patch notes | text that scrolls, with links | open at the start |
| Options | Repair broken data; language, voice language, resolution, display mode (lists); DirectX 9 / 11; sound, music, full client (ticks); download speed (slider); Reset, Apply | Resolution, DirectX, display mode, sound and voice language apply at once; "Apply" is for the full client and the download speed. DirectX 9 starts `SecretWorldLegends.exe`, a program of its own |
| Licence | text that scrolls; Accept, Decline | only after Start, and only if the launcher asks for it. Accept starts the game, Decline asks whether to quit |
| Questions | Yes, No | quit, language, reset, repair. All are the same clip, 350 x 200, answers along the bottom 45. **Which answer counts is decided at each move of the pointer, and in Ruffle by where it was one move before** (`m_PositiveAnswer` in `MultiStateButton`): a single move to No and a click there answered Yes |
| Windows' own message boxes | OK and the like | already running, `LocalConfig.xml` missing, DirectX out of date, game cannot be started |
| Error reports (dialogs 149, 150) | comment and **an e-mail address** | only after a crash of the launcher |

The Info window and the button of the item shop are left over: no code opens or shows them.

**No login.** There is no field for a name or a password in `Patcher.swf` or in the program's dialogs; the account is entered in the game. The one thing personal is the e-mail address of the error reports, so we keep away from any dialog with a text field. But name, password or a key for the login **can be given to the launcher on its command line or in the variable `ACHAPATCHERCOMMANDLINE`** (0x401560); it keeps them in memory (0x9124D4 and behind) and hands them on, with a key of its own, to the game (0x401DA0). None of these is ever read by us, nor may it get into a log.

## Tried in the real launcher

2026-12-30, under Proton, with a DualSense by Bluetooth, by the first version, which took the stage for the window:

- **PROVEN there:** the loader loads the DLL and the launcher runs as before; the version is recognised; the window and the values of the Flash are read ("the launcher is as expected"); the controller is found and let go at the end; the frame is drawn; the right stick scrolls the patch notes.
- **It did not work:** the frame stood up to 14 pixels too high, and every press was dropped with "the launcher did not follow", because the pointer was not where it was believed to be. Nothing wrong was pressed. The reason is the stretching above; the stand-ins of the tests had none. The old code fails in them in the same way, with the same line, once they are stretched.
- **OPEN:** the new version there: that the launcher says where the pointer is (only so can it be learned), choosing, pressing, lists, questions, the licence.

## The end

Start sets a mark and closes the window (0x44B180). Then the loop ends, and only then the game is started with `ShellExecuteExW` (0x4033A0, 0x401DA0). If the launcher was itself given something to hand on (mark at 0xB7922F, set at 0x401BB0), it behaves otherwise: when patching is done it closes and **starts the game without any press** (0x44AFC8), and it stays without a window until the game ends. That is Funcom's doing and works the same without us. So we have to let go of the controller when the window is gone, not when the process ends. PROVEN; which of the two happens for this player is OPEN, as neither command line nor logs were looked at.

If the DirectX 11 program cannot be started, it tries the other one.

## Steam

- The overlay draws where a program presents its picture. The launcher never does, so no overlay is to be expected over it. LIKELY
- With Steam Input off, as our README asks, the DualSense should reach the launcher as it reaches the game: same Proton, same prefix, and there the DLL opens it directly. LIKELY
- With Steam Input on, Steam may also move the mouse or send keys with the controller while the launcher is in front. Then a press could count twice. OPEN

## The controller, as built

**A DLL of its own, `swlpad_launcher.dll`** (`src/launcher.cpp`). The loader's part: in a program named `ClientPatcher.exe` it starts a thread that reads `Launcher` in `swlpad.ini` (0 = off) and loads a copy of this DLL from `swlpad/run` (`src/copies.h`), so that an update can replace it while the launcher is open. No core, no addons, no live reload, no log of the loader. Missing, broken or something else under its name: nothing happens and Windows shows no error. With `Mode=2`, the game's own controls, no controller is read, but our panel is there, with the button to switch back.

| File | Job |
|---|---|
| `src/launch.h` | which button is chosen, and when a press is given on. No Windows calls, so the tests run the same code |
| `src/launchdraw.h` | the frame and our panel |
| `src/launcherknown.h` | the one version of the launcher it was made for: addresses, bytes |
| `src/launcher.cpp` | the two entries, reading the Flash, the controller's thread, message boxes, the log `swlpad_launcher.log` |
| `src/xpad.h` | finding XInput, shared with the core; the DualSense is read by `hidpad.h` and `dualsense.h` as they are |

**Two entries in the launcher's own import table, no change of its code:**

1. `UpdateLayeredWindow`: once a picture, on the main thread, after Flash is done. Here we read what is shown, copy the picture, draw on the copy and hand that over. Funcom's own bitmap is never written to.
2. `GetCursorPos`: answers as always, except once for each message we send ourselves. The pointer on the desktop does not move, and the mouse works as before.

**What is shown is read, not guessed**, with the launcher's own function (0x515160): numbers and yes/no only. A text or an object that comes back is given back unread.

**Where things are in the window is learned** (`Brain::learn`), 1.025 is written nowhere. When a controller is there, the pointer is moved to two bare places in the window, one picture later the launcher is asked where it is, and that gives scale and shift for both directions. A third place has to fit within one pixel. It takes about ten pictures; before that nothing is drawn, chosen or pressed. All places in `launch.h` are the Flash's own, and every one that goes out (pointer, presses, wheel, frame, hints) goes through this map.

- Refused: a scale outside 0.8 to 1.25, any button outside the window, a pointer that does not move or cannot be read. After 20 tries (at least 10 s) nothing more is done and the controller is let go.
- Looked at again: if the pointer is five times running not where it was sent, whatever was under way is dropped and the places are learned anew.
- The log has the numbers once, "where things are: window x = ...", then the launcher's own `_xscale` and so on to compare. A dropped press says where the pointer was sent and where the launcher has it.

**Before anything is done:** date and size of the program, the bytes of six pieces of code, the places of both entries, the size of the picture, and the places of all 21 controls and three panels have to be as expected. Otherwise nothing is hooked or drawn, or it is taken back, and the log says what differed. When the window is gone, both entries are put back and the controller is closed (in the test within 200 ms). It is also closed when the launcher has not been in front for two seconds.

**A press** is move, look, down, look, up, each in a picture of its own. "Look" asks the launcher again: is the same screen there, is the button on, is the pointer where we said, is the wanted answer the one marked. If not, nothing is pressed, or what is down is let go over a bare place, and the log says why.

| | |
|---|---|
| D-pad, left stick | the next button in that direction; on the slider left and right change it |
| Cross | presses it; in a list: takes the line |
| Circle | closes the list, answers No, closes the options; on the first page and at the licence the launcher's own question whether to quit |
| Square, Options | options, and closes them |
| Right stick | scrolls patch notes and licence |

Triangle does nothing and is not shown.

- The chosen button looks as it does under the mouse, plus one thin light line around it. Hints with button icons stand in the last line of our panel, letters instead of shapes for a pad by XInput. Both are there while a controller is connected and go when the mouse is used; the first press after that only brings them back.
- **Pressed twice quickly:** after each press, and after each change of the screen, all buttons have to be let go and half a second has to pass before one counts again. A press in between is forgotten, not kept.
- **Held from Steam:** what is held when the launcher comes in front counts only after it was let go.
- **A question under the finger:** it begins at No, and the press that was under way is dropped. For the licence nothing is chosen until the player chooses. Start is chosen when it appears, but not pressed.
- Windows' message boxes of the launcher: Cross is Enter, Circle is Escape, D-pad the other button, with the same rules. A box with anything but texts and buttons in it is left alone, so the error report with its e-mail address too.

If Steam itself sends keys or clicks for the controller (Steam Input on), a press could still count twice; that cannot be seen from here.

## Our panel

The field below the launcher's box held an advertisement. Nothing comes any more, only a black veil is left (20 to 36 %), through which the desktop shows. Our panel lies there, 16 to 775 across and 549 to 675 down in places of the Flash. It is painted into the copy of the picture; Funcom's files and bitmap stay as they are.

- **What it says:** name and version (in a release its number, otherwise the day it was built), which controller there is, and the hints. Instead of the controller, if it applies: that `swlpad.ini` could not be changed; that DirectX 9 is chosen in the options, with which this mod does not work (yes/no of the launcher's own button, read like all others); that this mod's controls are off in the game.
- **One button:** "Play with: controller" or "the game's own controls". It changes `Mode` in `swlpad.ini`, only that line, as the game's menu does (and writes `Setup=0` if that was still 1: whoever chooses here has answered "How do you want to play?", so the game does not ask it), and shows what the file then says. The controller in the launcher goes on until it is closed, so that it can be switched back at once; from the next start on `Mode=2` keeps the controller out here as well, and the button is for the mouse.
- **With the controller:** D-pad down from the lowest row. The same rules as for every other button: nothing by itself, only after letting go, half a second after any change. Not during a question or at the licence; then it is dark.
- **With the mouse:** a hook for the messages of the launcher's own thread (`SetWindowsHookEx`, `WH_GETMESSAGE`) sees them before the launcher does. Presses and the wheel on the panel are taken out. For moves over it the launcher is told a bare place. So the link of the advertisement below cannot be opened by mistake. A press that began elsewhere, as when the window is pulled, goes on untouched. Without this hook there is no panel.
- **Without a controller** nothing is moved to learn where things are. The panel is painted by the launcher's own numbers (`_x`, `_y`, `_xscale`, `_yscale`), and the first move of the mouse has to agree with them before the button works. The launcher is then read ten times a second.
- **An advertisement after all:** if most of the field is solid for a second, the panel leaves it free, with its link, and only the line with the hints stays.
- **Its ground is 95 % black**, as the desktop behind may be bright or dark.
- **A newer version:** a line "Update to 0.2.0 is there" and two smaller buttons, 614 to 635 down, reached like the first with D-pad or mouse. The left one, "Update now", asks in a message box of Windows, which the controller answers like the launcher's own, and starts `swlpad/swlpad_update.exe` ([release.md](../release.md#update-now)). When that has everything ready, our part closes the launcher with `WM_CLOSE`, as its own Quit does (0x44B160; Start sets a mark at 0x8EC5EA before that, and without the mark no game starts). PROVEN by reading, not tried in the real launcher. The right one, "What is new", opens the page of that version in the browser. The question to GitHub runs on a thread of its own, at each start of the launcher, but not twice within a minute (`swlpad/update.txt`), only in a version that was released, and not with `Updates=0`. More in [release.md](../release.md#the-version). Whether a browser opens from the real launcher under Proton has not been tried.
- **"Update automatically":** a checkbox at the right end of the line with the hints, 585 to 747 across and 645 to 665 down, the lowest thing for the D-pad. Off at first. What it does: [release.md](../release.md#update-automatically).
- **"Show news":** a checkbox before it, 470 to 575 across, `LauncherNews` in `swlpad.ini`, 0 at first. The page with Funcom's news (`m_Notes`) is open whenever the launcher starts. With 0 it is closed once, by a press on the launcher's own "Patch notes" (`launch::Tidy`), which closes and opens it as ever. So nothing is painted over it, and the picture behind is Funcom's own. It is the only press without the player: move, look twice, down, up, away, only on the first page, only when the launcher itself says the pointer is there, never while the player holds the mouse button, and given up after ten seconds. Without a controller the launcher's own numbers say where the button is. The tick opens or closes the page at once. Seen in the real launcher under Proton on 2026-12-31: the page closes by itself.
- `Launcher=0`: no panel, no hook, nothing.

**Left as they are:** the community links stand in one text with "Server Status", which the launcher loads from the web. They cannot be taken out without reading and changing that text, so nothing is done there.

**Kept free for the shaders:** the space below our button, 469 to 747 across and 614 to 634 down, and the line beside it. How many shaders are still to make is not shown: only the running game knows which options count, and `shaders.bin` alone does not tell. It would need the addon to write the number into a small file when the game ends.

## Proposal: shaders before the game

**It does not work today.** `swlpad_shaders.exe` only compiles what it is handed. The list, the choice of what is missing and the writing of the files are in the addon, which waits until the running client has said which options count. Whether that can be known without the game is answered in [shaders.md](shaders.md) by another study (not finished when this was written).

If it can:

- Our panel, below its button (beside a newer version, whose button lies there now, if there is one), gets "Shaders: 3,000 of 66,317 left" and Triangle "Prepare". Nothing starts by itself. While it works: a bar, the number, Triangle "Stop".
- The work is done by the second process, not in the launcher. It gets a mode `prepare` that finds what is missing, makes it and writes it. The launcher only starts it, reads three numbers and says "stop". If it crashes, the launcher does not notice.
- **One at a time.** The addon already opens `shaders.bin` so that only one can write, and a half written entry at the end is overwritten. But if it finds the file taken, it adds nothing for the rest of that session. So:
  - Start (as soon as the window closes) says "stop". The shader in work is finished, which took up to 2 s for the slowest, then the file is closed.
  - The addon asks for the same stop at its start and tries again for some seconds before it gives up. That is new, and needed also for a game started without our launcher part.
  - Continuing while the game runs stays the addon's work, as today; it knows when there is a fight.
- The process must end with the launcher: Steam counts the game as running while anything of it still runs.
- No line at all while Perf or its switch `ready` is off, or the helper is missing.

The place is kept, see "Our panel".

## Tests

| | how |
|---|---|
| Rules: twice, held, under the finger, unplugged, stood still, reaching everything | `test/launch_test.cpp`, with `build.sh test` |
| Bytes, addresses, entries against the installed file, which is only read | `test/launcher_known.py`, with `build.sh test` |
| The same rules against the installed `Patcher.swf`, offline in Ruffle: places, lists, slider, questions, licence | `test/launcherui.sh` |
| Loader, broken DLLs, both entries, pressing, drawing, message boxes, the end, "not as expected" | `test/launcher.sh`, with a stand-in (`test/fakelauncher.cpp`) on an invisible screen |
| Pictures of it all, over a bright and a dark desktop, stretched and not | `test/launchersheet.sh`, by hand: the installed Flash from Ruffle as the stand-in's picture, ours drawn over it by the real DLL. Look at `build/launcher-sheet.png` |
| **Not at all** | a press in the real program, message boxes there, our panel and the mouse on it there, Windows |

The rules, the installed Flash and the stand-in are each run three times, with the Flash lying in the window as it was drawn, 1.025 times as high, and at x 0.97 + 9, y 1.06 - 11; in Ruffle the 1.025 come from the framework's own three lines (`Stand.lay`). In all of them the frame has to be around the chosen button as it lies in the window.

If it goes wrong: `Launcher=0` in `swlpad.ini`, or delete `swlpad_launcher.dll`. Of `swlpad_launcher.log` these lines are expected: "ready", "the launcher's window is there", "controller: DualSense", "the launcher is as expected", "where things are", then one line for each press.
