# Auction house and mail

`SwlPadTrade` (screen 24) is our own window, `SwlPadTradeData` asks the game. Everything here was read from the game's files; nothing has been seen live yet.

Why our own window: `com.GameInterface.Tradepost` offers every step the game's window uses, while that window is made of dropdowns, text fields, drag and drop and right-click menus.

## Opening
- The key H, the main menu entry and an auction house in the world end in the variable `tradepost_window`; `Tradepost.RequestOpenTradepost()` asks the server for it. Our window waits for the game's (`_root.tradepost.m_Window`), hides it and lies over it, so the server is told of opening and closing as usual.
- `R3` hands over the game's window until it is closed.

## What the game offers
| | |
|---|---|
| Search | `m_SearchCriteria`, `MakeSearch()`, then `SignalSearchResult` and `m_SearchResults`. One category is always given; the game's window has no "all". It waits two seconds between searches, so do we |
| Pages | none: all offers arrive at once, we only divide the list |
| Level range | the criteria have fields for it, but the game's window never fills them, so we leave them alone |
| Buy | `BuyItem(offer, search)`: the whole offer. It goes to a container of its own (`e_Type_GC_TradepostPurchaseContainer`) |
| Take out | `AddItem` into the bags, if `CanClaimTradepostPurchase()`: patrons anywhere, others only near an auction house |
| Sell | `SellItem(bag, place, price)`: whole stacks only. For a part we first call `SplitItem` and wait until the new stack is there. Lowest price 20 |
| Fee | tweaks `TradePost_SalesFee` (paid now) and `TradePost_SalesCommission` (kept when sold), `TradePost_Patron...` for patrons |
| Own sales | container `e_Type_GC_TradepostContainer`, `GetItemSalePrice(place)`, `CancelSellItem(place)` |
| Mail | `UpdateMail()`, `m_Mail` by id, `MarkAsRead`, `GetMailItems` (everything in it), `DeleteMail`. Ids are longer than Flash numbers hold, so keys are made as the game makes them: `Format.Printf("%.20llu", id)` |

Money here is only `e_Gold_Bullion_Token` (201).

## Left to the game's window
Writing and answering letters (an own window with text fields and attachments) and the currency exchange.

## To be confirmed in the game
- That the price of an offer is for the whole stack (the game shows one price and has no amount).
- Where an item goes when a sale is taken back; we look and say where it turned up.
- That refusals come as `Chat.SignalShowFIFOMessage`; we repeat such a message for three seconds after an action.
- That letters can be listed from `m_Mail`; those announced by `SignalNewMail` are listed in any case.
- `ClientLog.txt` gets a line `trade: ...` when something is not as expected, never names, prices or texts.
- That the money of a sale comes by mail (letters carry money and a mark "sent by the auction house").
