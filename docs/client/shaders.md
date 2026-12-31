# The client's shaders, and what the graphics card could take over

Study of 2026-12-29, by reading the DX11 client, the shader sources and the two cache files it ships and writes, and from one recording of the drawing thread. Findings 1 and 2 are built since, as the switches `shipped` and `shaderroom` of Perf ([perf-addon.md](../perf-addon.md)); nothing was tried in the game. Addresses with base 0x400000. PROVEN means read in the machine code and checked against files or samples; LIKELY means one named doubt is left; OPEN means not settled. Gains are always estimates.

"Shader" here means one finished variant: a source file with one set of its options.

## Findings

| | what | where | state | cost | gain |
|---|---|---|---|---|---|
| 1 | the vertex shaders for models that ship with the game are thrown away at the start, because one source file was changed after they were made; the client then makes the same ones again while you play | 0xDC0CFF, 0xDC0EAE | PROVEN | 994 of the 1,559 shaders made on this computer. 11 to 142 ms each, half of them under 19 | up to 64% of the shader hitches in places and with things not seen before; none where all are made already |
| 2 | every shipped shader is copied to the client's heap at the start and stays there | 0xDC0EC2, 0xE203B0 | PROVEN in code and file, not seen in the running client | 36,603 shaders, 216 MB of the 4 GB; a player uses one or two thousand | about 200 MB of heap to use again |
| 3 | a missing shader is made at once, on the drawing thread | 0xDC17E8, 0xDBE376 | PROVEN | one long frame each time | see "What does not help" |
| 4 | the lookup for each batch goes through a hash table when the last answer does not fit | 0xE1EED0, 0xE1F820 | cost PROVEN, gain LIKELY | all of the lookup 0.34 ms of a busy frame, the table about 0.10 | 0.05 to 0.08 ms, under 1% |
| 5 | the save of new shaders holds the lock that making one needs | 0xDC07B0, every 6 minutes | lock PROVEN, effect OPEN | not known | not known |

How much shaders matter (counted anew in section 6): in the two `perf.csv` files of the day 126 of about 15,000 long frames were put down to a shader, 1%. They come together, though, on the first visit to a zone: 10 to 28 shaders in 30 seconds, the worst frames 70 to 350 ms.

## Where shaders come from

- The game ships its complete sources (`Data/prog/*.psh`, `.vsh` and others) and `shader.cache.dx11` (638 MB, about 100,000 finished ones, half of them for anti-aliasing with 2 or 4 samples). What is missing is compiled on the player's computer with Microsoft's d3dcompiler_43 and written to `shader.cache.dx11.local3`.
- They are compiled with the highest optimisation (0xDBDCB0 always sets level 3). There is no debug flag and no "skip optimisation".
- For each batch 0xDBF2F0 builds a key of 32 bytes, masks it for each of up to six stages, and asks for each stage's shader (0xDC1770). About 80 places call it.
- Most of what is drawn uses few sources: `colp_model` (colour of models), `smgen` (their depth and shadows), then `particle`, `dpp_light` (lamps), `lpp_sunlight`.

## 1. Shipped shaders are refused: PROVEN

Each stage in the cache file carries a hash of its source text, with everything it includes. While loading, the client works out the hash of the source it has now:

```
dc0cff  cmp [ebp-8],esi        hash in the file, hash of the source now
dc0d02  je  dc0d08
dc0d04  mov byte [ebp+13h],1   too old
dc0eaa  cmp byte [ebp+13h],0
dc0eae  jne dc0ee0             too old: the code is not taken
dc0ec2  call e203b0            otherwise: copy it
```

Of 166 stages four do not fit. All four differ by the same XOR, 0x0C85EA0E, so exactly one included file was changed after the cache was made (probably `colp_model_vs.inc`; not checked).

| stage | in the shipped file | source now | shaders in the file |
|---|---|---|---|
| ModelColorPass, vertex | FD8FD00B | F10A3A05 | 11,053 |
| ModelColorPass, hull | 6322399E | 6FA7D390 | 789 |
| ModelColorPass, domain | 91F9160E | 9D7CFC00 | 2,521 |
| ReflectiveSurface, vertex | 2BE9D959 | 276C3357 | none |

The hash function was written anew from 0xE1E8A0. Over the shipped sources it gives the values of the third column.

**The refused ones are right.** The local file holds 1,025 vertex shaders for ModelColorPass. 994 of them are also in the shipped file under the same key, and all 994 are the same byte for byte. The change of the source did not change them.

**What one costs.** 80 of the locally made ones were compiled again with the game's own compiler outside the game, on a busy computer at the lowest priority, so the times are rather too long. All 80 came out equal to the client's.

| | mean | half are under | from | to |
|---|---|---|---|---|
| ModelColorPass, vertex (40) | 38 ms | 19 ms | 11 | 142 |
| ModelColorPass, pixel (40) | 32 ms | 31 ms | 17 | 52 |

