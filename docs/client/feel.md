# Where the client shakes its camera, and when a blow lands

Study of 2026-12-30, from the client's machine code (base 0x400000) and by running parts of it on made-up objects (`test/findfeel.cpp`). **Nothing of it has been seen in the game yet.** PROVEN: read in the code, or run. LIKELY: fits everything read. OPEN: only the game can tell. Built from it: "Shakes" and "Blows" of the addon `rumble`, see [rumble.md](../rumble.md).

## The shake

One object for the whole client, `ShakeCameraEffect_c` at 0x270CF30, table of functions at 0x195EA1C. PROVEN

| Field | What |
|---|---|
| +0x14, +0x18, +0x1C | its length, what is left of it, the time in which it fades (seconds) |
| +0x70 | its power, **1 to 4**. The client's own help for its scripts calls it "Shake power (1-4)" |
| +0x20, +0x24 | how fast, how far: 1 unless a script says otherwise |
| +0x30, +0x40, +0x50, +0x60 | how far and how fast in each direction |
| +0x04, +0x08, +0x0C, +0x10 | where it comes from, how near it is felt in full, how far it reaches after that |

- **It begins** in 0x4E36F0. Two callers: `CameraShakeGameAction` (0x7173D0, for your own character only, always at full strength) and the client's scripts (0x82D167, with a place and a reach). A new one replaces one that goes on only if its power is at least that of the old one, as far as that has faded
- **Each frame** 0x4E37F0, the first function of its table, moves and turns the picture by a sum of waves, as many as the power says, times the fading, times what is left at your distance (0x4E3510)
- **Which things in the game shake, how often and with what power** is OPEN. The log of the addon says it: `shake: power 3, 1.48 s, fades in 0.50 s, 100% of it here`
- `RollCameraEffect_c` (0x4E3C40) is a slow swaying, a state of the character. Not used: nothing hits you there
- `CritCameraShake` is no shake of this kind but plays an effect package at a critical hit (0xA0DA5C)

The addon puts its own function in front of 0x4E37F0 in the table. It calls the client's first and then only looks: if the time left has grown, a new shake has begun.

## The blow

[deaths.md](deaths.md) has the way of a result: put aside until the ability lands, then shown. All ways end in one function, 0xA05150 (ability in `ecx`, result in `eax`), called from three places. PROVEN

| Call | When |
|---|---|
| 0xA05358 | the ability lands ("onhit"), or ends: all that was put aside, one after the other |
| 0xA05CB5 | a shot of a channelled ability |
| 0xA05D9B | a result that comes after the ability has landed |

Of the result: +0x00 how much, +0x0C its kind (0, 1 and 8 take health), **+0x15 critical** (read at 0xA0DA69, where the client plays its effect for criticals), +0x40 at whom. Of the ability: +0x34 whose it is; `[character+0x32B]` is set for your own.

- So a blow can be felt in the frame in which the number appears and the enemy flinches, without going through the UI. PROVEN outside the game
- Lasting effects of yours: whether they come this way, or as results without an ability (0xA138B0 directly, then they are not felt), is OPEN
- Blows of your pets have another owner and are not felt. LIKELY
- **Hits on you** come the same way when somebody's ability lands on you, with "critical". The addon still takes them from your health, up to a tenth of a second later. That would be the next step

**Kind of weapon:** not looked for. The strength of a blow against your own usual one gives the same feel without a list, also for abilities that come later.
