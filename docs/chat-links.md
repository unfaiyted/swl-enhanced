# Links in the chat

What the game's own chat can link, read from the program and from its published UI sources, and what our window makes of it. Addresses are those of the DX11 client installed in December 2026. Nothing here depends on them.
"Read" means read in the program, not yet seen in play; what is still to be tried stands at the end.

## What the game has

The chat view decides by the beginning of the address (0xAFD0D0). It knows these and no others:

| Link | Where from | A click in the game's chat | Ours |
|---|---|---|---|
| `itemref://` | the player, from the bags | its tooltip, pinned, with what you wear beside it | the same with a pointer; with the controller the tooltip while you are on it |
| `buildref://` | the player, "share" on a saved set | asks whether to keep the build, then puts it with your sets | the same, but never over a set with the same name |
| `user://` | the window itself, the name in front of a line | whisper; the right button the player menu | a small menu with both, as before |
| `chatgroup://` | the window itself, the channel in front of a line | writes to that channel | not a link: our sign of the channel stands there |
| `text://` | nothing in the client writes it, but a player could | a window with whatever the sender put in, as HTML | plain text, on purpose |

**There are no links for** missions, lore, achievements or places on the map: the client neither writes nor reads any. `spellref://`, `comboref://` and `ldbref://` only work inside tooltips, `chatcmd://` and `file://` only in the help.
**Web addresses** are not made into links, and the chat does nothing with a click on one, so ours leaves them as text too.

### An item

```
<a style="text-decoration:none" href="itemref://ID/ID/ID/LEVEL/LEVEL/LEVEL/KEY/KEY/KEY"><font color=#2b6ff>[Name]</font></a>
```

Written at 0xF66CF0, read at 0xF66F80. Six decimal numbers (item, glyph, signet, and the level of each) and three keys of four hexadecimal numbers `a:b:c:d`: the fields of an `ACGItem` in this order. All 18 have to be there.

- **The colour** is in the link. The sender's client takes it from the quality of the item and the game's text colours, without leading zeros. It can be forged, as the name can; what the tooltip says cannot.
- **The tooltip**: a click makes an `ACGItem` of the numbers (0xA72570) and calls `TooltipUtils.ShowFloatingTooltip(item)`, that is `TooltipDataProvider.GetACGItemTooltip(item, undefined)` and the comparison with what you wear. Nothing has to be asked of the server first. The game shows nothing while the mouse only rests on a link.
  While aiming, the game marks every tooltip as closed when it is made (`ProjectTooltipInterface`), so its window goes as soon as it is loaded. Our chat is used while aiming goes on, so `SwlPadLinks.stay` takes the mark away right after. Every window of ours opens its tooltips through it, as all of them can be used while aiming goes on. Going back to aiming still closes a tooltip.

### A build

`<a style="text-decoration:none" href="buildref://NAME/CODE"><font color=#FF0000>[NAME]</font></a>` (0xFA63C0, read at 0xFA6640). The name has at most 30 letters, the code only letters, digits, `+` and `=`. `GearManager.DecodeGearLink` does what the game does after its question.

### Into the typing bar

Ctrl and the right mouse button on an item (`ItemSlot.as`), or dragging it onto the chat. Both end in `InventoryBase.MakeItemLink` (0xB74F80), which writes the markup above **into the line of the game's own chat window**. Enter then hands over the line with the markup in it.