**Tried to refute.** Already in `.local3`, so made only once? Yes: whoever has been everywhere gains nothing, and the file for this computer already holds 1,559. New zones, clothes and creatures still bring new ones, as does a new installation. Does another cache catch it? Before compiling the client looks for the same preprocessed text (0xE1F580), but that table only knows shaders made since the start. Is all of the shipped file refused? No: for no other stage is a locally made shader also in the shipped file.

**Smallest repair.** Go before 0xDC19A0, which makes a shader that is missing. If the entry has neither code (+0x28) nor a Direct3D object (+0x24) and belongs to one of the three stages that have shaders in the file, look its key up in the shipped file. If it is there, hand the code to 0xE203B0 under the entry's own lock (+0x30) and go on. The client then finds the code and only creates the object: no compiling, no global lock 0x27090DC. Needed: a list of key and place in the file, 12,683 entries without anti-aliasing or about 0.5 MB, made once on a thread of ours.
- Built otherwise: `shipped` does stand at the call of the compiler (0xDC19F8), as the entry's lock is held there and it is one place instead of eight. What follows it (0xDC1A19) notes the entry for saving, so after a hit we go on behind that, at 0xDC1A1E.
- Changing the comparison at 0xDC0D02 would be two bytes, but must happen before the client loads its cache. Our core starts on a thread of its own, so that is a race. It would also load another 76 MB, see finding 2.

**What could go wrong.** A game update that really changes these sources: then the old code would be wrong. So only when all four pairs of hashes above are exactly these, otherwise do nothing. Reading a few KB from the file happens on the drawing thread; from a slow disk that can take some ms, less than compiling.

**Test outside the game.** The search and the comparison of the 994 with the real files; the client's 0xDC19A0 on a made-up entry, with and without the switch.

**Measuring.** Not with `/perf ab`. The column `shaders` counts what was compiled, `by_shader` the long frames. Best is a zone never visited, or the same route twice with `.local3` put aside by the user for the test.

**Gain.** Strong and weak card alike, as it is work of the processor. Of what was compiled here so far, 994 of 1,559. No higher frame rate, only fewer long frames.

## 2. 216 MB of shaders nobody asked for: PROVEN in code and file

At the start 0xDC0F70 goes through the whole file, and for each shader that fits the present options 0xDC0EC2 calls 0xE203B0, which takes memory from the client's heap and copies the code. It is given back only when the whole cache is dropped (0xE20460). Without anti-aliasing:

| | shaders | MB | different ones | MB of these |
|---|---|---|---|---|
| ModelColorPass, pixel | 18,753 | 131.6 | 10,705 | 76.5 |
| ModelDepthPass, vertex | 6,245 | 33.2 | 597 | 3.4 |
| ColorControl, pixel | 2,560 | 25.6 | 2,304 | 23.2 |
| ModelDepthPass, pixel | 5,021 | 11.1 | 1,701 | 5.1 |
| WaterPlane, pixel | 2,560 | 8.3 | 128 | 0.9 |
| all | 36,603 | 216.4 | 15,944 | 111.1 |

`heap_mb` in `perf.csv` was 751 to 1,040, so this would be a fifth to over a quarter of the heap. The least free address space seen that day was 424 MB.

**Tried to refute.** Pages never touched cost no RAM? These are copied, so touched; and addresses are what is short. Needed again later? The code is read when the Direct3D object is made, and by the saving of new shaders, which are another set. All that read +0x28: making the object (0xDBD3A0), adding a layout to one that has its object (0xDBD2E0, from 0xDBDF4C), saving (0xDC05B0), copying from one made in this session (0xDBDC9C), and the question whether there is code (0xDC17FF, 0xDC19D6). None needs the code of a shader without an object that is not noted for saving. Not seen in the running client: a count of the entries and their +0x2C would settle it, reads only.

**Smallest repair.** Afterwards, not at the start: when loading is done, go through the entries that have code but no Direct3D object, note where the code is in the file, and give the memory back with the client's own free (0x8ADB50), a few hundred at a time under the lock 0x27090DC. The place before 0xDC19A0 from finding 1 brings it back when it is asked for. So 1 and 2 are one switch in two steps.

**What could go wrong.** A shader that cannot be read back is compiled by the client as if it had never been there, so nothing would be missing. The client asks the entry for its code without a lock (0xDC17FF, 0xDC19D6), so freeing must hold the entry's lock as well and leave out queued ones (+0x58). More first uses read from the disk.

**Gain.** About 200 MB inside the heap. The heap mostly does not return it to Windows ([memory.md](memory.md), finding 1), but it grows later by as much, which leaves the addresses to `store` and to long sessions. No frames by itself.

**Measuring.** `heap_mb` and `open_mb` at the same place after the same time, with and without; the used part of the heap falls at once.

