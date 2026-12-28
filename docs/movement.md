# Free camera and kept targets

Two settings: `FreeCamera`, off until switched on, and `KeepTarget`, on since 2026-12-28 (it only matters for enemies chosen with the D-pad). Everything below about the client was read from the installed program file, not seen in the running game, unless it says so. Addresses are those of the file, base 0x400000.

## What the client does
- **The camera hangs on the character.** The action camera (0x270C9B0) keeps an angle relative to the character's heading (+0x5C); the view is heading, then that angle, then the tilt. A swing back to 0 while walking exists and is held off by +0x64.
- **While aiming, the character is glued to it.** The movement code (0xA2E830, once a frame) asks whether the client is in its aiming state (5). If so it copies the camera's rotation as the goal, and while walking turns the character to it with one function (0x8353C0) and sets the angle to 0. Standing, it turns the character only once the angle is large, and takes the same amount off the camera's angle, so that the view stands still.
- **When not aiming it does none of that**: the character walks along its own heading and the camera goes round it. So a free camera is a part of the client; it is just never on while the reticle is.
- **The reticle picks the target.** The mouse handler of the aiming state (0xAB1510) looks for what is under the reticle. An enemy who is not the target becomes it (call at 0xAB1A42). When the reticle has left the enemy, a timer starts and then the target is dropped (call at 0xAB24E8). Both use the function that sets the enemy target (0x6217B0); the UI's `SetTarget` ends in it too (through 0x6223F0, called at 0xBE812E). For friends the client has a flag "chosen by the player"; for enemies it has none. This explains the 6 of 16 targets lost in the live game.
- Asked for the current enemy target while aiming, the client answers with that same target (0x9C5540), not with whoever is under the reticle. So abilities *should* go to a kept target. What the server demands (facing, a cone around the aim) cannot be read here.

## What is built
`src/patch.h` finds places by their exact bytes, each of which must exist exactly once, and leads single calls through our code. If one byte differs, nothing is touched and the log says so. With both settings off nothing in the client is changed at all. Switching off, or a new core, puts the calls back and waits until no game thread is in our code.

**Free camera** (`src/legacy.h`, arithmetic in `src/steer.h`): one call in the movement code (0xA2F2D7), after the client's own checks whether the character may move. There we clear its "turn to the camera" flag for this frame and, if the stick is out, turn the character towards camera + stick with the client's own function, taking the same angle off the camera. The controller then holds only W. Positions and speeds are never written.
- Turning takes about a quarter of a second for half a turn. On a mount the client's own turning speed applies.
- Where the client itself would not turn somebody (stunned, scenes, special vehicles) we do not either.
- Fighting changes nothing by itself. An ability key turns the character at once to the middle of the screen, where the reticle is; it is never turned to an enemy, the aim stays the player's; it stays so for 0.7 s after the key, or up to 8 s while it casts. The stick still walks the way it points, sideways or backwards if need be. The key waits up to 50 ms for the turn, so the ability starts with the right facing.
- The right stick, its speed and its inversion are untouched: it still moves the camera by the mouse.
- Real keyboard keys keep their meaning, but relative to the character: S walks backwards.

**Kept target** (`src/keep.h`, only with tab targeting): the three calls named above. `KeepTarget=1`: the call for "nobody under the reticle" is always skipped while there is a target, and the call for "another one" goes through, except for whoever the reticle already rested on when you chose somebody else. `KeepTarget=2`: The one behind `SetTarget` tells what the player chose. While that is the target, the reticle's two calls are skipped. Choosing another replaces it, Circle lets go. If the game changes the target in another way, for instance on a successful cast, the choice is forgotten and the reticle works as always. The UI lets go of an enemy who is dead or more than 45 m away; it never chooses the next one. It works for targets chosen with the D-pad; without tab targeting the setting has hardly any effect.

## How sure is it
| Part | Confidence | Why |
| --- | --- | --- |
| The places are found, led through and put back | high | `test/wine.sh findchat` does it on a mapped copy of the installed client |
| Our code keeps to the client's conventions | high for the calls, medium for the whole | the same test runs all four with a made-up character and target; the client's turning function is replaced there |
| The reticle no longer replaces the target | high | these are the only two calls in the reticle's code that change an enemy target |
| Camera free, character walks to the stick | good | the same state the client is in when not aiming, and its own turning function |
| Other players see it properly, no jerks | unknown | the function also reports the new heading, as it does when aiming |
| Abilities hit a kept target outside the reticle | unknown | the client passes on the kept one; the server decides |
| 0.7 s and "casting" are right for all abilities | guess | the list of running commands with type 4 is read as "casting" |

## Trying it
Changes: Controller settings (hold Create, press Options), page Sticks for the free camera, page Targeting for the kept enemy. Then look at `swlpad.log` (`move:`, `keep:`) and `ClientLog.txt` (`target:`) in the game folder. Best in a quiet place, one setting at a time.

