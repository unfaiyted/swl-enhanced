# Your health, your target, experience

`ui/SwlPadFrames.as` draws them. Settings: `[Health]`, `[Target]` and `[Xp]` in `swlpad.ini`, "Health and casts" in the settings.

## Where the numbers come from (read in the game's UI source, not yet confirmed in play)
- Health, barrier and your AEGIS shield: the same stats as in the party list, see [party.md](party.md).
- The target is the one `SwlPadTarget.current()` gives: the enemy the game holds, which is what the reticle or our target choice has set, or the friend you chose last.
- An enemy can carry three shields, `e_CurrentPinkShield`, `...Blue...`, `...Red...`, always used up in this order. The full size is `e_Absolute...Shield` plus maximum health times `e_Percent...Shield`. The strip is the present one, the small squares are those still to come.
- The number before an enemy's name is `e_Band`. Its sign follows `IsBoss`, `IsRare`, `IsQuestTarget` (a lieutenant) and `e_GradeType` (1 swarm, 2 elite), the small marks on it `e_EncounterType`. The colour of the sign is the difference between `e_Band` and your `e_PowerRank`. The pictures are taken from the local `TargetInfo.swf` when the UI is built.
- `GetLockedTo()` names whoever an enemy belongs to; if that is not you, your team or your raid, we write "Taken".
- `m_TotalTime` of an effect is its end, in thousandths of a second on the clock `Utils.GetNormalTime()`. `m_CasterId` is the instance number of whoever put it there.
- Experience: `e_XP` (plus `e_XP_Billions`) between `e_LastXP` and `e_NextXP`. At the highest level `e_NextXP` is 0. It is also 0 while nothing is known yet, but then so is `e_XP`; and in the middle of a new level it can be no more than `e_LastXP` for a moment. Neither is taken for the highest level.
- The next ability point (AP) and skill point (SP), `ui/SwlPadPoints.as`: `GetXPToNextAP()` and `GetXPToNextSP()` say how much experience is missing; the client only hands on what the server has told it (`e_XPtoNextAP`, `e_XPtoNextSP`). `[Xp] Points` says what is made of it:
  - **1, small marks** (the default since 0.1.0-pre.8): a tick of 3 px for each inside the line, orange for AP, light blue for SP, no sign, no number and no room of their own. The same places as with 3. At the highest level there is no way to mark, so the line itself shows how far each point is: orange in its upper half, blue in its lower one, and one alone has all of it
  - **3, marks with signs** (the default of 0.1.0-pre.7), as on the game's bar (`GUI/HUD/XpBar.as`): `(experience + missing - e_LastXP) / (e_NextXP - e_LastXP)`, orange for AP, light blue for SP, higher than the line and with the game's sign below it, so that they do not look like the lines that divide it. A point that comes with the next level or after it has none, exactly as there. The game has a third sign for both in one place; ours stand side by side, and signs that would cover each other move apart while the marks stay. At the highest level the game shows a full bar, no marks, and the missing experience under the mouse; ours is full, with the missing experience for each below it, as there is no mouse
  - **2, two more lines**: the way to each point as a line of its own below. What one point takes is `GetXPPerAP(level)` and `GetXPPerSP(level)`, by their names; the game's own scripts never call them. If the missing amount goes up, a point has just been earned, and the line goes by that amount if it is larger. At the highest level the two take the place of the level's
  - **0, experience only**: at the highest level the line shows the way to the next ability point
- `[Xp] Top=0` takes the line away at the highest level; below it, it is there all the same.
- With nothing missing (0) there is no such point left to earn, and nothing is shown for it; if there is none of either at the highest level, the level's line is full.
- These numbers are read when the game reports a change of one of them, on another character or after a change of the settings, not by the clock. Whether AP and SP stop at the most you can keep, and what the game then says is missing, is not known.

