# Following somebody

The game can do this itself, it just does not say so anywhere: the chat command **`/follow`** (`/folgen` in German, `/suivre` in French) makes your character walk after your target. No menu and no key has it. The addon `follow` makes it usable with the controller and ends it when something else is going on. It does not walk by itself: the game does.

## Using it

Switch on "Follow" in the main menu under Addons. Then, with a member of your group or raid near you:

- **on the hotbar:** two actions for a slot, under "Pages, commands"; for our hotbars with mouse and keyboard under "Our commands". "Follow: on / off" follows the friend you have chosen, or the nearest of your group if you have chosen nobody. "Follow my target" wants a target. The slot has a lit edge while you follow. Pressed again, either ends it at once; to begin again it rests for 2 seconds
- **in the menu for a player:** "Follow" (Square on them, their name in the chat, or a friend). For somebody who is not in your group it is grey and says why. In the game's own menu (`OurPerson=0`, or "The game's own menu" at the end of ours): Square
- **in the chat:** `/padfollow`, or the game's own `/follow`. `/padfollow stop` ends it. There is no `/follow stop`: the game would only begin again

**With mouse and keyboard** (the game's own controls): the game's menu for a player has "Follow" for members of your group, and `/padfollow` takes the friend you have chosen, or the nearest member of your group if you have chosen nobody. A line on the screen says whom you follow and why it ended; any key or mouse button ends it, except Ctrl and Alt.

There is no "Stop following" in the menu: opening it is a press, and any press ends following.

A sign above the hotbar says whom you follow. **Circle ends it, and does nothing else that time.** So does the left stick and every other button or key; only L1, L2 and R2 by themselves and the right stick leave it alone, so you can look around.

Only members of your group or raid can be followed. That is the game's rule, and we leave it so: no strangers, no people of the game, no enemies. The game's command checks it (see below). Following a stranger would mean writing the target into your character's body ourselves, past that check. In what we have read of the walking itself there is no second check, but the server may see it differently. The addon does not do it. It needs a friend as the target and no enemy at the same time, so starting it lets go of an enemy you have targeted.

Settings: how near you stop (3 to 4.5 m; the game by itself stops at 2.5), and after how many minutes it ends (5; 10 at most, whatever is written in `addon.ini`).

## How it ends

| By the game | By the addon |
|---|---|
| a key to walk, or autorun | any other button, key or mouse button |
| they are 25 m away | a fight begins; you or they die |
| they are not there any more | a window of ours opens, or the game shows its pointer. Not with the mouse as in The Secret World ([classic.md](classic.md)): there the pointer is always up, and a window of the game does not end it. The key or click that opens one does |
| | the game is not in front; a loading screen; a jump of more than 8 m |
| | our interface has not said for 30 s whether you are in a fight, as it does every 20 s: it is being loaded again, or has died |
| | nothing asks after us for 1.5 s; no half metre of progress in 3 s while they are further than 5.5 m away |
| | the time is up; the addon or the core is replaced or switched off |

If it was not you, the sign says why for four seconds. The log has each beginning and end, without names.

## How it works

Read from the client, `SecretWorldLegendsDX11.exe` (addresses for a base of 0x400000):

- The command (0xF31FB0) wants two players with the same team or raid, and writes the kind and number of the target into your character's body, at +0x1F0 and +0x1F4.
- Once a frame the client asks for each body "do you follow somebody?" (the call at 0x83AFB6) and if so walks one step (0x83C050): straight towards them, at your own speed, and within 5 m not faster than they go. It finds no way around anything.
- A movement key writes "nobody" into the same place (0xA2EE1B).

`addons/follow/site.h` leads that one question through our code. It finds the four places by their bytes and compares the two distances; in a client that is not as expected nothing is changed and the addon does not start. It does three things: read where you and they are; answer "nobody just now" while you are near enough, so you stand; and write "nobody", as the client does, when it has to end. It writes no position, speed or heading, sends nothing, and presses no key, so none can be left held. It cannot begin to follow either: only the game's command can, sent once for one press.

`addons/follow/follow.h` has the rules, without Windows, tested in `test/mapper_test.cpp`. `addon.cpp` looks every 15 ms. What it cannot see itself comes from the core (`input`, `screen`, `pointer`, `world`, see [addons.md](addons.md)) and from our UI (`combat`, `fallen`). Without word about fights it does not follow at all. `ui/SwlPadFollow.as` chooses whom, sends the line and draws the sign; with the game's own controls `ui/SwlPadSmallFollow.as` does that and adds the entry to the game's menu, and asks the core for the Enter that sends the line (`follow <n> now`, the only key the core presses there, and only while the addon runs); the addon talks to it with lines beginning `[follow] `, which do not appear in the chat.

**Where others stand** is known exactly and every frame, as long as the client has them loaded; it is the place they are drawn at. For following 25 m is the limit anyway.

## Not yet seen in the real game

All of this was read from the program and tried in stand-ins (`test/follow.sh`, `test/ui.sh follow`). Open:

- whether `/follow` does what the program says, and how the walking looks, at 3 m and with the stop and go of a group
- whether the line gets through while the game's chat window is hidden
- how fast a fight ends it: the UI tells about fights about seven times a second
- whether the game shows its pointer for a moment while walking, which would end it with "a window opened"
- lifts, stairs, sprint and mounts
