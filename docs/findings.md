# What we learned about the game

**Client.** 32-bit, DirectX 11, UI in ActionScript 2 on Scaleform. Funcom ships its UI source in `Data/Gui/Custom/Flash/Sources`.

## Input
- Steam makes no virtual pad for this game, so the DualSense is read over HID.
- `CURSOR_SHOWING` from `GetCursorInfo` tells pointer mode from reticle mode, unless we show the pointer ourselves: ask `cursor::shown()`.
- Only three quick-item keys exist (Shift+1 to 3). Shift+P is the pets window, not a mount key.
- Window keys: I bags, N abilities, J missions, M map, L lore, Y crafting, H auction, P agents, O emotes, B browser, V vanity camera; with Shift: P pets, T teleport, V group finder, C group search, J challenges, I dressing room, F friends, G cabal, L lockouts. The character sheet opens with `DistributedValue` `character_sheet`.

- Under XWayland a pointer moved by software does not move the pointer you see on the desktop; clicks land right but the arrow stays behind. Hence our own arrow.
- Ctrl+R sends the mission report.
- The game's cursors are 32x32 `.cur` files in `Data/Gui/Default/gfx/MousePointers`.
- A back buffer reference kept between frames can make `ResizeBuffers` fail.

## Quests
- `QuestsBase.GetAllActiveQuests()`, `GetAllAbandonedQuests()` (paused), `GetQuest(id, true, false)` for goals. Open goals are those of `m_CurrentTask.m_CurrentPhase`.
- The tracked quest is the `DistributedValue` `ActiveQuestID`. The game's tracker follows it even while hidden, so leave that module running.
- The game's reward window sends no choice; "optional" rewards are first-time rewards. Quest rewards are wrapped in `m_InventoryItem`, report rewards are not.
- Waypoints with distances are in `_root.waypoints.m_CurrentPFInterface.m_Waypoints`.
- The game's journal hides later tiers and the rewards of story quests.

## Shops and conversations
- Do not disconnect from a signal inside its own handler: `Emit` walks the live list and skips the next listener, which may be the game's window.
- `SignalOpenMissionWindow` both opens and closes a conversation; ask the window's `IsLocked()`.
- Topics arrive when you come near, before the talk starts. The game closes a conversation when aiming mode returns.
- Vendor prices are in `m_TokenCurrencyType/Price1` and `2`, sell prices in `m_TokenCurrencySell...`.

## Abilities
- The ability window is `SkillHiveSimple`; `SkillHive` loads only with `showAdvancedSkillHive`.
- Places in the trees: `m_CellIndex` is the row, `m_AbilityIndex` the place in it; see [abilities.md](abilities.md).
- Abilities are in `FeatInterface.m_FeatList`, by `m_ClusterIndex`: weapon number (for example 4200 Blade) +10 unlock, +11 actives, +12 capstones, +21 passives. Actives and capstones cost `e_Anima_Point`, passives `e_Skill_Point`.
- Active slots start at `e_PrimaryShortcutBarFirstSlot` (6 used), passive slots at 0 (5 used).
- `eq` is a reserved word in mtasc.

## Teleports
- Teleports are lore tags under `e_HeaderTeleports`; `SpellBase.CastTeleportFromTag(id)` casts one.

## Flash and mtasc
- Numbers with leading zeros are read as octal: always `parseInt(x, 10)`.
- mtasc reads `typeof(v) == "x" ? a : b` as the type of all that. Use an `if`.
- `on` is a reserved word, and `new X(..).method()` does not parse.
- Game classes are shared through `_global`; other modules are `_root[<lowercase swf name>]`, such as `abilitybar`.
- The client sets every module visible after loading, whatever its saved setting. `keepHidden()` hides them again.
- The game merges identical consecutive log lines.
- Fonts: `_StandardFont` works embedded and not bold. `_Headline` works embedded and bold; not bold it draws boxes, although Ruffle shows it fine. `SwlPadArt.chooseFonts` tests this at start and logs its choice.

