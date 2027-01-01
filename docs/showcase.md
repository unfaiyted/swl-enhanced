# Showcase: taking the pictures

`tools/shoot` is a director for the pictures and films of the README. It goes through a list of scenes with you: a card in the game says what to do, windows are gone through by themselves, and you only play what has to be played. It is for developers and not part of a normal install. Not yet tried in the real game; its tests for mouse and keyboard are written and have not run yet.

The list has 39 scenes in four parts, one for each way to play, so that you change it only three times. They last **5 and a half minutes** at most when added up, the 16 best of them 3 and a half. That is the length of the scenes alone. How long the ways between them, second tries and reading the card take, nobody has measured. You can stop after any scene and go on another day.

## Before you begin

On the computer, once:

1. Install a version that has these scenes, core, interface and addon together: `./install.sh stage`. **Restart the game once.**
2. In the game switch the addon on: Addons > Stage.
3. `tools/shoot check` says whether all that filming needs is there.

In the game:

| What | For which scenes | Needed? |
|---|---|---|
| A character that can walk about in Kingsmouth and win against three weak enemies there. The level does not matter | all | yes |
| Daylight, and a corner where nobody stands and nothing attacks | 1 to 10, 12 to 30 | yes |
| Nothing open of the game's own windows, nothing half written in the chat | all | yes |
| A mount, a pet and an emote on an extra hotbar (`/padmode extra`, then `/pad` > Hotbars). The card cannot wait for that: do it the day before | 7, 8 | yes, or skip them |
| Your abilities on our hotbars (`/padmode hotbar`) | 9, 11 | yes, or skip them |
| With the controller: our chat window on. Without it names cannot be hidden there | 12 to 38 | yes |
| With the controller: tab targeting (Controller > Targets) | 32 | for that one |
| With the controller: quests handed in by themselves (Settings > Quests), and a short mission near its end | 37 | or skip it |
| Somebody with a mission that you can take | 36 | for that one |
| An ability that is placed on the ground | 34 | or skip it |
| A friend in your group who agrees to be filmed | 38 | or skip it |
| A few things in the bags | 13 | looks better |

**Write down where the mission tracker stands** if you have moved it: scene 5 moves it, and Undo puts it back.

Then, in a terminal: `tools/shoot` for everything, `tools/shoot best` for the best only, `tools/shoot mouse` for the parts 1 to 3, `tools/shoot controller` for part 4. Go to the game. From here on everything is on the card.

## What you press

A card at the top says which scene it is, what to do, how it stands (*Ready*, *First change how you play*, *Recording 6 of 15 s*, *Saved*) and which button comes next. It is in no picture and no film.

| Mouse and keyboard | Controller | Typed | |
|---|---|---|---|
| F8 | Create + D-pad up | `/take`, `/done` | goes on: begin, done, next scene |
| Shift+F8 | Create + D-pad down | `/again` | once more; the one before is kept in the folder `old` |
| | | `/skip` | another scene first |
| | | `/scenes`, `/scenes 22`, `/scenes fight` | the list in the chat; go to one, also to one that is taken |
| | | `/cut` | enough for today |

F8 has no use in the game. If you put it on a hotbar yourself, use the commands. The keys belong to the director only while it runs; the controller rumbles once when it begins to film and twice when it is done, if it can.

- **"Tool"** in the lists below: it goes by itself. Hands off until the card rests at "Saved". Scenes of this kind that lie together follow each other after one confirmation. Any button, key or movement of the mouse ends the scene, and the card says so. Nothing is chosen, bought, sent, worn, moved or used
- **"You"**: you play, the tool presses nothing. Some begin by themselves, at the first moment of a fight, of loot, of a conversation or of a report, and have the seconds before that in them too. Say that you are ready, then take your time
- **Changing how you play is always yours.** The card names the command and waits. The tool never changes a setting, so nothing is left wrong if you stop in the middle. At the end, or when you stop, it says how to get back to the way you began with

## The plan

### Part 1: the game's own controls, `/padmode game`

Stand in the quiet corner.

| | Scene | Who | What you do | What comes out |
|---|---|---|---|---|
| 1 * | `addons-tour` | tool | nothing | film, and pictures of the addons, of Perf and of Looks, each with a card |
| 2 * | `play-question` | tool | nothing | film and picture of "How do you want to play?" |
| 3 | `settings-mouse` | tool | nothing | picture of the settings |
| 4 | `move-parts` | tool | nothing | two pictures: every display has a frame with its name |
| 5 * | `move-hand` | you | type `/padhud`, then F8. Drag the mission tracker, turn the wheel over it, press Undo until it is back. F8 | film, with the pointer. Then "Done" in the window |
| 6 | `own-screen` | you | close everything, look at something nice, F8 | picture of the game as it always was |

