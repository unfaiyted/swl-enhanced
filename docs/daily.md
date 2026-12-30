# Daily page

Learned from the UI sources in the game's `Data/Gui/Custom/Flash/Sources`. Not yet confirmed in the live game unless it says so.

## Challenges
- `Quests.GetAllActiveChallenges()` and `GetAllCompletedChallenges()` give quests; `m_MissionType` tells daily from weekly. Progress is `m_CurrentTask.m_Goals[0]` (`m_SolvedTimes` of `m_RepeatCount`).
- A reward that waits is in `Quests.GetAllChallengeRewards()`, with `m_QuestTaskID` equal to the challenge's `m_CurrentTask.m_ID`. `Quests.AcceptQuestReward(taskID, undefined)` claims it. No result comes back, so we look whether it has gone from that list after 4 seconds. `SignalQuestRewardInventorySpace` is taken to mean a full bag.
- The game hides the weekly ones until all daily ones are done, so we show one line in their place.
- Challenges and login rewards start over at 7:00 UTC. That hour is fixed in the game's own windows, measured with the computer's clock. The game shows no time for the weekly ones; finished ones have `m_CooldownExpireTime`.
- What members get on top is item 9310069, a fixed number in the game's journal.

## Login rewards
- `com.GameInterface.Claim`: `GetNumRewardTracks`, `GetRewardTrackLength`, `GetRewardTrackPos` (days collected), `GetReward(track, day)` (item templates: the reward, then the one for members), `RewardAvailable`, `ClaimReward`. The last track is shown first.
- The game's window is the module `DailyLoginWindow`, opened by the variable `dailyLogin_window`. The live log shows it at `_root["dailylogin"].m_Window.m_Content` (clips carry the name of their file, `DailyLogin.swf`, not that of the module). It starts with a page of news (its button says "item shop" but leads to the rewards), then one page per track in `m_Skin`.
- **Both windows open by themselves after logging in**, by their variables `challengeJournal_window` and `dailyLogin_window`. `SwlPadDailyGame.called()` hears of it, sets them back and asks for our window, on the tab that has something to claim, else the one the game wanted. If another window of ours is open, after that. Not if the player asked for the game's (R3, the last page of the main menu) or `OurDaily=0`. `swlpad.log` says "daily: ours instead of". Not seen in the game yet; it happens once a day.
- When the player opens the login window, we keep it and mark its buttons. The key in it opens the purchase of a membership; the controller never presses that.

## Agents: what a second step needs
Everything is in `com.GameInterface.AgentSystem`; nothing of it is built.

- **Running missions:** `GetActiveMissions()`, per mission `GetAgentOnMission`, `GetMissionCompleteTime` (a moment, compared with `Utils.GetServerSyncedTime()`), `IsMissionComplete`. How many can run at once: one, plus one for each of three lore tags (`UNLOCK_SLOT_2` to `_4` in `CurrentMissionList.as`, checked with `LoreBase.IsLocked`), plus one for members.
- **Collecting:** `GetMissionReport(id)` has the result, items, experience and the three agent currencies; `AcceptMissionReward(id)` collects. This alone would be a good first part: a third tab with running missions and "Cross: collect", counted in the main menu's mark.
- **Sending:** `GetMissionsByStarRating(1..6)`, then an agent from `GetAgents()` with `HasAgent`, not `IsAgentOnMission`, not `IsAgentFatigued`. `GetAgentsBySuccessChance(mission)` and `GetSuccessChanceForAgent(agent, mission)` give the order. `StartMission(mission, agent)` starts. The game's button needs a chance of at least 33, a free place, and enough intel, supplies and assets; costs come from `GetMissionOverride(mission, agent)` once an agent is chosen, otherwise from the mission. `StartMission` itself may not check any of this, so our screen must.
- **Costs premium currency** (`e_Gold_Bullion_Token`): `ExpediteMission` (price: `GetMissionCompletionCost`) and `RecoverAgent` (price: `GetAgentRecoveryCost`). The game asks no question before either. Leave them to the game's window, or show the price and ask for a second press.
- **Equipment and passives:** `EquipItemOnAgent`, `UnequipItemOnAgent`, `EquipPassive`; needs a list of the agents' own inventory. Best left for later.
- **Signals:** `SignalActiveMissionsUpdated`, `SignalMissionCompleted(id)`, `SignalAvailableMissionsUpdated(stars)`, `SignalAgentStatusUpdated(agent)`.
- **Also opens by itself:** the window for a new agent (`AgentUnlockWindow`), closed with `ConfirmAgentUnlock(agent, shiny)`.
- **To find out in the game:** how agent pictures are named, and whether missions can be collected while the game's window has never been open.
