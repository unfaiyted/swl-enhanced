# Controls

The layout closely follows Final Fantasy XIV on the PlayStation 5.

Default layout, DualSense names. On an Xbox-style pad Cross is A, Circle B, Square X, Triangle Y, L1 / R1 are LB / RB, L2 / R2 are LT / RT, Options is Menu and Create is View; the game shows those, see [The pictures of the buttons](#the-pictures-of-the-buttons). Everything can be changed in `swlpad.ini`; the hotbar and main buttons also in the menus Hotbar and Controller.

## Before the world

D-pad or left stick chooses, Cross plays or presses, Circle back, Options the game's menu, right stick the pointer. On the character list Square makes a new character and Circle asks to quit. In character creation: L1 / R1 the parts, Cross chooses, Square next page, Circle back, Triangle the video of a faction, right stick turns the character, L2 / R2 zoom, R3 the pointer; names need the keyboard. Keys are in `[FrontEnd]`; `FrontEnd=0` turns it off. See [login.md](login.md).

## Always

| Button | Action | Button | Action |
|---|---|---|---|
| Left stick | move | Right stick | look |
| Cross | interact | Circle | cancel (Esc) |
| Triangle | jump | Square | sprint |
| L1 | tap: auto-aim; held with the right stick up / down: zoom | R1 | two taps: dodge; held with a shape: page of the hotbar |
| L3 | autorun, on and off | R3 | reticle / cursor |
| D-pad up / down | zoom | D-pad left | select the quest list |
| D-pad right | bags | Options | main menu |
| Touchpad click, or Create alone | map | | |

## With tab targeting, as it is at first

New installations have it on since pre.12; whoever had the mod before keeps what they had. Controller > Targets, `/padtarget` in the chat, or `TabTarget` under `[Settings]`, 1 or 0, changes it. While it is on, these replace the buttons above; the rest stays. It only counts with the controller. They live in `[TabTarget]`.

| Button | Action |
|---|---|
| D-pad up / down | yourself, then the members of your group |
| D-pad left / right | the next enemy to that side; outside a fight also people within 20 m and the nearest players within 30 m |
| Square | target menu; without a target, the map |
| Circle | let go of the target |
| L3 | sprint, held: autorun |
| Touchpad click | quest list, then the signs for mail, messages and queues if there are any, your effects, chat, minimap, then out again |
| Touchpad click while a notice says "to view" | what you just found: lore, achievement, pet, mount, emote or the teleport list; up to three seconds after it too |
| Options while a hint for new players names a window | that window; the hint is gone then, and the next press is the main menu again. Not where the window has a button of its own, such as the bags |
| Touchpad + D-pad up / down | zoom |

Cross still interacts and Triangle still jumps. If nobody is under the reticle, Cross uses the person you have chosen, within 5 m: it opens the conversation, or turns the view to a vendor and presses the use key once. For a player chosen with left / right it opens their menu. Never for enemies. See [targeting.md](targeting.md) for what is proven so far.

## Cross hotbar

| | hold L2 | hold R2 |
|---|---|---|
| Square | ability 3 (1) | basic attack |
| Triangle | ability 5 (2) | power attack |
| Circle | gadget (C) | ability 6 (E) |
| Cross | ultimate (Z) | ability 1 (Q) |
| D-pad up | quick item 1 | empty |
| D-pad down | potion (Tab) | pets and mounts window |
| D-pad left | quick item 2 | swap weapons |
| D-pad right | quick item 3 | empty |

### Abilities that are placed on the ground

The first press brings up the circle, the right stick moves it. Then:

- **Cross**, or the ability's own button once more: place it there.
- **Circle**: cancel, nothing is used.
- Everything else works as always. A line above the hotbar shows the two buttons while the circle is up.

### Pages

The hotbar has four pages of 16 slots. The table above is page 1; the others start empty.

| R1 + | Triangle | Circle | Cross | Square |
|---|---|---|---|---|
| page | 1 | 2 | 3 | 4 |

- The four shapes in the middle of the hotbar show the page, its shape lit. Every start of the game begins on page 1.
- Fill them in the main menu under Hotbar: L2 / R2 turns the page there, also while you carry a slot from page to page. "Put on the hotbar" in the bags, mounts, pets and emotes does the same. The group "Builds" has your saved builds and "Save as a new build": one press puts a build on or saves one. A gold line on the slot says that you wear it. If what you have now is in no build, the first press only says so, and a second one within five seconds puts the build on. Not in a fight.
- An empty slot on page 2 to 4 does nothing. It does not jump or interact.
- **Dodge:** tap R1 twice, the second press within half a second of the first. It dodges the moment the second press comes, with or without L2 / R2 held. One tap does nothing, and a press that changed the page does not count, so reaching for a page never dodges. Hotbar > Look > "Dodge" (`DodgeTwice=0`) brings back the single tap: on letting go of R1, or at once with L2 or R2 held. With "R1 and a shape change the page" off (`BarPages=0`), R1 dodges the moment it is pressed. It does not matter which key the dodge has in the game.
- Any button can also have `PAGE1` to `PAGE4`. In `swlpad.ini` the pages are `[HoldLT2]`, `[HoldRT2]` to `[HoldLT4]`, `[HoldRT4]`.

## Actions without a key

What stands on the hotbar or on a button is given to the game directly, so it does not matter which keys you have set in the game, or whether there is one. It counts for the controller and for our hotbars for mouse and keyboard. Read in the client's program and tested with a copy of it; not tried in the game yet.

**How** (`src/order.h`): every hotkey of the client, first or second key, ends in one place (0xB22D60) with the number of its command, once when it goes down and once when it goes up. We go in there, on the client's own thread, and ask the client for the number by the command's name. The command cannot tell the difference: it is asked the same things (may the character act, does it aim, is it alive), and it sends what it always sends. It comes no later than a key, as both wait for the same turn of the client's thread. One press is one press and one action at most; pressing twice quickly or holding does not repeat it.

**In which order.** Abilities 2 and 4 and walking still go as mouse buttons and keys, and the client takes those from its queue once a frame, all that are there. So each command remembers how many of our keys went out before it, and goes in right behind the last of them (`between()` in `src/typing.h`). Ability 2 and then 1, walking and then jumping, an ability and then the dodge stay in the order of your presses, also after a hitch.

**After a hitch** the client carries out every key that was pressed meanwhile, however old. Ours do the same, each once, up to 1.5 s; what is older is dropped, the dodge after 1 s. If meanwhile another window came to the front, the zone was left or somebody began to write in a text field of the game, nothing that waits is carried out. A release always goes, but only for a press that went out. When the DLL is exchanged while the game runs, whatever is down is let go of first.

| Action | Way now | Before | Why, or what speaks against a direct way |
|---|---|---|---|
| Dodge | direct | Shift | with a controller the way of the stick goes along, see [movement.md](movement.md#the-dodge-without-a-key) |
| Abilities 1, 3, 5, 6, ultimate | direct | key | the client uses an ability when the key goes down and has nothing for when it goes up. So holding, channelled abilities, a circle on the ground and the next ability in line are the same. It is the call that a click on the game's bar ends in, without the way through the interface |
| Abilities 2, 4 | mouse button | mouse button | not a key that anybody can change. The click also talks, opens doors and sets down a circle. With a pointer on the screen: direct. If you gave them a key in the game: that key. If you have swapped the buttons of the mouse in Windows, they may be the wrong way round; that was so before and is not solved |
| Gadget, potion, quick items, changing the weapon | direct | key | only going down counts |
| Jumping, sprinting, talking and opening, drawing the weapon | direct | key | only going down counts |
| Choosing people of the group, the target of a friend | direct | key | the same place |
| Windows of the game, also from our menus; reports, screenshots | direct | key | the same place. A window's own switch (a variable of the interface) would leave out what the command asks first |
| Walking | the game's key | the same | the client looks at the keys in every frame |
| Help with aiming (L1) | the game's key | the same | it is held, and it was not found who looks at it |
| Pointer or reticle (R3) | the game's key | the same | its command only counts going down, but whether the client also looks at Alt while it is held was not settled |
| Answering, whispering | our chat line | the same | does not go to the game |
| Items from the bags, mounts, pets, emotes, teleport, targets | our interface | the same | never had a key |
| Esc, Enter, wheel, mouse buttons, F6 / F7 | fixed | the same | F6 / F7 are our own keys for the game's enemy cycling, see targeting.md |

- **A key that you put into swlpad.ini yourself stays a key.** On the hotbar the names of the abilities and the like always mean the ability. Everything with a pointer (`[Cursor]`) or before the world (`[FrontEnd]`) is a key as well
- **Words for commands that had no name before,** for slots and, in `swlpad.ini`, for every section but `[FrontEnd]`: `MEMBER1` (yourself) to `MEMBER5`, `ASSIST` (your friend's target), `GROUPSEARCH`, `LOCKOUTS`, `SCREENSHOT`, `HIDEGUI`, `WALK` (walk or run), `WEAPON` (draw or put away). They always mean the command, whatever key it has. They stand in `kWords` (`src/gamekeys.h`), `SwlPadCfg.ACTIONS` and `SwlPadDesk.NAMES`. A slot with `HIDEGUI` needs a key of its own with mouse and keyboard: nothing that is hidden can be clicked
- **While you write in a text field of the game** nothing goes out. A key would have become a letter. The same holds for keys of the controller that are letters, and for the stick when it walks by keys. In the game's own chat line that counts at once, as the client itself shows it. Fields in the game's Flash windows are reported by our interface, which takes some hundredths of a second; within that time an ability can still go off where a key would have written its letter
- **While the game asks a question** nothing goes out but the options, screenshots and the report to the makers, as with their keys
- **Back to keys:** `DirectCommands=0`, or "Actions need no keys of the game" (controller settings, Sticks, "If something does not work"), or "The slots need no keys of the game" (`/pad`, Hotbars). It counts within a second, without a new start. Everything then presses the key that the game has for it, as before. R1 keeps its direct dodge, as the way of the stick goes with it; a dodge in a slot presses its key
- **If a place in the client is not found** (after an update of the game) the key counts that the game has for the action now, then the one it comes with. The game says its keys a second or two after you enter the world. If something has no key, the screen says so once; an ability is then used by our interface. `swlpad.log` tells which way it is: `buttons: the game's commands are given directly`, `go by their keys, as set (DirectCommands=0)`, or `go by their keys, their place in this client was not found`
- `G` on Create + L1 and `K` on Options + R1 are nothing in the game as it comes. If you have given one of these keys to something, that button does nothing, so that Create + L1 does not dodge

## Hold another button

- **Create:** Cross game's bags, Circle abilities, Square quests, Triangle lore, L1 `G`, R1 browser, R3 vanity camera, L3 Enter, **Options settings**
- **Options:** D-pad up group finder, right friends, down cabal, left emotes, L1 teleport, R1 `K`, L3 test display
- **Create + D-pad:** left quest list, right bags
- **Touchpad:** D-pad up / down zoom, left / right the game's own enemy cycling (a test, see targeting.md), Cross crafting, Circle agents, Square challenges, Triangle dressing room, R1 auction house

A button that opens a layer does its own action when tapped alone, on release.

**Create alone is the touchpad.** Xbox-style pads have none, so Create (View) does the same as a press of the touchpad, in the world and in our windows, on every controller. It counts when you let go within the hold time (`HoldTime`, 0.3 s) and pressed nothing else meanwhile. Held together with another button it does only what is listed above. `Back=NONE` under `[Buttons]` turns it off, and any other key there takes its place. What the held touchpad does has another way on such pads: L1 with the right stick zooms, and the windows are in the main menu.

## The pictures of the buttons

Controller > Buttons > "Pictures of the buttons", or `ButtonPictures` under `[Settings]`. A Steam Deck has the letters of an Xbox and a picture of its own under "Your buttons" (`ButtonPictures=3`). It works at once, also in an open window. Only the pictures and names change, not what a button does.

| | |
|---|---|
| By the controller (0) | PlayStation for a DualSense that we read ourselves, Xbox for everything that comes as an Xbox-style pad. Plug in another one and they change. With none connected they stay as they were |
| PlayStation (1), Xbox (2) | always these. For a PlayStation controller that Steam or a tool turns into an Xbox-style one, choose PlayStation |

The launcher goes by the same setting, from its next start on.

## The mouse beside the controller

While you play with the controller the real mouse leaves the game alone, but our displays take its clicks: a hotbar slot is used, a page mark turns the page, a name in the party list is chosen (right click: their menu), a quest is tracked and the tracked one opened, the chat window takes clicks and the wheel. A light frame shows what a click would reach. The pointer is there while the mouse moves and for two seconds after, and stays visible when you go to another screen (Controller > Mouse, pointer, `ShowMouse`).

All our windows take the mouse too, as a second way beside the controller:

- A click chooses a row, a place in a grid, a mission, a part of the workbench; a click on what is chosen already is Cross. So nothing is used, bought or sent by the first click, and every question is still asked
- The right button chooses and brings up what Square has there: the menu of an item in the bags, the bank and at the workbench, of a quest, a place of your gear, a friend
- Tabs and every button drawn in a window can be clicked: "Cross: yes", "Circle: back", "L2 / R2". On a drawn D-pad the arm you click counts
- The wheel scrolls lists and long texts; the cursor of the controller stays where it is and is back in view with the next press. In grids of pictures and in the settings the wheel moves the cursor
- Sliders, the anima marker and the bar for splitting a stack can be pulled. In the settings a click on a switch or an arrow changes the value at once
- Move the HUD: pull a part, the wheel makes it larger or smaller. Keyboard: click the keys
- On the game's own windows that the controller uses (talks, questions, votes, loot, keypads, trading) the first click marks and the second one answers

Right after a window or a small menu has opened, a click does nothing for a third of a second, so a double click never answers what it has just opened.

## Pointer mode

While the game shows a mouse pointer (its own windows, shops, dialogue), the left stick moves the pointer and the right stick moves it slowly. Cross clicks, Square right-clicks, Circle is Esc, D-pad up / down scrolls. Look inversion does not apply. The arrow is drawn by us; moving the real mouse brings back the normal one. Bindings are in `[Cursor]`; `PointerMode=0` turns it off.

## Screens

**Autorun:** hold L1 and push the left stick: you keep running that way after letting go of both. The camera steers, the left stick too for as long as it is pushed. It ends when you pull the stick the other way, press L3, or a menu or a pointer comes up. Walking already and then pressing L1 starts nothing; L3 does. It can be switched off in Settings (Sticks and buttons).

**Long texts:** the right stick scrolls them up and down in every window of ours that has one (lore, quests and reports, mail, cabal, abilities, challenges, group finder, chat history). A push is one line, further is faster.

- **Main menu (Options):** D-pad choose, Cross open, Square map, Triangle last used again, L1 / R1 tabs, Circle close. Opens our screens, or the game's windows through their hotkeys. "Mail" on the Activities tab is the mail page of the auction house. "Character select" and "Exit game" on the System tab ask first (Cross again), then you leave at once. In a fight or an activity of the group finder the game still counts down 15 seconds: Cross leaves at once, Circle stays.
- **Bags (D-pad right):** Cross use or equip, Square puts it on the hotbar or makes it a quick item, the page Mission shows mission items, Triangle move (All page, own order), L2 buys more slots (asks first, with the price), R2 sorts by kind, rarity or name, L1 / R1 pages, Circle close. The game's own tooltip appears when the selection rests. There is no delete, on purpose.
- **Messages from your faction handler:** at the top of the quest list, Cross reads them. With tab targeting the touchpad opens one while its notice is there.
- **Quest list (D-pad left):** the list on the right edge of the screen, with distance, timers, goal progress and news. Up / down selects, Cross opens the quest or hands in a mission report (with `Quests.HandIn=1`; normally finished quests are handed in by themselves, but not during a fight), Square tracks, Triangle shows the map.
- **Quests (Create + Square, or the main menu):** L1 / R1: Active, Paused, Completed, Reports. Cross tracks, opens a region, or hands in a report; Square: more (map, reward items, attached media, share, pause, sort), or looks at a report's items; R3 on Reports is the game's own window; Left / Right scrolls the text. Triangle opens the picture, recording or film that belongs to the step you are at (or to the last one that had something), and closing it leads back to the quest. In the quest list on the screen Triangle does the same for the tracked quest, if its step has one
- **Abilities (main menu):** L1 / R1 active abilities, passive skills, anima allocation, builds; L2 / R2 weapon; the D-pad goes through the tree. Cross learns (asks first) or equips (then choose a slot), Triangle unequips, Square goes to your saved builds, R3 is the game's window. Square pictures can be equipped, round ones are bonuses that count once learned. 1 and 2 mark the weapons you carry. See [abilities.md](abilities.md).
- **Character (main menu):** L1 / R1 pages. Equipment: the D-pad goes through your talismans, weapons and buttons the way they are laid out. Cross picks from the bag items that fit (green or red: item power won or lost), Cross again equips. Square opens the menu of a place (upgrade, hide the weapon and so on), Triangle takes off. In a list Square or left goes back. Up from the head is your title. All stats: the game's values with explanations. Builds: a list of what you saved, and a preview of the chosen one. Cross equips, Square opens a menu (save over it, rename, delete; the first and the last ask first), D-pad right goes into the preview to look at each part, left or Circle comes back. A blue arrow means it will change, a red sign that it is not with you. "Save as a new build": Cross at once, Square with a name you type. "Buy another place" asks with the price, and then the game asks as well. The same page is the last tab of the Abilities window.
- **Teleport (Options + L1, or the main menu):** the game's own destinations, with locks and cooldowns.
- **Shop (opens with a vendor):** Cross buys, sells or buys back, L1 / R1 pages, Triangle shows only what you can use and afford. Special currency, large sums and rare items ask first. R3 gives you the game's own window, where clothes can be tried on. Circle leaves.
- **Conversation (opens when you talk to someone):** the game's own window. Up / down goes through missions and topics, Cross takes a mission or asks, again if it would replace a mission. Circle ends the talk.
- **Questions from the game:** in the game's own window. Left / Right chooses, Cross answers, Square is no, Circle closes. While you aim they wait; the touchpad (D-pad left without tab targeting) goes to them.
- **Windows that open by themselves:** D-pad marks, Cross confirms, Circle leaves it for later. Touchpad (D-pad left without tab targeting) goes back to a waiting window or question. After dying, Left / Right changes the place.
- Shop, conversation and questions can each be turned off under Settings > Our windows and Controller > Game's windows; the game's windows then work with the pointer, as previews, repairs and real-money windows always do.
- **Mounts, pets and emotes (main menu, or R2 + D-pad down):** L1 / R1 pages. Cross rides, calls or plays; Triangle marks a favourite; Square puts it on the hotbar; L2 hides what you do not have; R2 on Mounts chooses what sprinting uses; Left / Right on Emotes changes the kind. On Sprint, Cross uses a speed you have, or shows the price of the next upgrade; only Cross again buys it. Circle closes.
- **Loot (the game's window):** D-pad chooses, Cross takes one, Triangle takes all, Circle closes. Sticks, L2 / R2 abilities, dodge and sprint go on working; the first ability closes the window and the loot stays where it is. Settings > Loot: "Take all loot when opening it". See [loot.md](loot.md).
- **Map window:** Square without a target (tab targeting) or Map in the main menu. Right stick cursor (at the edge the map moves along), D-pad next marker, L1 + right stick zoom, R3 back to you, Cross track quest (once more: open it) or flag, L1 / R1 filter, L2 / R2 floor, L3 the other picture (painted, or the one of the minimap; the small and the large map each keep their own), Triangle the large map, the left stick walks: the map stays open, see-through, and lets go of the controller; so does Square. Square takes it again, Circle closes it, also while you play (with tab targeting; Circle lets go of your target once the map is closed). On the large map: up / down goes from quest goal to quest goal, left / right shows one quest only, Cross tracks it or opens it in the quest window, Square more, Triangle back to you, R3 the game's full map, Circle small again. The line on the small map shows only Cross, Square, Triangle and Circle; hold L1 to see the others. See [map.md](map.md).
- **Signs on the map:** those of the game's big map. L1 / R1 shows only quests (goals, and people with a quest for you), services (shops, banks, ways to other places, wells) or people. The check boxes on the game's map count here too.
- **Anima wells on the map:** Cross on one travels there; the game asks first, with its price. On the large map they are also in the list, alone with "Services" (R1 twice).
- **The real mouse on the map**, also while you aim: drag moves the map, the wheel zooms at the pointer, a click is Cross at that place, a right click goes back to you. Rows, filter, small menu and the line at the bottom can be clicked (on the small map it has words for the mouse then: Large map, Next floor, Back to you, Play on); the folded map in the head changes the picture; the head moves the small map, its corner resizes it, the cross closes it. On the game's minimap: click for the large map, right click for its settings, wheel for its zoom, and its own small buttons.
- **Daily rewards (main menu):** L1 / R1 challenges / login reward, D-pad choose, Cross claim, L2 / R2 other calendar, R3 the game's own window, Circle close. In the game's login window: Cross the marked button, L1 / R1 or left / right other page, Circle close.
- **Target menu (Square with tab targeting):** for a player [their menu](#the-menu-for-a-player); otherwise talk, bags, gear, the map. Removing, leaving, ignoring and passing on the lead ask for a second press.
- **Minimap (touchpad, from the quest list), beside the minimap wherever it stands:** big map, size, opacity, markers.
- **Move the HUD (main menu, or `/padhud`):** L2 / R2 changes between the displays and the game's messages (subtitles, hints, rewards ...), L1 / R1 choose a part, the D-pad moves it, Triangle / Cross resize it, Square puts it back. Works for our hotbar, quest list, chat and cast bars and for the game's displays.
- **Hotbar (main menu):** a drawing of the hotbar. The D-pad goes through the slots, L2 / R2 turn the page, L1 / R1 change to its look (size, opacity, pages, dodge). Cross chooses what goes on a slot, Square picks it up and Cross puts it down elsewhere (the two swap), Triangle is the default, again for the whole page, again to undo. In the list of what goes there: L1 / R1 the kind, up / down (in the bags also left / right) the thing, Cross puts it there, Square leaves the slot empty, Triangle its default. At the right stands where something already is.
- **Settings (Create + Options, or main menu > System):** size and text, sounds, what is on the screen, and whose windows you use: everything that is not about the controller. L1 / R1 go through the kinds at the left, L2 / R2 further in a long list, left / right change (hold for faster), Triangle default, again for all of this kind, again to undo. The mark for the debug log is the last entry under "For testing".
- **Controller (main menu > System, or from the settings):** what the buttons and sticks do, choosing targets, the camera, the pointer, and which windows of the game you play with buttons. The same way of using it.
- `/pad` in the chat opens the main menu, `/pad settings` (or `/padsettings`), `/pad controller` and `/pad hotbar` the other three. `/pad cost` measures for 30 seconds what each part of our interface costs, `/pad cost 60` for 60; the answer comes in the chat. `/perf record` (addon Perf) writes down how the game runs, for up to two hours, until `/perf record stop`: made for a whole dungeon.
- **Size and text (first in the settings):** the size of all menus, the text size in menus, and the size of everything on the screen (hotbar, quests, chat, health and so on together; each still has a size of its own). All act at once. Menus are larger by themselves on screens higher than 1000 pixels, and never larger than the screen.

Circle goes back one step (an open question, a small menu, something being moved) and closes from the first page. Holding Circle, or Options, always closes, also the window that waits under a question of the game. In a question, Cross is always yes, Square is no and Circle goes back; the press that raised the question never answers it. On the map, keyboard, keypad and computer Circle closes at once.

**Escape on the keyboard** closes everything of ours at once, from any page, and the game does not hear that press. An open question counts as no, or as later. While you type, the first Escape only ends the typing. With nothing of ours open Escape is the game's as always.

**The same everywhere:** Square opens the menu with everything else you can do with the chosen thing, R3 hands over to the game's own window where there is one, and Triangle is one extra that the line at the bottom names.

## Chat

Our chat window sits at the lower left with the tabs of the game's chat; a tab appears with its first line. The game's own window is hidden; should the game not take lines without it, it appears for a moment while one is sent.

- **`/` or Enter** opens the typing bar at the bottom of the window. Enter sends, Escape or Circle leaves, Tab changes the channel, up / down goes through what you wrote before, Ctrl+V pastes. Lines starting with `/` are commands. While the game shows a pointer only `/` opens it, as a field of the game may want Enter.
- **`/padchat`, "Chat" in the main menu, or the touchpad** goes through the history: the right stick scrolls, left / right or L1 / R1 change the tab, Square jumps to the newest line, Cross opens the typing bar for your real keyboard, Triangle an on-screen one. Its second key at the bottom goes on to signs, then to umlauts and accents, then back to the letters.
- **Up / down there choose a line.** Right goes to the items in it and on from one to the next, left to the name of who said it, and back the same way. Resting on an item shows its tooltip; Cross adds what you wear, for a comparison. On a name Cross offers to whisper and the player menu, on a shared build to keep it with your sets. Circle is one step back; down from the newest line lets go. L1 / R1 change the tab as always. A new line does not move the one you are on.
- **Show an item to others:** in our bags Square > Show in chat, or Ctrl and the right mouse button. Its name goes into your chat line; write what you like and send it. Nothing is sent by itself. Ctrl and the right button in the *game's own* bags, and "share" in its window of saved sets, do the same while our chat is on ([chat-links.md](chat-links.md)).
- **On-screen keyboard:** Cross types, Square deletes, Triangle is space, L2 shift, R2 sends, L3 goes through ready-made lines, L1 / R1 choose the channel or a whisper to your target. Whisper and Reply show the name they go to, and keep it, whoever you target next; for another person go on with R1 and back with L1. If there is nobody to send to any more, for example as your group has ended, the line stays and the window says so. An unfinished line stays until next time, and so does where it goes.

Place, size, darkness and fading are under Settings > Chat, and so is keeping the game's window. If the game's chat ever stays hidden after the mod is removed, type `/setoption chat_group_windows_force_off false`.

Keyboard: R answers the last whisper, Ctrl+T whispers to your target, Page Up / Down scroll while writing or while the controller is in the chat; there, any letter starts writing. Mouse, while the game shows a pointer: wheel, tabs, scrollbar, the typing bar, a click on a name to whisper, resting on an item for its tooltip and a click to keep that open.

## Your buttons

A large picture of your controller with what every button does now, read from your own settings and your hotbar: main menu > System > Your buttons, the first line of Controller > Buttons, or `/pad buttons`. It also opens once by itself after you chose the controller.

- **L1 / R1** go through the pages: in play, while L2, R2, Create, Options or the touchpad is held, in our menus, and with a pointer
- **Hold L2, R2, Create or the touchpad** and their page is there for as long. If you press something else meanwhile, it stays. Options closes the window, as everywhere, so its page is only reached with L1 / R1
- **Press a button** to mark it: a sentence says what it does. D-pad goes through them, and down to the row with the other settings
- **Cross** changes the marked button or the place on the hotbar; after choosing, or with Circle, you are back at the same place. What you do while holding Create, Options or the touchpad can only be changed in `swlpad.ini`
- **Triangle** with L2 or R2 on show: the next page of the hotbar
- **Picture:** by the controller, PlayStation, Xbox or Steam Deck. The Deck's trackpads and the buttons at its back are set in Steam; we do not see them by themselves
- With the mouse: pointing marks, a click is Cross

**After choosing the controller** comes one question first: should it rumble? Cross chooses, Square is no, "Try it" shakes it at once. Circle goes on to the picture, Options closes both for good; `/padsetup` brings them back.

## Chat commands

`/pad` opens the main menu, `/pad buttons` the picture of your controller, `/padsettings` the settings, `/padhud` the HUD layout, `/padaddons` the addons; `/padtarget` switches tab targeting and `/padhelp` lists every command, those of addons included. `/padsprint` switches sprinting by itself on or off, if you play with or without a controller ([pets.md](pets.md#sprint-by-itself)). `/padsetup` asks how you want to play (with the controller, it shows again what comes after choosing it); `/padmode` switches to the game's own controls and back, see [native.md](native.md).

## Bank

Opens with the game's bank window. Left / Right goes across the middle.

- **Cross** puts the item in, or takes it out. It joins a stack there if one has room
- **Square** picks it up; go to a space on either side, Cross puts it down
- **Triangle** merges split stacks on that side, never bound with unbound, and not in the cabal's bank
- **L2** buys more slots for the side you are on, bags or bank, as the game's "+" does: it says how many and the price, Cross buys, Square is no
- **L1 / R1** changes between your bank and the cabal's. If you may not take things out of it again, a second press is needed
- **R3** gives you the game's own window, **Circle** closes the bank

## Following

Switch on the addon "Follow" first. Put "Follow: on / off" or "Follow my target" on the hotbar, or choose "Follow" in the menu for a player, or type `/padfollow`: you walk after that member of your group, and a sign above the hotbar says so. Circle ends it, as does walking or any other button; a fight, a window, a loading screen and a time limit end it too. Details: [follow.md](follow.md).

## The menu for a player

From interacting with a player, Square or Cross on one you have chosen, a name in the chat, the group list, or "The menu for this player" in the list of friends. It has what the game's own menu offers for them at that moment, and entries of addons such as "Follow". Up / Down chooses, Cross does it, Circle goes back a step or closes. A grey entry says why it cannot be used. Leaving, kicking, ignoring and the like need a second press. Settings > Our windows > "Menu for a player" brings back the game's.

**You keep playing while it is open:** walking, camera, aiming, running, dodging, jumping and the hotbar with L2 / R2 work as always. Only the D-pad and Circle belong to the menu at once. Nothing in it is marked at first, and Cross is still the game's; it belongs to the menu once you have chosen something with the D-pad. So no press meant for the fight can answer it. Square is the game's too: again on the same person it closes the menu, with somebody else chosen it turns to them. "Open the map" and "The game's own menu" are entries at the end.

It closes by itself when you go on with something else: an ability from the hotbar, a fight begins, another target, a window or question of the game comes, 4 seconds of walking after your last choice with the D-pad, or 10 seconds without a press.

It takes the whole controller, as the other windows do, when it comes from one of them (friends, cabal, somebody's equipment) or while the pointer is up. Then Square is the map or no, and R3 the game's own menu. With the mouse: click an entry.

## Party list

With tab targeting, D-pad up / down goes through it, yourself first, in a raid through everybody. Square opens the menu for the chosen member, also for one who is away. Circle lets go. Settings > Party: also when alone, buffs, size, opacity, and keeping the game's window.

## Quest list on the HUD

**Cross** tracks (opens the quest window if already tracked), **Square** shows it on the map, **Triangle** opens it in the quest window, **Circle** goes back.

## Even camera turn

On by default (Controls > Camera). The right stick turns the camera by the same amount in every frame, as fast as before. It needs "Keep the mouse out of the camera". More in [movement.md](movement.md#even-turning).

## Only you tilt the camera

On by default (Controls > Camera). While you play with the controller, nothing but your stick or your mouse looks up or down; what the game changes is put back. Walls still bring the camera closer. If the view still wanders slowly, raise the dead zone of the right stick. More in [movement.md](movement.md#only-you-tilt-the-camera).

## Free camera and kept targets

The free camera is off until switched on, keeping the chosen enemy is on. With the free camera (Controller > Camera) the left stick walks where it points on the screen: pull it back and the character turns round and comes towards you. A dodge goes where the stick points. The right stick only moves the camera. An ability turns the character to the middle of the screen. With "Your enemy stays the target" (Controller > Targets), D-pad left / right chooses another and Circle lets go. More in [movement.md](movement.md).

## Auction house and mail

| Page | Buttons |
|---|---|
| Everywhere | L1 / R1 page, Circle closes, R3 the game's window. In a question Cross is yes, Square is no |
| Search | Left / right change a filter, Cross searches (on "Words" it opens the keyboard), Triangle clears, Square switches between filters and offers |
| Offers | Cross buys, left / right turn the page, Triangle changes the order |
| Sell | Cross sets a price: up / down price or amount, left / right 1, L1 / R1 10, L2 / R2 100, Triangle types it, Cross sells, Square goes back |
| Your sales, Bought | Cross takes back, or takes it into the bags |
| Mail | Cross reads, then takes everything. Triangle deletes, left / right scroll |

## Cabal and friends

L1 / R1 page, D-pad up / down chooses, left / right sorts, L2 only those online, Cross opens the menu for a person, Square on the overview opens a small menu with "Leave this cabal", which asks first, R3 the game's window, Circle closes.

## Mail, messages and other signs

The touchpad stops at them right after the quest list, only while there is one: the envelope for messages, what stands above it (items to claim, rewards from PvP, an answer from customer support), the signs for being in a queue, and unread mail. The D-pad goes from one to the next, Cross opens the marked one, Circle goes back.

The window for delivered items: D-pad chooses, Cross takes one, Triangle takes all, both ask first; R3 the game's window, Circle closes.

## Effects

Touchpad until the effects are marked. Left / right choose, up / down switch between you and your target, Cross twice ends a helpful effect of yours, Circle goes back.

## Crafting

Cross puts in or takes out, L1 / R1 changes the kind of work (empowerment, fusion, take apart), Triangle (or Cross on the button below the places) starts and asks: Cross is yes, any other button no. In fusion, Cross on the empty second place opens the list of catalysts and imbuers to buy: Cross asks with the price, Cross again buys one. Square more, R3 the game's window, Circle takes everything back and closes. In the bags, Square opens the item's menu with Upgrade in it.

## Achievements and lore

The first row of each page is the overview: how far you are, what is closest to done (Cross goes there) and what you found last. L1 / R1 page, up / down chooses, Cross unfolds or plays the voice, left / right turns the page, the right stick scrolls, L2 the other side of the story, R2 the next new one, R3 the game's window, Circle closes.

## Dressing room

The window is at the left, your character beside it. What you rest on is tried on.

- **Clothes:** L1 / R1 kind of clothing (the last tab is your saved looks), up / down piece, left / right colour or group, Cross wears, takes off or buys (it asks first), Triangle back to what you wear
- **Square, more:** wear all you try on, favourite, show (yours, everything, not yours yet, favourites, to buy), search by name or colour, save this look. On a saved look: wear, another name, save over it, delete (the last two ask first). What is saved there is what you tried on before you went to your looks, or what you wear if that was nothing
- **Looking at yourself:** right stick turns you and goes up and down your body, L2 away, R2 nearer, L3 the next part (head, upper body, legs, feet, back, all of you), touchpad puts our window away and back
- **Mouse:** drag beside the window to turn, the wheel zooms, a right click there puts the window away and back
- R3 the game's window, Circle back or close

## Looking at another player

"Inspect" in the menu for a player opens it. D-pad moves between clothes, talismans and weapons, the right stick reads on in the details, Square opens the menu for that player (whisper, invite, trade), R3 the game's window, Circle closes.

## Agents

L1 / R1 page, D-pad chooses (left / right: stars, or scrolls agents), Cross collects, chooses or sends, L2 / R2 sorts your agents, Square back, R3 the game's window, Circle closes.

## Keypads, computers, pictures and films

| Where | Buttons |
|---|---|
| Keypad | D-pad chooses, Cross presses, Square deletes, Triangle enters, Circle leaves |
| Computer | D-pad chooses a word, Cross puts it in, Square takes it out, R2 sends, Triangle opens the keyboard, L1 / R1 page, Circle leaves |
| Pictures and films | Cross pauses or plays, up / down scroll, Circle closes |

## Group finder, scenarios and trading

| Where | Buttons |
|---|---|
| Group finder | L1 / R1 page, up / down through all kinds, left / right to the next kind, Cross chooses or takes back, Square roles and joining, R3 the game's window, Circle closes |
| Scenario setup | Up / down line, left / right changes it, Cross to the start button, then twice to start |
| Scenario result | Cross twice leaves, Circle puts it aside |
| Trade | Cross offers or takes back, L1 / R1 bags or table, Triangle looks and confirms, then Cross. Circle cancels the trade |

## Teleport

Options + L1, or the main menu. Up / down goes through all places, L1 / R1 or left / right jumps from region to region. Cross teleports, and asks first if it costs something (Square: no). R3 opens the game's own window, Circle closes.

## Item menus

Bags and bank: Square opens the item's menu (move, split and more). Split: left / right 1, up / down 10, L1 / R1 least, half, most, Cross splits, Circle back. Builds: Square opens a menu: save over it and delete, which ask first, and rename.
