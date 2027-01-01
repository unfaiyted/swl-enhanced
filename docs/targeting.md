# Tab targeting: what is there, and the experiment

Goal: choose enemies with left / right as in FFXIV or WoW instead of aiming with the reticle, and move independently of the aim.

## Found in the client (read, not yet proven in the game)
- The old commands still have names in the executable: `Target_HostileNext`, `Target_HostilePrevious`, `LockTarget`. Their lines in `Data/Gui/Default/Hotkeys.xml` are commented out. The friendly ones are still active.
- The settings for them remain: `TabTargetRange`, `TabTargetConeSize`, `TabTargetIgnoreConeRange`, `TabTargetResetTime` (Options.xml, CharPrefs.xml). So do `AutofacingTarget` and `AutoTarget`.
- `ReticuleModeEnabled` is in the executable but in none of the settings files read. What it does, and whether it can be set, is unknown.
- The UI can set a target (`TargetingInterface.SetTarget`), leave aiming (`CharacterBase.ExitReticuleMode`), and knows the characters with name tags, their screen position and distance.
- There are separate commands for turning (`Movement_TurnLeft` / `Right`, cursor keys) and strafing (A / D).

## What is built
`TabTarget=1`, the default since pre.12, puts targeting on the D-pad (see controls.md). `ui/SwlPadTarget.as` picks from the characters the game reports as near (`VicinitySystem`), those with name tags, those fighting you and the one under the reticle, and hands the choice to `TargetingInterface.SetTarget`. Each step is logged to `ClientLog.txt` (`target: ...`): who was found, who was picked, and whether it was still the target a second later.

Touchpad + D-pad left / right tries the game's own previous / next enemy instead, through F6 / F7. `./keys.sh`, run by the installer, binds those in a custom copy of the hotkey file (restart the game); `./keys.sh remove` deletes it. That the client reads `Data/Gui/Custom/Hotkeys.xml` is an assumption.

First try in the game (2026-12-27): the list was always empty, because the client only gives name tags to other characters if an option is on, and it is off by default. Group targeting and letting go worked. Each step now also logs how many characters were near and why they were passed over, for example `(7 near, dead 1, far 1, hidden 1)`.

People can be used without the reticle on them: conversations open by leaving the aim and sending the same signal the game's use key ends in (`QuestsBase.SignalOpenMissionWindow`). Vendors have no such door, so the view is turned to them in measured steps and the use key pressed once.

Not built: moving independently of the aim. With aiming off the client shows its pointer, and the left stick then moves that. It needs the answers below first.

Seen in the game on 2026-12-28, camera 14 m away:
- The reticle takes the target back after about half a second. That is what `KeepTarget` is for (movement.md); it is on by default now. With the camera far away the reticle hardly ever rests on anybody, so without it nothing stayed at all.
- Friends stay chosen. Turning to one ended exactly on the spot `GetScreenPosition(141)` for six steps, and `SignalCrosshairTargetUpdated` never came: 141 is the name tag above the head. Now `e_CameraAim`, then other heights between feet and tag. `target: could not turn` tells the place, the distance and how far the camera is.
- What the reticle finds (0xAB0880) is measured along the view from where your character stands, so a camera far away does not shorten its reach. A first look for things in the way starts at the camera, though: a wall or a counter between camera and person can hide them.
- Only somebody who never became the target is left out of the next presses, for 10 seconds.

## Other players

Until 2026-12-30 left / right passed over them on purpose: `around()` took only enemies and people of the game. The client announces players as it does everybody else (`VicinitySystem`), and nothing was found that keeps `SetTarget` from taking one; the list of the group and the mouse use the same call. Whether that holds for strangers in the open world only the game can show; one that never becomes the target is left out for 10 seconds, as always.

- Outside a fight, with `TargetPlayers=1`: the eight nearest within 30 m that are drawn and on the screen, among the others in their order from left to right. So a full place stays usable: `crowd` in the log counts those left out. `TargetPlayers=2`: only while no enemy is in the list. The first press takes who is nearest to the middle of the screen and to you, player or not.
- In a fight, and in a PvP zone (`InPvPPlayfield`, `InMatchPlayfield`), everything is as before. A player who is an enemy was always an enemy like others, and still is.
- `PLAYERPREV` / `PLAYERNEXT` go through players only, whatever the setting says, but not in a fight or PvP. On no button by default.
- The client does not tell our UI whether a wall is between. Only who is not drawn at all is left out.
- A player stays chosen like any friend: the reticle takes only enemies back. Cross opens their menu if nothing is under the reticle, but only for somebody chosen with left / right: who heals has a member of the group chosen all the time, and Cross must stay free for doors.
- After our UI has started, name tags of players are switched on for a moment (15 frames) to hear who is there already, as for the people of the game.
- The log says "a player", never a name.

## With mouse and keyboard

Beside our hotbars only (`Mode=1`, [styles.md](styles.md)). With the game's own controls nothing of ours touches Tab or the mouse buttons. `ui/SwlPadDeskTarget.as` chooses, `src/keymap.h` and `src/mouse.h` tell it when. Not seen in the game yet. Nothing here attacks, or turns the view or the character.

| `[Style1]` | At first | |
|---|---|---|
| `TabKey` | 1 | Tab is the next enemy, Shift+Tab the one before. 0: Tab does nothing by itself and can be the key of a slot. The potion is on 9 |
| `ClickTarget` | 1 | a click on somebody makes them the target, while there is a pointer |
| `KeepTarget` | 1, or 0 if both above are off | as `KeepTarget` of the controller: 0 no, 1 until another, 2 until you change |
| `LeftClick`, `RightClick` | 0 | 1: that button talks and opens doors, and does not attack (before: `NoAttack` for both). On the page "Keys"; the view stays on the mouse (`noattack.h`) |
| `ClassicMouse` | 0 | the mouse as in The Secret World, see [classic.md](classic.md). `ClickTarget`, `LeftClick`, `RightClick` and `ViewButton` then do not count |
| `ViewButton` | 0 | the pointer is always there, the right button held turns the view, the game hears no click (`mouse.h`) |

