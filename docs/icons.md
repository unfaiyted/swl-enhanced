# The game's own icons in our windows

`ui/addicons.py` copies currency and mission icons from the installed game into our SWF when it is built; none are stored here. Per icon it takes the first frame with all its shapes and pictures, gives them new numbers, and leaves out code, sounds and invisible helpers. Icons are exported as `Swl_<name>`.

| Name | Meaning | Taken from |
|---|---|---|
| `T<id>` | currency, by token id (`T10` shards, `T1` and `T2` ability and passive points, `T201` marks) | `WalletController`, `MainMenuWindow`, `AgentSystem` |
| `Icon_Mission_<type>` | kind of quest | `MissionJournalWindow`, `ChallengeJournal` |
| `Icon_Modifier_<state>` | small mark: `Paused`, `Cooldown`, `InProgress`, `Lock`, `Checked` | `MissionJournalWindow`, `DialogueController` |
| `Icon_XP`, `Icon_Cash`, `Icon_Member` | rewards | `MissionJournalWindow` |
| `Icon_Trait_118` to `Icon_Trait_123`, `Icon_Stat_1` to `Icon_Stat_3`, `Icon_Clock` | what agents are good at, their three values, how long a mission takes; these have no name in the game and are found by their place (`PARTS` in `addicons.py`) | `AgentSystem` |
| `BladesIcon`, `HammersIcon`, `FistsIcon`, `BloodIcon` and so on, `CastTimeIcon`, `ReCastTimeIcon` | weapons, cast time and recharge in the abilities window | `SkillHiveSimple` |
| `LogoTemplar`, `LogoIlluminati`, `LogoDragon`, `Cloth_<place>` | emblems of the factions and the orange pictures of the clothes, for the window about another player; the clothes have no name of their own and are taken from inside the window (`INSIDE` in `addicons.py`) | `InspectionController` |
| `NewNotification`, `checkmark`, `RewardIcon`, `FilthFilter` | new, done, has a reward; what grows over the picture while the Filth speaks | `Achievement` |
| `Icon_Role_Tank`, `Icon_Role_Damage`, `Icon_Role_Healer`, each also with `_Off` | the signs of the roles, in colour and grey: group finder, role question, party list. `SwlPadParty.role_()` draws one of ours where they are missing. They have an empty edge, which `SwlPadIcon.put` cuts off. An update is done by the program of the version before it, so whoever updates from 0.1.0-pre.7 with "Update now" gets them only with the update after that | `GroupSearch` |
| `MailIcon` | a letter, for Mail in the main menu; without it `SwlPadSign` draws one | `MainMenuWindow` |

In the UI:

- `SwlPadIcon.put(clip, name, icon, x, y, height)` draws one and returns its width, 0 if it is missing.
- Any `SwlPadHint` text may hold `{T10}`, `{Icon_XP}`, a colour `{#FF7A70}` and its end `{#}`. A missing icon becomes a word. `{Cross}` is the picture of that button, wherever it stands in the sentence.
- `SwlPadIcon.named(id)` is picture and name of a currency, for the places that should teach it.
- `SwlPadList` rows take `coins` (such a text, on the right) and `pic` with `badge` (mission icon and mark, on the left).

If a game update moves an icon, the build says what was left out and goes on. `NOICONS=1 test/ui.sh shop` shows how the UI looks without them. At start `ClientLog.txt` says `game icons true` or `false`.
