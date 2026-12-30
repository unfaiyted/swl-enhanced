# Work that is done again in every frame

Study of 2026-12-29. Question: what does the client work out anew in every frame although the answer could be kept, or worked out less often?

Basis: 170 seconds of samples of both main threads (310,784 of the drawing thread, about 22,000 frames, 122 fps on average) and the machine code. Nothing was built and nothing was tried in the game. All gains are estimates. Addresses are for base 0x400000. Costs are ms a frame, with everything called from there, and include waiting for memory. The samples are older than most switches; the table under "To measure" says what to look at again.

PROVEN: read in the code or counted in the samples. LIKELY: fits everything seen, one step not read. OPEN: not known.

**In short: the client already keeps more than expected.** The sun's shadow, the still part of lamp shadows and the poses of figures while drawing are kept. Four things are left. The largest is not drawing at all: the drawing thread asks thousands of groups in every frame whether they have news, and nearly all say no.

## Findings, by gain for the risk

The drawing thread takes 6.8 ms a frame in these samples. It limits the fps, so its share is the possible gain in mean fps.

| | What | Where | Cost | Estimated gain | Seen? | Risk | Work |
|---|---|---|---|---|---|---|---|
| A | All groups are asked for news in every frame | 0xDA5170 | 0.79 | up to 0.7 ms, 10%; perhaps much less, see below | no | middle | 1 day to watch, 2 to 3 to build |
| C | Skeletons inside effects are posed in every frame | 0xDEE651 | 0.33 | 0.12 to 0.17 ms, about 2%, only above 100 fps | LOOK in theory | low | hours |
| D | Waiting for the graphics card's answer about water | 0xD57820 | 0.05 on average, up to 0.18 near water | 2 to 3% near water, else nothing | LOOK: mirror one frame late | low | hours |
| B | The UI is drawn anew although it changes at most 60 times a second | 0xB09E93 | 0.44 | about 0.2 ms, 3% at 130 fps, nothing at 60 | rounding of colours | middle to high | days |

All four are the client's own work and help under Windows as well. How large they are there was not measured. D and B may differ most, as they depend on the driver.

A and D also help when the fps are low. B and C do nothing there: they only take away what is done more than 60 times a second.

## A. Groups should tell, not be asked

**What happens (PROVEN).** The client keeps what it can draw in groups of equal things, in a sorted tree (end 0x2708504, first 0x2708508, count 0x2708514). 0xDA5170, called only at 0xC5FA57, walks the whole tree in every frame, under the locks 0x270852C and 0x2708358. It asks each group three things:

| Question | If yes |
|---|---|
| `[g+0xC]` is 0: the group is empty | 0xDA4F60, free it, take it out of the tree |
| `[g+0x55]`: the bounds are out of date | 0xDA55E0 works them out |
| `[g+0x56]`: a lamp's shadow is out of date | 0xE18130, then clear the mark |

0.784 of the 0.789 ms is its own time. It stands at the loads: 0xDA5203 (19,956 samples), 0xDA52A8 (6,833), 0xDA531A (4,969), 0xDA5311 (2,160). The work it finds, 0xDA55E0, takes 0.006 ms. The cost is there in all parts of the recording: 0.76 ms in the fastest ten seconds, 1.03 in the slowest.

**Why this is not `ahead` again.** `ahead` fetches the memory earlier but still asks everyone. As soon as one group says yes, the client walks as well. It measured "not clear" (-1.6 to +3.2%). A likely reason: news come in many frames. 0xDA55E0 was hit in 243 frames, but it is short; if one call takes 5 millionths of a second, 0.006 ms a frame is about one call in *every* frame (LIKELY). Then `ahead` saves nothing, and a list of news still saves nearly all.

**How to know surely.** The marks are written at few places. All were searched for in the whole code (PROVEN for direct writes; a write through a copied block of memory would not be found):

| Place | Group in | What |
|---|---|---|
| 0xDA3CB2 | ebx | +0x55 = 1, a thing moved or changed size |
| 0xDA4019 | esi | +0x55 = 1, a thing's kind changed |
| 0xDA4E5D | esi | +0x55 = 1, a thing left the group |
| 0xDA36D4, 0xDA3F31 | esi | +0x56 = 1 |
| 0xDA4F42 | esi | new group: `mov WORD [esi+0x54],0x100`, so +0x55 = 1 |
| 0xDA4E46 | esi | `dec [esi+0xC]`; if it is 0 now, the jump at 0xDA4E4F sets no mark: the group is empty |

**Repair.** At these places also put the group in a list of ours. At 0xC5FA57 go through that list only, with the client's own functions. If a group became empty, let the client do its whole walk in that frame; that removes the hard part, taking nodes out of the tree. Keep the client's own walk in one frame of 64 as a net.

