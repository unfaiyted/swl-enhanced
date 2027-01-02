# Funcom's launcher (ClientPatcher.exe)

Study of 2026-12-30, by reading only: the launcher was not started, its logs were not opened. Program of 2021-02-01 (sha256 begins 1aea150f394134f3, time stamp 0x60184D21, size in memory 0x7FD000), addresses with base 0x400000. What was built from it stands below, under "The controller" and "Start by itself"; its first run in the real launcher is under "Tried in the real launcher". The part about shaders is a study only.

PROVEN: read in the program or in the Flash sources Funcom ships with the game (`Data/Gui/Custom/Flash/Sources/GUI/Patcher`), or seen when `Patcher.swf` ran in Ruffle against stand-in answers. LIKELY: one step of it is a guess. OPEN: only the real launcher can tell.

## The window

- One window, class `ConanPatcherWindow`, 792 x 692, no frame, centred. It has no child windows: all buttons are Flash. PROVEN
- It is a layered window. Each round of the main loop draws Flash with Direct3D 9 into a picture in memory (0x463690), copies it into a bitmap (0x4635A0) and hands that to Windows with `UpdateLayeredWindow` (0x463790, the only call). Nothing is ever presented through Direct3D. So whoever draws into that bitmap just before the call is in the window, without any hook of Direct3D. PROVEN
- **It stands in the middle of the whole screen** (`GetSystemMetrics` 0 and 1, 0x462E29), not of what the taskbar leaves free, and it is not kept on top. At 1920 x 1080 and 150 % Windows gives it 720 lines: the window is at 14 to 706 and the taskbar begins at 672 (Windows 11) or 680 (Windows 10), so it covers the last lines. PROVEN by reading and reckoning, not seen on such a computer
- **It knows nothing of scaling:** nothing about it in its manifest, no call for it. Windows enlarges the picture and gives the program all places (`GetCursorPos`, `GetWindowRect`, messages) in the program's own measure, so they fit together. It asks for no touch or pen messages either, so a finger comes as a mouse. The manifest says `asInvoker`, so Windows keeps no second copy of the files it writes. PROVEN by reading
- The class of the window has `CS_DBLCLKS`: the second press of a double click comes as 0x203. PROVEN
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

## The guard

Our part runs in somebody else's program, and a fault of ours would come back at every start. So each start leaves a note (the box `swlpad/logs/launcher-0.box`, [logging.md](../logging.md)), and the loader decides with that of the start before (`src/guard.h`, no Windows in it, tried start by start in `test/guard_test.cpp`; with the real loader in `test/guard.sh`):

| The start before, with the same `swlpad_launcher.dll` in the same `ClientPatcher.exe` | This start |
|---|---|
| ended in its own way | with us |
| is still open | as there: with us, or without us if it is without |
| ended otherwise before it had run well for 20 seconds, or at any time in our part, also if it closed in order afterwards | without us |
| our part let go by itself, because the window stood in it or it was slow | without us |
| was without us, after one bad start | with us again |
| was without us, after two bad starts in a row | without us, until there is another version, or `/padlauncher` in the game |

- **While it runs** the controller's thread looks at the launcher's. More than 2 seconds at the same place in our part, or five pictures within 10 seconds for which our part needed more than 50 ms each, and it lets go of everything as at the end. Pictures do not count while the whole computer was late, and neither does sleep. A launcher that stands in its own code is only noted in the log: letting go would not help.
- **Closing it is never a bad start,** however soon. Ending it with the Task Manager or switching the computer off within the first 20 seconds does look like a crash; that costs one start without our panel, and a good one clears the count.
- **The launcher's thread never waits for us.** It writes no file and starts no program: lines of the log and the work of our buttons go into memory, and a thread of ours does them. What it holds is a lock for copying one line.
- **The launcher's process may still be there while the game runs,** without a window. It writes its note once a second, so `/padlauncher` changes it in that program first and in the file second. A new installation takes the note away: our part gets its chance again.
- After the second bad start the core says so once in the game, as the launcher has nothing of ours that could.

