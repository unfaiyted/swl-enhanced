# How our windows look

The aim: our screens should look as if the game's own artists had made them. The first part says what the game does, measured in its
Flash files; the second what we made of it, and which helper draws it. New screens use the helpers and contain no colour numbers.

## What the game does

Measured in the local install (`Data/Gui/Default/Flash`: character sheet, shop, trade post, friends, teleport, journal, abilities,
tooltip) and in the interface sources. Sizes are Flash units at the game's normal interface scale.

**Windows**
- Ground: pure black, 80 % opaque. No blue. A second layer of white lies over the top tenth: about 27 % at the upper edge, gone after 65.
- Corners are small, about 4 to 6 on a tall window (10 on the small ones). A soft black shadow reaches 15 out.
- A white line of 1 around the window exists, but several windows turn it off (character sheet, bank, challenges).
- Title: regular font, 16, white, left, 12 in from the corner. Below it a hairline that is brightest in the middle (70 %) and gone at both ends.
- Padding 10 to 12. Windows are 300 to 700 wide.

**Headings and groups**
- A heading stands on a ground of white that runs out to the right (29 % to nothing) between two hairlines (70 to 80 %) that run out as well. 17 to 20 high, text 12, regular.
- In the game, things that belong together sit in a box whose white fill runs out *downwards*. Ours do not: long texts stand in them, and over the real scenery the thin white was hard to read. Our `group` is a solid grey (0x2C2C2C, 95 %) with a hairline around it.
- Sub-headings are plain text with a full line of 1 below.

**Buttons**
- Quiet button (character sheet): white 30 % running out to the right, with a hairline that does the same, corner 2, 25 high, text 10 to 12 in the middle.
- Main button: white 60 % at the ends and almost clear in the middle, line of 1, corner 5.
- Plain grey one: 22 high, corner 4, lower half `474747`, upper half `797979`, a small shadow. The light version is `C2C2C2` / `DDDDDD` with black text.
- Under the mouse everything gets a little lighter over 10 frames, pressed it gets lighter still, disabled is text `666666` or half the opacity.

**Tabs**: 27 to 31 high, round corners at the top only, the right side slants. Not chosen: `464646` to `5D5D5D`, text `EAEAEA`. Chosen: `646464` to `868686`, white text. They stand on a line of `656565`.

**Lists**: rows of 20 to 35. A chosen row is a flat `333333`, in drop-down lists with corner 4 and 35 % opaque under the mouse. Column heads `454545`, lines `666666`.

**Scroll bar**: a track 6 wide, `444444`, round; in it a bar 5 wide, `DBDBDB`.

**Item slots** (40 units)
- Frame of 2 in the colour of the rarity: white, `00FF16`, `02B6FF`, `D565F8`, `F29F05`, `E62738`. Corner 5.
- Talismans have cut corners (12 long) instead of some of the round ones, so that the seven fit together: 1 bottom left, 2 both at the bottom, 3 bottom right, 4 top left, 5 both at the top, 6 top right, 7 (head) all four.
- Ground: two colours that belong to the kind of item (`Colors.GetColorlineColors`), the lighter one coming up from below. The pictures themselves are white drawings without a ground.
- The level sits on a small dark plate (`252525` to `696969`, corner 3) with a frame in the rarity's colour, on the upper left corner; up to four yellow dots at the bottom show the quality.

**Tooltip**: `1E1E1E` to `555555` from bottom to top, 90 % opaque, corner 9, line of 2 in `DDDDDD`, divider lines `666666`.

**Text**: Futura. The regular cut nearly everywhere, 11 to 16; the heavy one only for big headlines. White for almost everything, `E5E5E5` for long texts, `AAAAAA` for side notes and goals, `999999` for read mail, `666666` for disabled. What you cannot afford or use is `FF0000`. Gold (`F7CA65`, `D3A308`) marks a chosen page and members' things. There is hardly any blue apart from the rarity.

**Movement**: windows are simply there and simply gone. Only parts inside them move, 0.2 to 0.5 seconds, evenly.

**Sounds** are effect packages played on the player's own character: `AddEffectPackage("sound_fxpackage_GUI_<name>.xml")`.
`click_tiny` for every button and for closing a window; `item_slot` when an item lands somewhere, `item_slot_fail` when it may not;
`purchase_power` for learning an ability; `loot_bag_open`, `trade_success`, `achievement_get` and so on for events. There is no volume to pass.

## One clip, one ground

**The client does not blend two fills of one clip.** Where they overlap, the later one takes the place of the earlier. Thin white over black in one clip is therefore thin white over the *scenery*. Ruffle, which our tests run in, blends them, so pictures of tests looked right while
the game showed pale glass. (Seen in screenshots of 2026-12-28: under a header the scenery had its full brightness.) Lines are drawn separately and are not affected, neither are clips over clips.

