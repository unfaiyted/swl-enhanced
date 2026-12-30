# Rumble

The controller rumbles when something happens to you. The core plays it, an addon decides what is felt. **Built, off by default, and not yet felt by anybody**: everything below the line "in the game" is still to be tried.

## In short

- **DualSense by cable: possible, and built.** We already have the controller open for reading and writing; one report of 48 bytes plays the two motors.
- **DualSense by Bluetooth: built**, with the checksum it needs, but nobody has tried it.
- **Xbox-style pads: built**, through `XInputSetState`.
- Nothing has to be installed and no udev rule is needed: Proton opens the controller for writing already, or our buttons would not work.
- The client has no rumble for gamepads of its own. It has a class for camera shakes, and support for amBX, an old system of lamps, fans and *rumblers* (see "Later").

## How it gets to the controller

| Way | What we send | Notes |
|---|---|---|
| DualSense, USB | output report `0x02`, 48 bytes | |
| DualSense, Bluetooth | output report `0x31`, 78 bytes: a number that counts up, `0x10`, the same 47 bytes, CRC-32 over `0xA2` and the report | padded to the longest report, as Windows wants it |
| others | `XInputSetState` | Proton passes it on through SDL or the kernel |

The 47 bytes begin with flags that say which of the following groups count. We set two flags, "motors as in older pads" and "motors instead of the fine haptics", and the two motors behind them. **All other flags are 0, so lights, player number, triggers, microphone and volume are not touched**; `test/mapper_test.cpp` checks every byte. We halve the values, as SDL does, because this older way plays about twice as strong as an Xbox pad. Newer controllers also know a finer way (another flag, firmware 2.21 or 2.24 and up, the sources differ); that needs a question to the controller at the start and is left for later. Sources: the kernel's [hid-playstation.c](https://github.com/torvalds/linux/blob/master/drivers/hid/hid-playstation.c), SDL's [SDL_hidapi_ps5.c](https://github.com/libsdl-org/SDL/blob/main/src/joystick/hidapi/SDL_hidapi_ps5.c). Described here, not copied.

**Under Proton** (read in the public source of Valve's Wine, branch `experimental_11.0`, not measured): `winebus` uses hidraw for the DualSense by default and opens it for reading and writing. A `WriteFile` with a known report number and at least its length goes straight to the controller; reading goes on meanwhile. By Bluetooth, Wine shortens the controller's reports until a program writes to it for the first time, then it passes them on in full; `ds::parse` knows both.

**Others who write to the same controller**
- The kernel's driver sends lights and the microphone's lamp, with its own flags, and motors only if a program asks the kernel for rumble. The two do not disturb each other.
- Steam may write too, if Steam Input is on for the controller. If it sends "motors 0" while ours run, ours end early. We repeat the order every 0.4 seconds for that reason. Not tried.
- Another program that plays the fine haptics is silenced while we rumble.

**Two other things the DualSense can do**

| | Realistic here? |
|---|---|
| Fine haptics | Later, by cable only. They are sound: channels 3 and 4 of the controller's USB sound device. It would need a 4-channel sound stream of our own from inside the game, and Proton's support for that is recent and changing. By Bluetooth: no public, stable way that we know of. The motors do nearly everything on the list below |
| Triggers with resistance | Technically easy, the same report with two more flags and 11 bytes for each trigger. But L2 and R2 hold our hotbar layers all the time, so resistance would tire the fingers, and it stays on after a crash. At most a light click point, as an experiment |

## When the motors stop

Whatever plays has an end in itself: 2 seconds at most for one pattern, and after 3 seconds without a pause everything stops for half a second. On top of that they stop at once when

- the game is not the window in front, or has drawn no picture for 0.7 seconds (it hangs, loads or is crashing)
- the addon is switched off, reloaded, or the core is replaced or closed
- the UI dies: it only reports events, so nothing new comes; the heartbeat ends by itself after 20 seconds

A stop is sent twice. Losing the controller forgets everything. **The one gap:** if the game is killed in the very moment a pattern plays, nobody is left to send the stop, and the DualSense may go on until it is told otherwise. Pull the cable or switch it off (hold PS for ten seconds). Patterns are short to keep that unlikely.

## How it is built

- `src/dualsense.h`: the bytes. `src/hidpad.h`: sends them without ever waiting. `src/rumble.h`: mixing (the strongest wins, per motor) and when to write; no Windows in it. `src/motors.h`: the service. Only the controller thread writes. While nothing rumbles it costs a lock and a comparison per round, and **before the first rumble nothing at all is written to the controller**.
- `host->rumble(host, steps, count)` for native addons, see [addons.md](addons.md). Each addon owns what it plays.
- `ui/SwlPadFeel.as` reports events as `data` lines, only while this addon is on, and no names.
- `addons/rumble`: `patterns.h` is the table to tune, `feel.h` decides, `addon.cpp` connects.

**How quick:** the UI gathers hits for 40 ms, the core reads the log every 40 ms, then comes the next picture. Expect 60 to 130 ms after the client knows of it. Good enough for a hit, too slow for the click of a button; that would have to start in the core.

## Ideas, ranked by worth against effort

Strength as strong motor / light motor, 0 to 255. "Known by": **S** a signal or value of the game's Flash interface, **U** our UI knows it already, **C** something in the client itself. Only what your own screen shows anyway is used.

| # | Event | Known by | Sure? | Pattern | Default |
|---|---|---|---|---|---|
| 1 | **Being hit**, by the share of your health lost | U health every picture | yes; barrier and absorbed damage do not count | under 8 %: 70/150 50 ms; under 20 %: 170/150 80 ms; above: 255/220 140 ms, fading | built, on |
| 2 | **Low health** in a fight | U | yes | heartbeat 130/0 70 ms, pause, 90/0; quicker the lower | built, on |
| 3 | **Dying** | S `IsDead` | yes | 255/120 fading over 0.85 s | built, on |
| 4 | **Dodge**, and ready again | U hidden effect of the dodge | yes | 60/150 45 ms; 0/110 35 ms | built, on |
| 5 | **Rare find** (Epic and up) | U our loot list | yes, up to a second late | two light taps and a push | built, on |
| 6 | **Stunned, rooted, knocked down** | S `SignalStateAdded`, `CharacterState` (impaired, hindered) | likely | 200/60 120 ms, then weak 60/0 while it lasts, 1 s at most | on |
| 7 | **Ultimate ready** | S energy, `e_AnimaEnergy` is full | yes | rising 0/60, 0/120, 80/200, 70 ms each | on |
| 8 | **Large enemy cast at you begins** | S `SignalCommandStarted` of your target, also uninterruptible ones | only your target; whether it is meant for you is not known | two pulses 0/140 40 ms | off |
| 9 | **Camera shakes** (explosions, quakes, giants) | C class `ShakeCameraEffect_c`; the client also has a setting-like name `CritCameraShake` | found by name only; its values and place must be found as in `zoom.h` | follow its strength on the strong motor | on, once it works |
| 10 | **Critical hit on you** | S `GlobalSignal.SignalDamageNumberInfo`: kind of result, and whether it goes to you or from you | likely; whether it still comes with damage numbers switched off is unknown | one step stronger than 1 | on |
| 11 | **Quest done, level up, achievement, lore** | S `SignalMissionCompleted`, level, `SignalTagAdded` | yes | 0/120 60, pause, 0/160 60, 80/200 160 | on |
| 12 | **Your own critical hits** | S as 10 | likely; many a second with some weapons | 0/70 25 ms, at most 4 a second | off |
| 13 | **Weapon's resource full** | S `Resource.SignalResourceChanged` | yes | 0/90 30 ms, once until it was used | off |
| 14 | **Your cast interrupted** | S `SignalCommandAborted` | yes; also when you stop it by walking | 90/0 40, pause, 90/0 40 | off |
| 15 | **Group invitation, queue ready, message to you** | S `SignalTeamInvite`, group finder; U chat | yes | 0/80 40, pause, 0/80 40 | invitations on, messages off |
| 16 | **Buttons in our menus**, and "not possible" | U `SwlPadSound` | yes, but late: better from the core | 0/120 45 ms (0/70 for 20 ms was not always felt); 90/0 twice | built, off |
| 17 | **Coming back to life** | S `SignalCharacterAlive` | yes | 40/60 rising over 0.4 s | off |
| 18 | **Standing in a marked area** | nothing found: the areas are drawn in the world and no signal speaks of them | no | - | - |
| 19 | **Jumping, landing, mounting, sprint** | position every picture; mounts and sprint are effects | landing is a guess from the height | 90/0 40 ms | off |
| 20 | **Cutscenes** | S `Camera.SignalCinematicActivated` | yes | nothing: rather keep quiet in them | - |

Left out on purpose: enemies near you, somebody aiming at you, things you have not found yet. The game does not show them, so rumble must not tell. For 18 that also holds if a way is found: only for areas that are drawn.

Things that would annoy are off: your own criticals, resources, menus, every heal, every step.

## Plan

1. **Built:** output, service, addon with 1 to 5 and 16, `/rumble test`, tests.
2. **First evening:** the test below; tune `patterns.h`.
3. Signals: 6, 7, 10, 11, 15, 14. One evening of work each at most, all in `SwlPadFeel.as` and the two tables.
4. The camera shake (9): find the class by its name as `chat.h` does, read the running effect, hand its strength to the service. The most promising one, since the game's designers chose the moments.
5. Rumble for Lua addons (`swl.rumble`), and menu clicks from the core.
6. Only if wanted: the newer motor mode, a click point in the triggers, fine haptics by cable.

### Later: amBX

The program contains the whole runtime of amBX (`amBXCreateInterface` is even exported) and a manager that starts named events, some of them **bound to sounds**, and reads them from `amBX/ambx.xml`. We found no such file in the installation. If the manager still runs, a list of our own could name sounds, and we could learn of explosions or monsters' roars without looking for them. To be looked at after step 4; only names were read so far.

## Open questions

- Does the client's health value change at once with the hit, or in steps?
- Does anything (Steam, the desktop) write to the motors as well?
- Do other DualSense firmwares play this older mode the same way?
- Do hits feel late?

## What only the game can show

That anything is felt at all; how strong; the delay; Bluetooth; the DualSense Edge; Windows; whether Proton really lets reading and writing go on side by side without lost button presses; that the lights stay as they were.

## The first test

By cable, the controller in your hands, in a safe place.

1. Install this branch's build as usual, then restart the game or let the core reload.
2. Main menu > Addons > **Rumble**: on. Look at the light bar and the player lamps: they must not change, now or later.
3. Type `/rumble test`. The chat names each of the ten patterns a second before it plays. Note which are too weak, too strong or feel wrong. `/rumble test heavy` plays one again.
4. Type `/rumble test dead` and press Alt+Tab at once: it must stop. Then again, and switch the addon off while it plays.
5. Fight something easy: do hits feel in time? Dodge: a tick when it happens, a softer one when it is ready again. Move the sticks and press buttons during all this: nothing may stick or get lost.
6. Let your health fall below 30 percent in a fight: a heartbeat, for 20 seconds at most.
7. `swlpad.log`: `DualSense opened directly` must not say `no rumble`, and there should be no line `the controller takes no orders`.

If nothing is felt, that log and whether Steam Input is on for the game are what we need to know. If the motors ever stay on: `/rumble stop`, or pull the cable.
