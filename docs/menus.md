# Main menu and settings

## Main menu (`ui/SwlPadHub.as`)

- `ITEMS` holds one row per entry, by tab: `["Label", kind, value]`, and if needed a fourth column with what to set on our screen before it opens: `["Friends", "s", 25, {start:1}]`. The kinds are listed above the table.
- `ABOUT` holds picture and sentence by label. An entry without a row there works; it gets a plain window as its picture. Pictures are drawn, see `SwlPadSign.as`: the game has only some of its own, in several styles.
- Something waits behind an entry: `SwlPadHub.tell("Group finder", 1, "Your group is ready.")`. The number becomes the mark (0 takes it away); the sentence is optional and replaces the usual one. Built in: daily rewards, mission reports, and points, those only if they would buy something.
- The menu always opens on Bags. The entries one step away from it, going round the edges (Character, Quests, Teleport, Mission reports), are the ones used most; Square is the map, Triangle whatever was used last. Think of this before moving entries of the first tab.
- More than three rows on a tab scroll.

## Settings (`ui/SwlPadMenu.as`, `ui/SwlPadMenuRows.as`)

- `SwlPadCfg` still says what a setting is: name in `swlpad.ini`, kind, default, limits. `SwlPadMenuRows.PAGES` only says where it is shown, under which label and with which sentence.
- A setting that `PAGES` does not mention appears on a tab "More", which exists only then. The scene `hub` fails if one cannot be reached or is there twice.
- Left / right and up / down positions (`X`, `Y`) of parts that `SwlPadLayout` moves are left out on purpose.
- `DEFAULTS` holds the values of `swlpad.ini` where `SwlPadCfg` notes how the game is without the file. The scene checks that a fresh file shows no changed value.
- `"@13"` in place of a setting is a link to that screen; `"@-1"` leaves the mark for the debug log.
- A setting with names in the fourth column is shown as a choice: `OURS` gives "The game's" / "Ours".

## Scenes

`entry("Crafting")`, `setting("Quests.Scale")` and `choose("ITEM")` in `test/ui/drive.mjs` go to an entry, a setting or an action by name, with real presses. Use them instead of counting.

**Circle.** The main menu has no steps inside, so Circle closes it. In the settings it first leaves the question "Triangle again", then puts down a slot that is being moved, then leaves the list of actions; Square leaves that list too.
