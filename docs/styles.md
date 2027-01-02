# Three ways to play

A plan of 2026-12-30. What of it is built stands in the table under F, and in the paragraphs that begin with "Built". Our hotbars are on trial: off, and only to be chosen after a setting of that name is switched on.

1. **Controller**: the cross hotbar and our windows, as today
2. **The game's own controls**: mouse and keyboard as the game has them, with our addons, above all performance. Built, not yet tried in the game: [native.md](native.md)
3. **Mouse, keyboard, our hotbar**: a classic hotbar on the number keys; left and right click no longer attack

"Seen" below means read in the client's program or its scripts, not watched in the running game. Addresses are of SecretWorldLegendsDX11.exe.

## In short

- The style is the setting `Mode` that exists: 0 controller, 2 the game's own, and 1, which was kept free, for the new one
- The new style gets a small UI of its own for the hotbars, `SwlPadDesk.swf`. It is loaded beside `SwlPadSmall.swf`, which has the button, settings and addons already. The large controller UI is not loaded for it
- Bags, map, quests and chat stay the game's own windows in the new style. They were made for a mouse
- Abilities only work while the game is aiming. So the new style keeps the game aiming and shows a pointer over it, as our free mouse does today for the controller
- Switching needs no restart. It never happens in a fight
- The first thing to build is small and helps everybody: our core has to serve the UI while no controller is connected

## A. What each style uses

"Choice" can be changed one by one afterwards.

| Part | Controller | The game's own | Our hotbar | Choice |
|---|---|---|---|---|
| UI loaded | `SwlPadBar`, 1.8 MB unpacked | `SwlPadSmall`, 0.1 MB | `SwlPadSmall` and `SwlPadDesk`, 0.1 MB each | no |
| Hotbar | our cross | game | our rows | yes |
| Weapon energy | ours | game | game; ours over the bar later | yes |
| Your cast bar | ours | game | game | yes, later |
| Target's cast bar, health displays | ours | game | game | yes, later |
| Party list | ours | game | game | yes, later |
| Chat | ours | game | game | no |
| Quest list | ours | game | game | no |
| Map, bags, character, vendors | ours | game | game | no |
| Loot list | ours | game | game | no |
| Menu for our things | our main menu | our button | our button | place, on or off |
| Choosing a target | what is in view, d-pad | reticle | click, Tab | yes |
| Tab key | the game's | the game's: potion | next enemy, or as the game has it | in our hotbar |
| Turning the view | right stick | mouse | mouse with the right button held | sensitivity |
| Left and right click | free for the UI | the game's: attack | choose a target and turn the view, or attack as in the game | in our hotbar |
| Pointer | when the mouse moves | Alt, as in the game | always | no |
| Hints | pictures of buttons | names of keys | names of keys | no |
| Rumble, light bar, stick settings | on | off, not listed | off, not listed | no |
| Addons | same in all three | same | same | yes |
| Perf | as recommended | as recommended | as recommended | yes |

How the values are kept:

- A style is a set of **defaults**, not a set of values that is written over yours. Only what you changed is stored
- Settings of a style are stored for that style: `[Style1]` beside today's sections, which stay the controller's. So a change with the keyboard never spoils the controller's screen
- Addons, sounds and updates are the same everywhere
- The game's own values that we change are noted and put back when the style ends. This exists: `SwlPadKept`

**Later, perhaps:** our cast bars, party list and health in the new style. They are separate classes already. They move into `SwlPadDesk` only when someone asks for them, since each costs time in every frame.

## B. The hotbar for keys

Picture: `build/study/study-hotbar.png`.

### What it can hold

The game has few active abilities. There are twelve real slots, and that fills one row exactly:

| Key | Slot | The game's key today |
|---|---|---|
| 1 to 6 | six abilities | Q, left click, 1, right click, 2, E |
| 7 | ultimate | Z |
| 8 | gadget | C |
| 9 | potion | Tab |
| 0, -, = | three quick items | Shift+1 to Shift+3 |

The five passive abilities are never pressed, so they are not on the bar.

The second row is ours: any usable item from the bags, mounts, pets, emotes, saved builds, and commands. The cross hotbar can do all of that today. It starts empty.

- **One to five hotbars of 12 slots** (the user, 2026-12-30; before, the plan was up to four rows). See "Five hotbars" below
- **No pages.** With 12 real slots there is nothing to hide on a second page
- Changing the weapon and dodging stay keys. They are no slots in the game

