# Things in the world: hints, keypads, computers, pictures

Read from the game's files unless it says otherwise. None of it has been seen live yet.

## Buttons in the game's hints (`SwlPadKeys`)

The game's texts are only hidden (`_visible`), never changed; the pictures lie in a clip of ours above them. Leaving, turning the setting off (`Settings.ButtonHints`) or using the keyboard shows the texts again.

| Hint | Where | Key |
|---|---|---|
| box beside the crosshair (talk, open, climb ...) | `_root.crosshaircontroller.m_UseBox.UseBoxHotKey`; a new box for every thing looked at | F |
| labels of the ability bar (only with `HUD.AbilityBar=1`, else we hide it) | `_root.abilitybar`: `m_HotkeyLabel0..5`, `_Gadget`, `_Potion`, `_Sprint`, `m_LMB_Hotkey`, `m_RMB_Hotkey`, `m_Ultimate.m_Hotkey`, `m_ItemSlots[i]` | their own |
| line at the top while the pointer is up | `_root.mousemodeoverlay.m_OverlayText.m_OverlayText`, words `MiscGUI / MouseModeOverlayContinue` | ALT |
| help line of the loot window | `m_LootBagMC.LootHelpText.LootText`, words `LootBagHelpText`; only while our loot window is on, whose "take all" is Triangle | - |
| notice for a find ("(L) to view") | `_root.geteffectscontroller`, a clip `m_Animation` with `m_Id`, the tag: `m_LoreText.m_Hotkey`, `m_AchievementText.m_Description` or `m_Description.m_Text`; the kind from `LoreBase.GetTagType` | touchpad, which then opens our screen at that entry (`SwlPadKeys.open`) |
| notice for a message of the faction handler | the same clip, but `m_Id` is a hidden effect (`Character.m_InvisibleBuffList`) whose stat `e_NotificationBuff` is not 0; its `onRelease` opens it and takes it away | touchpad |
| hint for new players ("Press [I] to open your inventory") | `_root.geteffectscontroller.m_TutorialClip`: `m_TextClip.m_Text`, `m_DismissClip.m_DismissText` | see below |

- **Hints for new players** (`SwlPadGuide`): the English ones that name a key or the mouse have a sentence of ours, found by a piece of the game's text. In others, and in other languages, keys in brackets or quotes become the button. A key without a button becomes the way through the main menu. Without a way the game's text stays. Circle closes the hint: as Esc, or with tab targeting through the module's own `EscapePressed`.
- The bubble in `GUI/Interaction` never loads: its condition in `Modules.xml` and in the compiled `Modules.bxml` is `!interaction_gui && interaction_gui`. The crosshair's box is what the player sees.
- The client puts the key into `<variable name='hotkey:...'/>`. Whether a script then reads "F" or the variable is not known. Both work; for a variable the game's standard key is taken.
- The button is looked up in the player's settings: plain buttons first (with tab targeting on, its own come first), then the hotbar ("R2 + button"). Extra layers such as `[HoldBack]` are not in `bar.xml`, so a key that is only there keeps the game's text.
- `w` in `state.xml` has 4 added while the keyboard or a mouse button was used last (`typing::g_hand`). Moving the mouse alone does not count: the game moves the pointer by itself.
- All 38 hints in the client's English data that name a key or the mouse are covered. `ClientLog.txt` names one that is kept as it is (`keys: a hint kept as it is`).
- Left as they are: "(key) to view" lines of achievements, pets and lore (short-lived, and most of those keys are on no button), tooltips of the top menu (mouse only), and mission texts, where the client fills in the key and nothing tells it from the other words.

## Windows (`SwlPadWorld`, screen 28)

The client loads these with names we do not know, so `find` goes through `_root` and looks at what a clip is made of. One that looks similar but lacks something we need is left alone, with a line in the log.

| Window | Known by | What we call |
|---|---|---|
| keypad | `KeypadNumberToKeypadButton`, `m_Skin`, `m_NumDisplay` | the keys' `onPress` / `onRelease`, `onBackspaceButton...`, `onEnterButton...`, `CloseButtonHandler` |
| computer | `m_ComputerInterfaceWindow.m_UserInputField`, `m_TextArea` | `ComputerPuzzleIF.AcceptPlayerInput`, `SlotButtonSelected` (pages), `CloseComputerPuzzle` |
| text adventure | `m_Window.m_Content.m_DisplayText`, `m_CurrentRoom` | `SubmitInput`, `GoToRoom`, `CloseWindowHandler` |
| pictures and films | `m_Window.m_EscToClose` | `CloseWindowHandler`, `m_VideoPlayer.PausePlayVideo`, for paging `SetImage` and `SetText` of its content |

