# The question about old graphics drivers

Read in the program (`SecretWorldLegendsDX11.exe`, addresses with the image base 0x400000). Ours is `src/driverask.h`, the test `test/driverask.sh`.

**At every start, not only at the first.** Nothing in it asks whether the game has run before:

1. The window gets its graphics (0x417EC0). That first makes the DXGI factory (0xC5D080), then looks at each card (0xC73D26) and makes two flags anew (0xC72710).
2. **The number of the driver.** NVIDIA: from NVIDIA's library (NvAPI). AMD: from `atiags.dll` in the game's folder, which asks AMD's library. If there is no answer, the number is 0. Any other card, such as Intel's: no check.
3. **Outdated** (0x2564253): the number is lower than `MinimumDriver_Seven_...` in `Data/Gui/Default/Variables.xml`, that is 304.42 (NVIDIA) or 12.6 (AMD, as 898), both from 2012. **Very outdated** (0x2564264): only NVIDIA, lower by another 3000.
4. Back in the window (0x417F8D): outdated, and `DriverUpdate_VersionToNotShowAgain` is not this one: the first box. Yes opens the maker's page and **ends the start**. Otherwise, if very outdated: the second box, which no tick holds back.

What is kept by the tick is not the number of the driver but the name of the value it was compared with, `MinimumDriver_Seven_NVidia` or `MinimumDriver_Seven_ATI_DX10`. So one tick would hold for every later driver of the same maker. Tried with the client itself on an AMD chip under Wine: with `MinimumDriver_Seven_ATI_DX10` there the question stayed away. NVIDIA's name is only read, not tried. It lies in the player's preferences, which we neither read nor write.

**Under Wine:**

- **AMD, so the Steam Deck:** AMD's library is not really there, so the number is 0 and the question comes at every start until it is ticked. Only the first flag can be set for AMD, and the first box is the only one. Seen with the client on an AMD chip under Wine, not on a Deck.
- **NVIDIA:** Proton brings a library that gives the true number, which is high enough. Then the flag is not set and nothing is asked, ticked or not. A start with a Proton that does not give it (or hides the card as an AMD one) asks. That fits a computer where it came once, and never again although nothing was kept. LIKELY. The line "the game takes the graphics driver for ..." in `swlpad.log` tells it for each start.

**What we do:** only under Wine, and only if the 105 bytes there are as expected (addresses aside), the jump past step 4 is always taken (`je` to `jmp`, one byte in memory). That is the client's own way with a new driver. It is done when the client makes its DXGI factory, before the flags are made. Nothing is written into the game's files, so nothing is left behind. `SkipDriverQuestion=0` leaves the question. The DirectX 9 program has other code there and no such moment; it is left alone.

Why not with higher or lower numbers in `Variables.xml`: that is a file of the game.

**Other boxes of Windows at the start,** which no controller can answer and which stay: the game runs already, a remote session, parental control, no graphics ("Failed to initialize rendering subsystem"), the driver has crashed. All of them are about a real fault and only have OK. Five more places open a dialogue of which we have not read what it is for (0x41A85C, 0x41CBE9, 0x41CC15, 0x41E354, 0x4243FD).
