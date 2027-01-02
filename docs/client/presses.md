# Presses without a file in every step

A design from 2027-01-01. **Nothing of it is built or tried**; what is not proven says so. Today: [architecture.md](../architecture.md), "DLL to UI", and [U4](uicode.md#u4-statexml).

**Now.** The DLL writes `state.xml` on its own thread, only when something has changed. The UI cannot know that, so it loads the file in every step. On a Steam Deck that is 0.33 ms a step, 25 ms of each second together with the reading, nearly always for nothing. It is a steady cost and seldom a hitch: 2 steps of 9 to 10 ms in 107 s. At most about 20 of the 25 ms can be won.

**The ways**

| way | what speaks for it | what speaks against it |
|---|---|---|
| 1. **A variable of the client as a bell, the file stays the letter** | our UI already hears such variables (`SignalChanged`), and that costs nothing while nothing rings. The DLL changes one variable, and only the thread that does everything else with it touches it | the client's own function for it has to be found (the one behind `DistributedValue.SetDValue`) and recognised by its bytes, like those of `direct.h`. It is not known yet |
| 2. the same, with the whole line of `state.xml` in the variable | no file at all | whether a text of 400 letters passes unharmed is not known. A second step after 1, not a first |
| 3. a call into our movie (`Invoke`) | as quick as can be | needs the address of a movie that goes with every `/reloadui` and every change of place; called at the wrong moment the game crashes |
| 4. a key nobody uses | needs nothing of the client | out: keys we press never reach Flash |
| 5. reading less often | simple | out: every press would come later |

**Proposed: way 1.** After writing the file the DLL puts its number (`s`) into a variable, `SwlPadNews`, which our UI has made and listens to. Our wrapper around `PeekMessageA` runs on the client's main thread, so that is where it is set, never on ours. The UI then loads the file, and again in the next two steps, as it does now for a file caught half written. What today hangs on the loading but has to go on in every step (the pointer, lines that wait, the place on the ground: `SwlPadState.same`) is called from `frame()` with the last values.

**Risks**

- **A press could come a frame later than now.** This decides it. Today a file written just before the scripts run is seen by them; the bell waits for the client's next look at its messages. Whether that look comes right before the scripts is likely, not proven. If presses get later by the measurement below, the bell has to ring right before the client runs its scripts (one more place in its code), or it is not built.
- A variable set while the client is loading, leaving or putting up a cutscene. It rings only in the world, after the UI has said that it listens.
- The client could save the variable or send it to the server. It is made without "persistent", and the trial looks for it in the saved settings.
- Another build of the client: the bytes are not found, and all stays as it is today.

**Back to the file, by itself.** The UI goes on loading the file four times a second, whatever the bell does. If it finds a number there that no bell has told of for more than two steps, it loads in every step again until the next start, and says so once in the log, for the problem report. It also does so for the first second after each start, and always if the DLL does not say in the file that it has a bell. So the worst that a broken bell can do is one press a quarter of a second late. A switch turns it off.

**What the test world has to show,** in this order: 1. Is the function there, and does a variable set by it reach `SignalChanged`? 2. A hundred presses each way: time from the button to the line in our UI, the middle and the slowest. The new way must not be slower in either. 3. Reload, change of place, cutscene, death, character list: does the bell come back each time? 4. Bell switched off in the middle: does the UI notice? 5. What a step costs then, and only after that the Deck.
