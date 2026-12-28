# Crafting

Read from the game's files; whatever only the live game can show is marked.

- Two windows exist. `ItemUpgradeGUI` (variable `ItemUpgradeWindow`, the clip is `_root.itemupgrade`, criterion `Crafting_Allowed`) upgrades and fuses, and is the one the game's menu and character sheet open. `CraftingGUI` (`CraftingWindow`) is the older one with a grid and "disassembly"; nothing in the sources opens it, so we leave it alone. That the Y key opens the first one is inferred from the game's menu, which shows that key beside it.
- The bench is an inventory of its own, `e_Type_GC_CraftingInventory`: 0 the item, 1 the second item for fusing, 2 the preview (never a real item), 3 to 7 what is used up. Things get there with `AddItem` / `SplitItem` and go back the same way; worn things with `UseItem`, or `AddItem` on the weapon container for weapons.
- After every change `CraftingInterface.SignalCraftingResultFeedback` gives the phase (`e_LuaSuccess`: it would work, `e_Crafted`: done), the resulting item, chance, price, good and wrong kinds per place, numbers of texts in the group `Crafting`, and the prices for taking out a glyph or signet. `StartEmpowerment`, `StartFusion`, `RecoverGlyph`, `DestroyGlyph`, `RecoverSignet`, `DestroySignet` take the inventory's type.
- Upgrading costs `e_Cash`, fusing and taking out `e_Gold_Bullion_Token` (Marks of Favour). Fusing is locked until lore tag 9452.
- `GetItemXPForLevel(real type, quality, level)` gives the limits of the experience bar, 0 above the highest level.
- `GetInventoryItemTooltipCompareACGItem` crashes the client without an item, says a comment in the game's source.
- There is no "fill with the lowest" in the game, so there is none in ours.

## How nothing gets lost

The game's window is kept open but hidden while ours is shown, because its unloading puts everything back (`onUnload`, then `EndCrafting`): after a zone change, a death that ends the window, or a reload of the UI. We mark worn items in its own list (`m_Content.m_FromEquipped`), so it puts them on again. When our screen closes in the ordinary way we send things back one at a time and close the window last. What the server did not take back stays on the bench: a message says so, and it is there again when crafting opens. Whether the live server keeps a bench over a logout is not known.

## Guesses

- What "fits" (bright in the bags) is worked out from the kinds and qualities of the items. It only sorts and dims: anything the game's bags would send to its window can be put in, and the game's answer counts.
- Whether a whole stack is used up at once, or one of it. The question names the number that lies there, and the menu can put in a single one.
- Whether the bench works in a fight.

Log: `craft: ...` lines when the window did not open, something was not moved, the work got no answer, or things were left behind.
