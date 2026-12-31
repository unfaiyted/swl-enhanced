# Agents window

Screen 19, `SwlPadAgents.as` (window and controller), `SwlPadAgentsView.as` (rows and the card on the right), `SwlPadAgentsData.as` (everything read from the game). Learned from the UI sources in the game's `Data/Gui/Custom/Flash/Sources`; not yet confirmed in the live game.

## What the game offers
- `com.GameInterface.AgentSystem` has everything. The game's top bar reads missions from it without the agents' window open, so ours should be able to as well.
- **Places for missions:** one, one more for each lore tag 10638, 10919, 10918, one more for members. Finished missions keep their place until collected.
- **Under way:** `GetActiveMissions`, `GetAgentOnMission`, `GetMissionCompleteTime` (compared with the server's clock), `IsMissionComplete`.
- **Collecting:** `GetMissionReport`, then `AcceptMissionReward`. There is no "collect all" in the game, so there is none here.
- **New missions:** `GetMissionsByStarRating(1..6)`, 6 is "Special". Stars 2 to 6 open with the tags 10632 to 10636. A mission without a number means that a new one comes at the moment in `m_ActiveDuration`. Rarity 169 is rare, 170 urgent.
- **Sending:** `StartMission(mission, agent)`. The game's window checks the chance (at least 33), the price, the free place and whether the agent is hurt before it lets you press; we check the same, and that he is not away. With an agent chosen, price, duration and rewards come from `GetMissionOverride`.
- **Agents:** `GetAgents` lists all there are, `HasAgent` tells yours. `GetAgentOverride` gives the three values with gear, and the trait the gear adds. The picture is `rdb:<e_RDB_Res_AgentPortraits>:<agent>`.
- **Ability to borrow:** three places (tags 10629, 10630, 10631), `EquipPassive(agent, place)`, `UnequipPassive(place)`.
- **Gear:** the agents' own bag is the inventory `e_Type_GC_AgentEquipmentInventory`; `EquipItemOnAgent` also takes pieces from the player's bag.

None of these calls answers. We look whether the wanted state has come, and say so if it has not after 4 seconds.

## When the game opens its window
After a new contract is accepted, from the game's menu and with its key, the game opens its own (`agentSystem_window`, clip `_root.agentsystem`), which the controller cannot use. `SwlPadAgents.finds()` closes it, ours comes on the page Missions with what is under way, and the aim is given back if you had it. It waits while a prompt or a talk is open. The key again while ours is up closes ours. R3 leads to theirs, which then stays until it is closed, also when a scene or the dressing room takes it off the screen for a while. `Settings.OurAgents=0` leaves all of it to the game. The clip's name follows the rule in [hud.md](hud.md) and has not been seen in the game; if it were another one, theirs would stay.

## Left to the game's window (R3)
- Finishing a mission early and healing an agent. Both cost Marks of Favour and the game asks nothing before it takes them.
- Buying agents, moving and deleting items in the agents' bag, filters.
- The window for a new agent opens by itself; Cross accepts ([popups.md](popups.md)).

## Guesses
- Gear that is not bound yet may become bound when an agent puts it on, so that takes a second press.
- Missions have a price and a reward in shards that the game's window never shows. If there ever is one, we show it.