How a launcher can end, and what the guard makes of it. Funcom's launcher has a crash handler of its own, so "it closed in order" proves nothing. The loader therefore watches the same places as in the game (the last exception handler, `ReportFault`, `TerminateProcess`, `ExitProcess`), from just before our part is loaded, and passes everything on unchanged. "Ours" is: the launcher's thread while it is in our part, a thread of ours, or code of ours. Each row is played in `test/guard.sh` with a stand-in that has such a handler (`test/launch/ends.h`), unless it says otherwise:

| The launcher | in the first 20 seconds | later |
|---|---|---|
| crashes in our part; its handler ends it by `ReportFault` and `ExitProcess`, by `ExitProcess` alone, by `TerminateProcess`, or after a window of its own; or it has none | counts | counts |
| crashes in our part, a handler in its own code catches that, and it closes in order | counts | counts |
| crashes in a thread of ours | counts | counts |
| `abort()` in our part | counts | counts |
| a stack overflow in our part | counts | counts if a handler still ran; not played |
| a fast fail in our part (Windows asks no handler) | counts | **not seen** by anybody in the process |
| stands in our part for 2 seconds ("does not respond") | our part lets go; counts | the same |
| crashes, or gives up, in its own code | counts: nobody can tell whose fault it is | not |
| is ended from outside: Task Manager, "End now" of Windows, power cut | counts | not, unless it was in our part |
| is closed, by its window, by Start, or by `ExitProcess` or `TerminateProcess` with a number that is no error | not | not |
| updates itself and starts anew | not. Another `ClientPatcher.exe` also begins with a clean note | not |

