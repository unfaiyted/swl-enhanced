# Main menu, hotbar and settings

## Main menu (`ui/SwlPadHub.as`)

- `ITEMS` holds one row per entry, by tab: `["Label", kind, value]`, and if needed a fourth column with what to set on our screen before it opens: `["Friends", "s", 25, {start:1}]`. The kinds are listed above the table.
- `ABOUT` holds picture and sentence by label. An entry without a row there works; it gets a plain window as its picture. Pictures are drawn, see `SwlPadSign.as`: the game has only some of its own, in several styles.
- Something waits behind an entry: `SwlPadHub.tell("Group finder", 1, "Your group is ready.")`. The number becomes the mark (0 takes it away); the sentence is optional and replaces the usual one. Built in: daily rewards, mission reports, and points, those only if they would buy something.
- The menu always opens on Bags. The entries one step away from it, going round the edges (Character, Quests, Teleport, Crafting), are the ones used most; Square is the map, Triangle whatever was used last. Think of this before moving entries of the first tab.
- **Leaving the game** (kind `x`): "Character select" calls `ProjectUtils.StartQuitGame()`. "Exit game" has no such function; the DLL gets `quit <n> now` and sends the window `WM_CLOSE`, which the client answers exactly as its own menu entry does (both read from the client's code). Only while the main menu is open.
- **Only one question.** Our own (Cross twice) is it: `SwlPadLeave` then presses "Exit now" in the game's window as soon as that is there. The yes is good for one window and three seconds, only for a window that was not up before, and it is void when another screen is opened. The game's window asks as before, with Cross and Circle on its two buttons, when it opens in any other way, in a fight or while an enemy is after you, when you are dead, in an activity of the group finder, and whenever the UI cannot tell. In these cases our question says "after a countdown".
- **What the game's window is** (read in its sources and in the client, not tried): `StartQuitGame` (0xA72470) and `WM_CLOSE` both end in 0x427070, with 1 for the character list and 3 for closing. It tells the server that you are leaving, or refuses with a message (0x5FAB00; when, is not read), and makes one object (0x2561448) that keeps the 1 or 3 and opens `LogoutWindow.swf`. The 15 seconds are counted by that window's script alone, and are always the same, in a fight, a dungeon or a town. "Exit now" and the end of the 15 seconds do the same, `ProjectUtils.QuitGame()` (0xA72380): it leaves in the kept way, at once, without asking the server. `CancelLogout()` (0xA72E90) takes it back and tells the server. `CloseLogoutWindow()` is an empty function by now; the other two close the window. So the countdown is time to think it over, and the game itself lets you skip it anywhere.
- Not used: calling `QuitGame()` directly after `StartQuitGame()`. The client's code allows it and the window would never be seen, but the client would then close a window it is just loading, which it never does by itself. If the window can be seen flashing up, this is the next thing to try.
- **Not known:** how long the server keeps a character in the world who leaves without waiting.
- More than three rows on a tab scroll.

## Currencies (`ui/SwlPadWallet.as`, screen 36)

The currencies of the game's own wallet (`GUI.Wallet.WalletWindow`) in its order, then the keys for dungeons, scenarios and lairs, and chests. Limits: `GetTokenCapTweakName(id)` gives the name of a tweak, `GetGameTweak` its value; for the keys as in the group finder (`SwlPadGroupData.keys`). The game's wallet has the line with the limit in its source, but not in use, so whether the client still fills it has to be seen in the game; without one the window only says how much you have. Weekly limits are left out for the same reason. It listens (`SignalTokenAmountChanged`) only while it is open. R3: `wallet_window`.

## Your buttons (`ui/SwlPadDiagram.as`, screen 37)

The picture of the controller with what each button does. `SwlPadDiagramFacts` reads it from `SwlPadCfg.values` by the rules of `src/mapper.h` (what stands in `[TabTarget]` comes before `[Buttons]`, `.hold`, the pages of the hotbar, Create alone as the touchpad); only the page for our own menus is a fixed list. `SwlPadDiagramArt` draws the three shapes from short paths of our own; each button has a bright copy, so marking one draws only the lines.

- **Which shape:** `ButtonPictures`, else the kind of buttons shown, and the Deck if `System.deck` says so
- **What is held** comes as `t` of `state.xml`; while this screen is open the DLL also tells Create (3) and the touchpad (4) there (`Menu::layer`)
- **Lines:** `WAYS` has the points a line goes round by. The scene looks for lines that cross each other or another button, in every shape
- **To the other windows and back:** `SwlPadDiagram.lead`. 1: Circle on the first page of the hotbar, settings or addons comes back here; 2: the list of actions was opened at once, and its end does. Closing everything forgets it. Opened in any other way those windows close as before
- **Cost:** made when it opens, piece by piece over a good dozen frames (`next()`: the frame and its title, the tabs, the drawing, the words, the rest), as all at once would be a long frame. No new piece is begun after 3 ms. Presses count from the first frame on. Every page keeps what was made for it, L2 and R2 are made ahead while the window is open. Gone half a minute after it closes (`SwlPadIdle`). After that nothing by frame but a look at what is held. The scene `diagramcost` has the limit for one step

**After the controller was chosen** (`ui/SwlPadWelcome.as`, screen 38): the question about rumble, then the picture. `PadWelcome` in `[Settings]` says what is still due: 1 and 2 both, 3 the picture only (somebody who has played before and now picked up a controller), 0 nothing. `SwlPadPopup` looks twice a second while none of its windows is up, and it waits for three quiet seconds: nothing open, no fight, no cast. "Try it" is the line `shake`, which the core plays with the addon off as well.

## Hotbar (`ui/SwlPadHotbar.as`, screen 34)

On the first page of the main menu. Everything about the cross hotbar is here and nowhere else; Settings and Controller only have an entry that leads to it.

- **Assign:** a drawing of the bar (`SwlPadCross`) made of the same slots as the real one: `SwlPadAction.bind()` and `face()` put key, picture, number and word into both, so a slot cannot look different in the two. The D-pad moves the yellow frame, L2 / R2 turn the page. The card below says which buttons, what is there, and what that does.
- The real bar is not marked: one place to look at. It shows every change at once if it has that page. Putting something on the bar from the bags, mounts, pets and emotes still works on the real bar, as those windows need their room.
- Cross chooses what goes there, Square picks up and Cross puts down (the two swap, also from page to page). Triangle: this slot as it comes with the mod, again: this page, again: undo.
- **Look:** `SwlPadMenuRows.LOOK`, drawn by the same `SwlPadRows` as the settings.
- **What goes there** (`SwlPadPicker`): the groups at the left (`SwlPadSide`, L1 / R1), what is in one of them at the right, bag items as pictures. The buttons in the Controller menu use the same one. It opens the group with what is there now, otherwise the one that was open last. At the right of a row: where on the bar it already is. L2 / R2 go a screen further in long lists.
- `SwlPadActions` holds the groups and a sentence for every action. The keys and their names are in `SwlPadCfg.ACTIONS`; one that is in no group turns up under "More". Bags, mission items, mounts, pets and emotes are looked up when the list opens. Commands and addons cannot be put on a slot: a binding in `swlpad.ini` can only be a key, an action of ours, an item or a mount, pet or emote.
- An empty quick item says so, and how it is filled: bags, Square on an item, "Quick item...".

## Settings and Controller (`ui/SwlPadMenu.as`, `ui/SwlPadMenuRows.as`)

One class, two windows: "Settings" is screen 1, "Controller" screen 35. Categories at the left (`SwlPadSide`, L1 / R1), the rows of one of them at the right (`SwlPadRows`), as in the list of what goes on the hotbar.

- Where a setting belongs: if somebody with mouse and keyboard would want it too, it is in `SwlPadMenuRows.SETTINGS`; if only the controller needs it, in `CONTROLLER`; how the hotbar looks is in `LOOK`. The camera is all in `CONTROLLER`, so that nobody has to look for it in two places.
- The most wanted category comes first, and in it the most wanted setting. No category is longer than two screens (22 rows), and all of them fit in the column (13, with "More"). The scene `settings` checks both, and that no name is cut.
- Create + Options, `/padsettings` and `/pad settings` open Settings; it has a category "Controller" that leads to the other two, and those lead back. `/pad controller` and `/pad hotbar` go there at once.

- `SwlPadCfg` still says what a setting is: name in `swlpad.ini`, kind, default, limits. `SwlPadMenuRows` only says where it is shown, under which label and with which sentence.
- A setting that is in none of the three tables appears in the settings under "More", which exists only then. The scene `hub` fails if one cannot be reached or is there twice.
- Addons are not here but in a window of their own (`ui/SwlPadAddons.as`, screen 32), which the main menu opens. All its texts and groups come from the files of the addon, see [addons.md](addons.md); a new addon or setting needs no change of the UI.
- Left / right and up / down positions (`X`, `Y`) of parts that `SwlPadLayout` moves are left out on purpose.
- `DEFAULTS` holds the values of `swlpad.ini` where `SwlPadCfg` notes how the game is without the file. The scene checks that a fresh file shows no changed value.
- `"@13"` in place of a setting is a link to that screen; `"@-1"` leaves the mark for the debug log, `"@-2"` lets the button tips start again.
- `SwlPadRows` draws and changes the rows, with defaults, undo and the two lines below them. A window only gives it the rows: the two menus and the tab "Look" of the Hotbar window share it.
- A setting with names in the fourth column is shown as a choice: `OURS` gives "The game's" / "Ours".

### What a setting changes can be seen (`ui/SwlPadTry.as`)

For the settings window (screen 1). The first word of the chosen setting says which display it belongs to; that one gets `preview(true)`, as in the HUD layout, and the window goes where it covers least of it: its usual place, a side, or up, or down. If no place is free, it gets smaller for as long as that setting is chosen. It always stays below the game's menu line at the top (31 high, read from its clip), smaller rather than higher, unless that line is set to "Never". With a setting of another display, and when the window closes, everything is as before. The chat is there anyway; the map is left out, as it only shows while it is open. Test: `livelook`.

## What is new in the bags (`ui/SwlPadFresh.as`)

What was in the bags, among the mission items and worn is counted when a character has loaded and whenever the bags close. What is more than that when they open is new: a bright edge that swells softly, "NEW", and the number in the line at the top. Compared by name, kind and rarity, not by rank or binding, so wearing or improving something does not make it new; a stack that grows is not new either. An item stops being new when the cursor leaves it. All of them are looked through when the window opens, after a press and once a second, only while it is open. For this session only: after a restart or a reload of the interface nothing is new. Test: `fresh`.

## Button tips (`ui/SwlPadTip.as`)

- The first two times a window opens, a strip above it (below it, where there is no room above) names two or three buttons that its line of help leaves out. It goes at the first press, after nine seconds, or when a fight begins. It never takes a press and never covers our hotbar, chat, quest list or party list: without a free place it is not shown, and does not count.
- `table()` holds all texts, one row for each screen. Check a row against `press()` of that screen when either changes. Screens whose line of help already says everything have no row.
- Not on the login screens (their own clip), not beside the game (`opening` is 0), not while a question is open, not in a fight.
- What was shown is kept in `SwlPadTips` (`CharPrefs.xml`), so for each character. The client knows that name only after it has been started anew; until then the tips begin again whenever the UI is loaded.
- `Settings.Tips` switches them off, "Show all tips again" forgets what was shown.

## Scenes

`entry("Crafting")`, `setting("Quests.Scale")` and `choose("ITEM")` in `test/ui/drive.mjs` go to an entry, a setting (of the window that is open; from Settings it goes over to Controller by itself, and back) or an action (in the open groups) by name, with real presses. Use them instead of counting.

`diagram` and `diagram2` look at "Your buttons": changed buttons, lines that cross, every way in, out and back, all sizes of screen and text, the question about rumble, and that nothing stays. `diagramcost` counts what is made in the longest step.

**Circle.** The main menu has no steps inside, so Circle closes it. In the settings it first leaves the question "Triangle again", then leaves the list of actions. In the Hotbar window it also puts down a slot that is being moved.

## Where the game's tooltip goes

`SwlPadTipAt.beside()` (`ui/SwlPadTipAt.as`) gets every tooltip one of our windows opens. It takes the place of two functions of that one tooltip, so whenever the game lays it out, also after it grew, it ends where we want it:

1. to the right of the window if there is room, else to the left; upper edges level, but never beyond the lower edge of the screen;
2. if neither side has room, at the edge of the screen on the side with more of it.

`SwlPadTipAt.room()` is called when a window opens. If less than one tooltip (290 wide; seen on the screen) fits beside it, the window moves to the left. The abilities at 1000 wide need that on most screens.

Left alone, the game puts the upper edge at the middle of the window. Tooltips of the chat, of effects and of the game's own loot window still go where the game puts them. Test: scene `tipat`.