### Five hotbars

Decided by the user on 2026-12-30, after the rest of this plan. Where the two differ, this counts.

- One to five hotbars, each switched on by itself. 12 slots each, because the twelve real slots fill one exactly; fewer can be shown. At first the first two are on
- Each has its own shape, by the number of columns: 12x1, 6x2, 4x3, 3x4, 2x6, 1x12. The rows follow from it
- Each has its own place and size, moved with the mouse
- Each has its own keys: none, the row 1 to =, or that row with Shift, Ctrl or Alt. The name of the key stands small on the slot. A click always works. If a key belongs to two slots, or to something of the game, the player is told
- Every slot takes what the cross hotbar can hold: abilities, gadget, potion, items, mounts, pets, emotes, saved builds. Filled by dragging and from a list. A lock keeps a slip of the mouse from moving anything
- A hotbar that is off is not made and costs nothing. More hotbars must not mean more work in each frame: only slots in which something moves are looked at there

**Two ways to use them** (decided by the user on 2026-12-31, after the first try in the game). Both are on trial and off for somebody new:

| | Instead of the game's bar | Extra hotbars |
|---|---|---|
| Settings | `Mode=1` and `HotbarTrial=1` | `Mode=2`, `HotbarTrial=1` and `[Style1] Extra=1` |
| What is in them is kept in | `[Style1]` | `[Style2]`, with the same names |
| At first | two hotbars, the game's twelve places on the first, 1 to = and Alt with them | one hotbar, empty, no keys |
| The game's bar | hidden on the screen | never touched; ours begin above it |
| Keys | as chosen | all are the game's until a slot has a key **and** something in it |
| Tab, clicks and the mouse (`TabKey`, `ClickTarget`, `KeepTarget`, `LeftClick`, `RightClick`, `ViewButton`) | see [targeting.md](targeting.md) | the game's own. Slots are clicked with the pointer (Alt) |

- Each way keeps its own hotbars (only the lock and the names of the keys are one setting for both, in `[Style1]`), so trying the other one mixes nothing up
- They are changed over in the window ("All of them" > "What they are for"), or in `/pad` > Hotbars. Both at once do not exist: with `Mode=1` the extra ones do not count
- In code: `Config::hotbars()` in the DLL, `SwlPadDesk.wayOf` and `go`, `SwlPadSmall.style`. The lines that change over are sent in an order in which every step is one of the two ways, so that nothing is unloaded in between

**Built** (`SwlPadDesk`, `SwlPadDeskRow`, `SwlPadDeskPage`, `SwlPadDeskFill`, `SwlPadDeskCap`, `SwlPadDeskTags`), on trial. The first way was seen in the game on 2026-12-31 ("a pretty solid start"); the window as it is now and the extra hotbars were not:

- **How to get there:** the cards of "How do you want to play?" (first start, first line of the settings, `/padsetup`), `/pad` > Hotbars, or `/padmode hotbar`; for the extra ones the tick on the third card, `/pad` > Hotbars, or `/padmode extra`. Choosing them writes `HotbarTrial=1`. Back: the same places, `/padmode game`, or `HotbarTrial=0` or `Extra=0` in the file
- **The window** ("Hotbars and keys", also from the small button), made like the controller's Hotbar window:
  - **Slots:** a drawing of all hotbars with their pictures. A click chooses a slot, there or on the hotbars themselves. Below it a card: what is in the slot, what that does, its key drawn as a key, what the game has that key for, and the buttons to change it. "Press the key now" appears where the key is. Under the card everything that can go there, in groups with a sign each. "Set its keys" beside each hotbar goes through its slots, and a click on the key in the drawing changes that one
  - **Keys:** the slots one after the other, all keys of a hotbar at once, what the left and the right button do, and the keys taken from the game (below)
  - **Shape and place**, for each hotbar: shown, shape, number of slots, size, back to its place, and "Move things on the screen" ([native.md](native.md)), which moves the hotbars and everything else. The one that is moved gives all of them a place of their own, so the others stay
  - **All of them:** which of the two ways, lock, names of the keys, hide the game's bar, and the end of the trial
  - **Mouse, on trial** (see piece 7), only instead of the game's bar
  - Closed for a minute it is taken apart, as the windows of the small UI are
