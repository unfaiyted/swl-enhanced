# Main menu and settings

## Main menu (`ui/SwlPadHub.as`)

- `ITEMS` holds one row per entry, by tab: `["Label", kind, value]`, and if needed a fourth column with what to set on our screen before it opens: `["Friends", "s", 25, {start:1}]`. The kinds are listed above the table.
- `ABOUT` holds picture and sentence by label. An entry without a row there works; it gets a plain window as its picture. Pictures are drawn, see `SwlPadSign.as`: the game has only some of its own, in several styles.
- Something waits behind an entry: `SwlPadHub.tell("Group finder", 1, "Your group is ready.")`. The number becomes the mark (0 takes it away); the sentence is optional and replaces the usual one. Built in: daily rewards, mission reports, and points, those only if they would buy something.
- The menu always opens on Bags. The entries one step away from it, going round the edges (Character, Quests, Teleport, Mission reports), are the ones used most; Square is the map, Triangle whatever was used last. Think of this before moving entries of the first tab.
- **Leaving the game** (kind `x`): "Character select" calls `ProjectUtils.StartQuitGame()`. "Exit game" has no such function; the DLL gets `quit <n> now` and sends the window `WM_CLOSE`, which the client answers exactly as its own menu entry does (both read from the client's code). Only while the main menu is open.
- More than three rows on a tab scroll.

## Settings (`ui/SwlPadMenu.as`, `ui/SwlPadMenuRows.as`)

- `SwlPadCfg` still says what a setting is: name in `swlpad.ini`, kind, default, limits. `SwlPadMenuRows.PAGES` only says where it is shown, under which label and with which sentence.
- A setting that `PAGES` does not mention appears on a tab "More", which exists only then. The scene `hub` fails if one cannot be reached or is there twice.
- Addons are not here but in a window of their own (`ui/SwlPadAddons.as`, screen 32), which the main menu opens. All its texts and groups come from the files of the addon, see [addons.md](addons.md); a new addon or setting needs no change of the UI.
- Left / right and up / down positions (`X`, `Y`) of parts that `SwlPadLayout` moves are left out on purpose.
- `DEFAULTS` holds the values of `swlpad.ini` where `SwlPadCfg` notes how the game is without the file. The scene checks that a fresh file shows no changed value.
- `"@13"` in place of a setting is a link to that screen; `"@-1"` leaves the mark for the debug log, `"@-2"` lets the button tips start again.
- A setting with names in the fourth column is shown as a choice: `OURS` gives "The game's" / "Ours".

## Button tips (`ui/SwlPadTip.as`)

- The first two times a window opens, a strip above it (below it, where there is no room above) names two or three buttons that its line of help leaves out. It goes at the first press, after nine seconds, or when a fight begins. It never takes a press and never covers our hotbar, chat, quest list or party list: without a free place it is not shown, and does not count.
- `table()` holds all texts, one row for each screen. Check a row against `press()` of that screen when either changes. Screens whose line of help already says everything have no row.
- Not on the login screens (their own clip), not beside the game (`opening` is 0), not while a question is open, not in a fight.
- What was shown is kept in `SwlPadTips` (`CharPrefs.xml`), so for each character. The client knows that name only after it has been started anew; until then the tips begin again whenever the UI is loaded.
- `Settings.Tips` switches them off, "Show all tips again" forgets what was shown.

## Scenes

`entry("Crafting")`, `setting("Quests.Scale")` and `choose("ITEM")` in `test/ui/drive.mjs` go to an entry, a setting or an action by name, with real presses. Use them instead of counting.

**Circle.** The main menu has no steps inside, so Circle closes it. In the settings it first leaves the question "Triangle again", then puts down a slot that is being moved, then leaves the list of actions; Square leaves that list too.

## Where the game's tooltip goes

`SwlPadTipAt.beside()` (`ui/SwlPadTipAt.as`) gets every tooltip one of our windows opens. It takes the place of two functions of that one tooltip, so whenever the game lays it out, also after it grew, it ends where we want it:

1. to the right of the window if there is room, else to the left; upper edges level, but never beyond the lower edge of the screen;
2. if neither side has room, at the edge of the screen on the side with more of it.

`SwlPadTipAt.room()` is called when a window opens. If less than one tooltip (290 wide; seen on the screen) fits beside it, the window moves to the left. The abilities at 1000 wide need that on most screens.

Left alone, the game puts the upper edge at the middle of the window. Tooltips of the chat, of effects and of the game's own loot window still go where the game puts them. Test: scene `tipat`.
