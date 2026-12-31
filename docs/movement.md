# Free camera and kept targets

Two settings: `FreeCamera`, off until switched on, and `KeepTarget`, on since 2026-12-28 (it only matters for enemies chosen with the D-pad). Everything below about the client was read from the installed program file, not seen in the running game, unless it says so. Addresses are those of the file, base 0x400000.

## What the client does
- **The camera hangs on the character.** The action camera (0x270C9B0) keeps an angle relative to the character's heading (+0x5C); the view is heading, then that angle, then the tilt. A swing back to 0 while walking exists and is held off by +0x64.
- **While aiming, the character is glued to it.** The movement code (0xA2E830, once a frame) asks whether the client is in its aiming state (5). If so it copies the camera's rotation as the goal, and while walking turns the character to it with one function (0x8353C0) and sets the angle to 0. Standing, it turns the character only once the angle is large, and takes the same amount off the camera's angle, so that the view stands still.
- **When not aiming it does none of that**: the character walks along its own heading and the camera goes round it. So a free camera is a part of the client; it is just never on while the reticle is.
- **The reticle picks the target.** The mouse handler of the aiming state (0xAB1510) looks for what is under the reticle. An enemy who is not the target becomes it (call at 0xAB1A42). When the reticle has left the enemy, a timer starts and then the target is dropped (call at 0xAB24E8). Both use the function that sets the enemy target (0x6217B0); the UI's `SetTarget` ends in it too (through 0x6223F0, called at 0xBE812E). For friends the client has a flag "chosen by the player"; for enemies it has none. This explains the 6 of 16 targets lost in the live game.
- Asked for the current enemy target while aiming, the client answers with that same target (0x9C5540), not with whoever is under the reticle. So abilities *should* go to a kept target. What the server demands (facing, a cone around the aim) cannot be read here.

## Can it move and look separately?

**Yes.** Read again on 2026-12-31, from the installed program; not yet seen in the game.

- **Two numbers, not one.** The character has its heading (a rotation at +0xA0 of its body), the camera an angle of its own beside it (+0x5C). The mouse changes only the camera's (0x4D5530).
- **What ties them is one flag** in the movement code (local +0x23, set at 0xA2E9CE): 1 while aiming, or if the character itself asks for it, otherwise 0. With 0 the client skips the turn to the camera (0xA2F3E1). So looking one way and walking another is a state the client has itself.
- **Walking follows the heading, not the camera.** W, S, A and D become a direction (0xA2EBD6 to 0xA2ECBC), and that is turned by the character's own rotation (0x838870). The camera does not come into it.

**What the server is told** (0x83B000, `CharDCMoveIIR_t`): place, heading, velocity, turning speed, the way of moving, some flags and the time. **The camera is not in it.** A character that runs towards the screen is, for the server, one that has turned round and runs ahead.

- We turn with the client's own function (0x8353C0), the one it uses itself in every frame to turn you to the camera. It turns the velocity as well, so the two always fit together. How often a message goes is decided by the client as ever
- **Never faster than by hand:** while you walk and aim, the client turns the character to the camera at once, however far that is (0xA2F750, from an angle of 0.001 on). We take a quarter of a second for half a turn; only an ability turns at once, as a flick of the mouse does. The measure is a player with mouse and keyboard: the keys for turning alone have a speed of their own (+0x17C, +0x180), which was not compared
- Place and speed are never written, and no message is made or changed by us

**The dodge knows four ways.** When its key goes down, the client asks which walking keys are down (0x42DFB2: right, left, ahead, back, the first that is; the keys for turning count as well) and sends only that number (0x9C4B30, `ToggleDodge`): ahead, back, left or right of the character. Without a walking key it sends nothing. It asks with `GetKeyState`, so it sees the keys as they were when the dodge's key was pressed, also after a hitch. See [The dodge without a key](#the-dodge-without-a-key) for what that means here.

## What is built
`src/patch.h` finds places by their exact bytes, each of which must exist exactly once, and leads single calls through our code. If one byte differs, nothing is touched and the log says so. With both settings off nothing in the client is changed at all. Switching off, or a new core, puts the calls back and waits until no game thread is in our code.

