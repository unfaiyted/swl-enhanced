# SWL Controller

Native controller support for **Secret World Legends** (Steam, on Linux through Proton), modelled on Final Fantasy XIV's cross hotbar. The game has no controller support of its own.

A small DLL reads the pad and presses the game's keys. A Flash UI mod draws the cross hotbar, bags, menu and settings inside the game. No game file is modified, every action is one press by you, and nothing is automated.

## What works

| Feature | State |
|---|---|
| Moving, looking, all buttons, layers, tap/hold | in use in game |
| Cross hotbar, 16 slots, hold L2 / R2 | in use in game |
| Settings menu, hiding the game's own displays | in use in game |
| Invert look, each axis separately | in use in game |
| Pointer mode, bag window, main menu, bag items in hotbar slots | in use in game |
| Quest list and quest window | first version in use in game; the richer one (completed quests, rewards, mission reports) tested off-screen, not yet confirmed in game |
| Abilities and passives window | tested off-screen, not yet confirmed in game |
| Chat window with tabs and history, cast bars, talking to the chosen person, hidden reticle | tested off-screen, not yet confirmed in game |
| Shop and question screens, the controller in conversations | tested off-screen, not yet confirmed in game |
| Addons in Lua or as DLLs, with drawing, live game data, chat commands and menu options ([docs/addons.md](docs/addons.md)) | DLL and commands confirmed in game; Lua tested off-screen |
| Writing in the chat with the controller, `/` opens the chat | tested off-screen, not yet confirmed in game |
| Tab targeting with the D-pad, target menu, minimap settings, HUD layout, `/pad` chat commands | tested off-screen, not yet confirmed in game |
| Zoom on L1 + right stick, camera further away than the game allows | tested off-screen, not yet confirmed in game |
| Our own pointer with the game's cursor picture, teleport list | tested off-screen, not yet confirmed in game |
| Character screen: gear, stats, saved sets | tested off-screen, not yet confirmed in game |
| Party list, kept enemy, free camera, icons of the game | tested off-screen; the party list is in use in game, the rest not yet confirmed there |
| Map window, daily page, loot window, login screens, mounts / pets / emotes, mouse in the chat | tested off-screen, not yet confirmed in game |
| DualSense over USB | in use |
| Xbox-style pads (XInput) | tested with a fake pad only |
| DualSense over Bluetooth | untested |

Change history: [CHANGELOG.md](CHANGELOG.md). Next steps: [docs/roadmap.md](docs/roadmap.md).

## Install

Needs `git`, `curl`, `bsdtar`, `python3`, `clang++` and the game installed in Steam's default library.

```sh
./setup.sh             # once: fetches the compilers and other people's files, checked by hash
./build.sh test        # builds the DLLs and runs the logic tests
./ui/build.sh          # builds the UI, using fonts from your own game install
./install.sh           # copies everything into the game folder
./install-directx.sh   # Microsoft's shader DLLs; without them the game stutters badly under Proton
```

Then:

1. Turn **Steam Input off** for the game (Properties > Controller). The DLL reads the pad directly.
2. On a machine with two GPUs, make sure the game gets the fast one. Launch options used here (NVIDIA):
   `DRI_PRIME=1 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json prime-run %command%`
3. Start the game. The first install of the UI needs one full game restart.

**Update:** run the build and install steps again. The DLL core goes live within a second; for the UI type `/reloadui` or press Ctrl+Shift+F1.

**Remove:** `./install.sh remove` and `./install-directx.sh remove`. This also deletes your `swlpad.ini`, so copy it first if you want to keep your layout.

## Controls

See [docs/controls.md](docs/controls.md). The short version: hold **L2** or **R2** for the hotbar, **Options** for the main menu, **D-pad right** for bags, **Create + Options** for settings.

## Settings

Everything lives in `swlpad.ini` in the game folder. The in-game menu edits that file, and you can edit it by hand; changes apply within a second. `src/swlpad.ini` is the commented default. `install.sh` never overwrites yours, so new default bindings have to be added by hand after an update.

## Documentation

- [docs/controls.md](docs/controls.md): the default layout and each screen
- [docs/architecture.md](docs/architecture.md): how the parts work and talk to each other
- [docs/development.md](docs/development.md): building, testing, adding things
- [docs/findings.md](docs/findings.md): what we learned about the game, including the traps
- [docs/login.md](docs/login.md), [docs/pets.md](docs/pets.md), [docs/trade.md](docs/trade.md), [docs/cabal.md](docs/cabal.md), [docs/hud.md](docs/hud.md), [docs/style.md](docs/style.md), [docs/crafting.md](docs/crafting.md), [docs/lore.md](docs/lore.md), [docs/agents.md](docs/agents.md), [docs/world.md](docs/world.md), [docs/group.md](docs/group.md), [docs/teleport.md](docs/teleport.md), [docs/menus.md](docs/menus.md), [docs/party.md](docs/party.md), [docs/icons.md](docs/icons.md), [docs/chat-input.md](docs/chat-input.md), [docs/loot.md](docs/loot.md), [docs/map.md](docs/map.md), [docs/daily.md](docs/daily.md): how single parts work
- [docs/roadmap.md](docs/roadmap.md): what is unconfirmed and what comes next

## Not in this repository

The compilers, Microsoft's DLLs, the game API declarations and Funcom's fonts and UI source are fetched or read from your own install. Funcom's licence does not allow republishing its UI source, and the built `SwlPadBar.swf` contains the game's fonts, so don't publish `build/` either.