**A gap in `shaderroom`, found 2026-12-29:** the 2,560 of ColorControl, 25.6 MB, are never given back, because its source includes a file in a subfolder and `hashOf` refuses that. See [addresses.md](addresses.md), section 10.

## 3. Who compiles, and when: PROVEN

`[0x2708F9D]` says "always at once". The object's constructor sets it: `dbe376 mov word [esi+3Ch],100h`. 0xDC17E8 reads it and goes straight to 0xDC19A0. The client's worker for shaders (0xDBE730) is therefore idle, apart from what `instance` gives it.

Only `ReloadCache` (0xDC16E0) clears it, through 0xDC1E15. It is called by a command and after 0xC74759 has asked for it, on some change of the graphics options that was not traced. From then until the end of the game the client works the other way: a missing shader goes to the worker, and a simpler one is drawn meanwhile.

The local file agrees: none of the 1,521 shaders for ModelColorPass in it is such a simpler one.

**What DXVK does.** In the Proton versions installed here it is 3.2.1 (one older: 2.5.1). It translates a shader when the client creates it and builds its part of the pipeline with the driver on threads of its own; newer versions have no state cache any more because of that. This is from general knowledge of DXVK, not measured here. The compiling by d3dcompiler_43 comes before all that and DXVK cannot take it over. A long frame such as the one at 15:31:11 (one shader, 99 ms, the drawing thread 99% busy) is within the measured range of compiling alone.

**Making them beforehand.** Finding 1 does it for 64% without making anything. For the rest, mostly 496 pixel shaders for ModelColorPass:
- 68 of the 496 have code that is already in the shipped file under another key. To know that, one has to do the preprocessing (1 to 2 ms) and keep a table of text hashes, which the shipped file does not have. Not worth it.
- A list made by players who have been everywhere would work for all: the finished code of `.local3`, by key. It holds nothing personal, but it is compiled code from the game's sources, so whether it may be passed on is a question for the user.
- To work out the key when a model is loaded and not when it is drawn: the key also depends on light, weather and fading of the moment. Not studied.

## 4. The lookup for each batch: LIKELY, small

One entry per stage is kept already: 0xE1EED0 first compares with the last answer (+0x78). If that does not fit, 0xE1F820 hashes the 32 bytes and searches. Of 310,784 samples of the drawing thread:

| | samples | |
|---|---|---|
| 0xDBF2F0 with everything in it | 7,600 | 2.45% |
| of it: its own code, building and masking keys | 1,937 | 0.62% |
| the table (0xE1F820, 0xE1FBD0) | 2,241 | 0.72% |
| setting the shaders (0xDBDF10) | 1,565 | 0.50% |

Five instructions carry 3,369 of the samples, each the first read of something: the entry (0xDC17AB, 922), the list (0xE1F84B, 0xE1F86C, 0xE1F883, 1,985) and the last answer (0xE1EEF3, 462). It waits for memory, it does not compute.

**Smallest repair:** a table of ours before 0xE1EED0, say 1,024 places with key, stage and entry side by side, thrown away when the cache is dropped (0xDC1B50). It saves most of the table's 0.10 ms, not the read of the entry. How often the last answer fits was not counted; it should be before anything is built. Gain with a strong card at most 0.08 ms of a 12.5 ms frame, with a weak one nothing. Sorting would not add much: lists are sorted already ([drawing.md](drawing.md)).

## 5. The save every six minutes: OPEN

0xDBF13E asks for 0xDC0C90 every 360,000 ms. If something was compiled since the last time, 0xDC07B0 writes all new ones to `.local3`, holding 0x27090DC. If the drawing thread needs a new shader just then it waits for the disk. The file was written at 16:03:16 on that day, and frames of 124, 91 and 169 ms fall into 16:03:16 and :17, but the zone changed in the same seconds, so this shows nothing. Finding 1 makes both the saves and the need for the lock rarer.

So new shaders are also kept if the client crashes later. (Our notes said otherwise and are corrected.)

**As built and as seen in the game (2026-12-29).** `shaderroom` left 2,380 shaders, 13 MB. When the addon was replaced at 18:54:43, the new copy did not know what the old one had given back, and the client compiled 159 shaders in one line of `perf.csv` (25 long frames, up to 1,102 ms). Since then whatever is missing comes from the file if its group is one the client takes from there, which means that the source as installed has the check value in the file; the client itself had it at its start, so it can only be missing because it was given back. And the old copy stays until the new one leads the call to itself.

One frame of 2,204 ms around 18:55:15 had a single new shader, and the drawing thread was computing for all of it (`worst_render` 2,204). So one compilation can take that long. Which shader it was is not in the recordings. The only ones known to take about a second are three of `smgen`'s vertex shaders (813 to 1,259 ms).

