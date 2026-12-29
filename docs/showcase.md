# Showcase: the shoot, planned

Pictures and clips for the README. The first ones are in `docs/pictures`: bags, character, abilities, menu, map. Nothing here is built yet except `tools/stage` ([stage.md](stage.md)); this is the plan for one evening of recording, about 30 minutes.

## Scenes

| # | Scene | Who plays | Length | Shows |
|---|---|---|---|---|
| 1 | Walking up to a group of enemies, a fight, both sides of the hotbar used | you | 15 s | the hotbar answers every press |
| 2 | Looting it by hand, then walking on over more | you | 10 s | the loot window without stopping, the list adding up things, money, XP |
| 3 | Choosing an NPC with the D-pad, a conversation, a mission | you | 15 s | targets, conversation window, "New Mission" |
| 4 | A mission handing itself in while you walk | you | 8 s | the reward on the list, no window |
| 5 | Dodging: R1 twice, in two directions | you | 6 s | the dodge bar |
| 6 | Paging the hotbar, putting an item on it | tool, then you | 8 s | four pages, the bag's menu |
| 7 | Moving parts of the screen | you | 8 s | HUD layout |
| 8 | Crafting, teleport, lore, agents, map (large), wardrobe | tool | pictures | the other windows |
| 9 | Settings pages | tool | pictures | what can be changed |

A place with few people and a small group of enemies: a corner of Kingsmouth, by daylight. The character sheet has to be taken again without the health bar behind it.

## A director, to be built

So that nobody has to leave the game between scenes:

- **A card** at the top of the screen: the number of the scene, what to do in one sentence, and the state: *ready*, *recording 6 of 15 s*, *saved*. The card is ours, so a clip starts only when it has gone, and it comes back at the end.
- **Commands**, typed or on a hotbar slot: `/take` begins the scene on the card, or ends it early; `/again` throws the last one away and does it once more; `/skip` goes on; `/cut` stops everything. For play the hands stay on the controller, so a scene can also begin by itself:
  - 1 arms on `/take` and records from the first moment of the fight, with the 3 seconds before it, until 2 seconds after it ends;
  - 2 begins when a loot bag opens, 3 when a conversation begins, 4 when a mission is handed in.
- **Seconds before the start** need a recorder that is always running and keeps the last ones (`gpu-screen-recorder` has a replay mode). To be tried first: the rest depends on it.
- **Playing is allowed here.** The stage ends as soon as the controller is used, which is right for its tours. The director is another mode: it never opens a screen or presses anything, it only shows the card, hides names and records.
- **Names** are replaced as on the stage, chat and name tags hidden. What the game itself draws has to be looked at afterwards.
- **Afterwards**, `tools/stage cut <scene>`: trims, crops to what matters, makes the small moving picture for the README and keeps the full clip.

## Before that

- `tools/stage shot`: pictures were 1800x1125 on a 2880x1800 screen, clips had the full size
- tours: `clip` should hold the steps after it open until it has ended (the map closed two seconds early)