## Items
- Backpack: `new Inventory(new ID32(Enums.InvType.e_Type_GC_BackpackContainer, character instance))`.
- `UseItem(pos)` uses or equips. `AddItem(bagId, from, to)` moves, swaps or merges.
- Items in slots are remembered by `m_ACGItem.m_TemplateID0`.
- `m_DefaultPosition` is the slot an item fits; first-weapon items also fit the second slot.
- Equip weapons and gadgets with `AddItem` on the weapon container, talismans with `UseItem`. Using a worn item takes it off, but using a worn gadget fires it, so move that to the bag.
- Item power is the tooltip's `m_GearScore` plus that of glyph and signet; the character's is stat `e_ZebraFactor`.
- `GearManager` holds the saved builds; `CreateBuild(name, undefined)` saves everything and overwrites a build of the same name.
- **`GearManager.IsLoaded()` may stay false for good.** Read in the client's code: the list of sets is one for the whole session (0x270B540), with the character it belongs to (0x270B538). The flag behind `IsLoaded()` (0x102B5E0) belongs to an object that is made anew with your character. Whenever that happens the server is asked only if the character is another one (0xF8A310). So with the same character the list stays, right, and the flag stays false. Only the server's answer (0xEEA410) sets it. `ForceReload()` (0xF89FD0) forgets whose the list is, empties it and asks again. Whether the server answers at all for a character without sets is not known. The game's own windows never ask `IsLoaded()`; ours go by `SwlPadSets.state()`.
- `CreateBuild`, `RenameBuild` and `DeleteBuild` change the client's list and emit `SignalGearManagerDataUpdated` before they return, without waiting for the server. Names: 1 to 30 plain letters, no `-` and no `/` (0xF99340). Errors: 0 name taken, 1 and 2 bad name, 3 no such set, 9 no place left, 11 nothing to save. No level and no unlock is asked for; places are `FreeGearBuildSlots` (5 in the client, the server may say otherwise) plus the bought ones, at most `MaxGearBuildSlots` (10).
- A saved build (`GetBuild(name)`, `GetCurrentCharacterBuild()`): `m_ItemArray` of `m_Position` and `m_InventoryItem` (600 is the first weapon), `m_AbilityArray` of `m_Position` and `m_SpellData` (actives from 200, passives from 700), `m_SupportingAgents`, and the anima shares `m_TriangleHealthRatio`, `m_TriangleHealingRatio`. Whether a place that is empty in a build is emptied when it is equipped is not known; our page says it should stay.
- `UseBuild(name)` (0xF89340) refuses in a fight and while an ability is on cooldown with the game's own floating message and no signal, and says nothing while another change is on its way. It changes the abilities at once; the server finds the items and answers with errors 12 (another version of the item was loaded) and 13 (item not found). So we look at what is worn afterwards instead of waiting for an answer.
- `BuyBuildSlot()` (0x102C950) only opens the game's question with the price; the answer buys. The price is the tweak `GearManagerSlotPurchaseCost` (1,000), in Marks of Favour: the answer (0x102CBD0) takes only a yes, looks again whether the price is still the one in the question, and compares it with token 201; with too few it only says so. The game offers it only when all places are used.
- The game's own bag sorting only changes how its window looks, not item positions.

## Chat, reticle, casts
- The chat window is native. `ChatWindowNode_c` is a tab, `ChatGroupNode_c` a channel, `ChatGroupMessage_c` a message; offsets are in `src/chat.h`.
- The game drops a `DistributedValue` that no `CharPrefs.xml` / `LoginPrefs.xml` declared: `SetDValue` says nothing and `GetDValue` keeps giving the default. New declarations count from the next start of the game. The test stand-in does the same for our chat values.
- `chat_group_windows_force_off` hides the chat window. `CrosshairType` 11 draws no crosshair, though the options stop before it.
- Casts: `SignalCommandStarted(name, type, uninterruptible)`, `Ended`, `Aborted` and `GetCommandProgress()` on a character, after `ConnectToCommandQueue()`.
- The dialogue window opens and closes on the same signal, and closes itself when aiming comes back.

## Camera
- Constants such as `Camera_MaxZoom`, `Camera_MinZoom`, `Camera_ZoomSpeed` are in a `std::map` in memory, keyed by an ELF hash of the name. The third-person camera copies the limit when it is made. Eight bytes before that copy is the distance the player asked for: a turn of the wheel only does `wanted -= Camera_ZoomSpeed * amount`, between `Camera_MinZoom` and the limit, and the camera eases there (function at 0x4d5820). `zoom::nudge` does the same.
- `CameraFollow` (CharPrefs): 0 auto, 1 auto level, 2 never. `camera_mode` is `CAMERA_3RD_LOCK`. Both are candidates for free camera movement, untested.
- `Target_AutoAim` (Ctrl) is labelled as the simple ground target: it places ground abilities at the target.

## Added UI modules
- While `guimode` has `GUIMODEFLAGS_LAUNCHER` the client switches every module from `Gui/Custom` off, whatever its criteria says; see [login.md](login.md).
- The bits: in play 1, all GUI 2, launcher 4, character creation 8, cinematics 0x10, splash screen 0x20, player dead 0x80, ghost 0x100, reticle 0x200, pointer overlay 0x400.

## Performance under Proton
- Wine's `d3dcompiler_43` failed on tens of thousands of this game's shaders and made it crawl. Microsoft's DLLs fix it (`install-directx.sh`).
- On this machine the desktop session forces the integrated GPU, which hides the NVIDIA card; hence the launch options in [problems.md](problems.md).

## Memory

`SecretWorldLegendsDX11.exe` is 32-bit and already marked as able to use 4 GB. Measured in play on 2026-12-27: 2650 MB in use, largest gap 749 MB, 1.9 GB resident. Flash windows are small next to that (the largest of the HUD files is under 2 MB) and the game loads most of them only while they are open; what we hide through a game setting is unloaded by the game itself.

