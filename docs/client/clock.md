# The clock of a frame

Ideas 3 and 4 of [overlooked.md](overlooked.md), read before anything is built. Client v2.4, base 0x400000. PROVEN: read in the code. CALCULATED: simulated outside the game. OPEN: not known. The game was not touched.

**In short.** Whole milliseconds stay for movement, animation, camera and everything timed: they share one number, and it is sent to the server. Only the drawing thread's own step could be exact. That is provable, but it touches particles and a few fades, not what one sees as uneven. Not worth a switch. The later start of the main thread costs more frame rate than it may. What is really uneven while looking around is our own stick, see the end.

## The clock

- Object at 0x355D688, step function 0x9ACC70, called by the main loop at 0x4210D7 and by the loading picture at 0xAC7556. It asks `timeGetTime` until the value changes.
- 0x355D690 total in ms (64 bits), 0x355D698 total in seconds (double, made from the ms), 0x355D6A8 step in ms, **0x355D6B0 step in seconds** (float), 0x355D6B4 the step without time scale.
- The rounding is not lost: what one frame gets too much, a later one gets less. The sum is right to 1 ms.

## Who uses it

| Use | Where | Exact step? |
|---|---|---|
| World: one argument for all | 0x4211EA, 0xA2C0E5, playfield 0x526820, each object 0x526D7C | no, see below |
| Physics | 0x8DF3F0 from 0x526883 | no, same argument |
| Movement | character 0x9C32C0 adds the step to its own at +0x4F4; 0x52C580, object 0x51B850, vehicle 0x838070 | **no: goes to the server** |
| Animation | same +0x4F4, 0x52CC36, 0x8F9620 | no: some movement is taken from the animation (0x848230, 0x8F6400) |
| Camera | 0x5407C0, called by the character before it moves with the step and after with 0; 0x4D0DD0 | no: it follows the figure |
| Cooldowns, locks, timers, scripts, chat bubbles, item times | 0x355D698 and 0x355D690: 0x6309xx, 0x68B3xx, 0x9AB7E0, 0x780AA0 and others | no: total time, stays |
| Window interface | 0xB16950 (Flash), 0xB18AD7, 0x9ACE30 (values that glide, by the total) | no gain: Flash has its own frame rate |
| Sound | 0x84AA70, 0x9819D0 | no need |
| Loading picture | 0xAC7530 to 0xAC776C | no need |
| **Drawing thread** | own copies, set only in 0xC5FBA0 from the argument handed over at 0x421408: 0x256422C step, 0x2564230 total | **possible** |
| Drawing code that reads the main clock itself | 0xD84A46, 0xE02F0E (both limit the step and fade by it) | would stay as it is |

### What is sent

PROVEN. 0x83B000 (`Vehicle_t::UpdateServer`, only for the own figure) is called in every step of movement.

1. 0x8329D0 adds the step to 0x1B98CB0, the time since the last message, and moves on by the step the place where the server believes the figure to be.
2. It compares this with the true place. The result and the time (over 0.1, 0.2 or 1.5 s) decide *whether* a message goes.
3. The message `CharDCMoveIIR_t` (built at 0x83B8F5, sent by 0x51EF10) carries the place **and that sum of steps** (0x83B88C). Then the sum begins at 0.

So another step changes the content of messages and the moment they go. By our rule movement is out, even with the sum kept. Animation and camera hang on the same argument. Given a step of their own they would run apart from the figure by up to 1 ms of its way: a new unevenness in place of the old.

## How uneven it is now

CALCULATED, 40,000 frames each, their length spread by 0.3 ms. Error: how far the step is from the true length.

| Frames a second | usual error (rms) | 1 frame in 100 worse than |
|---|---|---|
| 60 | 2.5% | 5% |
| 90 | 3.5% | 8% |
| 118 | 5.0% | 10% |
| 144 | 5.6% | 13% |
| 200 | 7.8% | 18% |

- With an exact step the error is 0 for whoever gets it, and the sum differs by less than 1 ms.
- For the eye: at 118 fps the error is about 0.5 ms. A figure running 6 m/s (assumed) is then out by 3 mm, under one pixel at 5 m distance on a screen 1,920 wide.
- In the old recording the length changed by 4.05 ms from one frame to the next, with the clock's rounding 4.16 (starts known to 0.5 ms only). The frames themselves are the unevenness, not the clock.