**Free camera** (`src/legacy.h`, arithmetic in `src/steer.h`): one call in the movement code (0xA2F2D7), after the client's own checks whether the character may move. There we clear its "turn to the camera" flag for this frame and, if the stick is out, turn the character towards camera + stick with the client's own function, taking the same angle off the camera. The controller then holds only W. Positions and speeds are never written.
- Turning takes about a quarter of a second for half a turn. On a mount the client's own turning speed applies.
- Where the client itself would not turn somebody (stunned, scenes, special vehicles) we do not either.
- Fighting changes nothing by itself. An ability key turns the character at once to the middle of the screen, where the reticle is; it is never turned to an enemy, the aim stays the player's; it stays so for 0.7 s after the key, or up to 8 s while it casts. The stick still walks the way it points, sideways or backwards if need be. The key waits up to 50 ms for the turn, so the ability starts with the right facing.
- The right stick, its speed and its inversion are untouched: it still moves the camera by the mouse (see [Even turning](#even-turning)).
- **Dodge:** it goes where the stick points, also if you pull the stick round and dodge before the character has turned. With W alone it would then dodge the old way. So the dodge gets the way that is nearest to the stick's, see [The dodge without a key](#the-dodge-without-a-key). Where that is not possible, the walking key for that way goes down just before the dodge's key, for 60 ms. The dodge itself does not wait.
- **Real keyboard keys walk as in the game**, and the mouse steers: whoever walks without the stick gets the client's own way in that frame. Without a controller connected the free camera is off altogether, within a second. An ability pressed on the keyboard while a controller is connected does not turn the character.
- Autorun is the stick, so it runs where it pointed, and turning the camera turns the run.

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
| The dodge without a key is what the client does for its own key | high for the call, not tried in the game | the whole way from the key to the message was read; `findchat` runs the client's own end of it, with a made-up character |
| A dodge right after pulling the stick round goes the stick's way | good for the number that is sent, unknown for the rest | the client sends one of four ways; the server may still know the old heading for up to 0.2 s |
| 0.7 s and "casting" are right for all abilities | guess | the list of running commands with type 4 is read as "casting" |

## The dodge without a key
Until now R1 pressed Shift. Whoever had given the dodge another key in the game's options could not dodge with the controller. `src/roll.h` does it without any key. **Not tried in the game yet.**

- **What the client does with a hotkey:** a key goes down (0x438BB0), the client looks whether a text field or a question of the game wants it and whether hotkeys are on (0x436390), finds the command (number 0x12 for the dodge), asks whether the character may act now (0xB22D60) and runs it (0x42DE40). That asks whether you aim and whether there is a character, then for the walking keys, and sends the way (0 ahead, 1 back, 2 left, 3 right)
- **We go in at 0xB22D60,** on the client's own thread, with the number of the dodge. So everything the client asks from there on is asked by the client itself: dead, stunned, a scene, not aiming. What comes before it is asked by us: hotkeys are off, the options wait for a new key, a question of the game is open. While somebody writes in a text field of the game, or a place loads, nothing goes out
- **The way** is the stick's as seen from the character, the nearest of the four. The client asks six times whether a walking key is down; for our call alone the answer is the stick's. Where the game has swapped the ways of the character, the stick's are swapped as well. With the stick at rest the client asks for the real keys as ever, and without one it sends nothing
- One press is one call at most, never repeated, and the message is made and sent by the client. A press that the client's thread has not taken after 1 s is dropped. It was 0.3 s; but the key has no limit at all, and a dodge that gets lost in a hitch looks like a button that does nothing. It goes out behind the abilities you pressed before it. The log says what became of it (`dodge: handed to the game`, `dodge: the game does not allow it now`)
- **If a place in the client is not found** (after an update of the game) R1 presses the key that the game has for the dodge, and Shift if nobody knows that. If it has none, the screen says so once
- A dodge with the keyboard is untouched. In a slot of our hotbars for mouse and keyboard it goes in at the same place, and the client looks at the walking keys itself

## Trying it
Changes: main menu > System > Controller, "Camera" for the free camera, "Targets" for the kept enemy. Then look at `swlpad.log` (`move:`, `keep:`) and `ClientLog.txt` (`target:`) in the game folder. Best in a quiet place, one setting at a time.

1. **Free camera on.** `move: free camera on`. If it says `this client is not as expected`, nothing was changed.
2. Stand and turn the right stick: the camera circles, the character does not turn.
3. Pull the left stick towards yourself for two seconds: the character turns round and walks towards the screen. `move: stick 180, character 0 off, walked 3.0 m 0 off, camera moved 0`. "off" means degrees away from where the stick points; anything under about 10 is right. If "character" is far off, something turns it back; if only "walked" is, the server or another part of the client disagrees; if "camera moved" is large without the right stick, the camera follows.
4. Then left, right, and in circles; the camera must not jump.
   Then dodge while running towards the screen, and once in the same moment as you pull the stick round: `dodge: handed to the game`. It must go where the stick points.
5. Walk towards the screen and use an ability: `move: attack, facing the middle of the screen, turned 170, 0 left`. "0 left" means that it was turned before the ability started.
6. **Keep the chosen enemy on**, with tab targeting: `keep: on`. Choose an enemy with the D-pad (`keep: chosen`), then move the reticle over another: `keep: the reticle is on another, yours kept`, and the target display does not change. Look away for some seconds: `keep: the reticle left your target, still kept`.
7. Attack while the reticle is on somebody else: who loses health?
8. Kill it: `target: let go of ..., dead`. If `keep: your target is gone or was changed by the game` appears earlier, tell us what you did just before.

Also worth a look: a friend watching you run in circles (does it jerk for them?), a mount, stairs, and putting the controller down to walk with W and the mouse.

**Tests:** `build/mapper_test` (arithmetic, the four ways of a dodge), `test/wine.sh findchat` (the place in the installed client, and our code with a made-up character: turning, abilities, dodge, real keys), `test/wine.sh dodge` and `headless` (the core as a whole; the stand-in game is not the client, so there the free camera stays off).

After a game update run `test/wine.sh finds` first.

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

## Only you tilt the camera

`KeepTilt` in `swlpad.ini`, "Only you tilt the camera" under Controls > Camera, on by default, and only at work while a controller is connected and `CameraFollow` is 0: who lets the game move the camera has asked for its levelling. `src/tilt.h` (arithmetic, tested natively) and `src/level.h`. Not tried in the game yet.

**Who changes the tilt** (read in the program). The camera of the game (0x270C9B0) keeps it in one number, +0x58, between 80 degrees up and 80 down. The picture is placed by the direction of the character, the turn (+0x5C) and this number (0x4D70A0). These places write it, and no other was found:

| Place | When | With `CameraFollow` at 2 |
| --- | --- | --- |
| 0x4D56B0, from 0x4D54AE | the mouse, and with it our stick | works, as it should |
| 0x4D5A50, from 0x4D7291 | levels to 5 degrees down while the character walks; needs the flag +0x6A | off |
| 0x4D68ED | the character comes out of deep water (depth 1.25 or more in the program, metres as it seems): 5 degrees down at once | **still works** |
| 0x4A8AB9 | the vanity camera begins: 5 degrees down | still works, and may |

- **These do not write it:** walls and ground (0x4D5D90 brings the camera closer on the same line), zoom, slopes, stairs, walking, sprinting, dodging, targets, being moved to another place. They change where the camera stands, so things in the picture move, but not the angle.
- **Two effects turn only the finished picture** and come back by themselves: shaking (0x4E37F0, asked for by scripts, scenes and some states of the character) and swaying (0x4E3C40, a state of the character). They are left alone. `CritCameraShake` plays an effect of its own at a critical hit (`Client_CriticalHitEffectPackage`, 0xA0DA5C); what is in it was not read.
- **Other cameras** (scenes, dialogue, death, making a character) have numbers of their own and are not touched.
- **Options with the camera in their name:** `CameraFollow` (0 turns behind you, 1 also levels, 2 neither), `CameraSensitivity`, `CameraLookUpReversed`, `OverTheShoulderCamera` (which path the camera takes with the distance, not the angle), `CritCameraShake`, `camera_mode`. None of them is a second switch for the levelling.
- `CameraFollow` can come back with the settings of the character. `SwlPadBar.follow` looks every 60 frames of the UI, so the game could level for that long. `ClientLog.txt` then says `camera: the game does not move it any more, it was`.

**What of ours can do it.** A stick that lies just beyond its dead zone tilts slowly: 0.22 out with a dead zone of 0.15 is about 8 steps of the mouse a second. That is likely what was seen on 2026-12-30: the log had the stick at -0.03, -0.15. Try `LookDeadzone=0.20`. The pointer could also leap without the stick, if the real one's place was taken over while aiming; that was never seen. The free camera only turns, it does not tilt.

**In the dressing room** the camera is placed by `src/dress.h` instead (the call at 0x4D724A), and tilt and angle are written there on purpose; see lore.md. How the client places it in each frame (0x4D70A0), read in the program:
1. The distance on its way (+0x50) is eased towards the one the player asked for (+0x4C, limit +0x54) by 0x4D5BB0.
2. The call at 0x4D724A finds the **point to look at**, not the camera's place: the head and a bit to the side. It answers where `ecx` points. The third value it is given gets the same, but only lines for testing are drawn with that. We wrote there at first, so in the first trial (2026-12-31) only turning worked.
3. The call at 0x4D72C0 goes back from that point by +0x50, against the way the camera looks, and stops at walls. What is left is eased into +0x48. So a place cannot be written, only the point and the distance. We write both after step 2; on closing the client eases the distance back to +0x4C by itself.
4. Below a distance of `Client_Minimum_Fade_Distance` (or the width of the character) + 0.25 m the character fades (+0x7C). `src/dress.h` learns that distance from +0x7C and does not go nearer.

The free camera and "only you tilt the camera" use the same function. `test/findchat.sh` runs it from end to end and judges the place it answers with. A second after opening, `swlpad.log` says what was asked for and where the picture was taken from (0x2565024): `dressing room: asked for ...`.

**What is built.** After each turn by the player the tilt is remembered. Right before the camera is placed (the call at 0x4D70FC) it is put back to that if something else has changed it, so no picture shows the change. A movement of the pointer which the stick did not make is not taken, up and down only; that is judged only by the answer to the client's question for this very turn, and if another program sits over that question nothing is cut. The vanity camera (the call at 0x4A8AEE) may set its own. All places are found by their bytes and put back when the setting is off, the controller is gone or the core stops. With the setting off nothing of this is in the client, and the log says nothing either.

**In `swlpad.log`**, two lines of each kind in a minute at most, and 30 in all:
- `look: the tilt was moved without you by ...`: the game did it, with the place in the program, how far, and that it was put back. `a place we do not know` means that the table above is not whole
- `look: the pointer had moved up or down without the stick`: ours
- `look: the right stick tilted the view by 1.2 degrees down in 0.8 s, though it was never more than 0.19 out`: the stick. This is not held back, as a fine aim looks the same; raise `LookDeadzone`
- `look: the game shakes the picture`: one of the two effects

**Tests:** `build/mapper_test`, `test/tilt.sh` (a stand-in with the client's bytes at these places, with the setting and without), `test/findchat.sh` (the places in the installed client).

## The view drifts up or down

Four things can do it. The game itself, see above: `swlpad.log` says which. `LookStraight` (percent) removes the smaller direction of the right stick unless it is more than that share of the larger one; from there it grows from 0. A stick that rests outside `LookDeadzone` is named in `swlpad.log` (`look: the right stick rests at`): raise the dead zone. And the client has a camera of its own: option "Camera follow" (`CameraFollow`: 0 auto, 1 auto level, 2 never), held at 2 by `SwlPadBar.follow` unless `CameraFollow=1` in `[Settings]`. The client listens to that value (0x4D5390): 0 sets the camera's flag +0x69, 1 also +0x6A, 2 clears both, at once.

## Even turning

`EvenCamera` in `swlpad.ini`, "Even camera turn" under Controls > Camera. On by default since 2026-12-30, when it was tried in the game: turning feels smoother, and the turn of a frame is off its even share by 19 to 43% instead of 55 to 153% (`swlpad.log`, 3 and 6 rounds of 600 frames, in different places). `src/look.h` (arithmetic, tested natively) and `src/mouse.h`.

**The trouble.** The controller's thread moved the pointer about every 4 ms, whenever it came round. A frame of 8.5 ms so got one, two or three of these movements, and the camera turned by uneven steps though the stick was held still. Calculated in [client/clock.md](client/clock.md), last section.

**How the client takes in the mouse** (read in the program, not seen running):

- No raw input, no DirectInput. Messages are fetched at 0x423690 and laid into a queue; the main thread hands them out at 0x8D91D0. For a movement (0x8DB201) the message's own numbers are thrown away and `GetCursorPos` is asked. This way leads to the windows: what is under the pointer.
- **The camera does not turn by messages.** While aiming, 0xFC71D0 runs once a frame. It hangs on the client's list of things for every frame (0x25C0EC8, run by 0x9AB9A0 from 0x4211FF, after the world has moved). It asks `GetCursorPos` (returns to 0xFC7215), takes the distance from the middle (0x4A66E0), hands it to the camera, and moves the pointer back by as much from where it is by then (0xB1A0B0). So movements that come in between are kept.
- **No smoothing and no limit**: 0x4D5490 multiplies by one sensitivity (+0x1A0) and adds to the angle. Several movements in one frame are simply added up. Only whole steps are possible, as Windows gives whole numbers.
- The turn is seen in the next frame, as the camera's place was worked out in the world's step before. That is so with any mouse.

**What is built.** With the setting on, the controller's thread only says how fast the stick turns, with the same dead zone, curve, level view, inversion and speed as before (the same to the bit, tested). When the client asks at 0xFC7215, on its own thread, we add the turn for exactly the time since it last asked. Parts of a step are carried into the next frame. No byte of the client is changed: the question already came to us for `FreeMouse`.

- A frame longer than 50 ms turns no further than one of 50 ms, so a hitch does not whip the camera round. Below 20 frames a second the camera therefore turns more slowly than before.
- If the controller's thread has not read the stick for 50 ms, the turn stops. Let go, it ends within one round of that thread.
- **Asked, but not turned.** 0x4A66E0 does nothing while +0x28 or +0x29 of its object is 0 (when that is so was not found, a cutscene is likely), but 0xFC71D0 goes on asking. Every share was then added to a pointer nobody brought back, and the first turn afterwards took it all at once. Now what the client was offered is taken away again at its next question, if no `SetCursorPos` came in between. This holds for the setting off as well, where the same happened; it is the only thing in which the old way differs from before. Not with `FreeMouse=0`: there the real pointer is moved, and it is not ours to put back.
- **No longer asked.** If the last question at that place is more than 250 ms ago while the stick is out, the stick moves the pointer in the old way, until the client asks there again. That is for another program that puts itself over `GetCursorPos` in the client later on. The turn pauses for those 250 ms and then goes on; nothing is made up for, neither then nor on the way back. In a frame longer than 250 ms the old way also sets in, but what it has pushed is dropped at the next question, so the limit of 50 ms holds there too.
- Needs `FreeMouse=1`. With `FreeMouse=0`, or without that place in the client (`swlpad.log`: `look: the place where the camera is turned is not found`), the old way stays.
- The pointer in windows, zoom with L1, the circle for abilities on the ground and everything else that moves a pointer go their old ways.

**Counting.** With the setting on and off, `swlpad.log` gets a line for every 600 frames in which the right stick was held still (at most 60 lines): `look: 600 frames with the stick held still: the turn is off its even share by 10% as a rule, by over 50% in 1 of 100; ... movements in a frame: none 0, one 13, two 578, more 9`. That is the stand-in of `test/look.sh` at 118 frames a second without the setting; with it 5% and 7%, and with uneven frames 23% and 64% became 6% and 9%. Rounding to whole steps alone is worth some percent, the more the slower the turn.

**To try out:** stand still, push the right stick all the way to one side for 10 seconds, switch the setting, do the same again, and compare the two lines. Then turn along a wall or a row of pillars and look.

**Tests:** `build/mapper_test` (arithmetic), `test/look.sh` (a stand-in with the client's bytes at that place, at 30, 60, 118 and uneven frames; also asking without turning, another program over the question, a hanging controller thread and a frame of 700 ms), `test/mouse.sh`.
