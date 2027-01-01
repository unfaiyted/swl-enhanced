# Playing with the mouse as in The Secret World

A way to use the mouse, only with our hotbars in place of the game's bar (`Mode=1`). Off until somebody switches it on. First tried in the game on 2026-12-31: pointer, camera and running worked, but the character did not turn with the right button. That is repaired and not tried again yet; what only the game can show is listed under "Open" and in [trials.md](trials.md).

PROVEN: run as the client's own code in a copy of the client, or by our tests. LIKELY: read in the client's program, not seen running. OPEN: not known. Addresses are of SecretWorldLegendsDX11.exe.

## What the player gets

- The pointer is always there. No Alt mode. Windows stay open while you walk and fight
- Left button held: the camera goes round you. Right button held: the camera and you turn. Both held: you run
- A click on somebody chooses them. A click without a drag also talks, opens and picks up, if it is near enough. That part is ours: the game itself only chooses with its pointer up, see "Using what is clicked". A short right click does the same (`ClassicTap`)
- Abilities and the dodge work without the reticle, and go to the chosen target. An enemy behind you stays chosen but is not hit, see below
- A and D turn you, and step aside while the right button is held (`ClassicTurn`)
- Back: the same switch, `/padmode mouse` (hotbars stay), or `/padmode game` (everything). The next step, or Alt, then brings the reticle back

| `[Style1]` | At first | |
|---|---|---|
| `ClassicMouse` | 0 | all of it |
| `ClassicTurn` | 1 | A and D turn; 0: they always step aside, as in Legends |
| `ClassicTap` | 1 | a short right click does what a left click does |
| `ClassicDrop` | 1 | a click on nothing lets the target go; 0: it stays |
| `ClassicCast` | 1 | abilities and dodge without the reticle. Only in the file: with 0 the client refuses every ability while its pointer is up |

While it is on, `ViewButton`, `LeftClick`, `RightClick` and `ClickTarget` do not count. Tab is as ever.

## How The Secret World did it

