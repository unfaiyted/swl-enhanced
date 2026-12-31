# Rumble

The controller rumbles when something happens to you, and at each press in our menus. The core plays it, an addon decides what is felt. **Off by default. Felt in the game on 2026-12-30 (by cable): it works, but clicks in menus were sometimes missing.** After the repair nothing skips any more and Bluetooth works too, but it felt **weak**. So all patterns are stronger and longer now, see [Why it was weak](#why-it-was-weak). That is not felt yet.

## In short

- **DualSense by cable: works.** We already have the controller open for reading and writing; one report of 48 bytes plays the two motors.
- **DualSense by Bluetooth: works**, with the checksum it needs.
- **Xbox-style pads: built**, through `XInputSetState`.
- Nothing has to be installed and no udev rule is needed: Proton opens the controller for writing already, or our buttons would not work.
- The client has no rumble for gamepads of its own. It has shakes of the camera, which we follow, and support for amBX, an old system of lamps, fans and *rumblers* (see "Later").

## How it gets to the controller

| Way | What we send | Notes |
|---|---|---|
| DualSense, USB | output report `0x02`, 48 bytes | |
| DualSense, Bluetooth | output report `0x31`, 78 bytes: a number that counts up, `0x10`, the same 47 bytes, CRC-32 over `0xA2` and the report | padded to the longest report, as Windows wants it |
| others | `XInputSetState` | Proton passes it on through SDL or the kernel |

The 47 bytes begin with flags that say which of the following groups count. There are two ways, and we ask the controller once, when it is opened, for the version of its firmware (report `0x20`), as the kernel and SDL do:

- **The newer way**, from firmware 2.24 on and on every Edge: one flag, "motors in the newer way", and "motors instead of the fine haptics", with full values. Sony says it feels more like the older pads. (The kernel's limit is 2.21, SDL's 2.24; we take the stricter one)
- **The older way** for all others, or if the question is not answered: "motors as in older pads", with half the values, as SDL does

`swlpad.log` says which: `DualSense opened directly (USB, 64-byte reports), firmware 2.24, motors the newer way`. **All other flags are 0, so lights, player number, triggers, microphone and volume are not touched**; `test/mapper_test.cpp` checks every byte.

**What begins after silence is sent twice**, 8 ms apart. SDL found that a DualSense "takes 2 packets to stop audio haptics and start emulated rumble" ([its source](https://github.com/libsdl-org/SDL/blob/main/src/joystick/hidapi/SDL_hidapi_ps5.c)); with one, a short click could be swallowed inside the controller. Whether that happened here is not known: no test without the controller can show it. If it does, 8 ms of a click are lost, one more reason against very short ones. Sources: the kernel's [hid-playstation.c](https://github.com/torvalds/linux/blob/master/drivers/hid/hid-playstation.c), SDL's [SDL_hidapi_ps5.c](https://github.com/libsdl-org/SDL/blob/main/src/joystick/hidapi/SDL_hidapi_ps5.c). Described here, not copied.

**Under Proton** (read in the public source of Valve's Wine, branch `experimental_11.0`, not measured): `winebus` uses hidraw for the DualSense by default and opens it for reading and writing. A `WriteFile` with a known report number and at least its length goes straight to the controller; reading goes on meanwhile. By Bluetooth, Wine shortens the controller's reports until a program writes to it for the first time, then it passes them on in full; `ds::parse` knows both.

**Others who write to the same controller**
- The kernel's driver sends lights and the microphone's lamp, with its own flags, and motors only if a program asks the kernel for rumble. The two do not disturb each other.
- Steam may write too, if Steam Input is on for the controller. If it sends "motors 0" while ours run, ours end early. We repeat the order every 0.4 seconds for that reason. Not tried.
- Another program that plays the fine haptics is silenced while we rumble.

## Why it was weak

Judged on 2026-12-30 from the code, our log and the settings with which it was felt. Nothing was measured on a controller, so the order is inference.

| Suspected | Finding |
|---|---|
| Half the values in the older way | no: the log says firmware 6.30, "the newer way", which sends full values |
| Strength turned down | no: "everything" at 100, menus even at 200. A step in a menu was then already the light motor at 255, and still weak. **So more strength alone cannot be the answer** |
| Too short | **most likely the main cause**: 25 to 45 ms, while motors need 50 to 100 ms to get going, and the newer way of the DualSense is made to feel like such motors |
| Only the light motor | **the second**: steps, held steps, casts and weak blows had nothing of the strong one, or a quarter |
| Low values | for the rest: a light hit began at 70 of 255, a dodge at 60, an ordinary blow at 70 |
| Shakes far away | one in the log: power 3, 8 % of it here. That was 12 of 255 on the strong motor, which is nothing. The strength goes by the root of the share now: 51 |

What follows for the table: nothing shorter than 35 ms, a step 60 and a button 90; a kick at the beginning, stronger than what follows and on both motors; full strength where there is weight. A longer click does not make it later: it still begins with the press, and a quick next one ends it. The stretching for pads other than the DualSense is gone, as the patterns are long enough for them now.

**If it is still weak after that**, there is one more thing: the controller has a setting that weakens its motors in steps of an eighth, and any program can set it ([dualsensectl](https://github.com/nowrep/dualsensectl) calls it "attenuation": flag `0x40` in the second byte of flags, the low half of `reduce_motor_power`; a tool for Linux, no word from Sony). We do not touch it, so we would not notice if something had set it. Switching the controller off and on should clear it (not tried). Setting it to 0 ourselves is a few bytes, but the same byte holds the triggers' vibration, so it would be the first time that we change more than the motors.

## What the DualSense can do here

As of 2026-12-30, from public sources, not measured on a controller.

| | By cable | By Bluetooth | Here |
|---|---|---|---|
| Two motors, played by its fine actuators | yes | yes | built, in the newer way where it knows it |
| Fine haptics (sound on channels 3 and 4 of its USB sound device) | Proton supports it since 10.0-4, but only if the desktop shows the controller as **one device with four channels**. On some systems it does not, and the user has to change the sound setup | known only from taking it apart (reports `0x32`, `0x36`), not from Sony; not in Proton itself | designed, not built |
| Triggers with resistance | yes, 11 bytes each | yes | **not built** |

**Judged again on 2026-12-30, for "weak": neither is small and safe, so neither was built.** Fine haptics are the real step up: crisp clicks, a texture for a cast, left and right apart. They need a sound device with four channels, by cable only in practice, and must hand over to the motors and back. The proposal is below: first a small program of its own that plays three clicks through that device, tried once by cable with the game closed. Only if they are clearly better than the motors is the rest worth building. Bluetooth keeps the motors.

**Fine haptics, why not now.** On this computer the sound server showed no such device on 2026-12-30 (the controller may have been off). The volume of that device weakens the haptics, a device at rest may swallow the beginning, and while it plays, the motors must be off, because each silences the other. All that can only be tried with a controller in the hand. The motors do everything on our list. The design, if it is wanted:

1. A thread in the addon looks for a sound device "Wireless Controller" with four channels, best by the same container id as our HID device, and opens it shared, never exclusive (Wine refuses that), 48 kHz, four channels, 1 and 2 always silent.
2. The language stays: each step {strong, light, ms} becomes a wave, strong 60 Hz left, light 170 Hz right, with a sharp beginning of 5 ms. So one table serves both.
3. Any doubt goes back to the motors at once: no device, no four channels, an error, the buffer not taken for 50 ms, Bluetooth. Before the first wave the flags for the motors are taken back, and the other way round.
4. A silent stream only while the addon is on, and closed after some seconds without anything.

**Triggers, why not.** The effect is technically easy (a click point: `25`, start and end, strength; off: `05`). But the controller keeps it until somebody takes it away. Nothing of ours runs after a crash or when the game is killed, and neither the kernel nor SDL clears it. It would stay until our next start. "Gone after a crash" cannot be promised, and L2 and R2 are held all the time here. So it is left out, and there is no switch for it.

## When the motors stop

Whatever plays has an end in itself: 2 seconds at most for one pattern, and after 3 seconds without a pause everything stops for half a second. On top of that they stop at once when

- the game is not the window in front, or has drawn no picture for 0.7 seconds (it hangs, loads or is crashing)
- the client leaves the world: a loading screen, or back to the characters. Until the next one is there, only our menus are felt
- the addon is switched off, reloaded, or the core is replaced or closed
- the UI dies: it only reports events, so nothing new comes; the heartbeat ends by itself after 20 seconds

A click ends in the same way: it is a pattern like all others. A stop is sent twice. Losing the controller forgets everything. **The one gap:** if the game is killed in the very moment a pattern plays, nobody is left to send the stop, and the DualSense may go on until it is told otherwise. Pull the cable or switch it off (hold PS for ten seconds). Patterns are short to keep that unlikely.

## Buttons in our menus: why clicks were missing

Until 2026-12-30 a press went from the core to `state.xml`, to the UI, back as a line in `ClientLog.txt`, to the addon and only then to the motors. Measured with the real DLL, a stand-in controller and a stand-in for the UI (`test/clicks.sh`, on a busy computer):

| 108 presses: slow, quick, in turn, two buttons, held | Felt | From the press to the order for the motors, middle of each kind |
|---|---|---|
| before, UI at 60 pictures a second (107 presses) | 85 | 50 to 70 ms |
| before, at 30 | 90 | 72 to 92 ms where it was not blurred by missing ones |
| click from the core, but still with cause 1 below, four runs | 416 of 432 | 0 to 1 ms |
| **now**, five runs, three at 60 and two at 30 | **540 of 540** | **0 to 1 ms, at most 11; 12 to 16 if the click before it still plays**, as the gap comes first |

The answer of the UI and the log are played by the test, so the real delay in the game before is not known. After, neither has a part in it. What the controller needs until it moves comes on top, and is not known either.

What swallowed them:

1. **Everything that played was thrown away when a picture was drawn at the wrong moment.** The motors stop when the game draws nothing for 0.7 s. The controller thread took the time, then compared it with the time of the last picture; if one was drawn in between, the difference was below zero, which counted as "49 days ago". It hit about 4 of 100 clicks here, at any pace, and also every other pattern that was playing. This one was found last, and fits "sometimes skips" best (inference)
2. **One place for one value.** Each line of the UI replaced the last one of its kind, and the addon looked once a frame. Two presses in one reading of the log (every 40 ms) were one click. In the test this was most of it
3. **The strongest wins, per motor.** A click that came while the last one still played (45 ms) was the same strength, so nothing changed. When one arrived late and the next early, two became one
4. **A direction held:** 70 ms from step to step, 45 of them click. The 25 that were left are too few to feel two things: guidelines ask for 50
5. **Screens that did not count:** the map, the chat, the quest list and the game's small windows gave none, nor did the press that closes a window or opens one of those
6. **Perhaps the controller itself**, see "sent twice" above. Inference

Not the cause: the 3 seconds without a pause, the number of voices, the halved strength.

**Now the core gives the click in the round in which it reads the press** (`src/click.h`), if one of our screens has the buttons. A new click ends the last one with 12 ms of silence, and comes on top of whatever else plays. Each step of it counts from when the controller was really told, so a round that takes long, or a controller that is busy, cannot swallow one (`test/mapper_test.cpp` tries it with rounds up to 60 ms late). The UI only corrects (`ui/SwlPadTouch.as`), and says nothing for an ordinary press:

| | |
|---|---|
| refused | two pushes, after the click |
| it worked (bought, saved, learnt) | a light and a firmer tap, after the click |

Where a direction leads nowhere there is still a click, as before.

## How it is built

- `src/dualsense.h`: the bytes. `src/hidpad.h`: sends them without ever waiting. `src/rumble.h`: mixing (the strongest wins, per motor; clicks on top) and when to write; no Windows in it. `src/click.h`: which presses are felt. `src/motors.h`: the service. Only the controller thread writes. While nothing rumbles it costs a lock and a comparison per round, and **before the first rumble nothing at all is written to the controller**.
- `host->rumble(host, steps, count)` and `host->feel(host, what, steps, count)` for native addons, see [addons.md](addons.md). Each addon owns what it plays.
- `ui/SwlPadFeel.as` reports events as `data` lines, only while this addon is on, and no names. `ui/SwlPadTouch.as`: the corrections for menus.
- `addons/rumble`: `patterns.h` is the table to tune, `feel.h` decides about events, `blows.h` about blows and shakes, `site.h` has the two places in the client ([client/feel.md](client/feel.md)), `addon.cpp` connects. With "Blows" and "Shakes" off nothing of the client is touched.

**How quick**

| | From | To the order for the motors |
|---|---|---|
| Buttons | the core sees the press | 0 to 1 ms, or 12 to 16 right behind another click; measured with stand-ins. Before: about 50 to 90 |
| Blows, shakes | the client shows them | the next round of the controller thread, about 5 ms, worked out |
| Hits on you, dodge, finds | the client knows of it | 60 to 130 ms, worked out: gathered for 40, read every 40, the next picture |

## The language

What good games do, and what follows for our table. Sources read on 2026-12-30; most numbers come from phones and laboratories, none from a DualSense, so the hand has the last word.

| Rule | Source | Here |
|---|---|---|
| Often means faint, rare means strong. Too much numbs the hands, and then people switch it off | [Android](https://developer.android.com/develop/ui/views/haptics/haptics-principles) | steps in menus are mostly the light motor; both at full strength only for heavy hits and dying |
| The best is missed when it is off, not noticed while it is on | [Apple](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) | casts, which would play all the time, are off |
| Up to about 30 ms it is a click, longer a buzz | [study](https://pmc.ncbi.nlm.nih.gov/articles/PMC11814341) | in the hand 35 ms was too weak here, so a step has 60 and a button 90, falling off, to stay a click |
| Motors with a weight need 50 to 100 ms to get going. So for short things raise the strength, not the length | [Texas Instruments](https://ti.com/lit/pdf/slyt483) | our first table followed this only by half: short, but not strong. Now each short pulse begins with a kick, and none is shorter than 35 ms |
| 50 ms between two pulses, and strengths at least 1.4 times apart | [Android](https://developer.android.com/develop/ui/views/haptics/custom-haptic-effects) | few levels; kinds differ by motor and rhythm first. A held direction leaves 32 ms: fainter, but still one after the other |
| Keep the top for the worst threats | [Returnal](https://blog.playstation.com/2021/05/13/how-housemarque-created-returnals-immersive-dualsense-controller-effects/) | hits on you are stronger than blows of yours |
| No long or overlapping effects; after a rest it is felt more | [Meta](https://developers.meta.com/horizon/design/haptics-best-practices/) | shakes fall to about half after a quarter of a second; one ability that hits five is one push |
| Under 50 ms after the press it belongs to the press | [Microsoft](https://microsoft.design/articles/haptics-design-and-implementation/), [thesis](https://theses.gla.ac.uk/7075) | clicks start in the core |
| Off, a strength, and each kind by itself; never the only sign of anything | [Xbox](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/110), [Game Accessibility Guidelines](http://gameaccessibilityguidelines.com/include-toggle-slider-for-any-haptics/) | five groups, each with a strength |

Big games do not make one feel for each ability either: they drive a few from values of the game, as here by the strength of the blow.

| Group | Event | Strong / light, ms | How to know it |
|---|---|---|---|
| Menus | a step | 90/255 30, 0/200 30 | a high tick |
| | the same, held | 0/210 38 | fainter, 14 a second |
| | a button | 220/255 45, 140/130 45 | both motors, firm |
| | back, closed | 190/0 45, 90/0 30 | low only, soft |
| | nothing more there (not used yet) | 150/0 45 | dull |
| | refused | 230/0 55, pause 60, again | two low knocks: no |
| | it worked | 0/190 40, pause 60, 170/255 65 | light, then firm: yes |
| Hits | light, medium, heavy | 180/170 35, 90/80 45; 255/200 60, 160/100 80; 255/255 180, 200/110 120, 110/50 120 | one piece that fades: 80, 140, 420 ms |
| | heartbeat | 210/0 80, pause 100, 140/0 80 | low, two beats, again and again |
| | dying | 255/255 200, then falling over 0.9 s | the longest |
| | dodge | 0/170 45, 50/255 70, 0/130 45 | a swish: the light motor swells and goes |
| | dodge ready again | 0/140 35, pause 55, 0/230 40 | two high taps, rising |
| Blows | weaker than your usual (under 55 %) | 0/140 35 | a touch |
| | usual | 90/220 45 | a tap |
| | stronger (from 1.7 times): your strong abilities | 255/230 60, pause 50, 150/0 60 | a punch with a low echo |
| | critical | 180/255 50, pause 50, 0/255 50 | a crack with a high echo |
| | a cast at 1/4, 1/2, 3/4 | 0/110, 0/160, 0/225, each 35 | builds up; the blow itself is the end |
| Shakes | power 1, 2, 3, 4 | strong motor 92, 130, 182, 255, not quite half of it on the light one, uneven | as long as the picture, 2 s at most; weaker with distance |
| Finds | rare find | 0/160 50, 0/210 50, 160/255 150 | tap, tap, push |
| | quest done, new level | 50/140 110, 110/200 130, 200/255 200, 80/110 90 | one long swell |

Above 100 % the quiet patterns still grow, but what is at 255 already cannot, so kinds come closer together. 100 is where they differ most.

A blow is felt at most every 120 ms, and at two thirds if they come quicker than every 260. If something stronger plays on the same motor, that wins.

## Ideas, ranked by worth against effort

Strength as strong motor / light motor, 0 to 255. "Known by": **S** a signal or value of the game's Flash interface, **U** our UI knows it already, **C** something in the client itself. Only what your own screen shows anyway is used.

| # | Event | Known by | Sure? | Pattern | Default |
|---|---|---|---|---|---|
| 1 | **Being hit**, by the share of your health lost | U health every picture | yes; barrier and absorbed damage do not count | light under 8 %, medium under 20 %, heavy above: see the table above | built, on |
| 2 | **Low health** in a fight | U | yes | heartbeat, quicker the lower | built, on |
| 3 | **Dying** | S `IsDead` | yes | fading over 0.9 s | built, on |
| 4 | **Dodge**, and ready again | U hidden effect of the dodge | yes | a swish; two rising taps | built, on |
| 5 | **Rare find** (Epic and up) | U our loot list | yes, up to a second late | two light taps and a push | built, on |
| 6 | **Stunned, rooted, knocked down** | S `SignalStateAdded`, `CharacterState` (impaired, hindered) | likely | 200/60 120 ms, then weak 60/0 while it lasts, 1 s at most | on |
| 7 | **Ultimate ready** | S energy, `e_AnimaEnergy` is full | yes | rising 0/60, 0/120, 80/200, 70 ms each | on |
| 8 | **Large enemy cast at you begins** | S `SignalCommandStarted` of your target, also uninterruptible ones | only your target; whether it is meant for you is not known | two pulses 0/140 40 ms | off |
| 9 | **Camera shakes** (explosions, quakes, giants) | C class `ShakeCameraEffect_c` | yes, outside the game | follows its power, length and distance | built, off until tried |
| 10 | **Critical hit on you** | S `GlobalSignal.SignalDamageNumberInfo`: kind of result, and whether it goes to you or from you | likely; whether it still comes with damage numbers switched off is unknown | one step stronger than 1 | on |
| 11 | **Quest done, level up** (built), achievement, lore | S `SignalMissionCompleted`, level, `SignalTagAdded` | yes | see the table above | built, on |
| 12 | **Your own blows, and critical ones** | C the client's own way of showing results | yes, outside the game | see the table above | built, off until tried |
| 13 | **Weapon's resource full** | S `Resource.SignalResourceChanged` | yes | 0/90 30 ms, once until it was used | off |
| 14 | **Your cast interrupted** | S `SignalCommandAborted` | yes; also when you stop it by walking | 90/0 40, pause, 90/0 40 | off |
| 15 | **Group invitation, queue ready, message to you** | S `SignalTeamInvite`, group finder; U chat | yes | 0/80 40, pause, 0/80 40 | invitations on, messages off |
| 16 | **Buttons in our menus**, and "not possible" | U `SwlPadSound` | yes, from the core | see the table above | built, on |
| 17 | **Coming back to life** | S `SignalCharacterAlive` | yes | 40/60 rising over 0.4 s | off |
| 18 | **Standing in a marked area** | nothing found: the areas are drawn in the world and no signal speaks of them | no | - | - |
| 19 | **Jumping, landing, mounting, sprint** | position every picture; mounts and sprint are effects | landing is a guess from the height | 90/0 40 ms | off |
| 20 | **Cutscenes** | S `Camera.SignalCinematicActivated` | yes | nothing: rather keep quiet in them | - |

Left out on purpose: enemies near you, somebody aiming at you, things you have not found yet. The game does not show them, so rumble must not tell. For 18 that also holds if a way is found: only for areas that are drawn.

Things that would annoy are off: your own criticals, resources, menus, every heal, every step.

## Plan

1. **Built:** output, service, clicks from the core, hits, blows, shakes, rewards, `/rumble test`, a strength for each group.
2. **Now:** the test below; tune `patterns.h`.
3. Hits on you at the moment they land, with "critical", in the way of the blows ([client/feel.md](client/feel.md)). Then "Being hit" is quick, too.
4. Signals: 6, 7, 15, 14.
5. Rumble for Lua addons (`swl.rumble`).
6. Only if wanted: fine haptics by cable.

## Later: a dull push where nothing more comes

The DLL is ready for it (`click.h`: one push, then silence in that direction, tested). What is missing is a UI that knows when a press did nothing. Tried on 2026-12-30: comparing all numbers of a screen before and after the press. It was right for a slider in the settings, but in lore, mail and the game's small windows the picture moved while the numbers did not, and a wrong push also silences the direction. Each window would have to say it itself.

## Later: amBX

The program contains the whole runtime of amBX (`amBXCreateInterface` is even exported) and a manager that starts named events, some of them **bound to sounds**, and reads them from `amBX/ambx.xml`. We found no such file in the installation. If the manager still runs, a list of our own could name sounds, and we could learn of explosions or monsters' roars without looking for them. Only names were read so far.

## Open questions

- Does the client's health value change at once with the hit, or in steps?
- Does anything (Steam, the desktop) write to the motors as well?
- Are 35 to 90 ms with a kick enough on a DualSense, or is something weakening its motors ([Why it was weak](#why-it-was-weak))?
- Which things shake the picture, and with what power?

## What only the game can show

How it feels; the DualSense Edge; Windows; whether Proton answers the question for the firmware; that the lights stay as they were.

## The test

The controller in your hands, in a safe place. **First set "Strength: our menus" back to 100** if you had raised it. One thing after the other.

1. Main menu > Addons > **Rumble** > "Try it" > Menus. The chat names each one before it plays. Can you tell step, button, back, refused and "it worked" apart? Strong enough, or too much for a menu? Then "Try it" for hits and blows, without looking at the chat.
2. In a long list: tap down quickly, twenty times. Then hold it. **No step may be missing.** If one is, was it at the beginning after a rest, or in the middle?
3. The map, the chat and the quest list, and closing a window: they click now, too.
4. Only then "When the picture shakes" on, and go where the game shakes. Does it begin with the picture? Too long?
5. "When your blows land" on, and fight something easy with a quick and with a heavy ability. Do you feel it when the number appears? Tiring after five minutes? Then lower "Strength: your blows and casts".
6. Alt+Tab while something plays: it stops at once. Lights and player lamps never change.
7. `swlpad.log`: the line `DualSense opened directly` has the firmware and which way; lines `[rumble] shake: power` say what shook. Those help with tuning.

If the motors ever stay on: `/rumble stop`, or pull the cable.
