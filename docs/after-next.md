# After pre.8

What is wished for the release after the next one. Nothing of this goes into pre.8.

## 1. Playing with the mouse as in The Secret World

Built, waits for its trial: [classic.md](classic.md).

- The user, 2026-12-31: "Secret World controls mode. In The Secret World the mouse worked much like in FFXIV and other standard MMOs. You could move the camera by dragging with the left button, and the right one [turned the character, both ran forward]. You don't need the game's Alt mode. Clicking on people or enemies would target them. I want that to be toggleable when we are using our hotbars fully, and be able to play like before, without the Alt mode locking the mouse. It lets people keep windows open while they are playing. It might need to disable the centre reticle the game uses for targeting now"
- A choice of its own under "How do you want to play?", only with our hotbars in place of the game's bar. What there is already: the pointer that is always there, clicks that do not attack and the view with the right button held (`src/mouse.h`, on trial), click and Tab targeting, the free camera

## 2. What the raid of 2026-12-31, 12:02, showed

The first whole recording: 14 minutes, "Steps to Niflheim" (7720), one fight of 8:40. 159 fps in it, 1 % low 67, longest frame 39 ms, 13 hitches from 25 ms on. The raid at 10:03 had 25 to 36 fps and up to 159 ms, but with about 40 figures instead of 25 and with 20 of the 24 processors busy with tests, now 2. So the two say what load and people cost, not what a change of ours has brought.

- **Clean-up of the memory of all Flash windows:** 28 to 32 ms at once, four times in the fight (t 208, 381, 481, 580 s) and once after it. The longest frames of the fight but one. Find out who makes the garbage and whether it can be cleaned in smaller pieces. *Since: small ones in a fight, mostly 10 to 20 ms; LIKELY the game's fight numbers make it, the trial for that is in trials.md*
- **The dressing room:** 197 ms to open and 85 ms to close. *Since: built anew; what is left at once is the game's own window below it, a part of that goes with `latesweep`*
- **Leaving and arriving:** 175 ms before the loading screen, 190 ms after it, most of the latter in scripts of the interface. *Ours are 15 to 20 ms of it; `latesweep` for a part of the rest*
- **Chat:** one step of 31 ms while at most 12 lines a second came. *Since: the large file is read in pieces*
- All scripts of the interface take 4 ms a step, of which ours are 1.4

What was found out about each: [performance.md](performance.md#the-hitches-that-are-left-2026-12-31-evening).

## 3. The dressing room, second pass

- The user, 2026-12-31: "Dressing room also could use some features, it seems lacking, and cleanup and a design pass, and the ability to zoom in and look at the character, so we can get an idea of how things look on the character, and performance stuff for sure"
- Measured the same day: 197 ms to open, 85 ms to close
- Built on 2026-12-31, not tried in the game: see lore.md. Times there: 197 ms to open and 85 ms to close, before
- To be looked at in the game: the heights of the parts of the body, which way the stick turns, walls behind you, whether the client makes you see-through from near, and that the camera is right again after closing

## Later: sprint by itself, and more of ours on the hotbar

Asked for by the user on 2026-12-31. For a release after this one, not started.

- **An addon that sprints by itself.** Out of a fight, once you have run for a moment, it switches on the sprint you have chosen (plain or a mount, as in our mounts window). Off by default.
  - It leaves the sprint alone: in a fight and shortly after, during a cast, a cutscene, a talk or a trade, where the game does not allow it, and after you have switched it off by hand, until you stop or press its slot again.
  - It asks the server once and waits for the answer. Refused: a pause that gets longer each time, never a stream of requests.
  - `ui/SwlPadPets.as` has what is needed: `running()`, the chosen mount, `PetsSprints_Allowed`, and `SummonMountFromTag()`, which switches both on and off, so the state has to be known before.
- **Slots for the hotbars,** cross hotbar and ours for mouse and keyboard, beside "Mark this moment" and the others:
  - Sprint by itself: on / off
  - Follow: on / off
  - Follow my target: takes the target and starts; the target has to be a player near you. The follow addon keeps its limits: it only walks, and any movement, a fight or a window ends it.
- **A slot that is on looks it,** with a lit edge, so that you see in a fight what is running.
- **Each of them rests for a moment after a press** (as `Pause` in `src/mapper.h` does for our other commands), drawn as a cooldown. "Off" always works at once, only "on" waits.
- Open: does sprinting by itself also start after a zone change or getting up again, or only after the first run by hand?

## Later: several pictures of one mission

- Seen in the mission "The ABCs of Monsters" (as the player named it): what you use there has several pictures, and our window can only close, not go on to the next or back.
- The client's media window (`GUI/MediaPlayer`) knows no next and no previous: it is given one picture each time it opens. So paging has to be ours (`SwlPadMedia`, screen 28).
- To find out first: whether the client names all pictures of the mission (the journal's "show image", which our mission page uses already), or gives out another one each time the thing is used.
- Wanted: L1 / R1 and left / right on the D-pad for back and on, "2 of 5" beside the title, the buttons shown only if there is more than one.

## Later: hints that still name a key of the keyboard

- Seen on 2026-12-31: "Press O to open the Emote Window, and click "Spit" to spit into the pool!" stands there unchanged, only Circle "close" is ours.
- Wanted: our button instead of the key (Options + D-pad left opens the emotes, see controls.md) and "choose" instead of "click". Better still, one button in the hint itself that opens the emotes.
- Find out why this one was missed, and go through all hints of the game that name a key or a click, not only this one. The game may put in the key itself from the player's settings, so a changed key has to be recognised too.

## When the game's servers are back: a README for every kind of player

**Prepared on 2026-12-31:** the README is rewritten and the details moved to `docs/`; the director has scenes for mouse and keyboard. What is left is the evening itself, by [showcase.md](showcase.md), and then the pictures in the README. The new scenes have only run with a stand-in for the game.

Asked for on 2026-12-31, after feedback from a reader: too much detail, and it looks like a mod for controllers only. Most players will
probably use mouse and keyboard, and for them the speed, the looks and the addons are the main thing.

- **New order at the top:** faster and smoother first, then the addons (Perf, Looks and the others), then the ways to play, with the
  controller as one of them: the game's own controls, our hotbars with mouse and keyboard, the mouse as in The Secret World, a controller.
- **Stays:** the numbers for speed and the pictures we have.
- **Moves to files in `docs/`,** with one link each: what the install line does, test versions, installing by hand, when it asks GitHub,
  building it yourself, most of the table of problems. In the README stay the install line, how to take it out, and the first steps.
- **New pictures and clips without a controller,** taken in the game: the addons window with Perf and Looks, the question "How do you want
  to play?", our hotbars and the page for their keys, the extra hotbars beside the game's own bar, moving things on the screen with the
  mouse, the launcher panel. No names of characters, no chat.
- **The stage and the director** ([showcase.md](showcase.md)) knew only scenes for the controller. Done: eleven for the other ways to play.
- **Every clip says which way to play it shows,** so that nobody takes the cross hotbar for the only one.
