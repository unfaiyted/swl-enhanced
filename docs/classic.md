# Playing with the mouse as in The Secret World

A way to use the mouse, only with our hotbars in place of the game's bar (`Mode=1`). Off until somebody switches it on. First tried in the game on 2026-12-31: pointer, camera and running worked, but the character did not turn with the right button. Later that day running, turning and the key F worked, but no click found anybody, a talk stayed open when you walked away, and Tab reached enemies only. Those three are repaired and not tried again yet; what only the game can show is listed under "Open" and in [trials.md](trials.md).

PROVEN: run as the client's own code in a copy of the client, or by our tests. LIKELY: read in the client's program, not seen running. OPEN: not known. Addresses are of SecretWorldLegendsDX11.exe.

## What the player gets

- The pointer is always there. No Alt mode. Windows stay open while you walk and fight
- Left button held: the camera goes round you. Right button held: the camera and you turn. Both held: you run
- A click on somebody chooses them, talks, opens and picks up, if it is near enough. A click is a short press (under 0.4 s) without a move, and it counts when the button goes up. A press that turns the camera, or is held, chooses nobody, uses nothing and keeps your target. That part is ours: the game itself only chooses with its pointer up, see "Using what is clicked". A short right click does the same (`ClassicTap`)
- Abilities and the dodge work without the reticle, and go to the chosen target. An enemy behind you stays chosen but is not hit, see below
- A and D turn you, and step aside while the right button is held (`ClassicTurn`)
- Tab goes through the enemies and then, while you do not fight, through people and players near you, see [targeting.md](targeting.md)
- What belongs to a place closes when you walk away from it (0.7 m), as in the game: a talk, loot, a keypad, a computer, looking at somebody, and the small menu of a player or of the group. Loot stays in its bag on the ground. A code you had half typed is gone. What you have opened with a key, such as your bags, stays
- The click that brings the game back to the front does nothing in the world, nor does one within 0.3 s after it. The camera may already turn
- Back: the same switch, `/padmode mouse` (hotbars stay), or `/padmode game` (everything). The next step, or Alt, then brings the reticle back

| `[Style1]` | At first | |
|---|---|---|
| `ClassicMouse` | 0 | all of it |
| `ClassicClick` | 1 | a click reaches people and things in the world, past a check of the game, see "What the game allows". 0: that check stands |
| `ClassicTurn` | 1 | A and D turn; 0: they always step aside, as in Legends |
| `ClassicTap` | 1 | a short right click does what a left click does |
| `ClassicDrop` | 1 | a click on nothing lets the target go; 0: it stays |
| `ClassicCast` | 1 | abilities and dodge without the reticle. Only in the file: with 0 the client refuses every ability while its pointer is up |

While it is on, `ViewButton`, `LeftClick`, `RightClick` and `ClickTarget` do not count. Tab is as ever, but for the people after the enemies.

### What the game allows

The game itself lets only its game masters click in the world. With `ClassicClick` on, our mod skips that check, on your own computer. Your character gets no rights by it, and a click only does what F and the reticle can do as well. Funcom has not approved it. Whoever does not want that switches it off: "Hotbars and keys", page "Mouse, on trial", "Click on people and things in the world". It counts at once.

Off, the client's own answer stands, which is no for every player: a click finds nobody, as in the game without us, and lets the target go like any click on nothing (`ClassicDrop`). Turning, running, F, Tab and the end of a talk stay as they are. How it is done: "Who is under the pointer".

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

- LIKELY: in mode 0 the left button takes whoever is under the pointer as target and goes to mode 1. **Only for the people who make the game**, see "Who is under the pointer"; let go without a move, they only stay chosen: the function that would do something is empty, see "Using what is clicked". The right one goes to mode 2. In 1 and 2 the pointer is hidden and afterwards back where it was (0xAAF000, 0xAB5DA0 to 0xAB6790)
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

`src/classic.h` leads 45 single calls through itself and puts them back when it is switched off; the rules without the game are in `src/classicrules.h`. If one of the places is not as expected, nothing is touched and the log says which.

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

What we do: at the end of a short click without a move we call 0xAB33C0 for what was under the pointer when the button went down, as the client itself picks it (0x532950, see the next part). Before that, in this order: you are alive, it is no player, its default action is no attack, the client's rules allow the use (0x55F6B0), and it is near enough.

