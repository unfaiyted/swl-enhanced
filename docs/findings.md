# What we learned about the game

**Client.** 32-bit, DirectX 11, UI in ActionScript 2 on Scaleform. Funcom ships its UI source in `Data/Gui/Custom/Flash/Sources`.

## Input
- Steam makes no virtual pad for this game, so the DualSense is read over HID.
- `CURSOR_SHOWING` from `GetCursorInfo` tells pointer mode from reticle mode.
- Only three quick-item keys exist (Shift+1 to 3). Shift+P is the pets window, not a mount key.
- Window keys: I bags, N abilities, J missions, M map, L lore, Y crafting, H auction, P agents, O emotes, B browser, V vanity camera; with Shift: P pets, T teleport, V group finder, C group search, J challenges, I dressing room, F friends, G cabal, L lockouts. The character sheet opens with `DistributedValue` `character_sheet`.

## Flash and mtasc
- Numbers with leading zeros are read as octal: always `parseInt(x, 10)`.
- `on` is a reserved word, and `new X(..).method()` does not parse.
- Game classes are shared through `_global`; other modules are `_root[<lowercase swf name>]`, such as `abilitybar`.
- The client sets every module visible after loading, whatever its saved setting. `keepHidden()` hides them again.
- The game merges identical consecutive log lines.
- Fonts: `_StandardFont` works embedded and not bold. `_Headline` works embedded and bold; not bold it draws boxes, although Ruffle shows it fine. `SwlPadArt.chooseFonts` tests this at start and logs its choice.

## Items
- Backpack: `new Inventory(new ID32(Enums.InvType.e_Type_GC_BackpackContainer, character instance))`.
- `UseItem(pos)` uses or equips. `AddItem(bagId, from, to)` moves, swaps or merges.
- Items in slots are remembered by `m_ACGItem.m_TemplateID0`.
- The game's own bag sorting only changes how its window looks, not item positions.

## Performance under Proton
- Wine's `d3dcompiler_43` failed on tens of thousands of this game's shaders and made it crawl. Microsoft's DLLs fix it (`install-directx.sh`).
- On this machine the desktop session forces the integrated GPU, which hides the NVIDIA card; hence the launch options in the README.
