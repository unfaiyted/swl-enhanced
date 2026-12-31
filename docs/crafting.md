# Crafting

Read from the game's files; whatever only the live game can show is marked.

- Two windows exist. `ItemUpgradeGUI` (variable `ItemUpgradeWindow`, the clip is `_root.itemupgrade`, criterion `Crafting_Allowed`) upgrades and fuses, and is the one the game's menu and character sheet open. `CraftingGUI` (`CraftingWindow`) is the older one with a grid and "disassembly"; nothing in the sources opens it, so we leave it alone. That the Y key opens the first one is inferred from the game's menu, which shows that key beside it.
- The bench is an inventory of its own, `e_Type_GC_CraftingInventory`: 0 the item, 1 the second item for fusing, 2 the preview (never a real item), 3 to 7 what is used up. Things get there with `AddItem` / `SplitItem` and go back the same way; worn things with `UseItem`, or `AddItem` on the weapon container for weapons.
- After every change `CraftingInterface.SignalCraftingResultFeedback` gives the phase (`e_LuaSuccess`: it would work, `e_Crafted`: done), the resulting item, chance, price, good and wrong kinds per place, numbers of texts in the group `Crafting`, and the prices for taking out a glyph or signet. `StartEmpowerment`, `StartFusion`, `RecoverGlyph`, `DestroyGlyph`, `RecoverSignet`, `DestroySignet` take the inventory's type.
- Upgrading costs `e_Cash`, fusing and taking out `e_Gold_Bullion_Token` (Marks of Favour). Fusing is locked until lore tag 9452.
- `GetItemXPForLevel(real type, quality, level)` gives the limits of the experience bar, 0 above the highest level.
- `GetInventoryItemTooltipCompareACGItem` crashes the client without an item, says a comment in the game's source.
- There is no "fill with the lowest" in the game, so there is none in ours.

## The window

Laid out as the game's: the item large at the top left with its level, new level and bars, "Stat Changes" (upgrading) or the item that comes out (fusing) at the top right, below the tabs the rules, the places and the button with its price. Your things stand beside it, what fits first and bright; under a dimmed one the line below says why.

| Class | Does |
|---|---|
| `SwlPadCraft` | talks to the game, moves things, starts the work, decides what buttons do. `state()` says what is still missing or that it can start; the line above the button, the button itself and `begin()` all use it |
| `SwlPadCraftFacts` | what the rules say: what fits and why not, warnings, the seven catalysts and imbuers, the lines of the game's rules, the changes of the values. No state of its own |
| `SwlPadCraftView` | the lower half, the bags, the question, the help |
| `SwlPadCraftPanes` | the upper half and the rules |
| `SwlPadBuy` | instant purchase, for any window |

- **Stat changes.** `GetInventoryItemTooltipCompareACGItem` gives lines with a sign ("Weapon Power +14"), as the game's window shows them. The value before is looked up under the same name in the item's own tooltip, and the two make "184 > 198". A line that does not read like that is shown as it is.
- **The rules** are the game's texts, group `Crafting`, by the numbers in the feedback; before the game says anything, ours. From them, in the installed English texts: two things of the same type and quality, *both at their highest level*, become one of the next quality; glyphs and signets need the same name.
- Cross on an empty place goes to your things, on the empty place of the second item to the list of catalysts. The button below the places can be reached with the D-pad too, Triangle starts from anywhere.
- Of a stack only one goes to the second place (`SplitItem`), so that never more than one catalyst is at stake.

## Instant purchase (`ui/SwlPadBuy.as`)

What the game does, read from its sources: the green plus emits `ShopInterface.SignalOpenInstantBuy` with seven item templates (`ItemUpgradeContent`, `BuyFusionBoosters`); `ShopController` opens a window (`InstantBuyWindow`, `InstantBuyContent`, `InstantBuyEntry`) if `CanReceiveItems()` allows it. Each entry makes the item with `Inventory.CreateACGItemFromTemplate(template, 0, 0, 1)`: its `m_TokenCurrencyPrice1` and `m_TokenCurrencyType1` are the price and the currency, `m_Discount` a label only. After its question it compares with `GetTokens(type)` and calls `ShopInterface.BuyItemTemplate(template, type, price)`. There is no answer to that call.

The descriptions of the seven (texts in group 50201, by template): a **catalyst** takes the place of the second item, at the highest level and of epic quality or lower; an **imbuer** brings a thing with one or two dots to three. `SwlPadCraftFacts.offer` decides by that what "fits".

What ours takes care of:

- No price or currency is written in our code. If one cannot be read, or there are two at once, nothing is sold and R3 leads to the game's list. The first time a line `buy: ... cannot be sold here` says so.
- The first Cross asks, with name, price, what you have and what is left; the second buys one. The offer is read again at both. Another price ends the question, and for 0.7 s Cross does nothing.
- A Cross within 450 ms of the one before never counts, so neither a double press nor a button that repeats while it is held can ask and answer.
- One purchase at a time, for all lists together (`SwlPadBuy.wait`). It counts as done when there is one more of it in the bags. A message of the game followed by three seconds without payment is a refusal. After 8 s without an answer a line says so; only after 30 s can something be bought again. Leaving the world in between does not shorten that.
- Too little money, full bags, or a player whom the game does not let buy yet: it says so and does not ask.

For other lists (`show(templates, {fit, done, hand})`; `fit(id)` says why it is useful or "", `done(id)` hears of a purchase while the list is open, `hand()` clears the way for the game's window; `got()`, if there is one, says that it has worked although nothing lies in the bags): the game sells ability points in `ActivesPage`, passive points in `PassivesPage`, boosters for agents in `Roster`, each with one `SignalOpenInstantBuy.Emit([...])`.

## How nothing gets lost

The game's window is kept open but hidden while ours is shown, because its unloading puts everything back (`onUnload`, then `EndCrafting`): after a zone change, a death that ends the window, or a reload of the UI. We mark worn items in its own list (`m_Content.m_FromEquipped`), so it puts them on again. When our screen closes in the ordinary way we send things back one at a time and close the window last. What the server did not take back stays on the bench: a message says so, and it is there again when crafting opens. Whether the live server keeps a bench over a logout is not known.

## Guesses

- What "fits" (bright in the bags) is worked out from kinds, qualities, types and levels. It only sorts and dims: anything the game's bags would send to its window can be put in, and the game's answer counts.
- Whether a whole stack is used up at once, or one of it. The question names the number that lies there, and the menu can put in a single one.
- Whether the bench works in a fight.
- That the lines of the comparison look as above. If not, they are shown unchanged.
- How fast a purchase arrives, whether the server refuses one with a message, and whether the names and prices of the offers are there at once. The list looks again every second until they are.

Log: `buy: asked for one <template> at <price> of currency <type>` for every purchase, `buy: ... did not arrive` if it came to nothing; `craft: ...` lines when the window did not open, something was not moved, the work got no answer, or things were left behind.