- The distance is the client's own (0x5F9EE0): 4 m for most things, 3 m for some, 5 m for somebody with a mission. Further away nothing is sent, and "This is too far away" is on the screen
- PROVEN with the client's own functions, with things made up by us: a door, a person, a bag of loot and somebody with a mission are used once; an enemy, a player, something far away, a drag, a press held for 0.45 s, and a click while dead use nothing
- LIKELY: signs, mailboxes and things of a mission are objects like a door and go the same way. Not tried one by one
- What is in the way is only known from the camera: what the pointer cannot reach is not picked. OPEN: whether the server refuses more. It has the last word
- The client takes the smallest movement for a drag. For the left button we allow as much as for a short right click
- F asks the client's own finder (0xAB0880), once for a press, with the key the game has for it
- LIKELY: over something usable the client changes its pointer, with another one for too far away (0xA712B0). That hangs on the same pick, so players never saw it. It should come now. OPEN: whether it does
- `swlpad.log` has a line for each of the first 40 clicks of a start, and for 40 uses of the key F: `classic: left click, kind 51320, 2.3 m away: used`. Kinds: 50000 somebody, 51320 an object, 51322 loot. "used" means that the client was asked to; not that the server agreed
- If one of these places is not found in the client, a click does less or nothing, the log says so, and the rest still works

## Who is under the pointer

In the second trial all 20 clicks of the log said "nothing under the pointer", on doors, people and enemies alike. Why:

- PROVEN in its code: whenever the client looks under its pointer (button down 0xAAF0FF, button up 0xAB600D, twice a second for pointer and glow 0x5409E9) it first asks 0x532750, and that ends with the stat 0xD7 of your own character: 0 is no. 0xD7 is `e_GmLevel`, by the client's own list of names (0xFCBE51). For a player it is 0, so the answer is always "nobody", wherever the pointer is and however large the screen
- The reticle has a function of its own (0x532A00) that goes on without this question while aiming. So in Legends nobody missed it
- Before the level it asks: is there a picture over the whole screen (0x20 of 0x4AA650), is there a ray, is the camera the usual one, are you there. OPEN: whether the camera is the usual one in this mode. That one is only written into the log and refuses nothing
- **Why no test saw it:** both stand-ins answered in place of 0x532950 itself and never asked. Now `findchat` runs the client's own 0x532950 and 0x532750 with the level of a player, and only the search in the world behind them is made up; and the stand-in game says no to every click, as the client does

What we do: at 0x53296C and 0x53285F the client's question is asked as ever. If it says no and `ClassicClick` is on, we ask the same things again without the level. The level itself is not touched, and the other place that asks (0x532A48, the reticle) is left alone. Then the client's own search runs, with its own ray and its own test for walls.

- **Why this would have worked with what the log shows:** the 20 lines come from the end of a click. They say that the button went down and up in the world, without a move, in mode 1, and that the client's pick had given nothing. With the level 0 it can give nothing else. Everything in those lines fits this and none of it needs another cause. But they do not show that nothing else was missing, too, and that is why each click now writes down all of it
- LIKELY: the ray is there. It is made in every frame from the pointer and the camera (0x532620, 0x533790), without the question for the level, and rests while a button is held
- LIKELY: the size of the screen does not matter. Pointer and size come from the same object of the interface ([0x26C2084], +0x58 and +0xE8) and only their relation counts. OPEN: whether that holds with a scale of 1.6 and our drawn pointer
- **The client chooses at the press, and that is too early:** whoever put the button down on somebody to look around had a new target (until 0.1.0-pre.11). So at the press the client is told "nobody". PROVEN in its code: with that answer it goes on at 0xAAF35F, which only begins to turn the camera and touches no target; that is also what every press of a player gets without us. Who was there is remembered. At the end of the button, if it was a click, somebody is chosen, and only then a door, a bag or a person is used, once. The target comes about 0.1 s later than with the press; nothing can tell a click from a turn any earlier
- Only somebody can be a target. For a door the client would tell the server a target that no player ever has
- Letting go: when it leaves mode 1 the client looks under the pointer once more (0xAB600D) and lets the target go if nobody is there (0xAAF4F0) and the button was down for less than half a second without a move. We allow that only for a click on nothing with the left button, and only with `ClassicDrop`. So somebody who walks away from under the pointer during the click stays chosen, too
- Choosing is the client's own (0x6223F0), the function that `TargetingInterface.SetTarget` ends in, too. We call it with the values it gets at the press (0xAAF310). OPEN: what its second value means, 1 here and 0 from `SetTarget`; whatever it is, it is the game's own for a click. Looking sends nothing: who listens to the pick at 0x532840 only draws
- Lines for the log are only put together in the client's thread; our own thread writes them to the file
- `swlpad.log` has a line for each of the first 30 clicks, also for a short one that moved, but not for turning the camera: `classic: pressed at 1400,620 of 2880x1800, for the game 875,387 of 1800x1125, its picture 2880x1800; ray 0.10 -0.05 0.99; camera 1, usually 1; missing:; 14 things in the list, the person nearest to the ray 0.8 degrees off, 9.3 m from the camera; picked: kind 50000`. How to read it:

| In the line | Means |
|---|---|
| after `missing:` a picture, no ray, no character | that one refused the search, not the level |
| the level, as clicks in the world are switched off | `ClassicClick` is 0 |
| `(another camera)` | the camera is not the usual one here; the search ran all the same |
| the place in the window and the one for the game are not the same part of their sizes | the pointer is handed over wrongly |
| 0 things in the list | the search ran and the client has nothing to choose from |
| things in the list, nearest person under 2 degrees, picked kind 0 | the ray is right; a wall, or the shape of the body, or the range |
| things in the list, nearest person far off although you clicked on them | the ray is wrong |
| no such line, but `classic: left click: nothing under the pointer` | the press did not come by 0xAAF0FF |

## Talking and walking away

- PROVEN in the game's own scripts: F opens the talk and locks the window (`DialogueController.SlotOpenMissionWindow`). It closes with the signal `SignalCharacterEnteredReticuleMode` (`DialogueWindow.SlotEnteredReticuleMode`). The character is never held. LIKELY: the signal comes because each newly pressed walking key aims again (0xA2EB69). Here nothing aims, so it never came
- `ui/SwlPadDeskTalk.as` hears of a talk, and once you have walked 0.7 m from where you stood it calls that function of that window. If you were still running when it opened: 4 m. Turning or jumping does not end it. Nothing is sent by it that the game does not send itself
- `swlpad.log`: `talk: you walked away (0.8m), so the game's window is closed`
- The same signal closes the windows for loot, keypads, the puzzle of a computer, looking at somebody, and the small menus. `ui/SwlPadDeskAway.as` calls the function each of them has for it (`CloseLootbag`, `CloseButtonHandler`, `SlotCharacterEnteredReticuleMode`, `Close`, `CloseSelf` and `RemoveMenu`), at the same distance as for a talk. It looks at these few places six times a second, and asks where you are only while one of them is open. On something that moves you along, such as a tram, they close as well
- **The museum is left out**, and so are the questions of a shop: what closes those also begins to aim, which would take the pointer away. They have their own button
- `swlpad.log`: `away: you walked away (0.9m), so the game's window for loot was told to close`

## Coming back from another window

- PROVEN with our stand-in, LIKELY for the client (it has no answer of its own to `WM_MOUSEACTIVATE`): Windows brings the game to the front and lets the same click through. So a click meant for the window used a door, or let the target go
- `src/classic.h` notes since when the game is in front. A press before that, or up to 0.3 s after, keeps nobody, uses nothing and lets nobody go; the client still turns its camera. In the log: `classic: this click brought the game to the front, and did nothing else`
- A key that was held meanwhile goes on repeating without a new press. If it belongs to a slot, to Tab or to the game's bar that is out of sight, those repeats are kept from the game (`KeyMap::down` in `src/keymap.h`). It counts again once it is let go and pressed

## Open

- Does the server accept an ability at a target at the side? What does the client say when the enemy is behind you?
- With both buttons held and no walking key, the dodge sends nothing: the client asks for the real keys there (0x42DFB2), and the two buttons are none. W with the right button dodges ahead
- How fast you turn while standing, and whether it looks right to others
- Tested outside the game only with a stand-in for the client's modes (`test/classicmouse.sh`), which turns the character only where the client does, and with the client's own code for turning (`test/wine.sh findchat`): both buttons, a short right click, drags that end over a window, a quick jerk, a button whose end is missed
- An ability with a circle on the ground: does the left click set it down, and is the pointer there afterwards?
- Do loot, keypads, computers, looking at somebody and the small menus close when you walk away, and is the next bag open again at once when you come back to it?
- Mounts and vehicles, cutscenes, two screens: nothing was changed for them
- A left click may now move as far as a short right click. Is that enough, and does it ever use something at the end of a small turn of the camera?