Sources: the [manual of 2012](https://eaassets-a.akamaihd.net/eahelp/manuals/the-secret-world-manual_PC.pdf), a [thread that compares both games](https://steamcommunity.com/app/215280/discussions/2/1368380934266081913/), a [guide of the time](https://www.tentonhammer.com/guides/killing-it-in-kingsmouth-the-secret-world-starter-guide).

| | The Secret World | Here |
|---|---|---|
| Left button held | the camera goes round the character | the same |
| Right button held | camera and character | the same |
| Both held | in none of these sources; asked for by the user | run |
| A, D | turn; aside with the right button held | the same, or always aside |
| Q, E | step aside | not here: in Legends they are abilities. A key of a hotbar may use them |
| Use something | double click (manual), right click (guide) | left click, or a short right click |
| Tab, Shift+Tab | next and previous enemy | the same |
| F1 to F5 | yourself and the group | as Legends has them |
| Attack | slots 1 to 7 at the target | our hotbars at the target |
| F | assist | uses what is near you in front of the camera, as the game picks it while aiming. What you have chosen does not count |

## What the client does

The client has six modes of the mouse (ActionModeController, `[0x2573F5C]`, the mode at +0x18): 0 pointer, 1 camera, 2 camera and character, 3 the making of a character, 4 a circle on the ground, 5 aiming. The first three are The Secret World's own, still there and still in use while the pointer is up with Alt. In the program they are called Default, CameraLook, CharacterLook, CharCreationRotate, GroundTargetting and Targeting.

- LIKELY: in mode 0 the left button takes whoever is under the pointer as target and goes to mode 1; let go without a move, it only stays chosen: the function that would do something is empty, see "Using what is clicked". The right one goes to mode 2. In 1 and 2 the pointer is hidden and afterwards back where it was (0xAAF000, 0xAB5DA0 to 0xAB6790)
- **Mode 2 does not turn the character any more, in spite of its name.** That was the fault of the first trial. PROVEN with the client's own code: with the same camera the character follows in mode 5 and stays as it is in mode 2. Read in the program: the mouse turns only the camera, in mode 1 (0xAB60D0) as in mode 2 (0xAB6600, through 0x9C54C0; the call to the character in there, +0x1C0, only asks for its target, and the answer is thrown away). The character follows in the movement code (0xA2E830), if a mark there says so (local 0x23, set at 0xA2E9CE). It is set in mode 5, or if the character has a certain state of its own (0xD7), and nowhere is mode 2 asked for
- With the mark, walking: the character turns to the camera at once (0xA2F750) and the camera's own angle becomes 0, so the view stands still. Standing: only from an angle on that the game calls `CameraRMBStartRotationAngle`, or if a turn is marked as not finished (0x2564FE1; the client does that when an ability starts), at the character's own speed (+0x184), and never more than a quarter turn behind
- That angle becomes 0 only if the byte +0x52 of the mode's object is 0. Alt makes it 1, every way into aiming makes it 0
- Without the mark the camera swings back behind a walking character, as the game's option for its camera says, while +0x64 of the camera is 0; turning the camera in mode 1 makes it 0
- PROVEN: 14 calls lead into one function that changes the mode (0x4A5030), and with those refused the client's own way in (0x4A6D00) no longer aims. LIKELY: there is no other way. LIKELY: every newly pressed walking key aims again (0xA2EB69), and just before that the bags are closed (0x4A74E0)
- PROVEN: the use of a slot asks for mode 5 and does nothing otherwise (0x644E70). LIKELY: the key for the dodge (0x42DE40) and the double tap (six places behind it) ask the same
- LIKELY: the server is not told of the mode. No message was found where it changes
- PROVEN: with the pointer up an ability is refused before anything is sent, by one question for the mode (0x644E70)
- A click on nothing lets the target go within half a second (0xAB6037, `EmptyClickClearsTarget`)
- In mode 0 the middle button uses a slot, too, which has no effect in the unchanged game. It stays that way

## What an ability sends, and whom it can hit

`ClassicCast` answers one question of the client, so that it uses the slot as if it were aiming. Everything after that is the client's own way, and it does not ask for the mode again. Read in the client's program (LIKELY) unless it says PROVEN.

- What is sent (0x54B160, 0x9FD8F0): the kind of command, the number of the ability, the number of the target, a point on the ground if the ability needs one, and a few marks and times. Not the mode, not where the camera looks, not what is under the reticle. With the same target chosen it is the same message as from somebody who aims
- Without `ClassicCast` nothing is sent at all with the pointer up
- The client's own checks for a target are the same in every mode:

| | Where | With `ClassicCast` |
|---|---|---|
| Out of range | 0x9F3CF0 | refused, as while aiming |
| Out of sight | 0x834650, a ray from you to the target. Some abilities are marked as not needing it | the same |
| Behind you | 0x675AB0, called at 0xA00150. Some abilities are marked as not needing it | those could have hit an enemy behind you, whom nobody has under the reticle. **Closed**: for an ability of a slot, a chosen enemy behind you is nobody, as while aiming. PROVEN with the client's own functions |
| At the side, up to a quarter turn | no check | goes, without turning first. While aiming that takes a target that is kept: for half a second after the reticle leaves it, right after Tab, or with `KeepTarget` |

- Friends are not limited: while aiming they are chosen with F1 to F5 and need no reticle either
- OPEN: gadgets and other items in a slot take another way to their target. For them only the client's own checks count
- OPEN: what the server checks. It has the last word; it cannot be read in the client

## How it is built

`src/classic.h` leads 42 single calls through itself and puts them back when it is switched off; the rules without the game are in `src/classicrules.h`. If one of the places is not as expected, nothing is touched and the log says which.

- Ways into aiming are refused, with the closing of windows before them. From the circle on the ground they lead to the pointer
- Both buttons, and A and D, are answers to the client's own question which walking keys are down. No key is sent, so nothing can stay pressed or land in the chat
- The question "which mode?" before a slot or a dodge is answered with "aiming" in modes 0 to 2. Nothing else is told so
- **You turn with the right button:** in mode 2, while the button is really down, the client's movement code gets its own mark "turn to the camera", at the first of its questions for a walking key, which is led through us anyway. Everything else it does itself, as while aiming, with the same questions: stunned, a scene, a mount, somebody who may not be turned. The view does not move when the button goes down or up; you turn to it. Nothing is sent by us. Standing, the turn is also marked as not finished, so that it begins at once and not from a certain angle on, except on a mount; +0x52 is made 0, as every way into aiming does it
- While the left button is held the camera does not swing back, also when the hand rests (+0x64). Afterwards it does as the game's option says
- The right button let go first: the client goes to mode 0 (0xAAEFC0). If the left one is still down it goes to mode 1 instead, and that is marked as moved, so that its end is no click
- The free camera of the controller changes another place in the same code, only in mode 5, which never comes here. Both on at once do nothing to each other
- An enemy behind you is taken out of the answer to "whom does this ability go to?" (0x6C6143), only in modes 0 to 2, and stays chosen
- A short right click is told from a turn by the messages of the mouse: under 0.4 s, and moved by no more than 4 points (more on a finer screen, 8 at 2160 lines), also counting what the client has turned. The client turns once a frame, so the number of turns says nothing. It is only sent if the pointer is still near the place, and never while an ability waits for its place on the ground (`place.h`: that is a second number, +0x1C, over the mode): the left click would set it down
- PROVEN in its code: the client ignores the end of a button while a scene or a loading screen has its input switched off (+0x28 and +0x29 at 0x4A68E0), and would then go on turning with its pointer hidden. If it turns and no button is down for 0.25 s, it is told so, the way the end of the button does it
- It ends by itself when our UI is gone or the world is left. In another window both buttons count for nothing
- One press stays one action. Nothing chooses, attacks or walks by itself

## Stages

1. Built: pointer, camera, character, both buttons, click to target, the way back
2. Built: A and D, the right click, a click on nothing
3. Built: abilities and dodge without the reticle
4. After the trial: turning to the target when an ability starts (the client has `AutofacingTarget` of its own, off; what it does is OPEN), a key for "use" in place of F, Q and E as steps aside, how the camera follows while you walk

## Using what is clicked

In the first trial a click on a door did nothing. Why:

- PROVEN, run in a copy of the client: at the end of a click without a move (0xAB6250) the client works out what the click should do and hands it to a function that does nothing (0xAAF740). All five modes looked at have that empty one. So in Legends nothing is ever used with the pointer up
- PROVEN in its code: only the click while aiming (0xAB2500) and the key F (`ActionModeTargeting_Use`, connected only while aiming) use something, both through 0xAB33C0

What we do: at the end of a click without a move we call 0xAB33C0 for what was under the pointer when the button went down, as the client itself picks it (0x532950). Before that, in this order: you are alive, it is no player, its default action is no attack, the client's rules allow the use (0x55F6B0), and it is near enough.

- The distance is the client's own (0x5F9EE0): 4 m for most things, 3 m for some, 5 m for somebody with a mission. Further away nothing is sent, and "This is too far away" is on the screen
- PROVEN with the client's own functions, with things made up by us: a door, a person, a bag of loot and somebody with a mission are used once; an enemy, a player, something far away, a drag, and a click while dead use nothing
- LIKELY: signs, mailboxes and things of a mission are objects like a door and go the same way. Not tried one by one
- What is in the way is only known from the camera: what the pointer cannot reach is not picked. OPEN: whether the server refuses more. It has the last word
- The client takes the smallest movement for a drag. For the left button we allow as much as for a short right click
- F asks the client's own finder (0xAB0880), once for a press, with the key the game has for it
- PROVEN in its code: over something usable the client already changes its pointer, with another one for too far away (0xA712B0). OPEN: whether that is seen in this mode. Nothing was added
- `swlpad.log` has a line for each of the first 20 clicks and uses of a start: `classic: left click, kind 51320, 2.3 m away: used`. Kinds: 50000 somebody, 51320 an object, 51322 loot. "used" means that the client was asked to; not that the server agreed
- If one of these places is not found in the client, a click only chooses, the log says so, and the rest still works

## Open

- Does the server accept an ability at a target at the side? What does the client say when the enemy is behind you?
- With both buttons held and no walking key, the dodge sends nothing: the client asks for the real keys there (0x42DFB2), and the two buttons are none. W with the right button dodges ahead
- How fast you turn while standing, and whether it looks right to others
- Tested outside the game only with a stand-in for the client's modes (`test/classicmouse.sh`), which turns the character only where the client does, and with the client's own code for turning (`test/wine.sh findchat`): both buttons, a short right click, drags that end over a window, a quick jerk, a button whose end is missed
- An ability with a circle on the ground: does the left click set it down, and is the pointer there afterwards?
- Conversations, loot, keypads: the game closes them when it aims again, which never happens here. Do they close when you walk away?
- Mounts and vehicles, cutscenes, two screens: nothing was changed for them
- A left click may now move as far as a short right click. Is that enough, and does it ever use something at the end of a small turn of the camera?