- `SwlPadArt.sheet(m, solid)` gives the clip for the next fill: a see-through one over an earlier one goes into a second clip, `ink`, below all children of `m`. All helpers below use it. `glass` and `chosen` are one fill with the colours worked out (`mix`, `grey`).
- Clear with `SwlPadArt.wipe(m)`, never with `m.clear()`.
- `fade()` returns the clip to draw the outline in and to end the fill in.
- Two see-through fills on top of each other of your own: one clip each.
- `test/ui/Fills.as` watches every scene for it.

## What ours do

Different from the game on purpose: 88 % black instead of 80 % (we show more text over a moving picture), texts not under 13, and a
brighter chosen row with a golden edge, because without a mouse pointer the row is the only sign of where you are. **Gold means the cursor or a question**; use it for nothing else.

| Part | Helper | Notes |
|---|---|---|
| Colours | `SwlPadArt.TEXT SOFT FAINT OFF`, `GOLD COIN BAD GOOD` | text, long text and help, side notes, not available; cursor, amounts, refused, done |
| Window with title | `SwlPadArt.panel(mc, w, h, title)` | title at 22, 11, size 18; line at 39; tabs at 44; content from 78 |
| Window without title | `SwlPadArt.glass(m, x, y, w, h, 6, SwlPadArt.CLEAR)` | also for small menus on top of a window (97) |
| Heading | `heading(m, name, x, y, w, text)` | 22 high; returns the text field |
| Text on the scenery, on a picture or on a coloured bar | `new SwlPadEdge(m, name, x, y, w, size, align, bold, colour)`; `SwlPadHint.edge = true` | a dark edge, made of copies. Over the bare scenery also `shade(m, x, y, w, h, r, 60)` behind it: soft darkness on all sides, no box |
| Box around a part | `group(m, x, y, w, h)` | for the details beside or below a list; solid, see above. Text on it: `FAINT` or brighter |
| Line | `rule(m, x, y, w, 1, 55)`, `wash(m, x, y, w, 1, 55, 0)` | gone at both ends; running out to the right |
| Tabs | `strip(...)`, `lit(tab, on)` | with the pictures of the buttons at both ends and the line below |
| Button | `button(m, name, x, y, w, h, text)`, `lit(b, on)`, `able(b, false)` | |
| Chosen row or tile | `chosen(m, x, y, w, h, 100)`; at rest `plate(m, x, y, w, h, 3, 100)` | draw once in a clip of its own, then only show and hide it |
| List | `SwlPadList` | rows, scroll bar, dots after long names; the chosen row is always white (`SOFT` if it is `dim`), whatever its colour otherwise; `cold` while the cursor is elsewhere; `edge` and `line` of an item give its picture the slot look |
| Item or ability | `SwlPadSlot`: `item(host, it)`, `dress(frame, line, cuts)`, `pick._visible` | frame, ground and cut corners as in the game |
| Scroll bar | `scroller(m, name, x, y, h)`, `slide(bar, first, seen, all)` | hides itself when everything fits |
| Long names | `SwlPadArt.short(field, text)` | dots; remembers its results |
| Press again | `SwlPadSure`: `yes(key)`, `no()`, `asks(key)`, `show(words)` | golden bar, the words begin with "Cross again: ..." and name the price; answers within 350 ms do not count |
| Appearing | `place()` does it | 0.1 seconds, stops by itself |
| Sound | `SwlPadSound.play(kind)` | see below |
| Line of help | `host.help(["Cross: open", ok ? "Square: more" : "", "L1 / R1: page"])` | puts the parts in the usual order (Cross, Square, Triangle, L and R, d-pad, Options, Circle) with the usual space and ends with "Circle: back" or "Circle: close"; empty parts are left out, and a part of your own beginning with "Circle:" takes that place. Call it when the texts are drawn |
| Line under a question | `host.helpAsk("equip")` | "Cross: equip, Square: no, Circle: back", the same for every question |
| Numbers | `SwlPadQuestData.number(n)` | 12,345; no full stop after the picture of a currency |

**Buttons.** Cross does the obvious thing and answers every question with yes. Square opens the menu with the rest (`SwlPadPick`), and
nothing that costs or destroys starts straight from it. R3 is the game's own window, wherever there is one. Triangle is one extra of
the screen. L1 / R1 stand at the tabs, so the line of help leaves them out there. A button is only named when it does something now.