- **Tab** goes through the enemies on the screen from left to right, up to 40 m, and round. Without a target it begins with the one ahead. Held it is still one step. A slot whose key is Tab comes before it; with Alt, while somebody types and while the game shows its pointer Tab is the game's. The potion is on 9
- **People, too, with the mouse as in The Secret World** (`ClassicMouse`): while you do not fight, and not in PvP, Tab goes on after the last enemy to people of the game and players on the screen, up to 30 m, from left to right, the eight nearest of them, and then round to the first enemy. No pets. Without a target an enemy still comes first. In a fight only enemies, as ever. The game keeps an enemy and a friend at the same time; the one chosen last is where Tab goes on, also if it was a click that has chosen (then the DLL does it, and the UI sees only the new target). Somebody who is your friendly target only because the pointer lies on the list of the group does not count. In the log: `people 5`, and `crowd 3` for those left out. Without this mode nothing has changed
- **Who is under the pointer** is judged by the screen: from the place of the name (141) down to the feet, about a third of that to each side. Of several the one whose middle is nearest, and rather a near one. Enemies, people of the game and players, not pets and not yourself. The client's own test looks only along the reticle. A wall between is not known to us
- **A click with our pointer** (`ViewButton`) comes with `f` in `state.xml`. A click on nobody leaves the target as it is
- **A click with the game's pointer** (Alt) goes to the game as ever, and Flash is not told of clicks on the world. So the DLL counts it when the button is let go (within 0.4 s, not moved; the pointer has to be there when it goes down, as the client hides it while it is held) and sends the number 12. The client may take somebody by itself then; so we wait 0.12 s, and if it has, that one counts
- What the interface lies over is not clicked: `Mouse.getTopMostEntity(x, y, false)`, the question the client asks itself. A click with the game's pointer that has closed a window chooses nobody behind it
- **Two quick presses are two.** The UI looks into `state.xml` every other frame, so both can come in between. `v="a b c"` there holds the three before the last, oldest first, 0 for none; the UI carries out those it has missed, in order. Without `v` (an older DLL) only the last counts, as before
- **Tab and an ability right after it:** Tab goes through the UI (`state.xml`, its answer, `SetTarget`), the ability straight to the game. The DLL keeps the ability back until the new target is there, for a few frames at most
- A dead target, or one more than 45 m away, is let go of. One that never became the target is left out by Tab for 10 s
- The log says `target: ...`; a player is "a player" there

## Healing by pointing

`[Style1] PointHeal=1`, in the game "Point at somebody of your group to heal them" (`/pad`, Hotbars, "Your group"). Off at first, and there in every way of playing with mouse and keyboard.

- **The game does it, not we.** Its list of the group (`GUI/Team/TeamGUI.as`, `TeamMember.as`) reads the value `MouseOverTargeting`: 0 nothing, 1 whoever the pointer is on becomes the friendly target, 2 the same, and when the pointer leaves, the one before is back. Funcom has only taken the option out of the menu (it stands there as a comment). We set 2. Who is under the pointer is your choice, and every heal is your own press
- Your enemy is another target to the client and stays. If you had no friend chosen before, the last one pointed at stays, as the game does it
- With Tab, clicks and the camera: the list reacts only to a free pointer that comes onto it. While a button turns the camera there is none. A window of ours that lies over the list takes the pointer, as for everything below it
- `ui/SwlPadSmallPoint.as` sets the value once, and only if it was 0. What was there is noted with the game's own settings for the character (`SwlPadKept`), and put back when you switch it off, change to the controller, or the interface is unloaded, also at the end of the game. If you have set a value yourself, it stays yours
- After a crash the 2 stays until the next start, when our note is read. If the mod is removed in between: `/setoption MouseOverTargeting 0`
- It costs nothing while you play: nothing of ours runs for it

To be seen in the game: whether Tab holds against the reticle in a crowd, whether the places of name and feet fit large and small enemies, and whether the game takes somebody by itself on a click with Alt, and whether Shift+Tab also dodges, as Shift alone is the game's dodge.

## The circle of abilities placed on the ground (`src/place.h`, `src/circle.h`)
Read from the installed client; not yet confirmed in the game.
- The client has a controller of input modes. The usual mode stands at +0x18 (5: aiming), one laid over it at +0x1C; 4 there is `ActionModeGroundTargetting_c`, the circle.
- **Set down:** the left button, down and up within `MouseClickTime` (half a second). Longer counts as dragging and does nothing, so a button held for a while never worked. We send a click of 60 ms, however long the button is held.
- **The ability's key again** ends the mode instead of setting it down. That is why pressing it twice did nothing.
- **Cancel:** the client has a function that takes nothing, looks for the circle itself and ends it. Circle calls it, on the thread of the game's window. Escape was not found to have anything to do with it.
- Nothing of the client is changed, the mode is only read. If the bytes are not as expected, `place: this client is not as expected` is logged and all buttons do what they did before.
- Log: `place: a circle is up, from R2`, `set down`, `given up with Circle`, `the circle is gone, after … ms`, `it is still up` (half a second after we did something about it).

## Open questions
2. With aiming off (R3), do abilities hit the chosen target, also when it is not in front of the character?
3. Does the server accept that, or does it insist on the aim?
4. Can the character run in one direction while the camera looks in another with aiming off?
