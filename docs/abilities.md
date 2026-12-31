# Abilities window

Screen 8. The layout is that of the game's own window (`SkillHiveSimple`): tabs, weapons at the left, the tree, the chosen thing at the right, points and slots below.

| File | Job |
|---|---|
| `SwlPadSkills.as` | rules and buttons; the only one that changes anything in the game |
| `SwlPadSkillsView.as` | the window: tabs, weapons, head, points, slots |
| `SwlPadSkillTree.as` | one page's tree: places, lines, cursor, where the D-pad goes |
| `SwlPadSkillNode.as` | one picture in it: shape, frame, mark |
| `SwlPadSkillPanel.as` | the right side: what it is, what it does, how it stands, what Cross does |
| `SwlPadSkillFacts.as` | names, levels, bonuses, times and texts; only reads |
| `SwlPadAnima.as` | the third tab. It gets an empty clip of 1000 x 560 and all buttons but the tabs, R3 and Circle |

## Reading it

- **Square: can be equipped. Round: a stat bonus that counts once learned**, with nothing to equip. The line above the tree says so, the side panel says it again, and Cross is never called "equip" on a round one. The large one at the end of the active abilities is the capstone, ten levels of one bonus.
- White frame and a number: equipped, in that slot. Plain: learned. Green plus: can be learned now. Grey plus: only the points are missing. Dark, with a lock on squares: something before it is not learned yet; the side names it.
- Names are in the game's colours: white basic, red power, blue special, yellow elite, purple passive.
- 1 and 2 on a weapon: your main and your second one. A weapon still to be unlocked is dark.
- Points turn red at the game's limit, where no more are earned.

## Buttons

D-pad through the tree, L1 / R1 tabs, L2 / R2 weapon, R3 the game's own window, Square your saved builds (the last tab). Cross learns (asks first), or equips and then chooses the slot; on an equipped one it moves it. Triangle unequips. While choosing a slot: Left / Right, Cross puts it there, Triangle empties the slot, Square or Circle goes back.

The D-pad goes to the nearest one in the direction pressed, where a step aside counts 2.2 times as much as one ahead (`SwlPadSkillTree.next`). The scene `skills` proves that every place can be reached from every other one.

## What the client offers

Read in the sources of the game's window:

- `FeatInterface.m_FeatList`, by `m_ClusterIndex`: number of the weapon, + 10 unlocks it, + 11 abilities, + 12 capstones, + 21 passives.
- **Places:** `m_CellIndex` and `m_AbilityIndex`. Abilities: rows 0 to 2, places 0 to 4. Passives: 0 / 0 is the root, rows 1 to 5 with places 0 to 9. What lies elsewhere the game does not show, so neither do we.
- `m_SpellType` tells passive skills (`ePassiveAbility`) from bonuses (anything else in the passive tree).
- Names: `SkillhiveGUI`, `Cluster4600`, `Cluster4600_Cell0` and so on.
- `Character.GetLevelForWeapon`, `GetXPForWeaponLevel`, `GetXPToNextAP`, `GetXPToNextSP`. The critical bonuses are 0.3 and 1.2 percent for every second level, as the game's window works them out itself.
- Limit of the points: `LevelTokensCap` + `e_PersonalAnimaTokenCap`, `SkillTokensCap` + `e_PersonalSkillTokenCap`. Unknown or 0: no limit is shown.
- Cast time, recharge and description: `TooltipDataProvider.GetSpellTooltip`.

## Guesses, and what happens when they are wrong

Each says so once in `ClientLog.txt`, in a line that begins with `abilities:`.

| Guess | Otherwise |
|---|---|
| Most feats have a place as above | all of them stand in rows, by their number |
| The tooltip classes are loaded | the plain description, without cast time and recharge |
| The functions for level and points exist | that number is left out |
| `m_DependencyId1` names what is needed first | the one to its left is named if it is not learned; for a capstone, how many abilities are |
| `m_CanTrain` may be false only because points are missing | shown as "not enough points" when what is needed first is learned |
| The list may come late | "Waiting for the game...", read again for ten seconds |

The lines between the pictures are the game's decoration, not read from the client. A refusal by the server is silent, so after every change the window compares for three seconds what it asked for with what the game shows. While the game's introductions run, nothing can be changed here.

Unlocking a weapon costs another currency and is left to the game's window. Saved builds are the last tab, "Builds": the same page as in the character screen, with one more column that lists what will change (`SwlPadBuilds.as`).

## Tests

`test/ui.sh skills`. `SkillsStub.as` answers `fire('skills:tell')` with what the window shows, and can take away the places (`skills:places:none:5`) and the tooltips (`skills:plain:1`).
