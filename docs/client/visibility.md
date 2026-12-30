# What is visible, and how many draws that makes

Study of 2026-12-29, by reading the DX11 client and from one recording of the drawing thread. Nothing was tried in the game. Addresses with base 0x400000. PROVEN means read in the machine code; LIKELY means one named doubt is left; OPEN means not settled. Gains are always estimates.

The recording: 170 s, 310,783 samples, about 21,000 frames, so 8.1 ms of the drawing thread a frame and 1% is 0.08 ms. It was taken with `latent`, `instance`, `consts`, `twice` and `ahead` off. Shares are of the drawing thread and include what a function calls, unless "own" is said.

**What came of it.** The counters of finding 1 are in `/perf` and `perf.csv` (`vis_...`), without a switch. The counter for the groups is the switch `groups`. **Finding 2 is not built:** that the picture stays the same cannot be proven, see section 2. **Findings 3 and 4 are not built and must not be:** the client chooses targets by what was seen, see section 6.

## Findings

| | what | where | state | cost in the recording | gain |
|---|---|---|---|---|---|
| 1 | Umbra counts everything it does, and the counters run in the shipped client | 0x1EB6F40, names at 0x1B68180 | PROVEN | none | a counter, no gain of its own; it decides 2, 3 and the question of `latent` |
| 2 | ordinary things are sorted by a mixed number, so neighbours share neither material nor shader | 0xD9D506, 0xE31560 | order PROVEN, gain OPEN | setting shaders in the colour pass 2.0%, plus a part of DXVK's 23% | 1 to 2% if many things share a material; else nothing |
| 3 | visible groups are asked about again by a throw of dice, 1 in 20 each frame | 0x14CA6DE | PROVEN | a part of 1.3% (boxes, begin, end) and of the waiting | **out** for the same reason; at most 0.5% |
| 4 | the client can switch the questions off with one word that it reads each frame | 0x1B96488 | PROVEN | questions 1.3%, waiting 0.75% and more in the driver | **out**, changes what can be targeted; and probably a loss |
| 5 | a limit by distance for each thing stands ready and unused | 0xDA09E0 | PROVEN | - | changes the picture; at most a few tenths of a percent beyond `looksmall` |

There is no large lead here. The two blocks are large because of what they do, not because of one mistake. Finding 1 comes first, as it is only looking.

## 1. How Umbra works here, and its counters

It is Umbra 1.5, with questions to the graphics card. The main view (camera 0x256473C) gets its parameters each frame at 0xDA17EF to 0xDA181F:

| parameter | value | from |
|---|---|---|
| size | that of the picture | 0x2564390, 0x2564394 |
| properties | 0x203: 1 test against the view, 2 questions, 0x200 meaning not found | 0x1B96488 |
| scale | 0.5, 0.5 | 0x191C3D0 |

`latent` adds 0x400. I found no smallest size below which nothing is asked.

**When it asks** (0x14CA5A0, 0x14CEBE0):

- a group seen last time: 1 chance in 20 each frame, else it counts as visible without asking
- a group hidden last time: every frame
- what the camera stands in or close to: never, it is visible
- several groups believed hidden can share one question (0x14CB0E0). At most about 1,000 questions are open (0x14CF4AF)

A question is a call that draws boxes (0xDA0220, up to 64 boxes in one) between begin and end (0xDE5E70, 0xDE5E90).

**What it costs:**

| part | share |
|---|---|
| Umbra's own code | 10.2% own |
| drawing depth when Umbra asks for it (0xDA10E0) | 4.3% |
| collecting for that (0xDA0B40) | 2.2% |
| large models and figures at the end of the depth (0xDCF610) | 2.2% |
| boxes, begin, end | 1.3% |
| getting answers (0xDE5EB0) | 0.75%, and see `latent` |

The depth is not a price of the questions alone: the client keeps it when they are off (bit 0x80, finding 4).

**The counters.** Numbers of 4 bytes at 0x1EB6F40 + 4 * i, that only grow. No place that clears them was found.

