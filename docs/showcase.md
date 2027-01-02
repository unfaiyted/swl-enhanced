# Showcase: taking the pictures

`tools/shoot` is a director for the pictures and films of the README. It goes through a list of scenes with you: a card in the game says what to do, windows are gone through by themselves, and you only play what has to be played. It is for developers and not part of a normal install.

**In short, for one evening:**

1. Once: `./install.sh stage`, restart the game, switch on Addons > Stage, and run `tools/shoot check`
2. Play with a controller (`/padmode controller`), log out to the list of characters, then type `tools/shoot best` in a terminal and go to the game. From here on everything is on the card
3. F8 or Create + D-pad up: go on. Shift+F8 or Create + D-pad down: once more. `/skip`: another scene first. `/cut`: enough for today; the rest is taken another day
4. Afterwards `tools/shoot verify` and `tools/shoot sheet`, and look at every picture twice: no name of a character of yours or of others, no cabal, no chat
5. Everything lies in `~/Videos/swl-showcase`. Nothing goes into the repository or anywhere else before you say so: [Afterwards](#afterwards)

The list has 44 scenes. They last **4 and a half minutes** at most when added up, the 18 best of them less than 3. That is the length of the scenes alone, without the ways between them and second tries.

## Before you begin

On the computer, once:

1. Install a version that has these scenes, core, interface and addon together: `./install.sh stage`. **Restart the game once.**
2. In the game switch the addon on: Addons > Stage.
3. `tools/shoot check` says whether all that filming needs is there.

In the game:

| What | For which scenes | Needed? |
|---|---|---|
| A character that can walk about in Kingsmouth and win against three weak enemies there. The level does not matter | `fight`, `targets`, `loot`, `hotbars-fight` | yes |
| Daylight, and a corner where nobody stands and nothing attacks | everything the tool does | yes |
| Nothing open of the game's own windows, nothing half written in the chat | all | yes |
| With the controller: our chat window on. Without it names cannot be hidden there | all with a controller | yes |
| Your abilities on our hotbars (`/padmode hotbar`), and a mount, a pet and an emote on an extra hotbar (`/padmode extra`, then `/pad` > Hotbars). The card cannot wait for that: do it the day before | `spot-extra`, `spot-hotbars`, `hotbars-window`, `hotbars-fight` | looks better |
| A few things in the bags | `bags`, `menus` | looks better |
| Somebody with a mission that you can take | `talk` | for that one |
| An ability that is placed on the ground | `ground` | or skip it |

**Write down where the mission tracker stands** if you have moved it: `move-hand` moves it, and Undo puts it back.

Then, in a terminal: `tools/shoot` for everything, `tools/shoot best` for the best only, `tools/shoot mouse` for the parts 1 to 3, `tools/shoot controller` for part 4. Go to the game. From here on everything is on the card.

## What you press

A card at the top says which scene it is, what to do, how it stands (*Ready*, *First change how you play*, *Recording 6 of 15 s*, *Saved*) and which button comes next. It is in no picture and no film.

| Mouse and keyboard | Controller | Typed | |
|---|---|---|---|
| F8 | Create + D-pad up | `/take`, `/done` | goes on: begin, done, next scene |
| Shift+F8 | Create + D-pad down | `/again` | once more; the one before is kept in the folder `old` |
| | | `/skip` | another scene first |
| | | `/scenes`, `/scenes 31`, `/scenes fight` | the list in the chat; go to one, also to one that is taken |
| | | `/cut` | enough for today |

F8 has no use in the game. If you put it on a hotbar yourself, use the commands. The keys belong to the director only while it runs; the controller rumbles once when it begins to film and twice when it is done, if it can.

- **"Tool"** in the lists below: it goes by itself. Hands off until the card rests at "Saved". Scenes of this kind that lie together follow each other after one confirmation. Any button, key or movement of the mouse ends the scene, and the card says so. Nothing is chosen, bought, sent, worn, moved or used
- **"You"**: you play, the tool presses nothing. Some begin by themselves, at the first moment of a fight, of loot, of a conversation or of a report, and have the seconds before that in them too. Say that you are ready, then take your time
- **Changing how you play is always yours.** The card names the command and waits. The tool never changes a setting, so nothing is left wrong if you stop in the middle. At the end, or when you stop, it says how to get back to the way you began with

## The plan

`tools/shoot list` shows all scenes with their place and length; they stand in [tools/scenes.txt](../tools/scenes.txt) in the order of a tour. \* is one of the best.

| | Where | Scenes | Who |
|---|---|---|---|
| A | the launcher, before the game | `launcher` * | by hand, see below |
| B | the list of characters | `characters` *: the names of your characters are replaced by invented ones, and your Aurum is hidden, as long as the card is there | tool |
| C | into the world | `enter` *: **your press** lets the tool press the game's "Play" once, with the character that is chosen, or with the one whose place in the list (1 to 9) stands in the file `character` in the folder of the pictures. Then the loading picture is taken. It never creates, deletes, renames or buys | tool, after your press |
| D | `/padmode game` | `question` *, `sizes`: what is asked at the first start. Only shown: no answer is given | tool |
| E | one nice place, four times | `spot-own` *, `spot-extra` *, `spot-hotbars` *, `spot-controller` *. Do not turn or move between them, only type what the card says | tool |
| F | `/padmode controller` | `menus` * to `groupfinder`: windows, one after the other | tool |
| I | `/padmode controller`, near enemies | `pages`, `dodge`, `targets`, `fight` *, `ground`, `loot` *, `talk` * | you |
| F, H | `/padmode game` | `settings-mouse`, `addons-mouse` *, `helpers`, `move-parts` by the tool, `move-hand` by you: drag the mission tracker, turn the wheel over it, press Undo until it is back | both |
| I | `/padmode hotbar` | `hotbars-window` *, `hotbars-fight` * | both |
| | a Steam Deck | `deck-hotbars`, `deck-menu`, `deck-sizes` | by hand |

There is no film that compares speed: what was measured stands in [performance.md](performance.md).

### By hand: the launcher, and a Steam Deck

The launcher is another program and there before the game, so the director cannot film it.

1. Start the game from Steam and wait until our panel stands in the launcher.
2. Take a picture of that window only, with the tool of your desktop (Linux: often the key Print; Windows: Alt+Print, then paste it into Paint and save it).
3. Look at it: no name, no address, nothing of an account. Cut off what does not belong to it.
4. `tools/shoot add launcher <file>`

On a Deck the same with Steam's own screenshots (Steam button and R1), then `tools/shoot add deck-menu <file>`. The director itself has not been tried there: it needs `python3`, `ffmpeg` and ImageMagick, and the Deck's system comes without the last one and cannot be written to.

## Afterwards

```
tools/shoot verify        finds what has gone wrong: black, empty, too short, standing still, another size, a step left out
tools/shoot sheet         one page with everything: ~/Videos/swl-showcase/sheet.png
tools/shoot look fight    a picture of every second of a film, to look for names
tools/shoot make          small moving pictures and pictures for the README, says how large they are
tools/shoot make fight 3-9 w800 0.2,0.4,0.6,0.6     from second 3 to 9, 800 wide, and only that part of the picture (x, y, width, height)
tools/shoot use fight loot                          puts them into docs/pictures, the README and the gallery
tools/shoot forget fight  take it again next time
```

Only `use` changes anything in the repository, only for scenes that are named, and nothing is committed. [gallery.md](gallery.md) shows all scenes and says which are still missing. For a release `tools/shoot page ready` leaves the missing ones out, as `release/pages.py` refuses a page that points to nothing. `tools/shoot page` writes both anew. The one of 0.1.0-pre.13 was put in order by hand, with chosen pictures only: look at it before you let `page` write over it.

Films are 60 pictures a second in the game's own size, without sound, in `~/Videos/swl-showcase` (`SHOOT_OUT` changes that): a few MB a second. The small ones are WebP, as GitHub shows them in a README without a click: 640 or 800 wide, 15 pictures a second, 2.5 MB at most. Longer or finer ones are made coarser until they fit.

## Where each picture goes in the README

[readme-plan.md](readme-plan.md) says what stands where. The README names its pictures itself; `tools/shoot use` only renews the files, and [gallery.md](gallery.md) is written anew. Then look at all of it on one page, before anything is committed:

```
tools/review        writes build/review/review.html: every picture as it will be published, beside the one it replaces, and the README below
```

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
