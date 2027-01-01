# When something is wrong

| What you see | What helps |
|---|---|
| The controller does nothing | Is Steam Input off (on a Steam Deck: on, with a "Gamepad" layout)? Is the DualSense connected by USB? `swlpad.log` in the game's folder says which controller was found |
| The controller does nothing in Funcom's launcher | `swlpad_launcher.log` in the game's folder says why, also when our part was not loaded at all. `Launcher=0` in `swlpad.ini` switches this part off |
| Our panel is gone from the launcher | If the launcher crashes, stands still or gets slow in our part, the next start goes without us, and after the second time our part stays out until there is another version. Our game part says so once, at the top of the screen. `/padlauncher` in the game's chat lets it in again |
| "Your settings could not be saved" | The line says why. Close the editor that has `swlpad.ini` open, or take the write protection off that file |
| Your settings are gone or wrong | Close the game. `swlpad.ini.bak` in the game's folder is how they were when the last game began: delete `swlpad.ini` and give the copy that name. What was damaged is in `swlpad.ini.damaged`. If you made the file much shorter yourself, what was in the copy before is in `swlpad.ini.older` |
| You want the usual settings back | In the game: `/pad`, "Back to the usual settings". Or close the game and delete both `swlpad.ini` and `swlpad.ini.bak`: if only the first one is gone, your settings come back from the copy. Then install again |
| "Another game runs from this folder" | Two games at once share our files, so only the first has our windows and saves settings. Close one. If the other one hangs, this one takes over by itself after about 20 seconds |
| No hotbar or menus, but the controller moves you | Restart the game completely once; a new part of the UI is only read at the start |
| Menus stay white, come only after seconds, or the game stutters badly | On Linux: the install line once more, with the game closed. It adds three DirectX files of Microsoft that the game needs: [install.md](install.md#microsofts-directx-files-on-linux) (SWL-404) |
| Very slow on a computer with two graphics chips | Make the game use the fast one. Launch options for NVIDIA: `DRI_PRIME=1 VK_DRIVER_FILES=/usr/share/vulkan/icd.d/nvidia_icd.json prime-run %command%` |
| Something looks wrong after an update | `/reloadui`, or Main menu > System > "Reload the UI" |
| One of our windows misbehaves | Most can be switched off one by one in the settings; the game's own window then opens again |
| The game's ability bar or chat stays hidden after removing | `/setoption ability_bar_visibility true` and `/setoption chat_group_windows_force_off false` in the chat |
| The mod was removed after a crash, and pointing at somebody in the group's list still makes them your target | `/setoption MouseOverTargeting 0` in the chat |

`WINDOWS-install` says that Windows does not let the script run: that is the usual setting. Leave it as it is, and paste the line that it shows into PowerShell.

The installation itself fails: run it again with `-Report` on Windows, see [install.md](install.md#test-versions). What Windows may say about our files: [README.txt of the download](../release/README.txt).

## In the game: "If something is wrong"

A page of the settings with the controller ("Something wrong"), and the last lines of the settings with mouse and keyboard. It has the report, the address of this page, and "Back to the usual settings": every setting and button as it was at first. You are asked before. With the controller you can take it back while you stay on that line. Your hotbars, the addons and the places of things on the screen stay as they are. `/padhelp` names the address, too.

## Codes

Reports name what they think they have found. A code is a hint and no proof. `report.txt` has them in its summary, and `tools/diagnose` gives them when we read a report. The list is the one in `src/codes.h`.

| Code | What it means | What helps |
|---|---|---|
| SWL-101 | Our part for the launcher is missing or was not loaded. | `swlpad_launcher.log` says which. If it was left out after bad starts: `/padlauncher` in the game's chat. Otherwise install again with the same line. If a virus scanner has taken the file, its history says so |
| SWL-102 | This is another version of the launcher than the one we know, so our part does nothing there. | Nothing to do: it comes back with a version of ours that knows this launcher |
| SWL-103 | The launcher stopped drawing or stopped answering. | Close the launcher and open it again. If it stays, `Launcher=0` in `swlpad.ini` |
| SWL-104 | Clicks in the launcher land beside what was clicked, probably because of the scaling of Windows. | `Launcher=0` in `swlpad.ini`, and please a report |
| SWL-105 | Windows has been on for more than 25 days, and versions of ours before 0.1.0-pre.12 do nothing then. | Restart Windows once ("Restart", not "Shut down"), or update: newer versions do not have this fault |
| SWL-106 | The launcher ended badly while our part was in it. | Open the launcher again: it starts once without our panel, then with it. After two such ends in a row the panel stays away, until `/padlauncher` in the game's chat or a new installation. Please send a report. If you ended the launcher yourself within its first 20 seconds, nothing is wrong |
| SWL-201 | The start stopped while a part of ours was being switched on. | Switch that part off in `swlpad.ini`; the report names it |
| SWL-202 | The game crashed in the driver of the graphics card. | A newer or older driver of the graphics card |
| SWL-203 | The game ended by itself, and nobody had asked it to. | A report with what happened before |
| SWL-204 | A file of ours is gone, and a virus scanner has probably taken it. | Look into the history of the virus scanner, then install again |
| SWL-205 | The files of ours are not all of the same version. | Install again with the same line, with the game closed |
| SWL-206 | The game runs with DirectX 9, where nothing of ours can be drawn. | Choose DirectX 11 in the options of the launcher |
| SWL-207 | A part of ours could not put everything back in time when it was switched off or replaced. | Restart the game once. If it comes again, please a report |
| SWL-208 | Several starts in a row ended badly. | Start once without the mod (`-Remove`, your logs stay for a report), or go back to the version that worked: [install.md](install.md) |
| SWL-209 | The game crashed in a part of ours. | Our fault: please a report. Until it is repaired, the version before |
| SWL-210 | The stack of the game ran full, probably because an overlay and our loader called each other in a circle. | Update: 0.1.0-pre.12 ends the circle. Before that, switch off Steam's overlay for this game |
| SWL-301 | No controller was found. | See "The controller does nothing" above |
| SWL-302 | The same controller comes twice, probably through Steam Input and directly. | Steam Input off for the game, or on and nothing else |
| SWL-303 | A controller is there, but none of its buttons has done anything. | Another layout in Steam, or Steam Input off |
| SWL-304 | The game was not the window in front, so the controller was not used. | Click into the game once |
| SWL-401 | Our interface did not answer. | Restart the game completely once |
| SWL-402 | Another change of the game's windows may be in the way of ours. | Take the other change out for a try |
| SWL-403 | The settings file is damaged, or cannot be read or written. | As a rule nothing: our copy of the last good settings, `swlpad.ini.bak` beside it, is put back by itself, and what was damaged stays as `swlpad.ini.damaged`. If it comes again: another program, such as a virus scanner or an editor that is still open, holds `swlpad.ini`. With no copy left, install again: a fresh one is made |
| SWL-404 | Three DirectX files of Microsoft are missing on Linux, so menus can stay white and load slowly. | The install line for Linux once more, with the game closed: it puts them there. If it says that it cannot, it says why |
| SWL-501 | The connection to the game's server was lost or did not come about. | Nothing of ours: wait, or look at the connection |
| SWL-502 | Reading from the disk took most of the loading time. | Close what else reads from that disk |
| SWL-503 | The game had hardly any memory left. | Close other programs; lower the textures |
| SWL-504 | Making shaders took most of the time. | The first visit to a place makes them; later ones do not |
| SWL-505 | The game has used up most of the addresses a 32-bit program can have. | Restart the game when it suits you, after some hours or many zones |
| SWL-506 | Shaders could not be made beforehand, so the first visit to a place can stutter. | The log says why: a full disk, a second game from the same folder, or a virus scanner. The next start tries again |
| SWL-601 | Another program is hooked into the game, such as an overlay or a recorder. | Close that program for a try |
| SWL-701 | This is another version of the game than the one we know, so some parts stay off. | Nothing to do: wait for a version of ours that knows this game |

## Nothing helps, or it crashed

Press "Report a problem" in our panel in the game's launcher, or type `/padreport` and what happened in the game's chat. It makes one zip on your computer: on the desktop on Windows, in the game's folder under `swlpad/reports` on Linux. Nothing is sent. Look inside, and if you like, open an [issue](https://github.com/unfaiyted/swl-enhanced/issues/new/choose) and drag it in; everybody can read it there. Chat, account, characters and memory of the game are left out ([how](report.md)). If neither the launcher nor the game can be used: [one line](install.md#logs-when-nothing-starts) for Windows, Linux or the Steam Deck.

## Is my chat kept on the disk?

Only while the game runs with the controller. Our chat window can read nothing but files, so what stands in it also stands in three files in the game's folder, under `Data/Gui/Custom/Flash/SwlPad`. They never leave your computer, and no log and no report has anything of them:

| File | What is in it | How long |
|---|---|---|
| `chat.xml`, `chatall.xml` | the latest lines of each tab of the chat, whispers too, 600 at most | until you close the game or change to the game's own controls |
| `typed.xml` | the line you are writing on a real keyboard | until it is sent or given up, at the latest until you close the game |

If the game crashes they stay, until you next start the game or its launcher.