| address | counts | raised at |
|---|---|---|
| 0x1EB7134 | questions asked | 0x14CB1D1, 0x14CC211 |
| 0x1EB7130 | answers "hidden" | 0x14CEB76 |
| 0x1EB7140 | questions about groups | 0x14CA71C |
| 0x1EB713C | things drawn into the depth | 0x14CB2A5, 0x14CB806, 0x14CE831 |
| 0x1EB7060, 0x1EB7074 | things looked at, things visible | |
| 0x1EB7064, 0x1EB7068 | things tested against the view, thrown out | |
| 0x1EB6F6C | views worked out | |

The client counts too: test boxes drawn 0x255F1C8, answers waited for 0x255F1CC, time waited 0x255F1D0. It clears these once a frame near 0xC6194B.

**Built** (`addons/perf/t_umbra.h`): `/perf` says them for a frame since the last line, and each line of `perf.csv` has them. Reading only, no patch. Stand still 30 s each in Agartha, outdoors in Kingsmouth and indoors, and type `/perf`. That answers how many questions a frame asks and how many of them save something. **These numbers are not known today.** The names in the client's table say what is counted; that they mean what they say is LIKELY.

## 2. The order of drawing

0xD9D400 makes a key of 64 bits, 0xD9D670 sorts by it. For ordinary (not transparent) things, from the top:

| bits | what |
|---|---|
| 58 to 61 | kind of batch and flags |
| 51 to 56 | a layer, entry +0x68 (meaning OPEN) |
| 32 to 49 | the low 18 bits of the check value |
| 0 to 31 | the check value again, mixed with +0x68 |

There is **no distance** in it. Only transparent things (bit 63) are sorted by distance, far to near, and must be.

The check value (0xE31560) begins with the value of the material's block (0xDC3010) and then mixes in the piece of the mesh and its buffers. Every step multiplies, so two things with the same material and another mesh get numbers that have nothing in common. So equal things lie together, which is what joining needs, but **things that share only the material lie anywhere in the layer.** PROVEN.

**Near to far** would only help the graphics card, and the depth of the picture is drawn first anyway. Not worth anything for the thread.

**The repair that was thought of, and dropped.** At 0xD9D506 `mov eax,[esi+6Ch] / and eax,3FFFFh / or ecx,eax`: take the 18 bits from the material's value (0xDC3010 has it ready) instead of the mixed one. Equal things have equal materials (0xE31DA2 compares them), so they still have equal keys and are joined as before; transparent things leave earlier and keep their order. One hook, half a day with a test.

**Why it is not built.** Where two surfaces have exactly the same depth, the order decides which one is seen: the last one if the test lets equal depth pass, the first one if not. No setting of the test makes the order meaningless. Such surfaces are likely where pieces of scenery overlap, floors above all, and nothing in the client says that there are none. What lies on others or can be seen through has its own bits in the key and could be left out; these ordinary ones cannot be told apart from the rest. To keep the order only where two things touch, each would have to be compared with all it passes: some 100,000 comparisons for 500 groups, about as much time as there is to win.

Today's order is chance, too: the check value is made of addresses of textures and buffers (0xDC3010, 0xE31560), which probably differ from start to start. So it would be no worse a picture than after a restart. But it would not be the same picture, and it could only be a LOOK switch, if `groups` shows that it is worth one.

Also to mind: `onceonly` and `keepblocks` change how the check value is made, so it must be tested with them. Only entries whose check value comes from 0xE31560 have a part with a material at +0x84; for other kinds of batch, and for entries with the byte at +0x60 set, the old bits must stay.

**Gain.** OPEN. It is nothing if most materials are used by one mesh only. `groups` says how often the material changes now and how few changes would do.

## 3. The remaining draws

Time in drawing lists (0xC63CA0, 20.0% in all), `instance` off:

| pass | share |
|---|---|
| colour (0xC624F0) | 12.35% |
| depth, asked for by Umbra (0xDCEAA0) | 4.3% |
| depth, large models and figures (0xDCEC00, 0xDCE220) | 1.5% |
| shadows drawn by 0xE19810 | 1.0% |
| sun, pieces of the large shadow (0xD7C270) | 0.4% |
| lamps | under 0.2% here |

So nine tenths are the main view: colour and depth of the same things. Figures, faces, fading things and finer surfaces stay single by `instance`'s own rules; its line in `/perf` ("could but stay single") gives their number.

**Why the client does not join two things** (0xE31D30). All of this must be equal: the material's block with its textures and constants; the piece of the mesh (+0x88, +0x8C); its buffers (+0x304 to +0x318, +0x328); 20 bytes at +0xE0; and a row of values at +0x274 to +0x298, +0x340, +0x360. How often each of them is the reason is OPEN.

**The counter** is the switch `groups` (`addons/perf/t_groups.h`). It stands at 0xD9D96B, where the function gives back its working area: the table of groups is finished then. It counts groups, groups with one thing, changes of material, different materials, and for each group why it is not one with another. If groups are single because of the row of values alone, those values could go into the numbers of each thing, as the place already does.

**Joining unmoving scenery at loading.** Three things stand against it in the client:

- each thing is a thing of its own for Umbra, so a joined piece is visible as a whole or not at all
- each has its own step of detail by distance, taken in while playing (0xD98E40, 0xD19880)
- each has its own place in the constants, written each frame

It would mean building new meshes, and holding them twice in a client that is short of addresses. Weeks, high risk. **Not recommended** as long as `instance` already takes the repeated pieces.

**One recorded list for scenery.** The same trouble: what is visible, the step and the constants change from frame to frame. A list per thing saves nothing, as one draw is what it holds. Not recommended.

## 4. Other views

After the main view all other questions to Umbra take 0.07% together. They go through a second camera (0x2564744, 512 x 512, properties 0x201: view only, no questions). Callers of 0xD87930:

| caller | what for |
|---|---|
| 0xDCED40 | main view |
| 0xD7C000, 0xD7D4B0 | sun shadow |
| 0xE3B820, 0xE3BE80 | shadows of lamps |
| 0xDD17B0, 0xD55BC0, 0xC60A30 | others, not or hardly seen in the recording; which ones is OPEN |

- **Results of one view are not used for another**: each gets a list of its own. As it costs so little, sharing would bring nothing.
- **The sun's large shadow is kept.** 0xD765A0 has two sets of pieces, and in an ordinary frame draws at most one piece (0xD76960 until one says it did something). So there are no four passes for the sun in each frame, and little to save.

## 5. Too small to see

The client has a limit already, for all views at once: below 15 and beyond 50 m, or below 200 and beyond 150 m, a thing gets no step of detail at all ([loading.md](loading.md), section 3). `looksmall` raises both. A thing without a step is in no shadow either.

What is left for a limit of its own:

- **Main view:** 0xDA09E0 is asked for each visible thing, for colour and for depth, and compares its nearest distance with a limit in the command (+0x64, +0x68) that is set to the largest number there is (0xDA0DD2). No other place that sets it was found near there; the whole client was not searched. Things with bits 0x8000020 pass always. One comparison with the radius (+0xB0) here would be a limit by size. It saves the draws but not Umbra's work. It would be a LOOK switch. Things under 50 m and smaller than 15 are few, so little is left after `looksmall`.
- **Shadow maps:** the place is the loop at 0xD7C479 for the sun and 0xE19810 for the others. All drawing there is 0.4% and 1.0%. Leaving out a third of it would be under 0.5%, for shadows that go missing. **Not worth it** in this recording. In a place with many lamps with shadows it could be more, `shade` is there first.

## 6. Asking less

**Switching it off (finding 4).** The client's makers left a switch for it: 0xDA18B1 changes the word at 0x1B96488 with `and ~2 / or 80h`, back with `or 2`. As the word is read again each frame, writing 0x281 in place of 0x203 is all it takes. Nothing can be missing then: things are only tested against the view, so more is drawn.