**If it is wrong.** A missed mark: a group keeps old bounds until the net catches it, half a second at most, and things in it may be missing at the edge of the picture. This may touch figures, so no miss is acceptable. A group freed while still in our list would be a crash. The list must therefore be emptied by the client's own walk, under lock 0x2708358, and one group must stand in it once only.

**Tried to refute.**
- The walk may warm the memory for later steps. Then part of the wait only moves. OPEN, and the main reason for "up to".
- If groups become empty in most frames, the client walks anyway and nothing is gained. OPEN.
- The marks are set by other threads too. They are set under the lock 0x2708358, but the count is lowered just before the lock is taken at 0xDA4E51. Whether an outer lock covers it must be read before building.

**First step: only watch.** Hook the six places, count, change nothing. Before each walk of the client compare our list with the marks in the tree. Needed: frames with news, frames with an empty group, misses. Build only if misses are 0 over several zone changes and empty groups are in fewer than a quarter of the frames.

**Test outside the game:** a tree with random marks from two threads; the list and the full walk must find the same.

## C. Skeletons inside effects at 60 a second

**What happens (PROVEN).** 0xDEE070 runs once a frame for each model in an effect. At 0xDEE651 it does `mov byte [eax+0x50],0`: the pose of this skeleton is out of date. Then 0xCDCEB0 asks this byte at 0xCDCF0F and poses with 0xD04CB0. All others that pose ask the same byte (0xCE0C63, 0xCE1939, 0xD04CBD). 0xD04CB0 costs 0.33 ms a frame on this way, in all parts of the recording between 0.31 and 0.42. The byte is set to 1 at 0xD04D32.

**Repair.** Leave the byte alone in some frames, so that each skeleton is posed at least 60 times a second. At 120 fps that is every second frame. Below 100 fps nothing changes. Spread the skeletons over the frames by their address.

**Why this may be looked at again.** A lower rate for effects was dropped earlier, as it could delay ground markings. This does not touch that: place, size, colour, time, start and end of every effect stay exact in every frame. Only the bend of a skeleton inside a model is at most one frame old, about 8 ms. No list of "important" effects is needed.

**If it is wrong.**
- The first pose must never be left out. The constructor seems to write 0 at 0xD045E9 (LIKELY), and a byte that is 0 is posed by the client itself. We only leave out the clearing, so the first pose comes.
- If the byte is 1 from long ago because the effect was out of sight, the first picture could show an old pose. So clear it always if this skeleton was not seen in the last frame.
- If a marking on the ground is a model whose *skeleton* makes it grow, the growth is one frame late at most. It is never missing. If even that is unwanted, C falls.
- Poses must not contain the place in the world. 0xD04CB0 is given no such matrix (LIKELY).

**Gain.** Half of 0.33 ms at 120 fps. `math` made the same function faster, so perhaps only 0.12 is left. Too small for `/perf ab` in one run; use samples of 0xD04CB0 with and without.

**Test outside the game:** run 0xD04CB0 on made-up skeletons as in the study of [arithmetic](math.md); check that a kept pose equals the last one exactly.

## D. The question about water

**What happens (PROVEN).** The client asks the card whether any water was visible: Begin at 0xD57522, End at 0xD57540, "asked" in `[q+0x12C]` at 0xD5754D. Later in the same frame 0xD24F7D calls 0xD57820, which asks for the answer again and again until it is there or time is up. The answer is kept in `[q+0x12D]`. It happens in 9% of the frames, near water, and costs up to 0.18 ms a frame there. `latent` does not cover this place.

**Repair.** At 0xD24F7D give back `[q+0x12D]` at once. Fetch the answer of the last frame shortly before the new Begin, where it has long been there.

**If it is wrong.** Water that has just come into view has no mirror for one or two frames. After a zone change or a jump of the camera the old answer is wrong for one frame; after a new `q` the answer must count as "visible". LOOK. No warnings are involved.

**Tried to refute.** The card is only 12 to 27% busy, so the wait is for the pipeline, not for work. Perhaps the wait hands work to the driver that is then done elsewhere: the gain may be smaller than the wait. OPEN.

## B. Keep the picture of the UI

**What happens (PROVEN).** 0xB09E93 calls 0xB16A40 in every frame. It fetches the newest state of each movie (0x125B520, 0.11 ms) and draws it (0x12B9040, 0.44 ms). The movies themselves move at most 60 times a second, so at 130 fps at least 54% of the frames draw exactly the same.

**How to know surely.** The client has the question itself: 0x125AF10 finds whether a state holds changes. It must be asked for the state that is about to be shown (`[ctx+0x60]`), before 0x125B520 takes it. "There is a new state" alone is not enough, as the client also hands over states without changes.

**Repair.** Draw the UI into a clear picture of our own when something changed, else reuse it, and lay it over the game's picture with one draw. 0xB16A40 must still run in every frame, as the main thread waits for its mark `[mgr+0x80]`; only the drawing is left out. The usual blending (0x14A78F0) writes the alpha needed for this, so the result is equal up to rounding.