**Messages** have a line of their own; the line of help never gives way to them. `BAD` for what was refused, `GOOD` for what was done,
`TEXT` for what is still going on, `COIN` only for amounts. In the windows with items `say(s)` is done, `say(s, true)` refused, `remark(s)` neither. An empty page says why it is empty and what to do about it.

**Sounds.** `SwlPadBar.press` gives every press in a menu its click and Circle its own, so a screen has nothing to do. It calls
`play("refuse")` when it says no, `play("done")` when something took effect, `play("learn")` for abilities; that replaces the click.
Nothing is played for the quest list, chat, map and the game's small windows, as those are on screen while you play. Setting: `Sounds` in `[Settings]`, 0 off, 1 on, 2 silent when only the selection moves.

**Sizes.** Draw everything at factor 1; the settings come later. `SwlPadArt.scale(w, h)` gives the factor for a window of that size: 1 up to
1000 px of screen height, then growing with it to 1.8, times "Size of all menus" (`HUD.MenuSize`), and never more than fits with 12 px to spare. The clips for mouse and keyboard read the settings themselves and hand them to `SwlPadArt.menus` and `SwlPadArt.grow`; what has a size of its own there takes `SwlPadArt.plain()`, the factor without "Size of all menus". `place()` and
`fit(m, w, h)` do this; a window that finds its own place asks `scale(w, h)`, and a strip or tag at one of the game's windows takes `strip_(w)`,
which stays at two or less. Parts of the HUD use `SwlPadCfg.size("Bar.Scale")` and the like, which contains "Size of everything on the screen" (`HUD.Size`).

**Letters.** Fields made with `SwlPadArt.text` follow "Text size in menus" (`HUD.TextSize`, 90 to 125 %) by themselves; `SwlPadHint` too, as large as fits on
the same number of lines, and not higher than its `room`. Write into a field with `label(field, text)` (one line, smaller letters if it is too long, then `short`) or
`words(field, text)` (several lines), not with `.text =`, or a long text is cut at 125 %. Leave about a quarter of air below a line, or compute the next line from
`textHeight`. `clip.steady = true` keeps the letters in a clip as drawn: HUD parts, keys, numbers on icons. Set it before anything is made in the clip (`SwlPadArt.still`): set later, the letters have followed the text size once already, and the dark edge, which is made with the first letter, has not.

**Old colour numbers.** The first screens carry blue-grey numbers. `box`, `ring`, `text`, the list and `SwlPadHint` turn those into the
greys above (`SwlPadArt.OLD`), and a wide box in one of the two old selection blues becomes the chosen row. Only a direct
`field.textColor = 0x...` slips through. New code uses the names; once no screen has the numbers any more, the table can go.

**One thing, one target.** What looks like one thing takes the mouse all over: the whole card, a tick together with its words, the whole row, the slot even when empty. Draw `SwlPadArt.target` into the clip with the handlers, first of all; boxes in clips inside it do not count in the client (see "Mouse" in [chat-input.md](chat-input.md)).
What is under the pointer is lit. A row whose button goes only one way does the same on its words; numbers and what is asked twice need their own button.

**All of it on one sheet:** `test/ui.sh style` draws every part (`test/ui/Gallery.as`), picture `build/uitest/240-style.png`. `SIZES=150,125 test/ui.sh shop` runs a scene at
menus 150 % and text 125 %, and prints every text of ours that is cut or leaves its window with each picture. The scene `sizes` does this for all windows on three screens.

**Readable over anything.** The scenery may be snow, leaves or night. A text needs 4.5 to 1 against what is really behind it, 3 to 1 if it is large (24, or 18.5 and heavy) or stands for something not available now. The scenes `ground`, `ground2` and `ground3` measure this for every part over three grounds, and `LIGHT=1 test/ui.sh <scene>` does it for every picture of any scene.
- `FAINT` is for windows and `group`, not for the chosen row or a chosen tile: use `SOFT` there. `chosen` lays a dark ground first, so it looks the same everywhere.
- Fading a whole part takes its dark ground away as well. Not below 60 percent where the text still matters.
- Allowed to be weak: the half of the hotbar whose trigger is not the one held (setting "Opacity of the other side"), and the letter behind an agent's portrait.

**Cost.** Shapes are drawn once, in the constructor, and then only shown, hidden or scaled. No filters, no bitmaps, nothing drawn per
frame. `SwlPadSlot` and the rows of `SwlPadList` redraw a frame only when its colour changes.

**Traps.** `lineGradientStyle` is missing in our compiler's library and untested in the game, so lines that run out are thin filled boxes. A clip at a depth below
zero cannot be removed, only emptied. Do not use `mc._alpha` of a whole screen for anything else within 0.1 seconds of `place()`.
