# Playing with the mouse as in The Secret World

A way to use the mouse, only with our hotbars in place of the game's bar (`Mode=1`). Off until somebody switches it on. Built and tested outside the game; what only the game can show is listed under "Open" and in [trials.md](trials.md).

PROVEN: run as the client's own code in a copy of the client, or by our tests. LIKELY: read in the client's program, not seen running. OPEN: not known. Addresses are of SecretWorldLegendsDX11.exe.

## What the player gets

- The pointer is always there. No Alt mode. Windows stay open while you walk and fight
- Left button held: the camera goes round you. Right button held: the camera and you turn. Both held: you run
- A click on somebody chooses them. A click without a drag also talks, opens and picks up, as the game does it with its pointer up. A short right click does the same (`ClassicTap`)
- Abilities and the dodge work without the reticle, and go to the chosen target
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
| F | assist | in Legends "use what is under the reticle", which has no meaning without one |

## What the client does

The client has six modes of the mouse (ActionModeController, `[0x2573F5C]`, the mode at +0x18): 0 pointer, 1 camera, 2 camera and character, 3 the making of a character, 4 a circle on the ground, 5 aiming. The first three are The Secret World's own, still there and still in use while the pointer is up with Alt.

- LIKELY: in mode 0 the left button takes whoever is under the pointer as target and goes to mode 1; let go without a move, the default action follows (talk, open). The right one goes to mode 2. In 1 and 2 the pointer is hidden and afterwards back where it was (0xAAF000, 0xAB5DA0 to 0xAB6790)
- PROVEN: 14 calls lead into one function that changes the mode (0x4A5030), and with those refused the client's own way in (0x4A6D00) no longer aims. LIKELY: there is no other way. LIKELY: every newly pressed walking key aims again (0xA2EB69), and just before that the bags are closed (0x4A74E0)
- PROVEN: the use of a slot asks for mode 5 and does nothing otherwise (0x644E70). LIKELY: the key for the dodge (0x42DE40) and the double tap (six places behind it) ask the same
- LIKELY: the server is not told of the mode. No message was found where it changes. What is sent for an ability or a dodge is the same as while aiming
- A click on nothing lets the target go within half a second (0xAB6037, `EmptyClickClearsTarget`)
- In mode 0 the middle button uses a slot, too, which has no effect in the unchanged game. It stays that way

## How it is built

`src/classic.h` leads 41 single calls through itself and puts them back when it is switched off; the rules without the game are in `src/classicrules.h`. If one of the places is not as expected, nothing is touched and the log says which.

- Ways into aiming are refused, with the closing of windows before them. From the circle on the ground they lead to the pointer
- Both buttons, and A and D, are answers to the client's own question which walking keys are down. No key is sent, so nothing can stay pressed or land in the chat
- The question "which mode?" before a slot or a dodge is answered with "aiming" in modes 0 to 2. Nothing else is told so
- It ends by itself when our UI is gone or the world is left. In another window both buttons count for nothing
- One press stays one action. Nothing chooses, attacks or walks by itself

## Stages

1. Built: pointer, camera, character, both buttons, click to target, the way back
2. Built: A and D, the right click, a click on nothing
3. Built: abilities and dodge without the reticle
4. After the trial: turning to the target when an ability starts (the client has `AutofacingTarget` of its own, off; what it does is OPEN), a key for "use" in place of F, Q and E as steps aside, how the camera follows while you walk

## Open

- Does the server accept an ability at a target that is not in the middle of the view, at the side, or behind you?
- An ability with a circle on the ground: does the left click set it down, and is the pointer there afterwards?
- What does the default action do on an enemy: nothing, or attack?
- Conversations, loot, keypads: the game closes them when it aims again, which never happens here. Do they close when you walk away?
- Mounts and vehicles, cutscenes, two screens: nothing was changed for them
- The client counts the smallest movement as a drag: does a click with an unsteady hand still talk?
- The other of the two buttons let go first: with the right one gone the camera stops, though the left is still held