It is a trade. Questions cost 1.3%, about 0.10 ms. With a third of Umbra's own time, a guess, it is 0.35 ms. A draw costs 2.2 to 2.6 us ([performance.md](../performance.md)). So it pays only if the questions hide **fewer than about 40 to 140 draws a frame**. Outdoors on open ground that is possible, in towns and indoors not. Finding 1 tells before anything is built.

What else hangs on it:

- lamps go through the same test (0xDA0D40), so hidden lamps would be lit and given shadows as well
- **what counts as seen decides about targets, see the next part. So it is out**
- `latent` changes the same word; the two must not overwrite each other

**Why both are out (read later the same evening, PROVEN).** The client writes the number of the frame (0x2564748) into each thing that was seen: 0xDCF2B4, 0xDA4079 and after, at +0x134. The game itself, on its main thread, asks for that number and takes a thing for seen if it is not more than 2 frames old:

| place | in | |
|---|---|---|
| 0xAB1016 | 0xAB0880, the choice of the target under the reticule | what was not seen is passed over (its texts: "Hostile player", "ReticuleDegreesBeforeLoosingTarget") |
| 0xB8BD79 | 0xB8BD30 | the script function `IsRendered` (registered at 0xB8A21A): no if it was not seen, else a ray against the world as well |
| 0xB9401F | 0xB93B30, from 0xFF2AAC | places on the screen for Flash; for people "in view" is this number |
| 0xA891C4 | 0xA890E0 | names over heads |
| 0x8F97F2 | 0x8F9620 | movement of figures: who is not seen is not fully moved |
| 0xDA9CB8 | 0xDA9C00 | the drawing side: keeps a thing up to date if it was seen within 1 frame |

The client names 0x2564748 in 12 places, so the list is complete.

The number reaches the game's side at 0xCBB41C, which copies +0x134 of the thing to +0x8C of what the game holds for it.

Without questions everybody behind a wall in front of the camera would count as seen, and the reticule could choose him. That is an advantage in fights. Asking less about groups that were seen (finding 3) does the same for a moment: who has gone behind a wall would count as seen for 40 frames on average, not 20. **`latent` does break the rule**, against what stood here first ("its one frame is within the 2 the game allows", which was not tested): who comes into view is seen a frame late, and who is behind a wall counts as seen for longer. The test, the numbers and the rule: [performance.md](../performance.md).

**Asking less about visible groups (finding 3).** `push 14h` at 0x14CA6DE: with 40 in the byte at 0x14CA6DF half as many of these questions are asked. Safe for the picture: a group that has become hidden is drawn for 40 frames on average, not 20. That is also its price. With `latent` on, which takes the waiting away (and breaks the rule itself), a few tenths of a percent are left at best.

**Not to do:** asking less about hidden groups. That is where a thing would be missing from the picture.

## To measure in quiet

1. Finding 1's counter at three places, 30 s each. Needs no comparison.
2. The counter of groups and materials in section 3, same places.
3. A new recording with all switches on. The shares above are older than most switches: `instance` and `consts` take a good part of section 3, `latent` the waiting, `tree` and `math` some of Umbra's own time.

Nothing here is special to Linux, except that DXVK's part of a change of state is the driver's on Windows.

## Looked at and dropped

- **Leaving small things out of the depth only:** the colour pass may rely on the depth being there, not checked; and Umbra would hide less.
- **Changing the size of the second camera:** 0.07% in all.
- **Sharing the list of the main view with the shadows:** things outside the view throw shadows into it.
- **Longer trust in "hidden":** things would be missing.
- **Drawing near to far:** see section 2.

## Not reached

- What bit 0x200 of the properties and the scale of 0.5 do.
- What the numbers `hidden / 9` (0x14CBBD9) and the sharing of questions would do with other values.
- The layer at entry +0x68, and which materials use it.
- The wait for the water's answer at 0xD57820 (0.7%), known from [performance.md](../performance.md): `latent` does not cover it. Not studied here.