**What was compiled in play between 18:07 and 19:14 that day.** The player's own file grew from 1,706 to 2,553 shaders, by 847:

| why it was missing | shaders |
|---|---|
| given back by an earlier copy of the addon: in the shipped file under the same key, in a group the client takes from there, and the same byte for byte. At 18:07 the file had none of these | 556 |
| wanted by `instance` (key with USE_INSTANCING) | 290 |
| anything else | 1 |

The first line is what the repair above ends. The second is known beforehand: each of the 340 keys for `instance` that the file held a little later is the key of a shader already in the shipped file (320) or in the player's own (20), with that one option set.

For making shaders ahead: do not let the client count them. When it has compiled 1,000 since its start, 0xDC07B0 reports a failed check ("compiled many shaders, regenerate shader cache!") at the next save. And it saves only every six minutes, so a crash loses what was made since.

## 6. Could all of them be ready beforehand?

Study of 2026-12-29, after `shipped`. Nothing is built. Counted from `perf.csv`; a line there is about 30 seconds.

**How much is left.**

| lines of the day | long frames | put down to a shader | shaders made |
|---|---|---|---|
| computer otherwise quiet (`others_cores` up to 6), 152 minutes | 1,101 | 18 (1.6%) | 34 |
| of these, from 30 s after a change of zone on | 974 | 13 | 19 |
| for comparison, one line: arriving in zone 3070, `shipped` on, computer loaded by our tests (`others_cores` 19) | 135 | 23 | 96 |

In places seen before there is next to nothing to gain. A first visit is another matter, and differs much: 96 shaders in one zone, 15 in another. The quiet lines hold only a few first visits, so 1.6% says little about those. A frame counts for a shader only if drawing was the larger part of it, so the number is a lower limit.

**What is left.** The player's own file had 1,706 shaders at 18:07, of which 997 are in the shipped file under the same key. Of the other 709, 616 are pixel shaders for the colour of models, 42 vertex shaders for the same, 47 for depth, 4 single ones. 35 of the 709 were made for `instance`.

- 424 of the 616 pixel shaders have a shipped neighbour of the same length whose key differs only in SPECULAR2STAGE, the place of the second gloss texture. In the four pairs looked at, that one register has another number and the list of registers is sorted anew. So most of what is still compiled might be made from the shipped file by changing a few numbers. NOT PROVEN: it has to give the client's own result byte for byte for all 424 before anybody relies on it.
- Anti-aliasing is part of the key. The shipped file has a full set each for off, 2 and 4 samples; all shaders of this player are for "off". A list of keys from one computer is of use to another only with the same setting, unless that part is replaced.

**Is a key enough?** Yes: with the name of the shader object and the stage, the order of the options and the player's own sources, a test program made the client's bytecode again byte for byte (80 of 80). A list of keys holds no code of the game. But it can only hold what somebody has seen, so one from this player brings him nothing for new zones, and it takes about 30 ms of a processor for each shader.

**The second stage: DXVK and the driver.** Installed is DXVK 3.2.1. By its notes, shaders are compiled by its own threads as soon as the game creates them (since 2.0; the translation too since 3.0), its translation is kept on disk (3.0), the old state cache is gone (2.7), and for 32-bit programs it frees parts of pipelines early to save addresses (`trackPipelineLifetime`). The game creates a shader just before it draws with it, so that lead is lost. The driver keeps a file of its own as well.

Measured with a small program, 450 of the player's pixel shaders, on the graphics card the game uses, at lowest priority and while the game was running, so the times are rough:

| mean (longest) | nothing on disk | second start |
|---|---|---|
| creating the Direct3D object | 0.08 ms (1.5) | 0.14 ms (3.0) |
| first drawing, right after it, until done | 27.6 ms (57) | 2.0 ms (17) |
| first drawing, 6 s or more after creating | 22.4 ms (50) | 1.8 ms (11) |
| drawing again | 0.3 ms | 0.2 ms |

The thread that draws waits only microseconds; the time passes behind it, and the picture is late all the same. **One reservation:** the vertex shader of this program did not hand over what the pixel shaders expect. DXVK may then be unable to use what it compiled ahead, so the 22 ms may be too much. It has to be measured again with fitting pairs.

**Creating the objects of earlier sessions while a zone loads** is not worth it: what was seen before costs about 2 ms, as the files on disk do the work already. And an object that was never drawn took about 0.05 to 0.1 MB of the 4 GB, so 80 to 140 MB for 1,500, and none of it was back a second after its release.

**So:** no switch `ready`. The one lead left is to let `shipped` find the neighbours above.

### Making them outside the game: PROVEN for pixel and vertex shaders (2026-12-29)

`ready` (`addons/perf/work.h`) makes them in a second process. All 413 variants for `instance` that this computer's client had made itself came out the same to the byte, with one thread at idle priority:

| Source | Shaders | ms each, the client's way | ms each, with a small array |
|---|---|---|---|
| `colp_model.vsh` | 133 | 2,066 | 72 |
| `smgen.vsh` | 80 | 1,360 | 46 |
| `dpp.vsh` | 4 | 858 | 15 |
| `colp_model.psh` | 158 | 32 | 38, nothing changed |
| `smgen.psh` | 38 | 19 | 19, nothing changed |

The two columns were measured one after the other on a computer in use, so only the large differences mean something.

- **A vertex shader for many things at once takes the compiler one to two seconds because of one array**: `InstanceData[584]` (`Data[4096]` in `dpp.vsh`), the numbers of all things of a call. No setting of the compiler helps (five tried), nor does reading the array without a copy. With 2 elements instead it is 20 to 60 times quicker, and the result differs in five numbers, all of them the size of the array: three in the description of the constants (one of them twice), one in the code.
- So `addons/perf/quick.h` makes it with 2 and with 3 elements, sees how each number grows, puts the real size in and works out the check value anew. If anything else differs it is made the client's way.
- The client does not tell the compiler every option. `shaders.xml` and `shaders.dx11.xml` list for each stage the ones that count (`VSFlags`, `PSFlags`, with `#` or without); from that comes the mask at +0x38 of a group. An option outside it stays undefined (0xDBE980, 0xE21340). It matters: `dpp.inc` gives `VERTEXCOLOR` a value of its own if nobody else did. With a debug mode one more word is told (0xDBEA21).
- Still to make here, if each known shader is to have its variant: at most 661 of `colp_model.vsh`, 581 of `colp_model.psh`, 10 of the others. By the times above about 70 seconds for one thread, 23 minutes the client's way. Many of them may never be wanted, as the client joins only two or more of a thing.

### Can they all be known without playing? (2026-12-29)

Counted by scripts from the files alone. The second point is built since, as a part of `shipped` (`addons/perf/second.h`), the others are not. "Wanted" is what this computer's client had made itself up to then: 1,706 single forms and 574 for many things at once.