## The game's displays
`_root.playerinfo`, `_root.targetinfo` and `_root.xpbar` are only made invisible, every frame. Nothing is saved, so they are there again when ours are switched off or our UI is gone. With `HUD.RestHidden=1` (a trial, off) the first two also stop working on effects meanwhile, see [client/uicode.md](client/uicode.md#what-the-games-own-displays-do-while-we-hide-them). The settings on the page "HUD" that remove the game's displays altogether still work, and matter only while ours are off. Notices (`fifo`) and damage numbers stay with the game.

Not taken over: the sign for an enemy's kind of AEGIS damage. The target of your target is left out as the game does not show it either.

## The top menu and the compass

The game's menu line at the top of the screen (menu, clock, money, signs) can hide by itself. Settings > Game's displays, and with mouse and keyboard the first page of `/pad`:

| Setting | Values |
|---|---|
| "Top menu": `HUD.TopMenu`, with mouse and keyboard `Style1.TopMenu` | 0 only in menus, 1 always, 2 never. Usual is 1, with the sizes for a small screen 0 |
| "Compass": `HUD.Compass`, `Style1.Compass` | 0 hidden, 1 shown (usual) |

**Only in menus** means that it is there

- while our main menu or a page of it is open (not for the chat and the map window, which are there while you play)
- while the game shows its pointer: with Alt, and also with the controller when the stick or the touchpad moves the pointer. It has to be free for 0.1 s with the mouse and 0.2 s with the controller, so that nothing flashes when a window closes and you aim again
- while the list of the game's own menu is open
- while things on the screen are moved, also with "never": the frame for moving the minimap is a part of it

It leaves 0.3 s after the last of these. It stays away in a conversation and while a question of the game is open in our window, though the pointer is free there. Our small button for the mouse goes and comes with it, but is there whenever the pointer is, also in a conversation. With the mouse of The Secret World the pointer is always free, so there the line stays.

**How** (`SwlPadTopClips`, with `SwlPadTop` for the controller and `SwlPadSmallTop` for mouse and keyboard). In the client's `Modules.xml` both the bar (`mainmenuwindow`) and the compass hang on the one variable `main_menu`; 0 unloads both. So the variable stays on and the clips are only made invisible, each by itself. That also brings them back in the same step. Read in the files of the game, not yet seen in play. Since the clips go on living, nothing that hangs on them stops: the sound of new mail and of agents, the daily reward, the clock. It saves only the drawing, which was not measured.

**From an older version.** There `HUD.TopMenu` was one switch for both, and 0 switched `main_menu` off. A file without `HUD.Compass` is such a file: 0 now means "only in menus" and the compass stays hidden; 1 was chosen by the player and counts on a small screen too. `main_menu` is switched on again. `HUD.Compass` is written with the first change of one of the two.

**What the bar says, and where else it is** while the bar is away:

| In the bar | Elsewhere in our interface |
|---|---|
| Unread mail | The game's sound, and a small letter of ours, see below |
| Agents are back | The game's sound; the entry Agents of the main menu, and the addon Reminder |
| Money | Main menu, Currencies |
| Ability and skill points | The line of experience (`Xp.Points`), the window Abilities |
| Clock, latency, files still to be loaded, signs of the shop and of membership | Nowhere: open the main menu or take the pointer |

The signs for group search, lore and messages are not in the bar. They stay. The bar does not come up by itself for news.

### The sign for new mail

While the bar is hidden by us ("only in menus" or "never") and there is unread mail, a small letter of ours stands at the top right (`SwlPadMail`): left of the minimap, above the counters of missions. It goes in the same step in which the bar with its own letter comes, when all mail is read, and in conversations and cutscenes.

- Going through the HUD with the touchpad stops at it, and Cross opens our mail. With "never", where it is still there when the pointer is free, a click does the same; with mouse and keyboard it opens the game's window, as its own sign does
- It is moved and sized with the messages of the game, as "Sign for new mail": second group of the HUD layout, and "Move things on the screen". There it stands as an example, also without mail. `[Moved] MailX`, `MailY`, `MailScale`; the same place counts in both
- The client is not asked for it all the time. It says by itself when mail comes (`SignalNewMailNotification`) and when all is read (`SignalAllMailRead`), as it does for the bar. `HasUnreadMail()` is asked at the start, when the character is there, and once after a letter was changed, deleted, or read in our own window
- With the controller it is the game's own picture, if that is at hand; otherwise it is drawn

### The minimap in the free line

The minimap does not move by itself. In the HUD layout and in "Move things on the screen" it can go up to the edge of the screen (`MinimapTopOffset` 25 to 0), and stays there when the bar comes back over it. Nothing we found stops it: the game's own edit mode lets it go to 0 as well, and where the client builds the minimap it keeps the number as a margin, without a limit (read at 0x10C0552 and 0xB34E00 in the program file of the DX11 client). Not read: what `MoveMinimap` itself does while it is moved, and which of the two lies on top. The game's own "default positions" puts it back to 25.

## What it costs
The game's signals (`SignalStatChanged`, `SignalBuffAdded` and so on) only set a mark; the next frame reads whatever is marked, once, and draws only what differs. Twice a second health and shields are read again in case a signal was missed, the effects every two seconds. Remaining times are looked at five times a second and written when the shown second changes. No filters: text has a dark copy of itself behind it.

The first time these displays run (no `Health.X` saved yet), a cast bar standing where they or their effects are moves to its new place above them. One that is far enough away stays.

## The game's messages (`SwlPadMessages`)

Second group of the HUD layout, and with mouse and keyboard in "Move things on the screen" ([native.md](native.md)). The same places count in both. `SwlPadMoved` has them for the controller's UI, `SwlPadSmallTexts` for the small one. The game has no settings for these, so they are offsets in `[Moved]`, applied every frame and taken back when our UI stops. At 0 / 0 / 100 nothing is touched, and while none is moved nothing is done at all.

| Part | What is moved |
|---|---|
| Subtitles | clips `_root.Layer2DText_<n>`, made by the game's `ProjectUtils.Show2DText`; letters of 44 (headlines) and 11 stay. Beside the edge of the screen the lines get narrower instead of leaving it |
| Short messages | module `FIFO` |
| Mission progress | module `MissionTierTextEffect`, grows around its text |
| Hints, rewards, achievements and lore | the start places `m_...StartPos` inside `GetEffectsController`; the game reads them whenever it shows one, so they have no size of their own |
| Line shown with the pointer | `MouseModeOverlay.m_OverlayText` |

- The client has `FeedbackGUI_FIFO_SubtitleScreenPos` in its preferences, but no code that reads it.
- Our UI is loaded only in play (`GUIMODEFLAGS_INPLAY`). Whether that includes cutscenes is not known; if it does not, their subtitles stay where they are.
- Read from the game's files and tried with a stand-in only. Log: `moved: a text of the game, letters <size>`, once for each size.

The name of a game module in `_root` is that of its .swf file in small letters, not its name in `Modules.xml`: `GetEffects` is `geteffectscontroller`, `ScenarioReport` is `scenarioscoreboard`, `Inventory` is `backpack2`. The watch addon logs them all (`watch: loaded ...`). Read in the program as well (2027-01-01): 0x8822B0 loads a file of the UI, and 0x881480 makes the name from that of the file: `/` and `.` become `_`, small letters, and `_swf` at the end is cut off. `Modules.xml` has `PvPScoreboard.swf` for the score of a match, so that one is `pvpscoreboard`. Windows the program opens itself go the same way, see [world.md](world.md). `GUIFramework/SFClipLoader.as` then makes the clip as `<name>_<number>_` and puts `_root.<name>` beside it, so both names lead to it.

`SwlPadNotes` (screen 76, known only to the UI) goes through the game's small signs: visible icons of `AnimaWheelLink` and `SignUpNotifications`, and `Tradepost.HasUnreadMail()`. Cross calls the icon's own `onPress`, the same function a click runs; messages are read one by one as in the quest list, queues open our group finder, mail our mail page. Most icons in `AnimaWheelLink` (lore, achievements, pets) are commented out in this version of the game, so in practice it is messages, claims, PvP rewards and support answers.

The claims and the PvP rewards open `SwlPadClaim` (screen 31) in place of the game's windows (`claim_window`, `pvp_spoils_window`; both are known by their parts under `_root.<any>.m_Window.m_Content`). The game's window stays open, unseen, and is closed with ours. Lists: `Claim.m_Claims` and `PendingReward.m_Claims`, entries with `m_ID`, `m_InventoryItem`, `m_ExpireDate` (seconds left, as the game's window reads it), `m_OriginDescription`, `m_MaxClaims`, `m_NumClaimsLeft`. `ClaimItem(id)`, `ClaimAllItems()`, `ClaimLinkedItems()`, `ClaimSteamItems()`; whether it worked is only seen in the list. We never call `DeleteClaimItem`.

For a scene or a loading screen the client unloads our UI, but modules with `GMF_PRELOAD` (`PlayerInfo`, `TargetInfo`, `TeamGUI`, `GetEffects` ...) stay loaded and are only made invisible. So `stop()` must not make any game display visible: it would stand in the scene. The next start shows them if ours are switched off.

The list of the game's displays, and how they are moved, is `SwlPadPlaces`. The controller's layout (`SwlPadLayout`) and the one for the mouse (`SwlPadMove`, see [native.md](native.md)) both use it.

What the game shows only now and then (`RARE`) has a stand-in of about its size: the score of PvP and the timers, counters and progress bars of missions. Those of missions (`GUI.ScryWidgets`) are no modules of `HUDController`: the client loads each as a clip of its own when a mission wants it, and the clip reads `ScryTimerX`, `Y` and `Scale` itself. So a clip that is there is found by the setting it watches, and only while somebody arranges the screen. Their numbers count from the left and top of the screen as they are, without the game's size of its interface.

### The usual places

From below: hotbar, the game's displays of your two weapons, dodge, health and target with their effects, cast bars. Nobody has to move anything to see all of them.

- **Where the game puts its weapon displays** (`HUDController.Layout`): at middle - 320 k and middle + 115 k, 225 k above the lower edge. k is `GUIResolutionScale` = the width of the screen (1600 at most) / 1702, but at least 0.80: 0.94 from 1600 wide on, 0.80 at 1280. Each weapon's picture is 220 x 60 there. What stands still reaches further with the rifle (75 to the left, its grenades), the blade (15 to the right), chaos (27, 15, and 18 below) and the fists (10 above, 12 below). Measured in `LeftWeaponStatus.swf` and `RightWeaponStatus.swf`. Flashes of a moment reach further and may pass behind ours, as the shells of the shotgun do
- Beside the weapons there is no room on every screen: with 1920 the chat reaches almost to them. So ours stand above
- **An older file** has the former places written out, as `swlpad.ini` came with them. `SwlPadUsual` looks at all of them once (a file without `Dodge.Y` is an older one): nothing moved and no size changed means the new places; anything moved means that all stays, also on a small screen
- **"Size of everything" takes the weapon displays along** (`SwlPadGauges`), only with the controller. Ours grow and shrink from the middle of the lower edge, and the game's two displays did not, so at any size but 100 % they met. They now get the same size and the place that goes with it, through the game's own settings (`LeftWeaponStatusScale`, `X`, `Y` and those of the right). Without the controller the game has them back as before (`SwlPadKept`)
- **Hands off what was moved:** a weapon display the player has moved or sized stays as it is, and the other one does not grow onto it. If hotbar, dodge, health, target or a cast bar was moved or sized by itself, both displays stay as they are. So things that were moved may still meet, as the player has put them
- Below 1600 wide without the sizes for a small screen, the game's displays shrink less than the screen does. Our usual places there are lower in steps with it (`SwlPadCfg.LOWER`)
- Chat and loot make room for a full group at large sizes: the chat gets lower, the list of loot goes beside the group
- **Our hotbars for keys** without a place of their own take the lowest free room above the edge, clear of each other, the weapon displays, energy, health, target and cast bars (`SwlPadDesk.settle`). Columns that are too tall to stand on each other stand side by side. So a second row of twelve stands above the weapon displays on 1920 x 1080, and on 2560 x 1440 the first one does already, because it is wider than the gap between the game's cast bars. Of a display the player has moved both places count, so nothing jumps while it is moved
- All of it is worked out when a setting or the screen changes, never in a frame

Scenes: `places` (controller: seven sizes on six screens, every weapon on both sides, and things that were moved), `placesdesk` (one to five hotbars for keys as rows, blocks and columns on five screens). Both read the real bounds and name each pair that meets; what the game's displays measure is in `test/ui/gauges.mjs`. `EVERY=1` takes a picture of each. `edges` has the standard layout with effects, casts and a long list of quests.

### Examples while you move things

Whatever can be moved and is empty now shows an example in its place and size, so that it lands where it will stand. It is gone at once when moving ends, and it never stands beside the real thing: if a quest, a target or a timer comes meanwhile, that takes its place.

- **Our own displays draw theirs themselves** (`preview`): quest list, party, cast bars, health, target, loot, dodge. The quest list has two made-up quests, only if there is nothing at all to list. By itself the loot list has the place of the party list, so only the chosen one of the two has an example, unless our party list is switched off. If the chat has faded away, it shows two lines
- **The game's displays and messages** get one from `SwlPadExample`, which both ways of moving use. Most displays of the game show something of their own in the game's edit mode, which is on meanwhile
- **The game's quest list does not:** without a quest only the column for its signs has a frame. The quest itself stands to the left of it, or to the right in the left half of the screen. So its example has the place and about the size of a followed quest (read in the game's `MissionTracker.as`)
- **With the mouse** everything that is loaded has its frame at once. What is not there now (timers, messages, displays that are switched off) is in the list on the panel; a click brings its example. All at once would lie over each other at the top middle
- Our map window can be moved while it is open

Scene: `examples`.

## Your dodge

The client says nothing about the dodge itself. After one it keeps a hidden effect on the character, number `DashCooldownSpellID` (a tweak value), with its end in `m_TotalTime`; the game's ability bar draws its dodge line from that, and we hide that bar. The game's older `DodgeBar` module is commented out in `Modules.xml`. `SwlPadDodgeBar.as` looks at `m_InvisibleBuffList` every frame: as long as the effect is there the bar fills up, and the dodge counts as ready when the game takes it away, not when our clock says so. `ClientLog.txt` gets `dodge: recharges for ... s` for the first five. How the real recharge looks is not confirmed in the game yet.

What stands around the bar are settings in `[Dodge]`: `Button`, `Name`, `Time` (0 nothing, 1 seconds, 2 also "Ready"), `Back`, `Flash`. Only `Flash` is on by itself.

The same bar for mouse and keyboard is `SwlPadSmallDodge` (in `SwlPadSmall.swf`), with settings of its own: `Dodge` (0 no, 1 always, 2 in a fight and while it recharges), `DodgeName`, `DodgeTime`, `DodgeX`, `DodgeY` (its middle in thousandths of the screen, X -1: by itself) and `DodgeSize`, in `[Style1]` with our hotbars instead of the game's bar and in `[Style2]` otherwise. It is on by itself only in the first case. Without a place of its own it stands above the first hotbar, and above any that would be under it. At rest it looks once in three frames.

R1 needs no key for the dodge any more, see [movement.md](movement.md#the-dodge-without-a-key). What follows is for the case that the direct way is not found.

How the key works (0x436390, read from the program, not seen running): when Shift goes down, the client goes through all keys that are down already and tries each together with Shift. Only if none of these is a hotkey does Shift alone count, which is the dodge. Shift+W, A, S and D mean nothing, so walking does not matter; Shift+1, 2 and 3 are the pocket items, Shift+R changes weapons, Shift+F, C, V, P and others open windows. `freeShift` in `core.cpp` lets go of such keys first, and `Mapper` presses Shift for 60 ms only, or shorter if another button comes. `test/dodge.sh` checks both.

A display with settings of its own needs its section in `uiSection` (`src/settings.h`) and in the list of `src/mapper.h`, or the DLL refuses to write them. The unit test compares them with `SwlPadCfg.as`.
