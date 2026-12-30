# Showcase: one evening of filming

`tools/shoot` is a director for the pictures and films of the README. It goes through a list of scenes with you: a card in the game says what to do, menus are gone through by themselves, and you only play what has to be played. It is for developers and not part of a normal install. Not yet tried in the real game, only with a stand-in for it.

```
./install.sh stage        once, then start the game and switch it on: Main menu > Addons > Stage
tools/shoot check         is everything there? Makes two seconds of film to see
tools/shoot               begins, or goes on where it stopped. Now go to the game
tools/shoot best          only the ten best, about 13 minutes instead of 28
```

## In the game

A card at the top says which scene it is, what to do, how it stands (*Ready*, *Recording 6 of 15 s*, *Saved*) and which button comes next. It is in no picture and no film. It is only there while `tools/shoot` runs.

| Button | Typed | |
|---|---|---|
| Create + D-pad up | `/take`, `/done` | goes on: begin, done, next scene |
| Create + D-pad down | `/again` | once more; the one before is kept in the folder `old` |
| | `/skip` | another scene first |
| | `/scenes`, `/scenes 22`, `/scenes fight` | the list in the chat; go to one |
| | `/cut` | enough for today |

The two buttons belong to the director only while it runs; otherwise nothing is on them, or what you put there. Commands cannot be put on a slot of the hotbar, so the buttons are the way for whoever holds a controller. It rumbles once when it begins to film and twice when it is done, if the controller can.

**Scenes of the tool** (menus and windows) go by themselves, all that lie together after one confirmation. Hands off until the card rests at "Saved": any button, key or movement of the mouse ends the scene, and the card says so. These follow the rules of the [stage](stage.md): nothing is chosen, bought, sent, worn or used.

**Your scenes**: the tool presses nothing at all. Some begin by themselves, at the first moment of a fight, of a loot window, of a conversation, or when a mission is handed in, and have the seconds before that in them too. Say that you are ready, then take your time.

You can stop at any moment, with `/cut`, Ctrl+C or by leaving the game. What is taken stays taken, and the next `tools/shoot` goes on with the rest. If the tool is killed, the addon puts everything back after six seconds.

## Names

While a scene is taken, names are hidden as on the stage: replaced in our windows; chat, name tags, team and the game's own target display gone. No picture is taken in a moment in which that is not certain: before it begins, while the chat is open for writing, and until the UI has said again that all is hidden. A film ended with a typed command ends where the typing began. **What the game itself draws is not covered**, see [stage.md](stage.md#names): subtitles, messages in the middle of the screen, people nobody knows in the group finder. Somebody standing near is seen too, without a name. So look at everything first.

## Afterwards

```
tools/shoot sheet         one page with everything: ~/Videos/swl-showcase/sheet.png
tools/shoot look fight    a picture of every second of a film, to look for names
tools/shoot make          small moving pictures and pictures for the README, says how large they are
tools/shoot make fight 3-9 w800 0.2,0.4,0.6,0.6     from second 3 to 9, 800 wide, and only that part of the picture (x, y, width, height)
tools/shoot use fight loot                          puts them into docs/pictures, the README and the gallery
tools/shoot forget fight  take it again next time
```

Only `use` changes anything in the repository, only for scenes that are named, and nothing is committed. The README has places for them (`<!-- shoot:... -->`), which stay empty until there is a picture; [gallery.md](gallery.md) shows all scenes and says which are still missing. `tools/shoot page` writes both anew.

Films are 60 pictures a second in the game's own size, without sound, in `~/Videos/swl-showcase` (`SHOOT_OUT` changes that): a few MB a second. The small ones are WebP, as GitHub shows them in a README without a click: 640 or 800 wide, 15 pictures a second, 2.5 MB at most. Longer or finer ones are made coarser until they fit.

The panel in the launcher comes before the game, so its picture is taken by hand: `tools/shoot add launcher <file>`.

## The scenes

`tools/scenes.txt`, with what each word means at its top. `tools/shoot list` shows them with length and place. They stand in the order in which they are taken, so that nobody travels much: first a quiet corner of Kingsmouth by daylight for all windows, then the same corner to play in, then enemies, then people. Settings that help: tab targeting (Controller > Targets), quests handed in by themselves (Settings > Quests), our chat window on (without it names cannot be hidden).

## How it films

Not from the screen. The addon copies the game's own picture on the graphics card, before the card, the pointer and other addons are drawn, and hands it over through a file in memory (`/dev/shm`, 50 MB, gone afterwards); `tools/shoot` gives it to `ffmpeg`, which uses the graphics card's encoder if there is one. So a notification or another window cannot be in a film, no recorder has to run, and the card can count while it films. The game's drawing thread never waits for any of this; if the computer cannot keep up, pictures are left out and the card says how many.

For the seconds before a scene begins it films all the time while it waits, in pieces of a second, and throws the old ones away.

Needed: `ffmpeg` with libwebp, ImageMagick, python3. While no shoot is on, all of it costs nothing: no picture is copied, no card drawn, no button looked at.

Parts: `tools/shoot` (order of the scenes, films, pictures), `addons/stage/film.h` (camera), `card.h` (card), `src/stage.h` (what is allowed; the mode `play`, in which the stage can open and press nothing), `ui/SwlPadStagePlay.as` (tells what goes on, and whether names are hidden). `test/shoot.sh` goes through a whole evening with a stand-in game.
