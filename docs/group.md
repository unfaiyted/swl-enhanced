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

- It also opens when the game opens its own, as doors of dungeons and its key do (`groupFinder_window`, clip `_root.groupfinder`): `SwlPadGroup.finds()` closes theirs and gives the aim back. The game passes nothing along, but each zone has exactly one dungeon door (the game's `Waypoints/PF<zone>.xml`), so ours starts on the story dungeon of the zone you are in (`DOORS`). Six of the eight are named by number there; Blue Mountain and Scorched Desert have a text of their own and got the two dungeons that were left. The game's key opens it in the same way, so it starts there too. R3 leads to theirs, which then stays.
- **All kinds of a page are in one list,** each below its heading, story dungeons first. Up and down go through everything; the row above shows every kind by name, and left / right or a click goes to its start. Only rows that can be seen are asked about in the game (`rows_`), scenarios have 68.
- The lists are those of the game's window: story dungeons and random elite dungeons, New York raid, the four kinds of scenario, Shambala.
- `GroupFinder.CheckQueueRequirements(queue, ownGroup)` returns the reason in the game's words, or nothing. Elite content, PvP and raids have checks of their own on top (`why()`).
- **"Own group only" is the game's "Private Team"**, the second argument of `SignUp` and `CheckQueueRequirements`. Where a requirement falls away with the other setting (`facts().turn`), the row says "own group only" instead of "closed", the text says why, and Cross offers to change the setting and choose it; it takes a second press. What no longer fits is taken off the list, and the line below says so.
- **PvP knows no "Own group only":** the game's button signs up for it in another way, always as open to others. Our question leaves the words out there, or says "(not PvP)" beside other choices.
- **What was chosen is forgotten when an activity of the group finder begins,** with "Own group only", as the game's window closes and forgets then. Closing ours keeps both. The question before joining always names the number and "own group only".
- The story dungeons may come later than the window; the list then builds itself anew and the cursor stays on its entry (`listed`). A kind without entries is skipped. If the wheel has moved the cursor out of sight, Cross only brings it back.
- Signing up stores the roles that are shown, as the game's button does; after leaving a queue those are the ones that were signed up.
- Level limits are not in the game's scripts: `CheckQueueRequirements` is inside the client, and only its answer is known. "Elite is not open yet" comes from another check (`CanCharacterJoinEliteDungeons`), which "Private Team" does not change.
- Roles have the game's signs (`Icon_Role_*`, see [icons.md](icons.md)). Chosen: in colour, with a bright frame and a tick; not chosen: grey, with an empty place for the tick. Signing up without a role is possible in the game's window too, so ours only says that none is chosen.
- Roles are stored in the settings of the game's own GroupFinder module, so both windows agree. The game's window writes its roles when it closes, so ours closes it first.
- Signing up is not joining: the game may ask for the role in between (`SwlPadPopup` answers that, our window makes room). Queued is only what `IsClientSignedUp` or the PvP signal says.
- PvP queues in another system (`PvPMinigame`) and only reports its state by signal, asked for once at start.
- The game does not tell how long you have waited. We count from its signal; after a reload of the interface the time is unknown and left out.
- The game shows its own sign on the HUD while queued, so we only change the menu entry.
- Raid lockouts are invisible buffs (7961764 New York story, 9125207 New York elite 1 to 10, 9455536 Dark Agartha).

## Scenario windows

Setup is `_root.scenariointerface`, the result `_root.scenarioscoreboard` (clips are named after their file, the module is called ScenarioReport). Starting and leaving need a second press. If the start button would open the shop for real money, the controller does not press it.

## Trading

- The game's trade window has no field for money, so there is none here either. `UtilsBase.SetTradeCash` exists but the game's window never uses it. Money from the other side is shown and counts as a change.
- **All of the client's trade functions and signals are in `UtilsBase`,** not in `Utils`. The game's sources write `Utils.AcceptTrade()`, and its compiler puts `UtilsBase` there; looked up by name in `Utils` they are undefined, and nothing happens. Until 2026-12-31 our window did that, so neither confirming, taking back nor cancelling did anything. `SwlPadCfg.lib` finds the right class.
- What the client does (its machine code): `AcceptTrade` and `NoLongerAcceptTrade` are two different messages to the server, so asking twice does not undo anything. The client checks nothing before sending them. Only the server's answer raises `SignalClientCharAccepted` or its opposite; the game's window keeps that in `m_HasAcceptedTrade`. `SignalTradeEnded` carries true when the trade was done and false when it was cancelled. Whether the server refuses with an answer is not known.
- After the second press both sides stay in view with what the game says: on its way, waiting for the other side, both. Only Triangle (take it back) and Circle do something then. No answer for 4 s, or a confirmation that the game takes back, is said.
- The log has a line for each request and each new state (`group: trade, ...`): numbers of things on both sides, whether there is money, who has confirmed.
- The game puts whole stacks on the table, also when a part of one is dragged there. To offer a part, split the stack first.
- A confirmation belongs to exactly the state that was shown: every item on both sides with level, stack, rank and so on, and the money. Any change before the second press voids it; any change after it calls `NoLongerAcceptTrade`.
- Items vanishing from the table after both have confirmed is taken for the trade going through, for one second. If they are still gone and the window still open after that, the confirmation is taken back.
- The second press only counts 0.7 s after the question and 1.2 s after the last change.
- Names of players and amounts of money are not logged.

## Only guessed so far

- That `_root.scenarioscoreboard` and `_root.tradecontroller.m_TradeWindow.m_Content` are reachable as their sources suggest.
- That offered items stay in the bag until the trade is done. If they leave it at once, only the check mark in our bags is missing.
- That the server itself voids confirmations when the offer changes. We do not rely on it.

Group search (the notice board for looking for players) still uses the game's window.