### Part 2: extra hotbars beside the game's bar, `/padmode extra`

The same corner.

| | Scene | Who | What you do | What comes out |
|---|---|---|---|---|
| 7 | `extra-window` | tool | nothing | two pictures of the window for the extra hotbars |
| 8 * | `extra-use` | you | F8, hold Alt, click an emote, then a mount, ride a few steps, F8 | film, with the pointer |

### Part 3: our hotbars with mouse and keyboard, `/padmode hotbar`

| | Scene | Who | What you do | What comes out |
|---|---|---|---|---|
| 9 * | `hotbars-window` | tool | nothing | film, and pictures of slots, keys and shape |
| 10 | `classic-mouse` | you | type `/padmode mouse`, F8, turn the camera with the left button and yourself with the right one, run with both, F8, `/padmode mouse` again | film of a trial. Leave it out if it does not work well |
| 11 * | `hotbars-fight` | you | go to three or more enemies, F8, walk up to them and fight with your keys | film; it begins and ends with the fight |

### Part 4: a controller, `/padmode controller`

Back to the quiet corner.

| | Scene | Who | What you do |
|---|---|---|---|
| 12 * to 28 | `menus` *, `bags`, `character`, `abilities`, `hotbar` *, `settings`, `perf` *, `hudlayout`, `largemap` *, `teleport`, `lore`, `agents`, `crafting`, `wardrobe`, `mounts`, `groupfinder`, `challenges` | tool | nothing. All of them follow each other |
| 29 * | `pages` | you | R1 and each shape, then L2 and R2 |
| 30 * | `dodge` | you | R1 twice, while walking |
| 31 | `autorun` | you | along a road: L1 and the stick, then look around |
| 32 * | `targets` | you | a bit away from three or more enemies: D-pad left and right |
| 33 * | `fight` | you | walk up to them and fight, with L2 and R2 |
| 34 | `ground` | you | an ability with a circle on the ground |
| 35 * | `loot` | you | take the loot with Cross without stopping |
| 36 * | `talk` | you | talk to somebody and take a mission |
| 37 | `handin` | you | finish a mission and walk on |
| 38 | `follow` | you | follow a friend of your group |

\* one of the best. `tools/shoot list` shows all of them with their length.

### By hand: the launcher

The launcher is another program and there before the game, so the director cannot film it.

1. Start the game from Steam and wait until our panel stands in the launcher.
2. Take a picture of that window only, with the tool of your desktop (Linux: often the key Print; Windows: Alt+Print, then paste it into Paint and save it).
3. Look at it: no name, no address, nothing of an account. Cut off what does not belong to it.
4. `tools/shoot add launcher <file>`

## Afterwards

```
tools/shoot sheet         one page with everything: ~/Videos/swl-showcase/sheet.png
tools/shoot look fight    a picture of every second of a film, to look for names
tools/shoot make          small moving pictures and pictures for the README, says how large they are
tools/shoot make fight 3-9 w800 0.2,0.4,0.6,0.6     from second 3 to 9, 800 wide, and only that part of the picture (x, y, width, height)
tools/shoot use fight loot                          puts them into docs/pictures, the README and the gallery
tools/shoot forget fight  take it again next time
```

Only `use` changes anything in the repository, only for scenes that are named, and nothing is committed. Under "Pictures" the README has places for them (`<!-- shoot:... -->`), which stay empty until there is a picture. Below each picture it writes which way to play it shows. [gallery.md](gallery.md) shows all scenes and says which are still missing. `tools/shoot page` writes both anew.

Films are 60 pictures a second in the game's own size, without sound, in `~/Videos/swl-showcase` (`SHOOT_OUT` changes that): a few MB a second. The small ones are WebP, as GitHub shows them in a README without a click: 640 or 800 wide, 15 pictures a second, 2.5 MB at most. Longer or finer ones are made coarser until they fit.

## Where each picture goes in the README

`tools/shoot use` fills the tables under "Pictures". These few belong higher up, where they say more. They are not in the README yet, so that no broken picture is there. After `use`, paste the text at the place named, then run `tools/shoot page`: what stands elsewhere in the README is left out of the tables.