- **The place of the second gloss texture follows a rule.** In all 463 wanted pixel shaders whose shipped neighbour differs only in SPECULAR2STAGE, it is SPECULARSTAGE + 1. The shipped file was made with another place.
- **Such a neighbour can be turned into the wanted shader.** Its register gets the new number in the code, in the declarations and in the description of the resources (name `Maps[n]`), and both lists are sorted anew. 461 of 461 came out the same to the byte, but for the check value, which has to be worked out again. Two are refused: the old place is also that of another texture in use (only NORMALSTAGE may share it, and only with SPECULAR on), or the new place is taken.
- **All variants of all shipped single forms** (no anti-aliasing, place corrected): 28,732. 569 of the 574 wanted ones are among them. Judged by equal code of the single forms only about 13,350 differ. With the times above that is about 10 minutes of one processor and 89 MB; compressed one by one about a third of that. That equal single forms have equal variants is an assumption; equal preprocessed text is the proof, and by that 13,925 differ. `ready` makes them now (`addons/perf/variants.h`, [measured](../perf-addon.md#shaders-nobody-has-met-yet-variantsbin)).
- **The materials are in the game's database**: 23,294 index files of meshes (type 1010030) list 116,121 materials in plain text, each with its switches, texture places and samplers; 13,934 sets differ. Read in 15 seconds. With a first guess at the rules (sampler minus 1; the gloss texture on the first free place, the second gloss on the next) the material part of 94% of the 653 wanted pixel shaders that are not shipped is among them.
- **Not in the materials:** what the client adds by where and how a thing is drawn: VERTEX_LIGHTING, ZSHIFT, SKIN, DISABLE_FOG, DITHER and the like. 246 of the 1,706 wanted single forms have no shipped neighbour of the kind above; most of them differ from a shipped one in one or two of these options.

**A first visit to Kaidan** (3070) brought 129 new ones: 113 variants, 109 of them in the list of all, and 16 single forms. None of the 16 can be converted; all 15 for the colour have VERTEX_LIGHTING 1. That option, SAMPLERS_TRANSFORM and SAMPLERS_SCROLLING cannot be changed in the finished shader: of 26,575, 6,012, 1,845 and 1,318 pairs in the file that differ only in one of them none is the same. But the shipped single forms with VERTEX_LIGHTING set to 1 are only 10,412 more keys (6,565 for pixels, 3,847 for corners), and name 13 of the 16. The database names the material half of 10 of the 11 for pixels, not the light.

**A first visit to New Dawn** (3150) brought 47 single forms that held up the drawing, 1,062 ms in all, and 32 variants. The list of all variants has 25 of the 32. The list of lit forms has none of the 47: these are materials that the shipped file does not have in any light, with another way to blend the second texture (BLEND2MODE), other coordinates (`..SAMPLER`), a second tint mask and the like.

**So the rules from material to key were worked out** (`tools/materialkeys`, 2026-12-29), by comparing the materials with the keys wanted so far:

- For pixels nearly every option is a switch or number of the material. A place of coordinates is one less than in the material, also for a texture that is not there. The gloss gets the first place behind all textures if it shares that of the normals, and the second gloss the next. NUMSAMPLERS is the highest number of coordinates in use. SPECULAR and SELFILLUM are 2 with a texture and 1 with one colour.
- For corners the channels, the shift and the running of the coordinates are of the material; NUM_UVS can be higher, as the model has more, and VERTEXCOLOR is not quite certain.
- A map that is switched on without a texture (-1) counts as off. The compiler refuses it otherwise.
- For depth BLENDFACTOR_MAP is on with two normal maps and a mask or a second colour texture; without a mask its coordinates are those of that texture. When VERTEXALPHA_BLENDFACTOR counts was not found out but that it needs two normal maps, so both are listed.
- 116,121 materials give 6,229 keys without what the scene adds. In the most usual scenes 4,277 of them are not in the shipped file, not even convertible. A long list with rim light, ZSHIFT, fading and the variants of these has up to 30,820 more.

| first visit | held up the drawing | lit list | short list of materials | long list only | in none | variants | in the list of all |
|---|---|---|---|---|---|---|---|
| Kaidan | 16 | 13 | not counted | | | 113 | 109 |
| New Dawn | 47 | 0 | 31 | 9 | 7 | 32 | 25 |
| Blue Mountain (3050) | 3 | 3 | 0 | | 0 | 27 | 27 |

**Only the Blue Mountain is a blind test**: the rules were committed before its keys were looked at, and it was counted once. There the list of materials helped with nothing; the lists from the file had all 30. Later 801 of the then 5,078 of the short list were taken out, as they were switched on without a texture or do not compile; that changed none of these figures. New Dawn was in view when the rules were made, so its 31 of 47 say what the rules cover, not what they foretell. How likely first is right was blind, too: of the 27 variants 10 were in the first 5% of the order, 14 in 10%, 17 in 20%, 24 in 50%; of the 3 single forms none, 1, 1 and 3.

On a tour of five zones 138 new ones were identified: 111 variants, which `instance` has made on a thread of the client while the things are drawn singly, and 27 single forms, which hold up the drawing. 26 of the 27 are of the convertible kind.

### One that stands in

The question (2026-12-30): one shader was on no list, and the client made it on its drawing thread, 98 ms in a frame of 184 ms, with the game held to four slow cores. How can a shader nobody knows not stop the picture? Built as `nofreeze` (`addons/perf/standin.h`, `t_nofreeze.h`), not tried in the game.

**Leaving the thing out until it is there: no.** Depth, normals and shadows are drawn before the colour, and the light is worked out from them. Without its colour the thing is a dark hole with a shadow, and it may be one that warns.

**A quicker compile: not enough.** Forty keys of this computer with the game's compiler under Wine, on a busy computer: the levels of optimisation make no difference. Without optimisation it takes about half as long, 31 instead of 56 ms for the colour of models.

**The same shader under another key.** A key also tells of options its source does not look at: the place of a texture that is switched off, a detail in a vertex shader that has none. `DEAD` in `standin.h` lists them for the four groups of models, read from the sources. Tried on 156,496 shaders of the client's file, its own file and `variants.bin`: any two that mean the same by these rules are the same to the byte, no exception. The rules only count for sources with exactly these check values.

What this computer's client had made itself and that is neither in the client's file nor in `variants.bin` as it was that day. The place of the second gloss is what `second.h` does already:

| Group | Not on a list, and not by the place of the second gloss | The same under another key | One with less in it | None |
|---|---|---|---|---|
| ModelColorPass PS | 100 | 63 | 11 | 26 |
| ModelColorPass VS | 13 | 10 | - | 3 |
| ModelDepthPass PS | 8 | 4 | - | 4 |
| ModelDepthPass VS | 8 | 8 | - | 0 |

Of the 68 single ones in `missed.txt` that had held up the drawing, 55 had the same one there, 6 a plainer one, 7 none. So most of what is still missing needs no compiler at all. **The one of the question is among the 7:** the same shader is in the client's file, but its second gloss texture has to go to place 10, and `second.h` writes places up to 9 only (the name `Maps[10]` is a letter longer); and there is none that only lacks that texture. It was the only such one of 478 this computer has made, so it goes into `keys.h` and `second.h` stays as it is.

**One with less in it**, only for the colour of models. Without detail, rain, depth by shifting, gloss, a rim of light, reflection, a second layer, tint or light map, the least missed first; never with something the wanted one lacks. Constants, textures and what comes from the vertex shader were compared for all that were found: nothing is read that the client does not set. What decides whether a pixel is drawn has to be the same; so where parts are cut out the shifting stays, as it moves the edge. Things that are seen through, fade or dissolve get only the very same. What glows may only lack the second gloss and the rain, which do not touch the glow. For vertex shaders and for depth, too: otherwise the colour would not lie on the depth.

**Changing it.** The client's own function that puts code into an entry (0xE203B0) lets the old code go, and also the Direct3D object, if there is one; the next draw makes the object from the new code. We call it between two frames on the drawing thread, after the client's search has found the entry again. The object of before is kept for 300 frames, as the client compares what is set by its address.

### Could they be made before the game runs? (2026-12-30, an answer for the launcher, nothing built)

**Yes.** Everything it needs lies on the disk, even before the game has been started for the first time. The proof is our own test: `ONLY=check` and `ONLY=variants` of `test/findchat.sh` make the shaders with the same code, without the client, only from its files, and compared 9,242 of this computer with what the game had made: all the same to the byte. Only the three groups for models (colour, depth, first depth; pixels and corners) were tried in this way, and no others are in the lists.

What `ready` takes from the running client today, and where else it is:

| What | From the client | On the disk |
|---|---|---|
| Groups, their options and the places of these | nothing: read from the file already | `shader.cache.dx11` (index of 166 stages; 638 MB, only pieces of it are read) |
| Name of the source of a group | object +0x34 | `Data/prog/shaders.xml`, `VSFile` and `PSFile` |
| The sources, and the check value over each with all it includes | nothing: we work it out ourselves (`hashOf`) | `Data/prog` |
| Which options count | mask at +0x38 of a group | `shaders.xml`, `VSFlags` and `PSFlags`; the test reads them there. `shaders.dx11.xml` adds to it or replaces it, but has none of the three |
| Compatibility with DirectX 9 (a flag of the compiler) | byte +0x1A0 of the object | `shaders.xml`, `DX9Compatibility`. The test takes "true" for all three, as it stands there |
| Anti-aliasing chosen now | manager +0x138 | in the settings of the game in the user's folder; where was not looked at. Simpler: the addon writes down the last one it saw. Without it: none, as the ready-made ones have it, and the rest is made later |
| Whether `instance` is on | our own switch | `addon.ini` |
| Whether the graphics card can do it (11.0) | device +0x104 | not on the disk. Can be noted by the addon; before the first start the program would have to ask DirectX, or take it as given: every card of the last ten years can |
| Materials, keys others needed | nothing | in our DLL (`materials.h`, `keys.h`) |
| What the client has made itself | its list in memory | `shader.cache.dx11.local3`, same form as the large file |
| What was used in this session, so what comes first | its list in memory | `shaders.bin` for earlier sessions. Not known for this one, and not needed |
| The compiler | the DLL it has loaded | `d3dcompiler_43.dll` in the game's folder |

**What would have to change.** `swlpad_shaders.exe` is only the hand today: it gets each piece of work from the game through shared memory, and ends with it. The lists, the order, both files and the count are in the addon (`t_ready.h`).

1. The part that knows what is to be made (`load`, `openEvery`, `list`, `pull`, `write`, `keep`, the count) moves into a header of its own that takes its facts from a small set: stages with source, mask and check value, anti-aliasing, `instance`, the client's own shaders. The addon fills it from memory as today, a program of its own (`swlpad_shaders.exe all`) from the files as in the table. The reading of `shaders.xml` is in `test/readytwin.h` and would become part of it. About a third of `t_ready.h` moves; nothing in the way a shader is made changes.
2. **The addon must check, not trust.** It compares source, options and masks at each start anyway, so what was made with a wrong guess is not taken but made again. That stays the safety net.
3. **Only one may write.** Both files are held by whoever writes. Today a game that finds them held only reads for the whole session and makes nothing. So the program has to end when the game starts (an event with a fixed name that the core sets; it finishes the shader it is at, within some 0.1 s, or up to 2 s for one made the client's way), and the game has to try again for some seconds instead of once (`toWrite` already can, after a swap).
4. **Never while the launcher updates the game.** Sources and the large file may be exchanged then. Start only when the launcher offers to play, open the files so that they can still be replaced (`File` does), and work out the check values again at the end: if a source has changed, what was made with it is not taken by the game either.
5. It must not keep the launcher or Steam waiting: with the launcher closed and no game started within some seconds it ends. Under Proton Steam counts the game as running as long as any program of it runs. A button "Prepare shaders" with progress and "enough", next to Play, is clearer than doing it unasked.
6. The switch: only with Perf and `ready` on. Reading it from `swlpad.ini` and `addon.ini` is all it needs.

**Started from where?** From the launcher's process (it loads our `faultrep.dll`, which does nothing there today) or by the player, by a double click. Both work under Windows; under Proton only from the launcher, as a program started beside it would have another world of names. Not tried.

**What a first start ever could do:** everything on the lists, about 66,300 shaders. By what the login has shown (42,916 in 76.7 s with 23 threads) that is about two minutes on a computer with 24 threads, by the test's 22 minutes of one processor some 6 minutes with four. All that afterwards is still missing is what no list has. `keys.h` and the materials come with us, so nothing has to be learned first. **What it cannot do:** the driver's half. That begins only when the game hands the shader to DirectX.

**Is it worth it?** (Answered on 2026-12-31: not now, and if ever, then with a file of its own instead of two writers of one: [launcher.md](launcher.md#shaders-before-the-game-a-study-and-not-to-be-built-now).) The wait on the character list does the same work at nearly the same time. What the launcher adds: the time until the login is used as well, it can run during a coffee without the game, and no memory or processor is taken from the game. It would be a new program of ours beside the launcher, to be tested with updates of the game, which is the riskier half.

## What the pixels cost

On this computer nothing: the wait for the card is 0.02 to 0.3 ms a frame. All below is for weaker cards, read from the sources and not measured. Which part of a frame shadows, lamps, water and effects take on the card cannot be told from the sources; it needs timers on the card (`passes` times the processor only).

| what | in | verdict |
|---|---|---|
| shadow of the sun: up to 4 times 9 samples, again as many where two shadow maps blend | `lpp_sunlight`, `PCF.inc` | the most expensive one read. Already skipped by branches where a surface faces away or nothing is near. Fewer samples would change the edges of shadows |
| lamps with shadows: 8 or 9 samples for each pixel of each lamp | `dpp_light` | the shadow is looked up without a branch, also where the lamp hardly shines. `clip` before it stops pixels without light, how early depends on the driver. A branch keeps the picture; gain not known |
| a read of a 1x1 texture for 3D Vision, and a branch, in every pixel | `colp_model`, `lpp_sunlight`, `dpp_light` | useless without 3D glasses. Taking it out keeps the picture; gain surely small |
| detail texture: to gamma and back, two `pow` on three colours | `colp_model`, option DETAILMAP | needed, as the detail is added in gamma |
| rain: two noise samples, two `pow` | `colp_model`, option RAIN_SHADING | worked out also when the amount is 0, but only 53 of 1,025 vertex shaders used here have the option |
| hidden surfaces | `colp_model` | tested by depth before the shader runs, except where parts are cut out by a texture. Good |
| ambient shadow: 9 reads of depth | `ssao` | modest |

`half` in the sources means nothing to this compiler on DX11, all is worked out in full precision. Changing that needs another compiler and new shaders for everything.

To change a shader means handing the client other code for each of its thousands of variants. For a gain that nobody here can measure, none is proposed.

## What the graphics card could take over

| work | from a DLL? | why |
|---|---|---|
| bending figures (skinning) | done already | the vertex shader has the bones (option SKIN). What is left on the processor is moving the skeletons |
| particles | no | most of the time goes into particles that are models, which are objects of the world ([performance.md](../performance.md)) |
| visibility | no | Umbra draws, waits for the answer and decides the next step from it, on one thread |
| drawing equal things together | yes, exists | `instance`. The client ships the shader sources for it, but not one ready made: of all shaders in the shipped file none has the option |

## What does not help

- **Clearing `[0x2708F9D]`, so the client compiles in the background.** One byte, and it looks like the answer to finding 3. But the simpler shader drawn meanwhile is missing as well for 440 of the 496 pixel shaders and 787 of the 1,025 vertex shaders, and is made at once on the drawing thread. So most long frames stay and the work doubles. Repairing finding 1 does not change these numbers. The worker also holds 0x27090DC while it compiles, and the drawing thread needs that lock for the simpler one. And the picture changes: no gloss, wrong brightness for a moment.
- **Leaving a thing out until its shader is ready.** Its depth is drawn already, so there would be a dark hole; and it could be something that warns of an attack. What is done instead: [One that stands in](#one-that-stands-in).
- **Debug or unoptimised shaders:** there are none.
- **One copy for equal shaders in memory:** saves 105 of the 216 MB, finding 2 saves nearly all.

## Not reached

Which source file was changed. Which options cause `ReloadCache`. The sources of water, particles, depth of field, light shafts and colours were only skimmed. Changes of states and constants per frame, beyond what [drawing.md](drawing.md) has.

### When `shipped` is too slow

The client waits at most 10 ms for our reading thread. If that thread is held up, every shader asked for meanwhile is "too slow" at once, and the client makes it itself as it always did: slower, but right. So one stop counts for hundreds when hundreds are asked for in a row. In the test one stop of 60 ms made 934 of 934 too slow, none of them for another reason, and afterwards all 997 that this computer had made itself came the same to the byte. A test on a busy computer once said "383 of 997 are the same"; it counted those that came too late as different (2026-12-30).