**With the game's chat window hidden this goes wrong, but it does not crash** (read, not tried in the game; an earlier version of this page said it crashes). The option `chat_group_windows_force_off`, which our chat uses, only makes the window invisible (0xF6A1C0, 0xB36BE0): the window, its tabs and their views stay until the character leaves the world. So the pointer that `MakeItemLink` does not check (0xB7501A) is there.
What is really missing is another question: `SetChatInput` (0x5ADF00) returns if the window is off, `MakeItemLink` and `GearManager.ShareBuild` (0x102B8C0) do not ask. They write the link into the unseen line and give that line the keyboard (0x5B5BB0, 0xF731E0, 0xB43090). What is typed next goes into it (0xB66D00 looks whether it may be edited, not whether it can be seen), and Enter sends it.
Only these two places do this. In the Flash sources only `ItemSlot.as` and `GearManagerComponent.as` call them; the line is activated by nobody else (callers of 0x5B5BB0), and the windows of guild, trade, auction and inspection have no way of their own: their items are `ItemSlot`s too.

**So `src/share.h` leads both calls to us while our chat has the game's window hidden.** Each asks for the tab in use (0xB74FE0, 0x102B95D) when the link is finished in its own frame and nothing of the chat has been touched yet. There we take the link, put its name into our typing bar as "Show in chat" does, and go on at the end of the game's function, which frees the text; `ShareBuild` still copies the build to the clipboard. What is not exactly one link is dropped.
The bytes around both places are compared first, both or none. The calls are put back when the game's window is shown again, when our chat is off, and when the core stops.

## What ours does

- `src/links.h` takes the markup out of each line and looks for the two kinds above, exactly as the client writes them and with the name in brackets. Anything else is text. The UI gets no markup at all, only the attribute `k` of a line in `chat.xml`:
  `i,<letters from the name to the end of the line>,<letters of the name>,<colour>,<18 decimal numbers>`, for a build `b,...,<name>/<code>`, several with `|` between them, six at most. Counted from the end, as the UI takes the speaker's name off the front.
- `ui/SwlPadLinks.as` checks all of it again. The words go into plain text fields and are coloured there; no field of the chat is HTML.
- Colours: the game's six, the red a little lighter to be readable. A colour that is none of them becomes white. Once a tooltip was shown, the quality the game told counts, for this item, in every line.
- The tooltip is asked for when the cursor or the mouse has rested on a link for a moment, never for lines that are only there. It is the game's, as in our bags.
- "Show in chat" puts only `[Name]` into our typing bar and remembers the numbers that belong to it. When the player sends the line, the name becomes the markup (three in a line at most, the rest stay names). It is written by ourselves from `InventoryItem.m_ACGItem`. Nothing is ever sent without the player's Enter or Send.

## To try in the game

Seen in the game on 2026-12-29: an item put into the line with "Show in chat" and whispered arrives as a link, so the quotation marks stay; its tooltip shows in our chat. Still open is what stands below, apart from that.

1. Somebody links an item in the chat: is it coloured, and does its tooltip show the right level and glyph?
2. "Show in chat", then send it to yourself or a friend as a whisper first. That the quotation marks stay is read, see below, not yet seen.
3. The same with `DirectChat=1`, where the line does not pass the edit box.
4. A click on an item with a pointer pins the tooltip, and its cross closes it.
5. Ctrl and the right mouse button in the game's own bags, and "share" in its window of saved sets: does the name appear in our bar?

## Quotation marks behind a command

A link has quotation marks in it, and the client's reader of commands (0x9A6D30) gives them a meaning. They are still safe (read):

- The default chat hands the raw text of its line to `ChatWindowNode_c::OnInput` (0xF7B080 to 0x5B4470), markup and all, whether a command stands in front or not. Our line comes the same way, from the edit box or with `DirectChat=1` directly.
- Without a command the text goes to the channel of the tab as it is (0x5A85CA). With one, the line is cut into words (0x599BF4), and with each word goes the place where it began.
- The message of a command is a `MessageParameter` (0xF4C520). It does not use the words: it takes **the line itself from the beginning of its first word to the end** (0xF4C850). `/say`, `/shout`, `/tell`, `/reply`, `/chsay` and the commands of group, raid and cabal all have one.
- Writing into the edit box only replaces `<variable` tags (0xB443A0), so the link arrives there whole.

So ours is the default chat's way, and nothing had to be changed.