- **Without a place of its own** each hotbar takes the lowest free room, clear of the others and of the game's displays, see [hud.md](hud.md#the-usual-places). The window stands above them and gets a little smaller if it must (not below 70 %), so that their slots can be clicked beside it
- **Your dodge** stands right above the hotbars, see [hud.md](hud.md)
- What a slot is, beside the pointer, never covers a hotbar: it moves up past them, or stands at the side of a column
- What the game has a key for is a list of ours (`src/gamekeys.h` and `SwlPadDeskGame.LIST`, compared by the core tests). The keys themselves come from the game, also changed ones: [The game's own keys](#the-games-own-keys)
- **Dragging** changes two slots with each other. It works while the window is open, with Shift held, or without the lock. Dropped beside, an item, mount or key goes; an ability of the game stays
- **No slot of the game is moved.** What changes is which of the game's keys a slot of ours asks for, so the game cannot refuse, and its own bar is as it was afterwards
- **Out of the game's bags:** a dropped item goes into the slot under the pointer. It stays in the bag. Whether the game tells a clip of ours about its dragging is to be seen
- **The game's bar** is hidden on the screen only, in the frame in which ours appear and whenever the game shows it again
- **Work in each frame** is the same for one hotbar and for five: six slots are looked at in turn every third frame, and only slots in which something moves are drawn
- Of two slots with the same key the hotbar with the lower number gets it; the window says so on both pages
- A right click on a slot opens its page, but not while they are locked: the right button also turns the view

### Keys

- 1 to = for the first hotbar, **Alt** with them for the second, at first
- **Shift** can be chosen. Shift alone is still the game's dodge, so it is not what the second one begins with. Alt is free in this style. With Alt on a hotbar the game gets Alt only when it is pressed alone
- Q, E, Z and C keep working as well, unless you give them away
- The name of the key stands on the slot. Where the game's own key is used, the game tells its name, also on other keyboard layouts (`<variable name='hotkey_short:Shortcutbar_1'/>`)
- Another key: "Set its keys" beside a hotbar, or a click on the key of a slot, then press the key or a button of the mouse. If the game uses it for something else, the window asks

**Built** (`src/keymap.h`, `src/desk.h`), only with one of the two ways:

- `[Style1]`, or `[Style2]` for the extra hotbars, holds what stands in the slots (`A1` to `E12`), which hotbars are on (`OnA` to `OnE`), the keys of a whole one (`KeysA` to `KeysE`: 0 none, 1 plain, 2 Shift, 3 Ctrl, 4 Alt) and another key for one slot (`KeyA1` to `KeyE12`). What is not in the file has its default. A slot beyond the number of a hotbar (`CountA` to `CountE`) keeps what is in it, but takes no key
- The real key is kept from the game, down and up, and the controller's thread sends the game's own instead, within about 5 ms, for as long as yours is held. What the keyboard repeats does nothing. A key that began for the game stays the game's until it is up
- Nothing is turned while a text field has the keyboard, while a window of the game wants keys for itself (options, browser, a computer or keypad), for 0.4 s after a key that may open the chat line, while a window of ours is open, for 0.3 s after the game came to the front, outside the world, and until the UI of this style has said that nobody types. So without that UI, or if it dies, the keys are the game's. A pointer on the screen (bags open, Alt) no longer ends it: 1 is then still what the slot shows. The abilities of the two buttons are used by the UI then, as a click would go to a window
- **Who has the keyboard is known from two sides** (`KeyGate` in `keymap.h`). Text fields of the game's Flash windows are reported by the UI (`chatfocus`). The game's own chat line is no Flash and our UI cannot see it, so the DLL looks into the client at each key (`focus.h`, [chat-input.md](chat-input.md#keyboard)). The 0.4 s only bridge the time until the line is there. If a Flash window gets the keyboard, the keys wait 0.2 s for the UI to say whether it is a text or a button. In a client where the place is not found the keys are free after Enter until Enter, Escape, a click or a pause of a second
- An empty slot takes no key from the game, except those of its own ability bar, which rest. Alt is only held back if a slot with Alt has something in it; pressed alone the game gets it when it is let go. So where the pointer comes with Alt (without `ViewButton`, and with the extra hotbars), holding Alt no longer shows it then; the window says so
- Ctrl is the game's help with aiming and is held beside other keys: Ctrl+2 counts as 2 unless a slot has Ctrl+2. The key we send reaches the game without your Shift, Ctrl or Alt, or 7 with Ctrl held would be Ctrl+Z, which hides the whole interface
- Shift is the same: with it still down from a dodge 2 is 2, unless a slot has Shift+2 or Shift and the key are something of their own in the game (Shift+R)
- Shift for a quick item (Shift+1) is never pressed: the game would take Shift by itself for a dodge. It goes along with the 1 (in the scan code, which the game does not use) and is there only while the game works on that key
- The game tries Shift and Ctrl also against the keys that are held: its 1 held and then Shift is an item, and no dodge. So if you press Shift or Ctrl while a slot's key is held that means something with it, that key is let go of first
- A key whose end Windows tells nobody, as when another window takes it, is let go of after about 0.2 s. On the number pad Shift turns 1 into End while it is held; it is still the same key
- The second and fourth ability are a click marked as ours. It is only sent while the mouse is over the game
- Nothing is written into the game's own list of keys. After a crash, and without our files, every key is the game's

### The game's own keys

**Built** (`src/gamekeys.h`, `keynames.h`, `keymap.h`; `ui/SwlPadDeskGame.as`, `SwlPadDeskKeys.as`), not tried in the game.

**What was wrong until pre.7.** Pressing Q, E, Z, C or Shift+1 to 3 still reached the game's bar, which is there though nobody sees it. So did the fourth button of the mouse, which is the second key of ability 1, and the keys of slots that had been emptied. With bags open 1 was the game's ability 3. And what we sent met the Ctrl or Shift that was held.

- **Instead of the game's bar** (`Mode=1`) the keys of its abilities, ultimate, gadget, potion and quick items do nothing when you press them, unless a slot has them. With Shift, Ctrl or Alt, too, as the game takes the plain key then. They are kept from the game in our DLL, never changed in the game: back on the game's bar, without our files and after a crash everything is as it was. Extra hotbars (`Mode=2`) change nothing here
- **The keys are those that the game has now.** The game's interface can ask for them (`<variable name='hotkey:Shortcutbar_1'/ >`). Ours does so at the start and whenever one changes, and the DLL turns the names back into keys, with the names that Windows has for the keys of your keyboard. A name that is not understood, or fits two keys, is left out: then the usual key counts, and the page "Keys" says for what. The second key of a command cannot be asked for, so the usual one counts
- An ability without a key in the game is used by the UI
- **Taken from the game.** Somebody wants a key that the game uses for something else: use it here; use it here and give the game's use another key (`MoveToggle_Maps=K`: with K the DLL sends the game's key for the map); or choose another. The page "Keys" lists them with "Give back". All of it is in swlpad.ini, for each way by itself
- **Buttons of the mouse** can be keys: middle, fourth, fifth, and instead of the game's bar also left and right. The wheel cannot: one turn is many presses, and the camera would lose its zoom
- **Left and right button** each attack as in the game (`LeftClick=0`), attack nobody (`1`), or use a slot (`KeyA1=MOUSE1`). With a pointer they are for windows, and while a circle waits for its place, the left one sets it down. A slot with an ability keeps talking and doors; with something else the button does only that. Not together with `ViewButton`
- **What stands in a slot goes to the game without a key**, see [controls.md](controls.md#actions-without-a-key). What is said here of sending the game's key is the way for when that is not possible, or when "The slots need no keys of the game" is off (`/pad`, Hotbars; `DirectCommands=0`)
- **Dodge** can stand in a slot. It goes where you walk. That key goes on working

**How:** `typing.h` already stands between Windows and the game, and can hold back a real key while it lets ours through. A key map there turns 2 into the game's second slot. While you type in the chat, nothing is turned.

### Use, drag, cooldown

- **Click** uses the slot. One click is one use. Holding a key repeats nothing that the game itself would not repeat
- **Drag** with the left button moves a slot; a lock is in the menu, default on. Locked, dragging needs Shift. Dropped beside the bar, an own slot is emptied, a real ability slot is not
- Items come from the game's bags by dragging. The game's drag object is open to scripts (seen: `com.Utils.DragManager`, `DragObject`). Whether a clip of ours may take part is to be tried. If not: right-click on an empty slot opens a list
- Cooldown with seconds, out of range, too little energy, number of items: all in `SwlPadBar` today. That part moves into a class of its own that both bars use

### Why clicks attack, and how to stop it

Seen in the client. While it aims, its mouse handler (0xAB2500) does this:

| Button | First | Then |
|---|---|---|
| left | uses what is under the reticle: a person, a door | uses slot 101 |
| right | | uses slot 103 |

101 and 103 are the second and fourth ability. They are two settings of the client, `ReticuleLeftMouseSlot` and `ReticuleRightMouseSlot`. The two slots also have key commands, `Shortcutbar_2` and `_4`, that merely have no key.

| Way | What | |
|---|---|---|
| 1 | The game never gets the clicks. Exists as "Ignore mouse buttons" | **for the new style** |
| 2 | Point the two numbers at an empty slot, in memory only. A click still talks and opens doors | a fallback for the new style; small, untried. Not for the game's own controls: they stay untouched |

The two abilities still need a way in. Without a restart: the key map sends a click marked as ours, as the controller does today. It has the same catch as a real one: a person under the reticle is spoken to first. Cleaner: a key for `Shortcutbar_2` and `_4` in `Hotkeys.xml`. That file is read only when the game starts, so the installer should always write these keys, whatever the style.

**The other trap:** the function that uses a slot (0x644E70) does nothing unless the game is aiming. Keys, clicks and scripts all pass through it. So a classic pointer mode, which the client still has (right button turns, click selects), cannot fight. Leading that check past the client would be possible, but nobody knows what the server says, and it changes the rules of the game. **Not recommended.** Instead the game goes on aiming, and our pointer lies over it. That is what `FreeMouse` does beside the controller.

### Mouse and target

| You do | What happens | State |
|---|---|---|
| Move the mouse | the pointer moves, the view does not | exists, needs a controller today |
| Hold right and move | the view turns; the pointer stays | the movement has to be let through: new, small |
| Left click on the UI | the UI gets it | exists |
| Left click on an enemy | it becomes the target and is kept | **built**: by its place on the screen, [targeting.md](targeting.md) |
| Left click on a person near you | talk, as F does | **built**: they become the target. Talking by a click is not |
| Left click on nothing | target stays; a setting clears it | new |
| Tab, Shift+Tab | next, previous enemy | **built** |
| Both buttons | run forward | later |
| Left click while a circle lies on the ground | sets it down | the click must be let through: `place.h` |

- The client's own test of "what is under the pointer" looks only along the reticle (0xAB0880). So a click is judged by where the figures stand on the screen. Close together, it may take the wrong one. Tab corrects that
- **Open, and it decides how good this gets:** does the server count a hit on a kept target that is not under the reticle? The same question stands in [targeting.md](targeting.md). If not, you still have to turn towards the enemy. The hotbar then works all the same, only the classic feeling is less
- The client's free camera (`legacy.h`) is driven by the stick today. Whether A and D should turn or step aside is a setting; default: as the game has it, a step

**Built** (`mouse.h`, `noattack.h`), and off until the study. Settings of `[Style1]`; with all at 0 mouse, clicks and pointer are the game's, and the pointer comes with Alt. `FreeClicks` and `ClickWay` of the first trial still count while the new names are not in the file.

- `ViewButton=1`: the pointer is always there. The game hears nothing of the left and right button; wheel, middle and side buttons stay its own. While an ability waits for its place on the ground the left button is the game's and sets it down
- Hold right and move 3 points or more: the view turns by as much as the hand moves, the pointer is out of sight, and it is back at its place when you let go
- `LeftClick=1`, `RightClick=1` (before: `NoAttack=1` for both, which still counts): the other way, each button by itself, and without a meaning while `ViewButton=1`. The view stays on the mouse as in the game; the numbers of the two slots point to the empty slot 107 for a real click, so it talks and opens doors and does not attack. Ours still use slots 101 and 103
- `KeepTarget=1` keeps an enemy when the reticle finds nobody, `2` also when it finds another and you have chosen yours. 1 at first, as beside the controller: without it the reticle takes away within half a second whom Tab has chosen. 0 if Tab and clicks are both off
- All of it ends with the style, without our UI, in another window and with a pointer of the game: then the mouse is the game's at once. Nothing is written to a file of the game

### Tab and the mouse buttons are two settings

Decided on 2026-12-30:

- With **the game's own controls** nothing of ours touches Tab or the mouse buttons. Tab drinks the potion, clicks attack
- With **our hotbar** there are two settings, to be changed at any time and independent of each other:

| Setting | Default | The game's way |
|---|---|---|
| Tab key | next enemy | potion |
| Left and right click | choose a target, turn the view | attack: second and fourth ability |

- If the clicks attack as in the game, the game turns the view with the mouse again, and the pointer comes with Alt. The hotbar and Tab stay as chosen

### Rules that stay

One press is one action. Nothing is used by itself, nothing is queued by us. Choosing a target takes only what you can see. Nobody gets an advantage; this is a different place for the same twelve slots.

## C. Changing between styles

| Way | |
|---|---|
| At the start | the setting `Mode`; the right UI is loaded from the beginning |
| Settings, the button, `/padsetup` | shows the three cards; with the controller the first lines of the settings are the same choice |
| `/padmode controller`, `game`, `hotbar`, `extra` | at once |
| By a controller | setting "When you pick up a controller": ask me, by itself, nothing. Default: ask |

**Built** (`src/pickup.h`, `SwlPadSmallPick`, `SwlPadOffer`, `SwlPadMode.told`), not yet tried in the game:

- `[Settings] PickUp`: 0 nothing, 1 ask (also without the line), 2 change at once. The question has three answers: yes, always, no. After a no it asks again only when the game is started anew
- With mouse and keyboard the core looks for a controller every 3 seconds while the game is in front, and only reads its buttons. It looks on a thread that does nothing else: going through all devices can take many milliseconds, and the thread for the controller also turns the keys of our hotbars. The UI gets a number, `r` in state.xml: 00 no controller, another number than before is a press. With `PickUp=0` none is looked for
- What is held when the controller takes over does nothing until it is let go of
- Back: only if the change came from picking it up. `[Settings] Before` keeps the style (1 or 2) for that, also over a restart of the game. Whoever chooses a style by hand clears it. Somebody who always plays with a controller is never asked
- It waits for the end of a fight (one line says so), a cast, a cutscene, an open window and typing, for at most two minutes. If a fight begins while the question is open, it goes, the aim is given back, and it comes again after the fight. `swlpad.log` says what it waits for (`controller: not now, ...`)

**A controller counts when one of its buttons is pressed**, not when it is plugged in. Many people leave one connected. The press that wakes it does nothing else. Leftover drift of a stick does not count.

**Back again:** when the controller is gone for 10 seconds, if it was a change by itself. Merely touching the mouse does not change back: the mouse is of use beside the controller, too.

### What is loaded

The way of [native.md](native.md) stays: a variable for each UI in `Modules.xml`, only one is true. A third one is added. No `/reloadui`, no restart. Only the new entry in `Modules.xml` needs one start of the game.

| | Known | To be measured |
|---|---|---|
| Large UI, our scripts | at least 0.3 ms a frame, more in older versions | main thread with and without: `/setoption SwlPadBar`, `main_ms` in perf.csv |
| Large UI, text fields | about 4,700 against 40 without | the same for the middle one; aim: below 300 |
| Large UI, start | one long frame, then a window a frame | length of the change, both ways |
| Memory of the UI | under 2 MB for each window, beside 2,650 MB in use | open addresses after 20 changes: must not grow |
| Middle UI | nothing yet | **limit: 0.15 ms a frame more than the small one** |

Main thread time is not frame rate: the main thread holds up only about 8% of the frames. The gain is mostly in fewer long frames.

### Never in a fight

For a moment there would be no hotbar, held keys would lose their release, the camera would change hands, and the start of a UI is a long frame. So:

- A change waits for the end of the fight. One line says so: "Changes to the controller after the fight"
- It also waits during a cast, a loading screen, a cutscene, an open window, and while you type
- The controller is not dead while it waits: its answer is that line. If the connection breaks in a fight, keyboard and mouse work at once, as they do today
- All held keys are released before the change, and what we set in the game is put back first

## D. The first start

Pictures: `build/study/study-setup.png`, `study-questions.png`.

**Built** on 2026-12-31 with three cards: controller, our hotbars, the game's own look. The third has a tick, "Add extra hotbars": `[Settings] Mode=2` with `[Style1] Extra=1`, and `HotbarTrial=1` as for the second. All hotbars say "on trial". Opened from the settings or the button it shows only the cards, with the present way chosen. The question about picking up a controller is not asked here but when it happens.

**The installer asks nothing.** Today it asks "Do you play with a controller?". That question goes; `-Native` and `native` stay for scripts. An installation that is updated keeps its style and sees no window.

1. The window comes **the first time a character is in the world**, a few seconds after the loading screen, out of a fight. Until then everything is the game's own
2. A card for each style, with a drawn picture and one sentence. **Until our hotbar for the mouse exists, its card is left out:** a grey card would still be a promise. The game's own controls are preselected; the first press of a controller chooses the controller's card
3. A few questions, by style. Only Perf is asked so far; the others come with what they are about (Tab and the clicks with the hotbar, picking up a controller with piece 10):

| Question | Default | Controller | Game's own | Our hotbar |
|---|---|---|---|---|
| Make the game run better | yes | yes | yes | yes |
| When you pick up a controller | ask me | | yes | yes |
| What does Tab do: next enemy, as in the game | next enemy | | | yes |
| Left and right click: choose and turn, attack as in the game | choose and turn | | | yes |
| Which controller: pictures of buttons | recognised | yes | | |

4. Done. If a restart is needed for the keys, the window says so, once

- Mouse and controller work in it, and Escape. Arrows and Enter are left out: the game hears them too, and Enter opens its chat. No question is lost with "Keep it as it is": that means the game's own controls, and the button stays
- It belongs to the small UI, so it is there in every style and costs nothing once it is closed
- **Why not in the character list:** our clip there has not been confirmed in the running game yet, and the settings a character keeps are probably not loaded there yet. It can move there later

## E. The button for the mouse

Picture: `build/study/study-button.png`.

- 30 by 26, dark, under the game's bar at the top right. No golden border; a gold mark only while the pointer is on it
- It opens a short list: Addons, Settings, Hotbar and keys (new style only), Move things on the screen (**built**), How do you want to play?, Help
- Drag it anywhere. It fades to half when nothing is near. It can be switched off; `/pad` and `/padsetup` always work
- In the game's own style it can be clicked when the game shows its pointer (Alt). In the new style always. In the controller style it is off by default
- The addon page of today's small UI has no groups and explanations. The window of the large UI has them and takes the mouse, but it leans on the large UI. It should become a clip of its own that any style loads when it is opened. Until then the small page does

**The game's own menu** at the top left (seen in `MainMenuWindow`) has fixed entries, built in its script. Nothing in the scripts lets others sign in there, and we change no file of the game. So the button stands beside it. Putting a clip into the game's bar from outside would be possible, but it breaks when the bar is loaded again. When the bar hides while you play (`TopMenu=0`, [hud.md](hud.md#the-top-menu-and-the-compass)), the button goes with it and is there whenever the pointer is.

## F. Order of the work

Every piece can be installed alone and is of use alone.

| | Piece | Size | Risk | Mostly in | Tests |
|---|---|---|---|---|---|
| 1 | Core serves the UI without a controller (**built**, not tried in the game) | small | middle: the main loop | `core.cpp` | core tests without a controller; every line kind; controller unplugged while a window is open |
| 2 | The button, and settings and addons for the mouse (**built** for the game's own controls, not tried in the game) | middle | low | `SwlPadSmall*` | a scene: click, drag, move, Escape |
| 3 | First start and cards; installers ask nothing (**built**, with three cards since 2026-12-31) | middle | low | new `SwlPadSmallSetup`, `install.*` | scene with mouse, keys, controller; update keeps the style |
| 4 | **Study in the game:** pointer without a controller, turning with the right button, hits on a kept target | small | this is where it can fail | a test build | by hand, half an hour, see below |
| 5 | Slots and cooldowns in a class of their own (**built**, the comparison of the pictures, `test/ui/same.sh 2847237`, has not run yet) | middle | middle: today's bar must not change | `SwlPadBar`, new `SwlPadAction` | pictures of the cross hotbar before and after are equal |
| 6 | Key map in the DLL (**built**, `./build.sh test` and `test/wine.sh bars` have not run yet) | middle | middle | `typing.h`, new `keymap.h`, `desk.h` | core tests: held, released, typing, focus lost |
| 7 | Mouse: clicks free, view with the right button, circle (**built**, off until the half hour in the game; `test/wine.sh barsmouse mouse findchat` has not run yet) | middle | high | `mouse.h`, `desk.h`, `noattack.h` | core tests; then by hand |
| 8 | The hotbars, style 1, `SwlPadDesk.swf` (**built**, on trial; its scene passes, cost not measured) | large | middle | new `SwlPadDesk*`, `Modules.xml` | scenes: use, drag, keys, sizes; cost scene |
| 9 | Target by click and Tab (**built**, not tried in the game) | middle | high: depends on 4 | `SwlPadTarget`, `keep.h` | scene with several enemies; by hand |
| 10 | Change by the controller (**built**, not tried in the game) | middle | middle | `core.cpp`, new `style.h`, `SwlPadLink` | fight, cast, typing, loading; 20 changes |
| 11 | Real Windows, second player | small | unknown | | fresh install, both mouse styles, removing |

**Pieces 1 to 3 are enough for a first installation on Windows with the game's own controls.** The rest can follow.

### In parallel

| Round | Side by side | Why it works |
|---|---|---|
| 1 | 1 alone, with the test build for 4 | everything else needs it |
| 2 | 2 and 3; 5; 6 | UI small, UI large, DLL: no file in common |
| 3 | 7; 8 | DLL and UI; the lines between them are written down first |
| 4 | 9; then 10 | both touch what came before |

Shared files have **one owner a round**: `core.cpp`, `mapper.h`, `settings.h`, `SwlPadCfg`, `Modules.xml`, `test/ui/Harness.as`. The others send that one a list of the lines they need.

### The half hour in the game (piece 4)

1. No controller: does the pointer appear while the game aims, and do 1 and E still work?
2. Right button held: does the view turn smoothly, and does it stand still afterwards?
3. A kept target at the edge of the screen: does an ability hit it? And behind you?
4. The two slot numbers changed: does a click still open a door and no longer attack?

**What is needed for it.** All switches are in the game: `/pad`, and "Hotbars and keys", page "On trial". The names in the file are given as well:

| Step | Switch | What to do | What to write down |
|---|---|---|---|
| 0 | "How do you want to play?" > "Our hotbars" (`[Settings] HotbarTrial=1`, `Mode=1`) | Go somewhere quiet with one weak enemy. No controller | 1 is your first ability, 2 the second. Does Q still work, and can you type 1 and 2 in the chat? |
| 1 | "The right button turns the view" (`[Style1] ViewButton=1`) | Move the mouse, press 1, 2 and 6, click a slot | Is there always a pointer? Does the view stand still? Does a click on empty ground do nothing? |
| 2 | the same | Hold the right button and move, slowly and fast, then let go | Smooth? Does it stop at once? Is the pointer where it was? As fast as in the game? |
| 2b | the same | An ability that needs a place on the ground, then a left click | Is it set down where the circle is? |
| 3 | "Your enemy stays the target": "Until another" (`KeepTarget=1`, as it is at first) | Choose the enemy with Tab, turn away until he is at the edge of the screen, press 1. Then with your back to him | Does it hit, does the game say "no target", or does it miss? |
| 4 | page "Keys": both buttons "Attacks nobody" (`LeftClick=1`, `RightClick=1`), and "The right button turns the view" off | Click on a person, a door, an enemy, and nothing | Does it talk and open? Does it attack? |
| 5 | the same as 1 | Drag an item out of the game's bag onto a slot | Does it stay on the slot, and in the bag? |
| end | "End the trial" (`Mode=2`) | | Is everything as before: keys, bar, clicks? |

`swlpad.log` says what each step did (`hotbar:`, `mouse:`, `clicks:`, `keep:`), without names and without anything typed.

If 3 says no, the new style is a hotbar with a reticle. If 1 or 2 says no, clicks are freed by way 2, the pointer comes with Alt as in the game, and the hotbar stays as planned.

## Decided

The user said yes to all five on 2026-12-30.

| | Question | Answer |
|---|---|---|
| 1 | Are bags, map, quests and chat the game's own in the new style? | Yes. Made for the mouse, and nothing to load |
| 2 | May Tab choose the next enemy, with the potion on 9? | Yes, and ask at the first start |
| 3 | When a controller is picked up: ask, or change by itself? | Ask, with "always" in the question |
| 4 | Is Perf on by default for a new player? | Ask at the first start, "yes" preselected. What was measured counts for one computer |
| 5 | Install on Windows after pieces 1 to 3, with the game's own controls, or wait for the hotbar? | After 1 to 3: it tests the installer early |

## Not known

- Whether the server counts hits on a kept target outside the reticle
- How turning with the right button feels
- Whether our slots can take items dragged from the game's bags
- What the middle UI costs
- Everything on a real Windows
- `MouseCombat` and `UseNewMouseFunc` stand in the game's `CharPrefs.xml`, but neither the program nor its scripts contain their names. They do nothing. `MouseOverTargeting` beside them is different: the scripts of the group's list read it, and it works, see [targeting.md](targeting.md#healing-by-pointing)

The pictures are drawn with our own code; their source lies beside them in `build/study`, which is not in the repository.
