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

### A build

`<a style="text-decoration:none" href="buildref://NAME/CODE"><font color=#FF0000>[NAME]</font></a>` (0xFA63C0, read at 0xFA6640). The name has at most 30 letters, the code only letters, digits, `+` and `=`. `GearManager.DecodeGearLink` does what the game does after its question.

### Into the typing bar

Ctrl and the right mouse button on an item (`ItemSlot.as`), or dragging it onto the chat. Both end in `InventoryBase.MakeItemLink` (0xB74F80), which writes the markup above **into the line of the game's own chat window**. Enter then hands over the line with the markup in it.

**With the game's chat window hidden, `MakeItemLink` crashes the client** (read): it takes the window of the active tab and calls a function of it without looking whether there is one (0xB7501A). `GearManager.ShareBuild` does the same (0x102B96D).
Our chat hides that window. So **we never call either**, and Ctrl with the right button in the game's own bags, or "share" in its window of saved sets, are to be avoided while our chat is on.

## What ours does

- `src/links.h` takes the markup out of each line and looks for the two kinds above, exactly as the client writes them and with the name in brackets. Anything else is text. The UI gets no markup at all, only the attribute `k` of a line in `chat.xml`:
  `i,<letters from the name to the end of the line>,<letters of the name>,<colour>,<18 decimal numbers>`, for a build `b,...,<name>/<code>`, several with `|` between them, six at most. Counted from the end, as the UI takes the speaker's name off the front.
- `ui/SwlPadLinks.as` checks all of it again. The words go into plain text fields and are coloured there; no field of the chat is HTML.
- Colours: the game's six, the red a little lighter to be readable. A colour that is none of them becomes white. Once a tooltip was shown, the quality the game told counts, for this item, in every line.
- The tooltip is asked for when the cursor or the mouse has rested on a link for a moment, never for lines that are only there. It is the game's, as in our bags.
- "Show in chat" puts only `[Name]` into our typing bar and remembers the numbers that belong to it. When the player sends the line, the name becomes the markup (three in a line at most, the rest stay names). It is written by ourselves from `InventoryItem.m_ACGItem`. Nothing is ever sent without the player's Enter or Send.

## To try in the game

1. Somebody links an item in the chat: is it coloured, and does its tooltip show the right level and glyph?
2. "Show in chat", then send it **to yourself or a friend as a whisper first**. Whether the client's reader of commands leaves the quotation marks of the link alone behind `/say` or `/tell` could not be read with certainty (0x9A6D30 gives them a meaning). If it does not, the others see broken text, and the link has to go another way.
3. The same with `DirectChat=1`, where the line does not pass the edit box.
4. A click on an item with a pointer pins the tooltip, and its cross closes it.
