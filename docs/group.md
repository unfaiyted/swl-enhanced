# Playing in a group

Group finder, scenario windows and trading with the controller (screen 27). Ready check, roles, PvP invitation and votes are in [popups.md](popups.md).

| File | What it does |
|---|---|
| `ui/SwlPadGroupData.as` | reads queues, requirements, roles, keys and lockouts from the game; joins and leaves |
| `ui/SwlPadGroup.as` | the window, and handing the pad to the two below when the game opens one of their windows |
| `ui/SwlPadGroupGame.as` | marks in the game's scenario setup and result |
| `ui/SwlPadSwap.as` | marks in the game's trade window, bags beside it |

`Settings.OurGroups=0`: the menu entry opens the game's window, and scenario and trade windows are left to the pointer.

## Group finder

- It also opens when the game opens its own, as doors of dungeons and its key do (`groupFinder_window`, clip `_root.groupfinder`): `SwlPadGroup.finds()` closes theirs and gives the aim back. The game passes nothing along, so ours cannot start at the dungeon whose door it was. R3 leads to theirs, which then stays.
- The lists are those of the game's window: random elite dungeons and story dungeons, New York raid, the four kinds of scenario, Shambala.
- `GroupFinder.CheckQueueRequirements(queue, ownGroup)` returns the reason in the game's words, or nothing. Elite content, PvP and raids have checks of their own on top (`why()`).
- Roles are stored in the settings of the game's own GroupFinder module, so both windows agree. The game's window writes its roles when it closes, so ours closes it first.
- Signing up is not joining: the game may ask for the role in between (`SwlPadPopup` answers that, our window makes room). Queued is only what `IsClientSignedUp` or the PvP signal says.
- PvP queues in another system (`PvPMinigame`) and only reports its state by signal, asked for once at start.
- The game does not tell how long you have waited. We count from its signal; after a reload of the interface the time is unknown and left out.
- The game shows its own sign on the HUD while queued, so we only change the menu entry.
- Raid lockouts are invisible buffs (7961764 New York story, 9125207 New York elite 1 to 10, 9455536 Dark Agartha).

## Scenario windows

Setup is `_root.scenariointerface`, the result `_root.scenarioscoreboard` (clips are named after their file, the module is called ScenarioReport). Starting and leaving need a second press. If the start button would open the shop for real money, the controller does not press it.

## Trading

- The game's trade window has no field for money, so there is none here either. `Utils.SetTradeCash` exists but the game's window never uses it. Money from the other side is shown and counts as a change.
- A confirmation belongs to exactly the state that was shown: every item on both sides with level, stack, rank and so on, and the money. Any change before the second press voids it; any change after it calls `NoLongerAcceptTrade`.
- Items vanishing from the table after both have confirmed is taken for the trade going through, for one second. If they are still gone and the window still open after that, the confirmation is taken back.
- The second press only counts 0.7 s after the question and 1.2 s after the last change.
- Names of players and amounts of money are not logged.

## Only guessed so far

- That `_root.scenarioscoreboard` and `_root.tradecontroller.m_TradeWindow.m_Content` are reachable as their sources suggest.
- That offered items stay in the bag until the trade is done. If they leave it at once, only the check mark in our bags is missing.
- That the server itself voids confirmations when the offer changes. We do not rely on it.

Group search (the notice board for looking for players) still uses the game's window.