Wine tells a 32-bit program that open space above 2 GB is reserved. Read that way the same game seems to have 219 MB left instead of 1053. `watch` therefore tries out whether a piece of such space can be reserved, and gives it back at once.

## Signals and changing zones
`com.Utils.Signal.Connect([group], callback, [context])` takes its second argument for the callback if `typeof` says "function". A class passes that test: `Connect(f, SomeClass)` is stored as group `f`, callback `SomeClass`, and when the game emits the signal it calls the constructor of that class without an object. A constructor prepares `super`, and for that the client reads through the missing object (address 0x013981CE, "reading from 0x00000008") and crashes; ordinary functions of MTASC do not touch `super` and survive it. Seen with `SignalClientLeftGroupFinder` and `SignalTagsReceived`, which the game sends while it changes the zone.

The rules: never a class, or anything else that is a function, as the owner; and never let the game call a function that uses `super` without an object. Static code connects with an object kept in a static variable, as the signal holds its owners only weakly. The UI tests fail when a function is used as owner, and when anything of ours is still connected after `SwlPadBar.stop()`.

## A character who has left takes the bags along

On the way to another server (after character creation, a scene, some teleports) the client removes the old character first, while the new UI is running already. An `Inventory` of that character is then an empty shell. `GetItemAt`, `GetMaxItems` and `GetFirstFreeItemSlot` call a function that is no longer there; the client throws `bad_function_call`, nobody catches it, and the game ends (two dumps of 2026-12-28, both `Inventory.GetItemAt` from a script).

- `IsInitialized()` does not help: it only says that the shell exists. `GetMaxItems()` is no test either, it ends the game in the same way
- What does tell: the client character has no level (`GetStat(e_Level, 2)` is 0). `SwlPadBar.gone()` asks that; until the next character is there nothing of ours runs, then the inventories are made anew. Clocks of windows that run while hidden ask it as well
- `src/gone.h` leads the three calls in the client through a check, so that they answer "nothing", "none", "no space". This covers the game's own windows too. `swlpad.log` says `gone: ready` at the start and once when it was needed
- The scene `gone` writes down every such call made while the character is away

## Things kept elsewhere: ask when they are there
An `Inventory` made before the client has that container (bank, cabal bank, sales, purchases, buyback, workbench) reports 0 places and stays empty, even after the contents have arrived. The bags and what is worn exist from the start. The game's windows make theirs while they open. So do ours: `SwlPadCells.store()`, again until `GetMaxItems()` is more than 0. The stand-ins for tests behave the same (`Inventory.epoch`). Seen on 2026-12-28: our bank said "0 of 0 used" next to the game's 23 of 24.

## Quick items

The three places (`PlayerStartSlotPocket` + 0 to 2 in `Shortcut.m_ShortcutList`, keys Shift + 1 to 3) hold nothing themselves: each points at a place in a bag (`m_InventoryId`, `m_InventoryPos`). That is either the backpack or `e_Type_GC_QuestContainer`, the small bag for mission items. The game's bag window shows that one as a box of its own. `Shortcut.AddItem(place, inventory, position)`, `RemoveFromShortcutBar` and `MoveShortcut` change them, as dragging onto the game's bar does; the game lets one thing have one place only. No Flash code puts mission items there by itself, so the client or the server does; which place it takes when all three are used is not known.

## Names and signs that fill the screen

Seen rarely, on two PCs: fight numbers, a player's name at a certain angle, the sign of an object. Not proven what does it.

- **Not the scripts, as far as they can be read.** Names are 60 to 140 %, a critical hit begins at 300 and is at 100 after 0.3 s, the sign of an object is never scaled. Our interface scales none of the three.
- **Not the distance.** `GetCameraDistance` (0xB8BBC0) gives 0 without an object or a camera and never less. It goes into `_z` as it is. The function for `_z` (0x126BF80) leaves "not a number" alone and makes 0 of infinity. The eye is about 36,900 units in front of a screen 1920 points wide (55 degrees, in twentieths of a point), so 25 m makes a name 0.07 % smaller and 10,000 m makes it 0.79 as large. To draw it three times as large `_z` would have to be about -24,600.
- **But any `_z` takes a clip out of the ordinary drawing** into the one for pictures in space, with a camera of its own. Only names, the sign of an object, conversations and waypoints use it. That camera (0x1301C10, worked out when the byte at +0x270 is set; three callers: 0x14A8A3F, 0x14A8DDF, 0x14A9134) is fitted to the size of the picture that is drawn into. One made for a small picture of its own, 256 wide, and kept for a screen of 1920 draws 7.5 times too large; `test/findflat.cpp` shows that with the client's own code. **That is the likely cause, not a proven one:** every place found that changes the size also sets the byte. For fight numbers, which have no `_z`, it explains nothing by itself.
- `_z` is set in 0x1352D00, for the scripts' additions of this Flash; the value becomes a number at 0x1352F91. The clip's picture has the function in place 0x54 of its table.
- What is written down when it happens: [addons.md](addons.md), "Too big on the screen".