One bad start costs one start without our panel. Only two in a row keep it out.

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
| `src/guard.h`, `src/outside.h` | whether our part is loaded at all; what the player is told in the game |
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
- **With the controller:** D-pad down from the lowest row. The same rules as for every other button: nothing by itself, only after letting go, half a second after any change. Not during a question or at the licence.
- **With the mouse:** a hook for the messages of the launcher's own thread (`SetWindowsHookEx`, `WH_GETMESSAGE`) sees them before the launcher does. Presses and the wheel on the panel are taken out. For moves over it the launcher is told a bare place. So the link of the advertisement below cannot be opened by mistake. A press that began elsewhere, as when the window is pulled, goes on untouched. Without this hook there is no panel.
- **Without a controller** nothing is moved to learn where things are. The panel is painted by the launcher's own numbers (`_x`, `_y`, `_xscale`, `_yscale`), and the first move of the mouse has to agree with them before a button of the launcher is ever pressed. The mouse on our own buttons does not wait for that: what it meets is what was painted. The launcher is then read ten times a second.
- **One click is one change** (`launch::Click`, `launch::hit`). Each button takes clicks on its words and on the room around it, half way to the next one. What counts is the place in the message, where it was pressed, not where the pointer is by the time the launcher looks. The pointer may move 12 places between down and up. The second half of a double click changes nothing, nor does clicking on and on faster than twice a second. Over a button the pointer is a hand.
- **Until the Flash is known for sure** the hook for the mouse changes nothing, and the launcher gets every message as it came. If our part still waits after 10 s, the log says for what: "still waiting after 10 s: the buttons in the Flash cannot be read (the Flash was read 40 times). Windows is on for 1133 hours".
- **No click is lost in silence:** the log says "a click on start by itself did not count" with the reason and the place, twenty times in a run at most. Reasons: a double click, let go elsewhere or outside of the window, beside the buttons, it had only just come (the buttons for a newer version and for the question about the last game, in their first half second). Each click that counts has a line, too, with the place in the message and that of the pointer. And if the button goes down where ours are seen and no message comes, the log says what lies there: the taskbar, another window, or the launcher's own.
- **Nothing of the launcher has to agree first.** Until 0.1.0-pre.8 a click counted only once the launcher's Flash had said that the pointer is where we believe it, on two of its pages only, and half a second after any change of its buttons. A player without a controller who never got that far had dead checkboxes, without a word. Our panel is painted and hit by the same numbers, so none of it is needed for the mouse.
- **Above the taskbar** (`launch::lifted`): with the first picture, and only then, the window goes up as far as needed, by 16 lines over the top of the screen at most; the launcher's own corner buttons begin at 26. With fewer than about 715 free lines for the whole screen (1920 x 1080 at 175 %) our lowest row does not fit; then the window can be pulled up by hand, and the settings in the game have the same switches. The log has the window's place, the free lines and the real height of the screen.
- **`swlpad.ini` cannot be replaced** for a moment, as when a virus scanner looks into the new file: tried again, after 0.3 s written in its place, and given up after two seconds. The game may run at the same time and save a setting of its own: whoever changes the file has a turn (`src/settingsfile.h`) from reading it to putting the new one, so neither undoes the other's change. The core never waits for that turn, it tries again like for a file that is held; the launcher's own thread has nothing to do with it. A damaged or empty file is not touched: the game puts its last good text back. If it fails as well the panel says that it is not saved and the log has Windows' number. The tick is always read from the file again, by the rules the game reads it with: of two lines with one name the last counts.
- **An advertisement after all:** if most of the field is solid for a second, the panel leaves it free, with its link, and only the line with the hints stays.
- **Its ground is 95 % black**, as the desktop behind may be bright or dark.
- **A newer version:** a line "Update to 0.2.0 is there" and two smaller buttons, 614 to 635 down, reached like the first with D-pad or mouse. The left one, "Update now", asks in a message box of Windows, which the controller answers like the launcher's own, and starts `swlpad/swlpad_update.exe` ([release.md](../release.md#update-now)). When that has everything ready, our part closes the launcher with `WM_CLOSE`, as its own Quit does (0x44B160; Start sets a mark at 0x8EC5EA before that, and without the mark no game starts). PROVEN by reading, not tried in the real launcher. The right one, "What is new", opens the page of that version in the browser. The question to GitHub runs on a thread of its own, at each start of the launcher, but not twice within a minute (`swlpad/update.txt`), only in a version that was released, and not with `Updates=0`. More in [release.md](../release.md#the-version). Whether a browser opens from the real launcher under Proton has not been tried.
- **"Update automatically":** a checkbox at the right end of the line with the hints, 585 to 747 across and 645 to 665 down, the lowest thing for the D-pad. Off at first. What it does: [release.md](../release.md#update-automatically).
- **"Show news":** a checkbox before it, 470 to 575 across, `LauncherNews` in `swlpad.ini`, 0 at first. The page with Funcom's news (`m_Notes`) is open whenever the launcher starts. With 0 it is closed once, by a press on the launcher's own "Patch notes" (`launch::Tidy`), which closes and opens it as ever. So nothing is painted over it, and the picture behind is Funcom's own. It is a press without the player, as only "Start by itself" is one, too: move, look twice, down, up, away, only on the first page, only when the launcher itself says the pointer is there, never while the player holds the mouse button, and given up after ten seconds. Without a controller the launcher's own numbers say where the button is. The tick opens or closes the page at once. Seen in the real launcher under Proton on 2026-12-31: the page closes by itself.
- **"Start by itself":** a checkbox before that, see [below](#start-by-itself).
- **"Report a problem":** a small button, 333 to 459 across and 565 to 585 down. It starts `swlpad/swlpad_update.exe report`, a window of its own ([report.md](../report.md)). After a game that did not close properly there is a line with a question and "Yes", "Not now", "Never ask" (`AskReport=0`), once for that game. It is no message box and stops nothing; "Start by itself" waits ten seconds for an answer, then goes on.
- `Launcher=0`: no panel, no hook, nothing.

**Left as they are:** the community links stand in one text with "Server Status", which the launcher loads from the web. They cannot be taken out without reading and changing that text, so nothing is done there.

**Kept free for the shaders:** the space below our button, 469 to 747 across and 614 to 634 down, and the line beside it. How many shaders are still to make is not shown: only the running game knows which options count, and `shaders.bin` alone does not tell. It would need the addon to write the number into a small file when the game ends.

## Start by itself

`AutoStart=1` in `swlpad.ini`, also a checkbox in our panel (352 to 467 across, before "Show news") and in both settings. Off at first. Not tried in the real launcher.

- **What the player sees:** the line below the name says "Starts by itself when ready", then "The game starts in 3", 2, 1, "now", and beside it "Hold [L1] or Shift to stay here" ("Hold Shift" without a controller). Then Start is pressed, once in a run of the launcher (`launch::Starter`), in the same way as the page with the news is closed (`launch::Poke`): move, look twice, down, look, up.
- **Held off:** Shift, or L1, for two seconds without a break, from the moment our part is loaded until the press. The panel says at once "This time it does not start by itself", and that holds until the launcher is closed. While the key is down nothing is counted, so a hold begun in the last moment is in time. It is looked at by the controller's thread, also while the launcher stands still; L1 only while the launcher is in front and only if a controller is read (not with `Mode=2`). Shift counts everywhere on Windows; under Proton probably only while the launcher is in front, so click it first.
- **It counts only while all of this is so,** and from 3 again after any break: the first page is shown; Start is there and on, which is so only when patching has finished without an error; no question, licence or message box; the launcher's own button says that DirectX 9 is not chosen (if it says nothing, that is a no); our panel is in the picture (an advertisement that takes its place stops it); the launcher is not minimised; the player presses nothing.
- **Updates of this mod come first.** With "Update automatically" it waits until GitHub has answered and the new version is in, or has failed. While "Update now" asks or runs it waits, also if the launcher is opened again before the window of that update has gone, and after an update that was not finished it does not start. A newer version that is only offered does not hold it up, or it would never start until that is installed.
- **Not after a game that ended within a minute.** `swlpad/started.txt` (empty) is there from the start of a game until it has run for a minute (`src/firstminute.h`): the core makes it and takes it away, only with `AutoStart=1`; the launcher makes it, too, when it presses Start, for a game that ends before the core runs. If it is there, the panel says "The last game ended at once, so press Start yourself". A game left on purpose within the minute counts as well.
- Not while the game is running, and not while the panel says that `swlpad.ini` could not be changed, as the countdown would not be seen. Switched on in the panel, it counts from the next start of the launcher on, and the panel says "On: the next time the launcher opens, the game starts"; switched off, at once, and it says so for ten seconds.
- **Without the launcher in front** it starts all the same: whoever does something else while the launcher patches wants just that.
- The licence that may come after Start is never answered.

## Clothes, weapons and figures

`FetchExtras=1` in `swlpad.ini`, on at first, also buttons in our panel and a line in the game's settings. "Full client" leaves out every file that is in none of Funcom's packages, and that is most clothes, weapons and figures. The game fetches each when somebody wears it or stands there, and the picture waits for it, or a boss cannot be seen ([loading.md](loading.md#a-file-that-is-not-there-yet)). So for whoever has the full client they are one more step of the launcher's download. What is said of the launcher's code is PROVEN by reading, unless marked.

**What one new player asks the server for:** 8,551 files, about 1.0 GB to download and 2.7 GB on the disk, once: figures 1,953 (438 MB), clothes 4,633, weapons 1,965 (counted from the index and the lists of 2027-01-01; the sizes of files that are here already are reckoned back). Some of them that player might never have met, and would then not have asked for. Later only what a patch brings.

**Which files** (`src/extras.h`), figures first, then clothes, then weapons, the small ones first in each:

- Figures: models made in `gfx\character` and `gfx\gear` (what is neither clothing nor weapon); every model that the look of a monster or a person names, wherever it was made (1010201, 1,794 looks: 213 more files, 44 MB, mostly doors, turrets and banners; of bosses none was missing in the list before); and the things that may lie in every zone, `gfx\location\generic\asset\item`, with the boxes of loot (some hundred, 16 MB).
- Make-up, scars, beards, tears and the like, with the figures: what is put on a body is described by 13,925 packages (1010226), which name lists of models, and some textures directly. 165 of these stand in no list: one of them, a scar (9281828), stopped the game for half a second on a Steam Deck on which everything in the lists had been fetched. With nine more files from lists made elsewhere that packages name: 86 files, 3.3 MB missing on one PC (`readWear`).
- Not: the rooms and things of dungeons (873 files, 258 MB missing on one PC), as long as nobody has measured that they cost stops ([trials](../trials.md)); everything else of the zones (12,273 files, 2.0 GB); what neither a list nor a package names (28,356 files, 4.0 GB): by their names in the client's own table of names (1000010) mostly old rooms, streets and first versions of clothes, LIKELY never wanted. What the server puts into the world by the number of its model, without a look, cannot be known beforehand: a boss's shield in the Polaris (7039496) is one.
- **Not the soft shadows** of the zones (1010043), though a first version had them: 42,348 small files, 181 MB, an hour and more, and by far the most requests. They were there because a loading screen could wait two minutes for one that never came. With Perf's `givenup` it does not ([loading.md](loading.md#a-file-that-was-given-up-2027-01-01)). What is left is little: the thing has no soft shadow until its picture is there, and a loading screen waits as long as the pictures in view take to load, 4 KB each. LIKELY, not measured. Without `givenup` one that never comes still costs up to two minutes.

**Both, the tick and the files.** Nothing is fetched, nothing held and nothing said on the panel unless "Full client" is ticked in the launcher's options **and** is there: of the meshes and textures in Funcom's packages no more than 50 may be missing. So nobody is fetched for who has taken the tick away, and a tick that was never applied does not count. The tick is read where the launcher itself asks for it: the value "FullClient" of the setting "SelectedBundleGroups", in its table of settings in memory (`order::Launcher::ticked`). The options window changes it at once (`0x44C690`), so it is asked for twice a second, on the launcher's main thread, and a change counts in the same run. Nothing else is read from there. If it cannot be read, nothing is fetched, and one line in the log says so. `swlpad/fullclient.txt` holds 1 or 0 for the game, whose settings then say "Needs Full client in the launcher's options".

**Run twice in the real launcher** (Steam Deck, 2027-01-01, without the soft shadows, which came in later). The look went over 23,294 lists in 6.6 s. 1,103 files (10 MB) came in 90 s, then a pause and a normal end. Against a copy made before: 1,111 entries that were missing are here, no other entry changed, nothing overlaps, and all new meshes are whole. Textures with flag 4 are packed anew by the launcher, so they no longer fit their checksum; Funcom's own old ones do not either (88 of 92). Most went to the end of the newest `rdbdata`, **60 into gaps of the older ones (00 to 15)**, whose sizes stayed. In the second run the Wi-Fi carried nothing for two minutes: after 30 s Start was free again and the panel said why, but the launcher's window then stood still four times for 10 s and more (see "How fast").

**How long Start is held.** Until all is there, and for five minutes at most in one run of the launcher, all in all (`fetch::HOLD`). After that it is free, and the rest loads beside it while the window is open; pressing Start ends it. "Start by itself" starts then.

**So as not to be a burden for Funcom's server.** These rules are in the code and the tests (`fetch.h`, `fetch_test.cpp`):

- Never more under way than the launcher's own number (`HTTPMaxConnections`, usually 5), and never more than 5.
- Each file is asked for once in a run, whatever became of it. One that failed is asked for again a day later at the earliest, then after a week, then no more until a patch changes it.
- Two failures in a row: half as many at a time. Four in a row: the end for this run.
- Each 20 answers are compared with the first 20. Four times as slow: half as many at a time; still so with one at a time: the end for this run. A slow line with large files does not count as that.
- Nothing twice, nothing that is in no list, nothing beside a running game.

**The time shown** is reckoned from what came in the last minute, by files rather than MB: measured in the launcher on a Steam Deck (129 requests in 14 s, five connections) it takes 0.30 s until the server answers, whatever the size (one in ten over 0.53 s), and then 0.10 s for 106 KB. So each file counts 300 KB on top of its size. That was 9 files and 1,080 KB a second; for all 8,551 files a quarter of an hour. Once a minute the log has files and KB a second, and how long a file took from our order to its being here.

**What the player sees.** When the launcher is done and files are missing, a strip lies over Start (43 to 747 across, 445 to 502 down): "Clothes, weapons and figures: 1,200 of 8,551 files, about 4 min" (or "Start comes back in 4 min", if that is sooner), a bar that goes with it, "Pause", "Play now anyway", and that the picture can stop for a moment in the game until all is there. On the panel: both sizes, and "Do not fetch"; once Start is free "You can play now. The rest loads while this is open: 3,000 files, about 6 min". Start cannot be pressed meanwhile, by mouse, keyboard or controller.

- **"Play now anyway"** is one press: Start is pressed for the player (`launch::Play`), the rest goes on next time, and nothing is held again in this run. Neither of the two buttons is over the place of Start, and with the controller nothing is chosen at first, so a press of habit does nothing. The launcher cannot be used by keyboard; here the first Enter, Space or Tab shows the frame on "Play now anyway", and Enter or Space takes it.
- **Start comes back by itself when** all is there; the tick is taken away; five minutes are over; nothing has moved for 30 s; four files in a row failed (no connection, or wrong checksums); the server gets slow; there is too little room (what is missing and 2 GB more); the player pauses or switches it off; repair or "Apply" begins; the game runs; anything is not as expected; or our part is gone. **Nothing of the launcher is changed to hold it:** our part paints over Start and keeps presses to itself, and asks anew at each picture and each press whether it still may (`fetch::Job::holds`): something has to have moved within 30 s, and our other thread has to have shown itself within 3 s. If we crash, stand, let go (the guard) or cannot be seen, Start is as the launcher made it. Cannot be seen means an advertisement in the field of our panel: with one from the beginning the strip never comes, with one that comes later it is gone after a second (both tried with the stand-in).
- **"Start by itself"** waits until it is done or given up, and then counts as ever: also after no connection, no room or a standstill. Only **"Pause" keeps it off for this run of the launcher**, as holding Shift or L1 does, and the line below the name says "This time it does not start by itself". That stays so if the player then presses "Fetch now"; the next time the launcher opens, it counts again.
- **The connection is lost:** "Connection lost. The rest comes next time.", and "Fetch now" beside it. Nothing new is asked for, as that can make the launcher's window stand still (see "How fast"). If one of the files that were still under way comes after all, the rest is fetched again, and Start stays free (`Job::waiting`). Taking orders back: no function of the launcher for it was found, and its queue is left alone.
- **The second start:** the look whether something is missing takes some hundredths of a second, beside the launcher, and nothing is shown before 0.3 s are over. The first look reads the lists of all models, 342 MB: 3 s on a fast disk, perhaps a minute on a hard disk, and the strip says so.
- **If the server is slow:** "The server is busy. The rest comes next time."
- What failed stands in `swlpad/extras.txt`, what the lists say in `swlpad/extras.bin`. Both can be deleted. With `FetchInGame=1` (on trial, off) what is still missing when the game starts comes at the login screen and on the list of characters, by the same files and rules ([loading.md](loading.md#before-the-world)).
- **Beside a game** the launcher orders nothing more, and our part does not have it write the index either: the game writes its own files into the same one, and the launcher's would be older. Started by the launcher, the game begins only after the launcher's loop has ended. Start the game some other way while the launcher stays open, and the launcher still writes its index when it is closed, as Funcom made it; then files the game has fetched meanwhile may come once more. GUESS, not tried.

**How the launcher is made to do it** (`src/launcherorder.h`). No download code of ours, and nothing written into `RDB`.

| | |
|---|---|
| `0x46F240` | orders one file, as the launcher does at `0x47B34A`: four arguments (kind and id behind 16 bytes of zero; the place in the index; 0; the size). It downloads, checks the MD5, unpacks and writes as with every other file. False: refused |
| `0xB79230` | the source: lock at +0x30, flags +0x88, keys +0xCC (sorted), places +0xDC (28 bytes each) |
| a place | file 255: not here. Flags: 1 in a package, 2 passed over, 0x80 under way, 0x40 failed (gone at the next start) |
| `0xB79260`, `0xB79248` | downloads given up; bytes received |
| `0xB84B2C` | the state of its patching thread, 0xE: done, Start is there. Its error page comes only from state 9, which sets the count of failures back before (`0x45846B`), so a file of ours that fails cannot bring "Not all resources were downloaded correctly" |
| `0xB84C18` to `1A` | marks for repair, compact, "Apply" |
| `0xB7928C` | its table of settings, for the tick: names sorted as in `std::map`, the value at +0x50 (`0x4A8980`, `0x4AAF00`, `0x4AD310`) |
| `0x478900` | writes the index, if something is new and the last time is a minute ago. The launcher does this itself when it ends, so only one that is killed loses anything |

**How fast.** The launcher runs at most `Universe/Client/HTTPMaxConnections` downloads at once (`LocalConfig.xml`: 5; 5 too if it is missing, `0x4195C0`; kept between 1 and 16, `0x467F90`), all in one thread, which looks for new orders at least every 100 ms while something loads. So more than five orders under way only wait, and we have five (fewer if the launcher's own number is lower, `+0xC8` of its download object). Of the 0.4 s for each file 0.3 are the server's own time. In the game on the same Deck the way there and back took 16 to 26 ms, the connections were used again, and each waited 50 to 500 ms between two pieces. In our log that is the time "from order to file"; the way alone Windows tells only to an administrator. That thread does its network work while it holds the lock `0xB84C78`, which the window needs too for its counters, and its curl (7.19.7) cannot limit the time for looking up the server's name. LIKELY that is why the window stands still when the net is gone.

- Only from the launcher's main thread, after a picture, two in one picture and five under way at most. Repair, "Apply" and the end begin on that thread, so never while we are inside.
- After "Apply" up to a second goes by, and then the patching thread takes the source apart **with the state still at 0xE**. So after any press with the options or a question open nothing is touched for 3 s; and once a mark was seen, not before another state was seen and then 0xE again.
- At each picture the source, its tables, the downloads and their thread have to be the ones found when it was done.
- The main thread never waits for a lock: taken means at the next picture.
- Saving takes long (27 MB), so a thread of ours calls it. The main thread lets go only once that thread has the source's lock, and the launcher's own saving at its end waits for that lock (`order::Saver`). That a thread of ours may call it is LIKELY: what it keeps for a thread is made at first use (`0x442FF0`).
- Fifteen pieces of code are compared first (`src/launcherknown.h`). If one differs, only this is left out; the panel and the controller are not touched by it.

**OPEN:** whether the slider for the download speed holds for our orders too; whether the tick is read rightly in the real launcher (read in its code, tried only with a stand-in).

## Shaders before the game: a study, and not to be built now

2026-12-31. Two questions were open. Whether it can be done is answered in [shaders.md](shaders.md#could-they-be-made-before-the-game-runs-2026-12-30-an-answer-for-the-launcher-nothing-built): yes, everything needed lies on the disk. Whether it is worth it, by reading `ready` as it is now and from the times measured for it ([perf-addon.md](../perf-addon.md#shaders-nobody-has-met-yet-variantsbin)); nothing new was measured:

- **There is hardly any time for it in the launcher.** Before Start can be pressed the launcher may be exchanging the sources and the file the shaders are made from, so nothing may be made then. After that the player starts, with "Start by itself" within three seconds.
- **Who plays every day has nothing left to make.** Who is new, or has cleared his shaders, or plays after a change of the sources, waits once: reckoned 30 to 90 seconds with 24 to 8 threads for what holds up the drawing. `ready` does that from the login on, shows it on the character list and lets the player go on. In the launcher it would be the same wait in another place, less the time of the login, which `ready` uses already.
- **What could go wrong is new:** two programs that want to write one file; a program that Steam takes for the running game; and work that lies outside the game but depends on its options.

**Recommendation: leave it.** Nothing was built, and nothing in the launcher opens `shaders.bin` or `variants.bin`.

**If it is wanted after all,** as for computers with four slow processors, then not as proposed on 2026-12-30, where the launcher's program and the game hand `shaders.bin` to each other. Instead:

1. `swlpad_shaders.exe all` writes only a file of its own, `early.bin`, in the form of `shaders.bin`. It never opens the other two for writing. So whatever happens to it, a crash or a full disk, they stay as they are.
2. In the game `ready` reads that file at its start, before it makes anything, and takes over each record that passes the checks it has today (layout of the options, check value of the source, number of the options, content). It writes them with its own `keep`, so there is still one writer. What does not pass is made again. Then `early.bin` is deleted.
3. If the program still runs, the game tells it to stop and waits for nothing: a file it cannot open yet is taken at the next start.
4. It begins only by a press ("Prepare shaders", in the place that is kept in the panel), only once Start can be pressed, and ends with the launcher.

The dear part is the first one: about a third of `t_ready.h`, what finds out which shaders are to be made, has to work without the running client. To know before that: how long the wait at the character list really is on a computer with four processors. That is one look at the log after `/perf shaders clear all`.

## Tests

| | how |
|---|---|
| Rules: twice, held, under the finger, unplugged, stood still, reaching everything; start by itself with each thing that may be in the way, before and in the middle of the press | `test/launch_test.cpp`, with `build.sh test` |
| Bytes, addresses, entries against the installed file, which is only read | `test/launcher_known.py`, with `build.sh test` |
| The same rules against the installed `Patcher.swf`, offline in Ruffle: places, lists, slider, questions, licence, the news, start by itself | `test/launcherui.sh` |
| Loader, broken DLLs, both entries, pressing, drawing, message boxes, the end, "not as expected" | `test/launcher.sh`, with a stand-in (`test/fakelauncher.cpp`) on an invisible screen |
| Pictures of it all, over a bright and a dark desktop, stretched and not | `test/launchersheet.sh`, by hand: the installed Flash from Ruffle as the stand-in's picture, ours drawn over it by the real DLL. Look at `build/launcher-sheet.png` |
| Clothes, weapons and figures: each way in which Start comes back, the clock, the words | `test/fetch_test.cpp`; the launcher's memory, locks and saving: `test/order_test.cpp`, both with `build.sh test` |
| The same with the real DLL: the tick and the files each missing, the tick changed meanwhile or not readable, lost connection, wrong checksum, no room, Start in the middle, repair and "Apply" in the middle, killed, our part broken while it holds | `test/launcherextras.sh`, with downloads made up in the stand-in (`test/launch/files.h`) |
| **Not at all** | a press in the real program, a file ordered there, message boxes there, our panel and the mouse on it there, Windows |

The rules, the installed Flash and the stand-in are each run three times, with the Flash lying in the window as it was drawn, 1.025 times as high, and at x 0.97 + 9, y 1.06 - 11; in Ruffle the 1.025 come from the framework's own three lines (`Stand.lay`). In all of them the frame has to be around the chosen button as it lies in the window.

If it goes wrong: `Launcher=0` in `swlpad.ini`, or delete `swlpad_launcher.dll`. Of `swlpad_launcher.log` these lines are expected: "ready", "the launcher's window is there", "controller: DualSense", "the launcher is as expected", "where things are", then one line for each press.