| File in `docs/pictures` | Where in the README | To paste |
|---|---|---|
| `addons-tour-clip.webp` | Addons, above the table | `![The addons, with a card for every switch](docs/pictures/addons-tour-clip.webp)<br><sub>With the game's own controls. The same in every way to play</sub>` |
| `question.webp` | Ways to play, below the first paragraph | `![How do you want to play?](docs/pictures/question.webp)<br><sub>Asked at the first start, here with the game's own controls</sub>` |
| `own-screen.webp` | Ways to play, below the table | `![The game's own screen, and one small button](docs/pictures/own-screen.webp)<br><sub>The game's own controls</sub>` |
| `extra-use-clip.webp` | Ways to play, below that | `![An emote and a mount from an extra hotbar](docs/pictures/extra-use-clip.webp)<br><sub>The game's own controls, with extra hotbars</sub>` |
| `hotbars-fight-clip.webp` | Ways to play, below that | `![A fight with our hotbars](docs/pictures/hotbars-fight-clip.webp)<br><sub>Our hotbars, with mouse and keyboard</sub>` |
| `fight-clip.webp` | Ways to play, below that | `![A fight with the cross hotbar](docs/pictures/fight-clip.webp)<br><sub>With a controller</sub>` |
| `move-hand-clip.webp` | Ways to play, below the sentence with `/padhud` | `![Moving the mission tracker with the mouse](docs/pictures/move-hand-clip.webp)<br><sub>With the game's own controls</sub>` |
| `launcher.webp` | Install, below "Update" | `![Our panel in the game's launcher](docs/pictures/launcher.webp)<br><sub>In the game's launcher, for every way to play</sub>` |

The rest goes into the tables by itself: `perf-mouse`, `looks-mouse`, `addons-mouse`, `settings-mouse`, `move-parts`, `move-quests`, `extra-slots`, `extra-shape`, `hotbars-slots`, `hotbars-keys` and `hotbars-shape` (`.webp`), `play-question-clip.webp`, `hotbars-window-clip.webp` and `classic-mouse-clip.webp`. The README takes the first of each scene, the gallery all.

## Names

While a scene is taken, names are hidden. No picture is taken in a moment in which that is not certain: before it begins, while the chat is open for writing, and until the interface has said again that all is hidden. A film ended with a typed command ends where the typing began.

| | With a controller | With mouse and keyboard |
|---|---|---|
| Names in our windows: yours, your cabal, group, friends, target | replaced | replaced, also in the game's own health display, mission tracker and menu bar |
| The game's chat, name tags, team, target display, short messages | hidden | hidden. The switch of the game's chat is noted before and put back, at the next start of the interface if the game crashed |
| A window of the game is open | its names can be seen: see [stage.md](stage.md#names) | nothing is filmed until it is closed |

**Not covered, in every way to play:** subtitles and messages in the middle of the screen, signs in the world, people nobody here knows (in the group finder), names you gave yourself to gear sets or pets, and what somebody standing near looks like. Panels that addons paint (Status, Notes) are in no picture. **The small interface has not been seen in the real game with this yet**, so look at each picture twice, above all at the top of the screen and at the mission tracker.

## How it films

Not from the screen. The addon copies the game's own picture on the graphics card, before the card, the pointer and other addons are drawn, and hands it over through a file in memory (`/dev/shm`, 50 MB, gone afterwards); `tools/shoot` gives it to `ffmpeg`, which uses the graphics card's encoder if there is one. So a notification or another window cannot be in a film, no recorder has to run, and the card can count while it films. The game's drawing thread never waits for any of this; if the computer cannot keep up, pictures are left out and the card says how many.

The pointer of the mouse is no part of the game's picture. For scenes with `pointer = 1` the addon hands over where it is, and `tools/shoot` draws a plain arrow there. What the game makes of the pointer over somebody is not seen.

For the seconds before a scene begins it films all the time while it waits, in pieces of a second, and throws the old ones away.

Needed: `ffmpeg` with libwebp, ImageMagick, python3. While no shoot is on, all of it costs nothing: no picture is copied, no card drawn, no button looked at.

`tools/scenes.txt` has the scenes, with what each word means at its top.

Parts: `tools/shoot` (order of the scenes, films, pictures), `addons/stage/film.h` (camera), `card.h` (card), `src/stage.h` (what is allowed; the mode `play`, in which the stage can open and press nothing), `ui/SwlPadStagePlay.as` (tells what goes on, and whether names are hidden), `ui/SwlPadSmallStage.as` (all of that in the small interface, and the pages the tool may open there), `ui/SwlPadNames.as` (the names). `test/shoot.sh` goes through a whole evening with a stand-in game; `stageplay` and `smallstage` are the scenes of the interface for it.
