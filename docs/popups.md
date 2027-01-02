# Windows of the game that open by themselves

`SwlPadPopup` (screen 21) finds them and shares out the buttons, `SwlPadPrompt` knows the windows, `SwlPadLoot` the loot (see [loot.md](loot.md)). All of this was read from the game's files; nothing here has been seen live yet unless it says so.

| Window | Where | Its answers |
|---|---|---|
| after dying | `_root.deathwindowcontroller.m_CurrentWindow`, named `i_BigWindow` | `i_ReleaseButton.onRelease`; place: `m_DropdownMenu.selectedIndex`, names in `m_DataWellArray`; releases by itself after 120 s |
| resurrection offer, anima well or own body near | the same variable, other names | `i_YesButton` / `i_NoButton.onRelease` |
| group is ready | `_root.groupfinderreadyprompt.m_Window.m_Content` | `AcceptClickHandler`, `CancelClickHandler`; stays up after the answer, both buttons off |
| choice of roles | `_root.groupfinderroleselection.m_Window.m_Content` | `m_TankRole`, `m_DPSRole`, `m_HealRole` (`selected`), then accept |
| PvP | `_root.joinminigameprompt.m_Window.m_Content` | `JoinEventHandler`, `DeclineEventHandler`, sometimes three kinds of equipment to choose from |
| reason for a vote to remove someone | `_root.teamgui.m_VoteKickPrompt` | three reasons, `ConfirmEventHandler`, `CancelEventHandler` |
| countdown before leaving | `_root.logoutwindow.m_Window.m_Content` | `SlotExit` (at once), `SlotCancel`; Circle takes the second, so it never runs on unseen. Our own menu answers it itself, see [menus.md](menus.md) |
| a mission that pauses another (`RadioButtonsDialog`) | loaded by the client under an unknown name, so known by its parts: `_root.<any>.m_Window.form` with `m_RadioButtonsContainer` and `m_OKButton` | `ResponseButtonEventHandler({target: button})`; which one to pause: `OnRadioToggle({target: m_RadioButtons[i]})` if there are several |
| score at the end of a PvP match | `_root.pvpscoreboard.m_Window.m_Content` | the value `pvp_scoreboard` off, as its own Close does (`m_Footer.m_CloseButton`) |
| contract for an agent, used from the bags | `_root.agentunlock.m_Window.m_Content` | `Confirm`; there is no "no". It may be empty: its script passes the agent on only if the content was there first, so ours calls `SetAgentData` with `_root.agentunlock.m_AgentData` |
| mission reports | `_root.missionrewardcontroller.m_RewardWindows[i].GetContent()` | `m_CollectButton` |

- Group and raid invitations and requests to join are ordinary questions (`DialogIF`), so `SwlPadTalkAsk` has them. Votes, duels, trades and summons come from the client itself; that they are `DialogIF` questions too is a guess.
- **Every one of these questions opens on the safe answer**: "No" with two answers, the only one with one. Nothing is kept of the answer before; `begin()` sets it anew each time. There are never three: the game's window has Ok, Cancel, Yes / No, Ok / Cancel and Accept / Decline. A question about a journey could begin on "Yes", but it cannot be told from one that buys or deletes: a `DialogIF` shows only its text, in the player's language, and the kind of its buttons. The word the game's scripts give along (`DeleteItem`, `JoinTeam`) cannot be read from it in any source we have. The pointer has no part in it: resting or moving, it chooses nothing (nor in our own questions with two or three buttons, `SwlPadOffer` and `SwlPadSizeAsk`, where it only lights up a button). For "Yes" press left, then Cross. A Cross in the first 0.4 s does nothing, as it may be the press that caused the question. Scene: `talk`.
- Our party list hides only parts of the team window, not its module, so invitations and the vote window still come through.
- The three group windows are marked `GMF_DROPRETICULENORETURN`: the game takes the aim away and does not give it back. We go back to it once, as for loot. The death and report windows have no such mark.
- Choice of roles: the line below shows the sign of the role under the cursor and whether it is chosen, and beside "Accept" all that are.
- The countdown before leaving has no line below it: Cross stands on the chosen button, Circle on "Cancel".
- The windows only ever get the D-pad, Cross and Circle (`screen <n> 21+`). In a fight they get nothing, and a line below them names the button that goes there (`SwlPadPopup.summon`).
- The game's collect button also opens its bag window, which would end aiming. Ours sends the same answer (`AcceptQuestReward`) and closes the report.
- A resurrection offer replaces the window for releasing, and the game's script does not bring that one back after "No". Whether the client does is not known.
- Log: `popup: <kind> window, aiming before, pointer now`, `popup: <kind>, answered ...`, `popup: the game's window (<kind>) is not as expected`.
