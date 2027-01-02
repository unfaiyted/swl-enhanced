# What there is, and how sure it is

Each part says whether somebody has used it in the running game. What waits for a trial, one by one: [trials.md](trials.md).

A small DLL reads the controller and presses the game's keys. A Flash UI mod draws the hotbar and windows inside the game.

## Used in the game

- Moving, looking, zoom, tap and hold, extra layers on Create, Options and the touchpad; inverted look per axis
- Cross hotbar: 16 slots on L2 / R2, four pages on R1 + a shape, for abilities, items, mounts, pets and emotes
- A list that adds up what you just got: things, money and experience; movable, clears by itself
- Bags, main menu, quest list and quest window, teleport, map, friends, daily rewards
- The game's loot window with the controller, without stopping your character; optionally takes everything when opened
- Conversations and questions in the game's own windows, with the choice marked
- Chat window with tabs, typing bar and slash commands; linked items have their colour and tooltip, and yours can be shown to others
- Party list, targets on the D-pad (`/padtarget`; still being improved)
- The controller on the login screens and the character list
- Moving and resizing the parts of the screen, sizes for menus and text, hiding the game's own displays
- Addons in Lua or as DLLs, which reload while the game runs, with a window of their own that explains every setting ([addons.md](addons.md))
- Playing without a controller: `/padmode` gives you the game's own screen, keys and mouse, and leaves only the addons, with a small button that opens them ([native.md](native.md))
- The game's menu line at the top can hide while you play and come with our main menu or the pointer; the compass has a switch of its own ([hud.md](hud.md#the-top-menu-and-the-compass))
- The controller in the game's launcher
- Rumble in the menus (addon, off at first; [rumble.md](rumble.md))

## With mouse and keyboard, on trial

- Our hotbars instead of the game's bar: rows, blocks and columns, a key for each slot, also buttons of the mouse; Tab for the next enemy ([styles.md](styles.md))
- Extra hotbars beside the game's own bar, for mounts, pets, items and emotes. Not yet confirmed in the game
- Moving and resizing everything on the screen with the mouse, `/padhud`. Not yet confirmed in the game
- The mouse as in The Secret World, beside our hotbars: a trial. Pointer, camera and running worked. Clicking people and things, a talk that ends when you walk away, and Tab for people and players are new and not yet confirmed in the game ([classic.md](classic.md))

## Built and tested outside the game, not yet confirmed in it

- "Your buttons", the picture of the controller with what every button does, and the question about rumble after choosing the controller ([controls.md](controls.md#your-buttons))
- Character creation, crafting, agents, lore, dressing room, trading, group finder and scenarios, auction house and mail, keypads and computers
- Enemies that fall when your blow lands, not before (addon Looks, off at first; [addons.md](addons.md#looks))
- Following a member of your group (addon, off at first; [follow.md](follow.md)), and sprint by itself (addon, off at first; [pets.md](pets.md#sprint-by-itself))
- Reminder: an effect that ends, agents who are back, a full currency, the end of the day (addon, off at first; [addons.md](addons.md#reminder))
- Rumble in fights: hits, dodging, low health and finds, and if you want your own blows and the shakes of the picture
- Buying bag and bank slots, abilities placed on the ground with Cross, the camera that turns freely around you (off at first), and one that turns more evenly with the right stick (off at first)
- Xbox-style controllers (XInput), tried with a simulated one only. They get their own button pictures, or choose them yourself

## Missing

- Windows over a longer time: a first try worked, but how much Perf gains there is not measured ([roadmap.md](roadmap.md#windows-wanted))
- Steam Deck: it is played there, but its graphics settings and larger letters are set by themselves on a new installation; sleep is not tried yet: [steam-deck.md](steam-deck.md)
- Controllers other than the DualSense only work if they appear as an Xbox-style one
- Light bar, adaptive triggers and motion
- Names in character creation need a keyboard, and so does the login with name and password
- Our own texts are in English only
- PvP has had no testing

What comes next: [roadmap.md](roadmap.md). What changed: [CHANGELOG.md](../CHANGELOG.md).
