# Cutscenes: how they work, and why they look wrong

Two studies of 2026-12-31, and the developer's addon `scenes` that came out of them, from the client's machine code (base 0x400000) and the installed data. **Nothing here has been run in the game.** PROVEN: read in the code or counted in the data. LIKELY: fits everything read, not seen. OPEN: only the game can tell.

## In short

- A cutscene is one data file that the client plays by itself. The server only says which one. PROVEN
- It is staged at fixed places of its own zone, in the real world around you. PROVEN from the data
- 565 scenes can be listed; 509 get a readable label. The zone is known for about 200 of them only
- The best suspect for people in a stiff pose, missing clothes or late textures: the client waits **2 seconds in all** for a scene's files, then starts without them. The makers' own setup waited 30
- Built, and **never run in the game yet**: the addon `scenes` with a recorder and a longer wait, each off by default. See [the addon](#the-addon-scenes)
- Playing a scene again was looked into and is [left out](#playing-a-scene-again-left-out)

## What a cutscene is

An "effect package", resource type 1000622: a timeline in XML with small Lua scripts. Of 12,803 packages, 565 contain the entry `cinematicstate`, which makes one a cutscene. PROVEN by count.

| | |
|---|---|
| Length | 4.7 to 279 s, half of them under 87 s, 13.4 hours in all |
| Camera | 519 have camera paths, at fixed places in the world |
| Actors | 489 create their own, which exist only in your client; 149 also make a copy of you |
| Your character | 479 move it, 477 of them by a jump |
| Sound | usually one long recording for the whole scene |
| Black at the start or end | 552 use the camera's fade |

So nearly all are played in the real world around you, not on a separate stage. Films (13 video files) are something else and are not meant here.

### Start, course and end

| | Where | What |
|---|---|---|
| Order from the server | `EffectPackageIIR`, 0x65DA50 | number of the package and whom it is for |
| Scene begins | 0x6E4E80, 0x663430 | ends a scene that is still running, hides other characters, changes the interface, sets "a scene runs" (0x270CC60) |
| Escape | | ends it early, if skipping is allowed |
| Scene ends | 0x6E4F50, 0x663CA0 | camera, characters and interface back |

All PROVEN in code. What the interface does meanwhile is in [client/loading.md](client/loading.md).

There is no loading screen in this path. The client loads the files a scene names, at its start.

## The list

Packages have no names of their own. A list can be made on the player's computer from the installed data; nothing of it belongs in this repository.

| Label from | Scenes |
|---|---|
| the title shown in the scene, often with zone and kind of mission | 208 |
| the first line spoken, with the speaker | 159 |
| names of its animations and sounds | 142 |
| nothing useful, only the number | 56 |

Six are tests or unfinished. For scenes without a title the zone is not in the package. The recorder below learns it whenever a scene plays.

## Playing a scene again: left out

It was looked into, for seeing a fault twice and comparing before and after a repair. It is not built and not planned. The client tells the server when a scene begins and ends, and a scene moves your real character. A replay that the server had not asked for would have to hold back messages to the server and put the character back afterwards, and a mistake in either would be seen by the server. The game itself offers players no replay.

So faults are found by recording the scenes that you meet anyway.

## Why scenes look wrong

None of these causes has been matched to a fault seen in the game yet.

### The wait for files

- At the start the client collects the files needed in the first 10 s (`EffectPackage_BlockingPreloadPeriod`) and holds the scene until they are there, but for 2.0 s at most (`EffectPackage_PreloadTimeout`, 0x3589EA0). Then it starts with what it has. PROVEN (0x6A7CE0, 0x6A8970)
- 501 scenes also ask for a hold in their own script, 56 of them twice. All holds of a scene **share the same 2 seconds**: once they are used up, none waits any more. PROVEN
- What is needed after the first 10 s is only fetched in the background. PROVEN
- In the makers' setup (`IsDeveloperUniverse`) both numbers are 15 times as large. PROVEN (0x6A57C0). They would rarely have seen what players see. LIKELY
- 89 of the 387 scenes that name objects of their own use at least one whose files are not on the disk of the installation looked at. They have to be downloaded within those 2 s. PROVEN by count

### After the wait: 5 frames

When a hold ends, the scene waits 5 more frames (0x6A9229), apparently for things to settle. That is 167 ms at 30 fps, but 42 ms at 120. The count is PROVEN; that it is too short at 120 fps is LIKELY. Otherwise the scene runs by time, not by frames.

### Faults, causes, repairs

"Ours" means: could a switch of Perf add to it?

| Fault | Cause | How to notice it | Possible repair | Ours? |
|---|---|---|---|---|
| Stiff pose, animation late | files not there after 2 s; or 5 frames too short. LIKELY | the wait ran out; number of files missing | longer wait; 5 frames become a time | hardly: ours concern textures. A busy processor could delay it |
| Clothes, hair, faces pop in | the same. LIKELY | the same, and pictures of the first second | the same | their textures: `spread`, `unpack` |
| Textures late or blurred | the same, and downloads; only 133 scenes announce the next camera (`addlodcamera`). LIKELY | pictures just after each cut | longer wait; fetch a scene's files earlier; announce cameras | `spread`, `unpack`, `outside`, `lumps` |
| Flash or missing things for a frame at a cut | the new view is shown before the visible things are worked out. LIKELY | three pictures around each cut | hold the old picture for a frame or two | `latent` most of all, since it answers a frame later; `lumps` |
| Actor in the wrong place for a moment | actors are created at one spot and moved afterwards; a delay between shows. LIKELY | place of the actors in the first frames | hide them until placed | no |
| Lips and sound out of step | the sound runs on when the picture stalls. Speech is mostly part of the body's animation (471 entries without separate lip movement, 117 with). LIKELY | time of the scene against real time | shorter hitches; move the scene's clock up | any switch only if it causes hitches |
| No movement of the face at all | nothing may be there to play. OPEN | does it happen every time? | probably none | no |
| Wrong camera, camera in a wall | the path is fixed, but your size or the zone's state differs. OPEN | every time, same second | one scene at a time | no |
| Players or objects in the picture | others are hidden at the start; who arrives later may not be. OPEN | who is there, and since when | hide late arrivals, too | `arrive`: people come later |
| Lights and shadows pop | steps of detail change at the cut. OPEN | pictures around the cut | keep the finest step in scenes | `shade`, `lumps`, `instance` |

**Ours or the game's?** These faults were there before our mod, so the game has its own. That does not clear our switches. `keepscene` only concerns windows of the interface. For the others only a comparison decides: the same scene, each time after a restart of the game, with all switches off and with them on.

### By kind of fault: can it be repaired?

| What you see | Most likely from | Repair |
|---|---|---|
| Missing models, clothes or hair | the 2 seconds ran out. A file that failed counts as loaded, so the client never says so (0x6A72E0). That it goes on without is PROVEN, that this is what you see LIKELY | yes, by the longer wait, if the recorder says `ranout=1`. Not if the file is not there at all (`failed`) |
| A face without movement | its animation late: LIKELY in the first seconds. Later: nothing there to play. OPEN | the first yes, the second no |
| People in a stiff pose | animation late, or 5 frames too short at high fps. LIKELY | yes, by the longer wait |
| People in the wrong place, floating or sunk in | made at one spot and moved later: LIKELY for a moment at a cut. For the whole scene: written like that, or another size of body. OPEN | for a moment: hide until moved, not built. For good: only scene by scene |
| You in the wrong place | the scene puts you there by a jump, whatever your size. PROVEN that it is fixed | scene by scene |
| Wrong camera | the path is fixed in the world. PROVEN. If the picture is wrong all the same, the door or person it was made for differs. OPEN | scene by scene |
| Lips and sound apart | the scene follows the clock of the game, the sound runs by itself. LIKELY after a long frame | fewer long frames; moving the clock was not built |
| Text too early, too late, missing | lines and their sound are entries with a fixed time. PROVEN. Late only with the whole scene. LIKELY | with the lips |
| Blurred pictures after a cut | ordered only when they are seen: what is needed after the first 10 s holds nothing up. PROVEN | partly: order them earlier. Not built, the recorder must first say how late they are |

**Loading everything before the scene begins** was looked at and not built. The client already orders all files of a scene at its start and only does not wait for the later ones. What is late after a cut are mostly files that the package does not name (the pictures of a model), and nobody knows those before the model is there.

## The addon `scenes`

`addons/scenes`, for developers: never in a release (`release/package.sh` leaves it out, `release/check.py` refuses it), installed only with `./install.sh scenes`, off by default, and each of its two parts is off by default, too. If one place in the client is not as expected, it touches nothing. Nothing of it has run in the game.

| File | |
|---|---|
| `rules.h` | what is decided, without the client: late files, the longer wait |
| `site.h` | the places in the client |
| `addon.cpp` | the recorder and its lines in the log |

### The recorder (`Record`)

Lines in `swlpad.log`, only numbers:

| Line | |
|---|---|
| `scene <n> begin zone= group= longer=` | longer: the longer wait is on |
| `scene <n> end length= frames= slow= worst= waited= ranout= late= never= asked= inscene= slowfiles= failed=` | slow: frames over 25 ms, worst in ms. waited: seconds held for files. **ranout=1: it went on without some.** late, never: how many of those came later or not at all. asked: files ordered around the scene, inscene: after its begin, slowfiles: of these, 50 ms or more |
| `scene <n> late <kind> <number> after=` | missing when the scene went on, and there so many seconds later |
| `scene <n> never <kind> <number>` | missing, and not there when it ended |
| `scene <n> asked <kind> <number> type= at= took= failed=` | ordered while it ran: when, and how long it took. took=-1: not there at the end. The slowest 40 |
| `scene <n> frame at= ms=` | the first 24 long frames |

Kinds: mesh, skeleton, animation, texture, model, effect, package, picture; anything else is `file` with its type. Clothes have no kind of their own: they are models, meshes and textures. Whether a coarse version of a late texture was seen meanwhile is OPEN.

It only reads, and sends nothing. Cost: hooks on the scene itself and on ordered files, and one call in each round. Files are only counted while it is on.

### The longer wait (`Longer`, `Most`)

Once for each run of a scene the seconds it may still wait go up from 2 to `Most` (8). The client ends the wait by itself as soon as all is there, so a scene whose files are ready begins as before. The 5 frames afterwards last at least 160 ms, about as long as at 30 fps; at 30 fps and below it is not one frame more than the game's own. Only the client's own numbers for this one scene change; nothing is sent, and no code of the wait is touched.

Not in a group or a raid, and not in a fight: there the message that the scene is over would come later, and others might wait for it. A scene that begins on arrival in a zone has a limit of its own of 5 s (`FlowControl_CinematicTimeout`, 0x428AB0); it waits for the scene to begin, and the hold comes after that. LIKELY without effect on each other.

The very first hold, before the scene has begun, is not seen and not made longer. It concerns few: 514 of 517 calls for a hold come after the beginning. PROVEN by count.

## Steps

| | Step | |
|---|---|---|
| 1 | Recorder | built, never run in the game |
| 2 | Pictures at the start and around camera cuts, with the code of `stage` | open |
| 3 | Longer wait | built, never run in the game |
| 4 | The list, made on the player's computer: label, zone, length | open |
| 5 | Repairs, by what 1 to 3 show | open |

`test/scenes_test.cpp` checks the rules, `test/scenes.sh` the places in the installed client and the recorder from a scene to its lines in the log, without the game.

## Tests that need the user

**Install first:** `./build.sh && ./install.sh scenes`, then Addons, Scenes: on, and "Write down what came too late in a cutscene".

**A. Recorder (step 1).** Play as usual with it on. After a scene that looked wrong, note the time and in a few words what was wrong. Good: the log has the scene, and "the wait ran out" goes together with the faults, or does not.

**B. Longer wait (step 3).** A scene that can be seen twice, or two characters at the same mission. Restart the game before each, once with the switch off and once on. Good: fewer things missing at the start. Bad: a long black screen, or sound that begins before the picture.

## Not proven

- That the faults seen in the game come from the 2 seconds
- That the count of waiting files includes the clothes of actors
- What becomes of the sound after a very long frame. There is a limit of 0.5 s (`EffectManager_DeltatimeCap`), but we did not find where it is used
- The zones of the scenes without a title
