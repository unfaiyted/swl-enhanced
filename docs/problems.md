# When something is wrong

| What you see | What helps |
|---|---|
| The controller does nothing | Is Steam Input off (on a Steam Deck: on, with a "Gamepad" layout)? Is the DualSense connected by USB? `swlpad.log` in the game's folder says which controller was found |
| The controller does nothing in Funcom's launcher | `swlpad_launcher.log` in the game's folder says why. `Launcher=0` in `swlpad.ini` switches this part off |
| "Your settings could not be saved" | The line says why. Close the editor that has `swlpad.ini` open, or take the write protection off that file |
| Your settings are gone or wrong | Close the game. `swlpad.ini.bak` in the game's folder is how they were when the last game began: delete `swlpad.ini` and give the copy that name. What was damaged is in `swlpad.ini.damaged` |
| "Another game runs from this folder" | Two games at once share our files, so only the first has our windows and saves settings. Close one |
| No hotbar or menus, but the controller moves you | Restart the game completely once; a new part of the UI is only read at the start |
| The game stutters badly | On Linux the install line with `directx` at its end, or `./install-directx.sh` in this repository: Proton's own shader compiler cannot build this game's shaders |
| Very slow on a computer with two graphics chips | Make the game use the fast one. Launch options for NVIDIA: `DRI_PRIME=1 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json prime-run %command%` |
| Something looks wrong after an update | `/reloadui`, or Main menu > System > "Reload the UI" |
| One of our windows misbehaves | Most can be switched off one by one in the settings; the game's own window then opens again |
| The game's ability bar or chat stays hidden after removing | `/setoption ability_bar_visibility true` and `/setoption chat_group_windows_force_off false` in the chat |

The installation itself fails: run it again with `-Report` on Windows, see [install.md](install.md#test-versions). What Windows may say about our files: [README.txt of the download](../release/README.txt).

## Nothing helps, or it crashed

Press "Report a problem" in our panel in the game's launcher, or type `/padreport` and what happened in the game's chat. It makes one zip on your computer: on the desktop on Windows, in the game's folder under `swlpad/reports` on Linux. Nothing is sent. Look inside, and if you like, open an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose) and drag it in; everybody can read it there. Chat, account, characters and memory of the game are left out ([how](report.md)).