## The drawing thread alone

**Provable.** The argument at 0x421408 goes nowhere but to the drawing thread's copy. The client's clock, world and messages would not be touched.

**What it would reach.** Particles (0xC60A30), and fades and counters at 0xC61146, 0xC7F508, 0xC888B3, 0xD339F0, 0xD52CF7, 0xD765E0, 0xDCF705. Not figures, camera, or anything one steers.

**Traps.**

- 0xD6F495 makes whole milliseconds of the step again, cutting off: 8.47 becomes 8 in every frame. It also compares it with the last one it kept, so an exact step changes its result. It would need the old number.
- Shader time (0x2564230) is a float made from the total. It moves in steps of 0.5 ms after 68 minutes, 1 ms after 2.3 hours, 2 ms after 4.6 hours. A fraction there is lost in a long session.
- Particles are not only decoration: some are ground markings. Their life would stay right in sum, but it would have to be shown.

**Judgement: do not build.** Under a pixel, on things nobody follows with the eye, with one reader to be kept apart. No frame rate.

## Idea 4: the main thread begins later

CALCULATED with 16,702 handovers of the old recording (170 s, 98 a second, before most switches). A frame in which the main thread comes too late is taken to be longer by just that time.

| Rule | Slept a frame | Too late | Frame time |
|---|---|---|---|
| shortest of the last 30 waits, minus 2 ms (as proposed) | 0.02 ms | 0.2% | +0.03% |
| shortest tenth, minus 1 ms | 0.6 ms | 3.1% | +0.4% |
| shortest quarter, minus 1 ms | 1.5 ms | 9.5% | +1.1% |
| the middle one, minus 1 ms | 2.7 ms | 31% | +3.3% |

- The wait jumps from frame to frame (a tenth under 0.9 ms, half under 3.3, a tenth over 6.4). The careful rule therefore sleeps almost never. The 2 to 4 ms hoped for cost 1 to 3% and more, and late frames are uneven ones.
- Our switches have changed both threads since. A new recording could give other numbers, but server messages (up to 15 ms) and model jobs (11 ms) cannot be foreseen in any.
- Messages of the server are handled (0x4210AE) before the clock and the input (0x8D91D0). A sleep before them would hold back warnings, so it could only stand between them and the input, and then the clock's step is older than the picture.
- Found later: while aiming, the camera's turn is not read with the messages but near the end of the main thread's work (0xFC71D0, see [movement.md](../movement.md#even-turning)). So for looking around there is even less to win.
- `limit` already gives less delay where the frame rate is capped.

**Judgement: do not build.** It works against the goal of more frames a second.

## Found beside it: our own stick is far more uneven

PROVEN in our source: `src/core.cpp` turns the camera by mouse movements, sent from a loop of our own with `Sleep(4)`, not once a frame. At 118 fps a frame gets one, two or three of them. CALCULATED for a stick held still, camera way of a frame against its length:

| Frames a second | loop of 4.1 to 4.6 ms, usual / 1 in 100 | loop of 5.0 to 5.2 ms | the client's clock |
|---|---|---|---|
| 60 | 10% / 24% | 13% / 26% | 2.5% / 5% |
| 100 | 20% / 38% | 12% / 49% | 4% / 9% |
| 118 | 14% / 49% | 28% / 43% | 5% / 11% |
| 144 | 31% / 43% | 35% / 59% | 6% / 13% |

At a turn of 90 degrees a second and 118 fps, 14% is 0.1 degree, about 2 to 3 pixels from frame to frame over the whole picture. That is three to six times the clock's part, and in the thing one looks at all the time. Measured since with a stand-in game under Wine (`test/look.sh`): the loop takes a little over 4 ms there, and at 118 fps the turn is off by 10%, in 1 frame of 100 by over 50%; with uneven frames by 23% and 64%. In the game itself it is not measured yet.

**What became of it.** Built as `EvenCamera`, on by default since 2026-12-30, see [movement.md](../movement.md#even-turning). Reading the client showed that the turn is not taken with the messages at 0x8D91D0 but later in the frame, at 0xFC71D0; so that is where the stick's share goes in.
