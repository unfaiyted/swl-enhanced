## Steam Deck

Works with the built-in controls, tried on one Deck on 2027-01-01. The whole story: [docs/steam-deck.md](docs/steam-deck.md).

1. Install the game, start it once and close it. Then hold the power button > **Switch to Desktop** and open **Konsole** (keyboard: Steam button and X).
2. Paste this line. It needs no password, and ends with a list of what was set:
   ```bash
   curl -fsSL https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/get.sh | bash -s -- pre
   ```
3. Back in the gaming mode: on the game's page the controller symbol > Templates > a **Gamepad** layout. Leave Steam Input **on**.

**What we do for it:** Microsoft's three DirectX files (without them menus are white and the game stops for seconds), no question about an "old" driver, shaders made in advance, larger letters and windows, and with "Full client" ticked in the launcher the missing clothes and weapons before you play. If nobody has played on that Deck yet, the graphics are set as well: everything "High", no smoothing of edges, blur or tessellation. If you have played, yours stay, and our settings have a line for it.

| Measured on one Deck, 1280x800 | fps |
|---|---|
| Kingsmouth, "High", several runs | 57 to 60 |
| Agartha, "High" | 54 |
| Fights with up to six enemies, 0.1.0-pre.11, on battery | about 50 |

**About 20 fps everywhere after sleep?** Seen once: the graphics chip was stuck at 200 MHz. Restart the Deck. Not tried yet: dungeons and raids, a game on a memory card, updating in the gaming mode.
