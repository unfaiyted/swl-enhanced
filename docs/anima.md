# Anima allocation

The third page of the game's abilities window (`GUI/SkillHiveSimple/CombatTriangle.as` and `Triangle.as` in the interface sources; "combat triangle" is its name in the code). Ours is a tab of the abilities window: `ui/SwlPadAnima.as` (rules, buttons), `ui/SwlPadAnimaView.as` (drawing), `ui/SwlPadAnimaMath.as` (arithmetic).

## What the client offers

Read in the game's own source, so certain unless marked:

| | |
|---|---|
| Saved allocation | `GetStat(Enums.Stat.e_TriangleHealingRatio, 2)` and `e_TriangleHealthRatio` (survivability) of the own character; damage is what is missing to 100 |
| Preview | `SkillsBase.GetCombatTrianglePreview(damage, survivability, healing)` gives an array: combat power, hit points, healing power, protection, threat in per cent. Asking changes nothing |
| Values now | `SkillsBase.GetSkill(...)` for `e_Skill_CombatPower`, `e_Skill_HealingPower`, `e_Skill_PhysicalMitigation`, `e_Skill_HateGainMod` (times 100); hit points are `e_Life` |
| Save | `SkillsBase.SetCombatTriangle(damage, survivability, healing)`. Gives no answer |
| Limits of the game's page | whole numbers that add up to 100, each from 0; from level 20 on; its button is off in a fight (`IsThreatened`, `SignalToggleCombat`) and for 3 seconds after each use |
| Texts | `SkillhiveGUI`: `CombatTriangle`, `Damage`, `Survivability`, `Healing`, `HateGain`, `Preview`, `CombatTriangleHelp1`, `TriangleLockedText`; `SkillTypeNames` 2, 14, 19 |
| Sound | `anima_allocation_commit` |

Guesses: whether the server itself refuses in a fight or too soon (we keep to the limits of the game's button), and how long it takes to show the new values (we allow 4 seconds). A saved gear set holds an allocation too (`GearData`), so it can change without this page; the page then follows.

## What ours does

- D-pad: up / down 1 % of damage, the other two keep their ratio. Left / right between survivability and healing, and from damage once the other has nothing left. Held it goes in steps of 2, then 4.
- Left stick: moves the marker freely, never outside. The screen says so with `analog()` (see `deep` in [architecture.md](architecture.md)); with an older DLL the stick is simply the D-pad.
- Square: only damage, only survivability, only healing, even, what is saved. Triangle: back to what is saved.
- Cross saves, after a second Cross, and only if something changed. Before it is sent, level, fight and the pause of 3 seconds are checked again.
- Success is said once the two stats show the new numbers. If they do not after 4 seconds, the page says so, keeps the preview, and sends nothing again.
- If the client does not tell the allocation, or not one that adds up to 100, the page shows "?", saves nothing and points to the game's window.
- Circle leaves the menu, the question or the preview, then closes. R3 opens the game's window, on the tab used there last.

No signals are connected: while the page is open, the values are compared three times a second and drawn only if something differs. The preview is asked for only when the numbers change.

Tests: scene `anima` (`test/ui/stubs/AnimaStub.as`).