1. **Free camera on.** `move: free camera on`. If it says `this client is not as expected`, nothing was changed.
2. Stand and turn the right stick: the camera circles, the character does not turn.
3. Pull the left stick towards yourself for two seconds: the character turns round and walks towards the screen. `move: stick 180, character 0 off, walked 3.0 m 0 off, camera moved 0`. "off" means degrees away from where the stick points; anything under about 10 is right. If "character" is far off, something turns it back; if only "walked" is, the server or another part of the client disagrees; if "camera moved" is large without the right stick, the camera follows.
4. Then left, right, and in circles; the camera must not jump.
5. Walk towards the screen and use an ability: `move: attack, facing the middle of the screen, turned 170, 0 left`. "0 left" means that it was turned before the ability started.
6. **Keep the chosen enemy on**, with tab targeting: `keep: on`. Choose an enemy with the D-pad (`keep: chosen`), then move the reticle over another: `keep: the reticle is on another, yours kept`, and the target display does not change. Look away for some seconds: `keep: the reticle left your target, still kept`.
7. Attack while the reticle is on somebody else: who loses health?
8. Kill it: `target: let go of ..., dead`. If `keep: your target is gone or was changed by the game` appears earlier, tell us what you did just before.

After a game update run `test/wine.sh findchat` first.

## The real mouse

`src/mouse.h`; three settings, all on: `FreeMouse`, `IgnoreMouseButtons`, `ShowMouse`. The client uses no pointer lock. When aiming begins it captures the mouse, puts the pointer in the middle (0xAB0140) and hides it; every movement turns the camera by its distance from there, and the pointer is put back (0xAAF6B5). Moving a hidden pointer is what makes Wine and XWayland lock the mouse to the window (inferred from how they work, not measured).

While a controller is in use and the client shows no pointer, its `SetCursorPos` and `GetCursorPos` deal with a pair of numbers of ours. The right stick moves that pair and posts a `WM_MOUSEMOVE`; movements of the real mouse are dropped as they leave the queue, and the controller's mouse buttons get the pretended place. The real pointer is not touched.

- With a pointer up (Toggle HUD, the game's windows, login) nothing is changed. Holding a mouse button there hides the pointer too; that is recognised by the button and left alone
- `IgnoreMouseButtons`: presses of real buttons and turns of the wheel are dropped too, and the client's questions which buttons are down are answered with "none". Those of the controller carry our mark and pass. The end of a press the client did hear of always reaches it
- `ShowMouse`: the client has hidden the pointer, and Windows shows an arrow all the same, until two seconds after the last movement, see below. Where that is not possible an arrow is drawn into the picture instead; never both
- The presses are not lost: our own displays get them. The client asks the UI for what is under the pointer only while it shows one, so the DLL writes place, buttons and wheel into `state.xml` (`f`: place in 1/10000 of the window, left button down, presses left, presses right, notches of the wheel, place of the last press; empty while the mouse rests). `SwlPadMouse.as` looks which display is there, a window of ours first (`SwlPadSpot.as`). A slot of the hotbar goes back as `act <n> <key>`, for which the DLL presses that key once; party, quests and chat are dealt with in the UI. While the game shows a pointer, the same code is called by Flash handlers, and abilities go through `Shortcut.UseShortcut` like on the game's bar, since the key of the basic attack is a mouse button. This needs `FreeMouse` and `IgnoreMouseButtons`
- Without a controller, or with `FreeMouse=0`, the client has its mouse as ever
- Known limit: if the real mouse is outside the game when one of the game's own windows opens, the stick may not be able to fetch it. Our own windows need no pointer

**The real pointer** (`src/cursor.h`). The client hides it with `ShowCursor(FALSE)` until the count is below 0 and then `SetCursor(NULL)` (0xB228C7, and 0xC5DB50 in the function at 0xC5DAE0, which also shows it again). It has no `ClipCursor` and reads no raw input. Wine answers by giving the window an empty X cursor. Under Wayland without focus-follows-mouse, a pointer that has gone to another screen still belongs to the game until the next click, and the empty cursor with it (read from the sources of Wine, XWayland and Hyprland). So the client's hiding must not get through:

- The core wraps the client's `ShowCursor` and `SetCursor`. While the arrow should be there, it moves the count up by itself and tells the client the count without its own share, so the client's loops end as they always do. `cursor::shown()` says what the client wants, and everything that asks "pointer or reticle?" uses that instead of `CURSOR_SHOWING`
- At rest over the game it goes after two seconds. Once the mouse is over another screen nothing reports it any more, so the last movement has to say it: it went on over an edge with another screen behind it, or ended close to one, or the game is not in front. Then the arrow stays. Resting right at such an edge therefore leaves it visible, on purpose
- With the pointer of the pointer mode the real one stays blank while the controller moves ours: XWayland can only move a pointer that is hidden. Touching the mouse brings the real one back, and it stays when it goes to another screen
- Everything is put back on the window's own thread when the core goes. If that thread is busy, the next core takes over from window properties

- `test/mouse.sh` plays both ways against a stand-in game that aims like the client, and looks at the cursor the X server really shows (`test/xcursor.py`)

## The view drifts up or down

Three things can do it. `LookStraight` (percent) removes the smaller direction of the right stick unless it is more than that share of the larger one; from there it grows from 0. A stick that rests outside `LookDeadzone` is named in `swlpad.log` (`look: the right stick rests at`): raise the dead zone. And the client has a camera of its own: option "Camera follow" (`CameraFollow`: 0 auto, 1 auto level, 2 never), held at 2 by `SwlPadBar.follow` unless `CameraFollow=1` in `[Settings]`. The client listens to that value (0x4D5390): 0 sets the camera's flag +0x69, 1 also +0x6A, 2 clears both, at once.
