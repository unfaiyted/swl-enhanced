# Party list: what the game tells, and how ours is built

`ui/SwlPadParty.as` draws it, `[Party]` in `swlpad.ini` holds its settings.

## From the game (read in its UI source, not yet confirmed in play)
- `TeamInterface.GetClientTeamInfo()` and `GetClientRaidInfo()`; a team gives ids by place (`GetTeamMemberID`) and keeps a `GroupElement` for each (`m_TeamMembers[id.toString()]`) with name and `m_OnClient`.
- A member who is not near enough to be loaded has a name and nothing else. The game does not say whether they are offline or only elsewhere, so we write "Away" for both, and `???` for the health.
- Health `e_Health` of `e_Life`, barrier `e_BarrierHealthPool`, AEGIS shield `e_PlayerAegisShield...`, ultimate `e_AnimaEnergy` (0 to 100). Whether the last is sent for others is unknown; that bar shows for others only once a value above 0 has been seen.
- Role: buffs named by the tweak values `GroupFinder_Tank_Buff`, `..._Healer_Buff`, `..._DamageDealer_Buff`. Without them the combat triangle (`e_TriangleHealingRatio`, `e_TriangleHealthRatio`), which may be known only for yourself.
- Dead: `IsDead()`, `IsGhosting()`, or buff 9212298, which the game's own window goes by.

## The game's window
The module `TeamGUI` also shows group invitations and vote-kick questions, so it must keep running: `team_gui=false` would lose those. We only make its clips invisible (`_root.teamgui.m_CurrentTeam`, `m_CurrentRaid`, and `m_DefensiveTargetClip` for members of the group), every frame, because it shows them again whenever it arranges them. Nothing is saved, so it is back as soon as our UI is not there. As the game makes a new window for each friend you choose, visible until our next frame, the layer `_root.teamgui` itself is transparent (`_alpha`, not `_visible`, which the client uses for scenes) while nothing in it is wanted: `SwlPadParty.veil()`. The vote-kick question makes it opaque again. For the same reason the setting "Team window, if ours is off" switches `team_window`, not `team_gui`.

## Order and target
`SwlPadParty.order()` is the only place that knows the order; the D-pad uses it too. You, your team, then the other teams of a raid as the game sorts them. The game cannot target somebody who is away, so such a member is only marked (`SwlPadTarget.away`): Square still opens their menu. The mark goes after 10 s, or when a friend is targeted some other way.

Everybody is looked at five times a second (raids over ten a part at a time), the order once a second and on the game's signals; only changes are drawn.
