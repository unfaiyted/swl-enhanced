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
| The mod was removed after a crash, and pointing at somebody in the group's list still makes them your target | `/setoption MouseOverTargeting 0` in the chat |

The installation itself fails: run it again with `-Report` on Windows, see [install.md](install.md#test-versions). What Windows may say about our files: [README.txt of the download](../release/README.txt).

## In the game: "If something is wrong"

A page of the settings with the controller ("Something wrong"), and the last lines of the settings with mouse and keyboard. It has the report, the address of this page, and "Back to the usual settings": every setting and button as it was at first. You are asked before. With the controller you can take it back while you stay on that line. Your hotbars, the addons and the places of things on the screen stay as they are. `/padhelp` names the address, too.

## Nothing helps, or it crashed

Press "Report a problem" in our panel in the game's launcher, or type `/padreport` and what happened in the game's chat. It makes one zip on your computer: on the desktop on Windows, in the game's folder under `swlpad/reports` on Linux. Nothing is sent. Look inside, and if you like, open an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose) and drag it in; everybody can read it there. Chat, account, characters and memory of the game are left out ([how](report.md)).