- Six keypad pictures: `vault`, `metal`, `staffofmoses`, `egyptian`, `zombie`, `phone`. The staff has no delete key; the Egyptian one keeps 0, 8, 9 and delete as empty clips outside the picture, so clips without a size are skipped. The game's own delete and enter functions work in all of them. On the phone delete clears everything.
- We never name the marked key: on the Egyptian picture that would tell which sign is which number.
- `ComputerPuzzleIF.GetQuestions` holds the accepted commands, some marked `{hide}`. We do not read it. Every word on the screen can be chosen, whatever it is.
- `getCharBoundaries` and `getLineIndexOfChar` are extensions of Scaleform. With them a word gets a frame and up / down follow the drawn lines; without them it is only coloured and underlined, and lines are paragraphs.
- **Several pictures of one mission** (`SwlPadMedia`). The media window gets one picture each time it opens and has no next or previous. Nothing in the client's interface names all pictures of a mission: the journal has one picture, recording or film at most per step (`m_MediaRDBID`), and what is used in the world opens the window with one picture from the client itself. So the pages are:
  - the pictures the journal names, up to the step you are at, of the mission that names the one shown, or of the mission whose page asked for it;
  - and those the player has seen since the UI started. If no mission names the picture, it counts for the mission the player follows (`ActiveQuestID`). Without one it stands alone.
  - So "Picture 2 of 5" counts the ones known so far, and the first look at a thing in the world has no pages yet.
  - Another picture goes into the same window with the content's own `SetImage`, the words beside it with `SetText`. `m_RdbId` stays, so closing tells the game the same number as ever.
  - L1 and R1 come with `screen <n> 28++` (`PAGES` in `settings.h`), only with more than one picture and outside a fight, as R1 is the dodge. The D-pad turns pages in a fight too. The mouse uses the picture of the D-pad in our line.
- The media window shrinks pictures and text to fit, so scrolling is only for one that is still higher than the screen. `FullscreenVideoPlayer` only plays the films at the start of the game; Circle sends Esc there already.
- The windows close themselves when aiming begins, so we go back to aiming only after they are gone, and only if the player was aiming before.
- The keyboard for a computer goes where there is room beside the window (`beside`): the depth the client gives these windows is not known, and one above ours would cover it.
- MTASC reads `typeof(x) == "y" ? a : b` as `typeof(...)` of all of it; the comparison needs brackets.
- Log: `world: <kind> window, aiming before`, `world: the game's window (<kind>) is not as expected, leaving it alone`, `keys: no button for <key>, the game's hint stays`.

## Messages with an envelope (`SwlPadPost`)

`AnimaWheelLink` shows an envelope for hidden effects with the stat `e_NotificationBuff`, and other marks (claims, rewards). A click only calls `SpellBase.ActivateNotification(<that stat>)`; the game then shows the message in its own window. We make the same call from the quest list, where every message is a row above the mission reports.
The sender is the title of the effect's tooltip. In the HUD layout the frame is the module's `m_EditModeMask`: its bounds would contain its hidden list. Not seen live yet.

## Found lore (`SwlPadFound`)

Told by `LoreBase.SignalTagAdded`, not by the notice. A row in the quest list until the game no longer calls it new (`IsNew`), at most three; achievements have only their notice. `ClientLog.txt` says `found: <tag> of kind <type>` for every tag.
All notices of `GetEffectsController` are clips named `m_Animation`, and a variable that holds a clip finds it by its name: after a hint for new players is gone, `m_TutorialClip` means whatever notice came next. So a notice is told from a hint by its parts (`m_DismissClip`), never by comparing the two.

**Handing in and aiming.** `QuestsBase.MissionReportWindowOpened()` tells the server nothing. In the DX11 client (base 0x400000) it only raises a signal (0xFF28A0, object at 0x2561500, +0x1EC) whose one listener (0x4A8590) calls the function behind `ExitReticuleMode` (0x4A6D00). So `SwlPadTurnIn` calls `AcceptQuestReward` alone; otherwise the pointer comes up in the middle of the game, as `pointer mode: on` in `swlpad.log` showed at each quest.