**If it is wrong.** The UI shows something old, in the worst case a cast bar or a warning. Changes that come without a new state are icons that finish loading and figures drawn into windows. So: draw anew at least every fourth frame, and always if such a picture is shown.

**Weak points.** Five ways of blending (multiply, lighten, darken, add, subtract) need the game's picture below and cannot be kept. Whether the client's own UI uses them all the time is OPEN; one permanent use would end this finding. The extra draw over the whole screen costs a little of the gain. It is the most work for a gain that is only there at high fps, so it comes last.

## The six candidates

| Candidate | Answer |
|---|---|
| 1. Shadows | Mostly done by the client. **Sun** (0xD765A0, 0.17 ms): the shadow is kept in tiles, 0xD76960 draws at most one a frame, and none in 87% of the frames. **Lamps** (0xE18220, 0.12 ms): the still part is kept, figures are drawn anew each frame; `shade` takes away the unseen ones |
| 2. Movement of figures | Not on the drawing thread: figures come there posed. On the main thread 0.26 ms, which limits only about 8% of the frames; the unseen ones are in [mainthread](mainthread.md). New: skeletons in effects, C |
| 3. Particles | 1.5 ms, the largest block. A lower rate for whole effects stays dropped: nothing in the data tells a warning from decoration surely. C is the part that needs no such decision |
| 4. Water, sky, light, post-processing | Little processor time: post-processing 0.05, light 0.11, sky 0.03. New: the wait in D |
| 5. Resting camera | A holds with any camera. Lists of what is visible: see below |
| 6. Main thread | UI scripts already stop at 60 a second. The rest is in the studies of the main thread and the UI; nothing new with a gain in fps |

## Small or doubtful

| What | Why not now |
|---|---|
| Choice of the sun's tiles (0xD72E00) and its index picture (0xD73830, 0xD74A60) are redone each frame, 0.1 ms together | Could be kept only while the camera rests completely. LIKELY, under 1.5% |
| Lamp shadows: 0xE185E8 clears one common picture of 1024 x 1024 each frame. "Lamps in turns" is not possible, as all share it; keeping the whole every second frame would be, if lamps and places are the same | After `shade` perhaps 0.03 ms is left, and shadows of people would lag |
| Detail step of all fixed things, 0xD99160, 0.28 ms: a quarter of them each frame | `distances` has taken a part. New things must still be done at once, or they appear late. Worth a look only if a new recording still shows over 0.15 ms |
| Take over the list of visible things while the camera rests (about 1.2 ms) | Things move while the camera rests: an enemy could appear a frame late, and things may have been deleted. Would help only when standing still |

## Looked at and dropped

- Colours of models in effects (0xCD9B30, 0.10 ms) mark every part as changed even if the colour is the same: `keepblocks` went after what follows from it and showed no gain.
- Distant cascades of the sun every second frame: there are no cascades, the tiles are kept.
- Half rate for post-processing, sky or light: too little processor time, and it would be seen.
- Half rate for clothes and hair: no block of its own stood out in the samples. Their code was not searched for, so this is not proven.
- Fewer questions about what the mouse points at: already in the other studies.

## Switches that touch this

| Switch | Left over |
|---|---|
| `shade` | takes most of what could be won at lamp shadows |
| `latent` | does not cover 0xD57820 (D) |
| `ahead` | same place as A; must be off when A is on |
| `asked`, `onceonly`, `twice`, `keepblocks` | work inside one frame; nothing here overlaps |
| `math`, `distances` | make C and the detail steps cheaper, so the gain there is smaller than the old samples say |

## To measure

In a new recording with the usual switches on, compare these with the numbers above:

| Address | Old ms a frame | For |
|---|---|---|
| 0xDA5170, 0xDA55E0 | 0.79, 0.006 | A |
| 0xCDCEB0, 0xD04CB0 | 0.47, 0.41 | C |
| 0xD57820 | 0.05; stand at water | D |
| 0x12B9040, 0x125B520 | 0.44, 0.11 | B |
| 0xD99160, 0xE18220 | 0.31, 0.13 | the small ones |

For A, turn `ahead` on for a minute and read its line in the log: in how many frames the client "had to go itself". If that is nearly all, the explanation above is right and A is worth the watcher. If it is few, `ahead` already saved the walk and still showed nothing: then the wait has only moved, and A falls.

In the game: `/perf ab` in one place, camera at rest, for A (enough gain to be seen if the estimate holds). For C and D the gain is near the noise of 3%; use samples, not fps. For B compare at over 120 fps only.

## Order

1. A, first only the look at the log of `ahead`, then the watcher. Largest by far, nothing seen, and cheap to refute.
2. C, as it is small and touches one instruction.
3. D together with the next change to `latent`.
4. B only if the client's own UI is shown to blend in the usual way.
