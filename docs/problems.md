# When something is wrong

| What you see | What helps |
|---|---|
| The controller does nothing | Is Steam Input off (on a Steam Deck: on, with a "Gamepad" layout)? Is the DualSense connected by USB? `swlpad.log` in the game's folder says which controller was found |
| The controller does nothing in Funcom's launcher | `swlpad_launcher.log` in the game's folder says why. `Launcher=0` in `swlpad.ini` switches this part off |
| No hotbar or menus, but the controller moves you | Restart the game completely once; a new part of the UI is only read at the start |
| The game stutters badly | On Linux the install line with `directx` at its end, or `./install-directx.sh` in this repository: Proton's own shader compiler cannot build this game's shaders |
| Very slow on a computer with two graphics chips | Make the game use the fast one. Launch options for NVIDIA: `DRI_PRIME=1 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json prime-run %command%` |
| Something looks wrong after an update | `/reloadui`, or Main menu > System > "Reload the UI" |
| One of our windows misbehaves | Most can be switched off one by one in the settings; the game's own window then opens again |
| The game's ability bar or chat stays hidden after removing | `/setoption ability_bar_visibility true` and `/setoption chat_group_windows_force_off false` in the chat |

The installation itself fails: run it again with `-Report` on Windows, see [install.md](install.md#test-versions). What Windows may say about our files: [README.txt of the download](../release/README.txt).

## Nothing helps, or it crashed

Press "Report a problem" in our panel in the game's launcher, or type `/padreport` and what happened in the game's chat. It makes one zip on your computer: on the desktop on Windows, in the game's folder under `swlpad/reports` on Linux. Nothing is sent. Look inside, and if you like, open an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose) and drag it in; everybody can read it there. Chat, account, characters and memory of the game are left out ([how](report.md)).

## Is my chat kept on the disk?

Only while the game runs with the controller. Our chat window can read nothing but files, so what stands in it also stands in three files in the game's folder, under `Data/Gui/Custom/Flash/SwlPad`. They never leave your computer, and no log and no report has anything of them:

| File | What is in it | How long |
|---|---|---|
| `chat.xml`, `chatall.xml` | the latest lines of each tab of the chat, whispers too, 600 at most | until you close the game or change to the game's own controls |
| `typed.xml` | the line you are writing on a real keyboard | until it is sent or given up, at the latest until you close the game |

If the game crashes they stay, until you next start the game or its launcher.
