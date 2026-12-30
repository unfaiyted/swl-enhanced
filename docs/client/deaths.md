# Enemies that fall before the blow lands

Study of 2026-12-30, from the client's machine code (base 0x400000) and by running parts of it on made-up characters. **Nothing of it has been seen in the game yet.** PROVEN: read in the code, or run. LIKELY: fits everything read, but not run. OPEN: only the game can tell. Built from it: the addon `looks`, see [addons.md](../addons.md#looks).

## In short

- The client already has what is wanted, for everything but dying: the result of an ability of yours (number, flinch, loss of health) is put aside until the ability lands in its animation. PROVEN
- Being dead and falling over are two things in the client. Dead is a state that is set at once; the fall is an animation that the character's own round puts on in its next frame. PROVEN
- So the fall can wait for the same moment as the number, without touching what the client knows. PROVEN on made-up characters
- How early the falls come in practice, and in which order the server's messages arrive, is OPEN. The addon measures it.

## What happens at a kill

| | Where | What |
|---|---|---|
| Result of the blow | `AttackResultIIR` 0xF9FC00 | looks for the ability that caused it among the running commands of the attacker (0x618AB0, two lists at `[character+0x2C8]` +0x58 and +0x68, number of the command at +0xE4). Found, and an ability (`[+0x40]` = 4): to 0xA05B80. Otherwise the health is reduced at once (0xA138B0) |
| Putting it aside | 0xA05B80 | not landed yet (`[ability+0x212]` = 0): into the list at +0x120, entries of 0x48 bytes, whom it hit at +0x40. Landed: shown at once |
| Landing | 0xA045D0 | called by the event "onhit" of the ability's effect. Sets +0x212 and shows all that was put aside (0xA05330): health, number, flinch. Also when the ability ends or is broken off (0xA02750, 0xA01D60), so nothing stays behind |
| Dead | `CharacterStateLimbo_c` 0xA61240 | the byte `[character+0x1AC]`, health 0, no longer a target, collision "dead", its commands and its running attack ended, "killed" in the chat, the events for team, boss and quests |
| The fall | `LimboCommand_c` 0x6C47D0 | base state 0x1D, and the animation of dying is entered into the controller (0x5468A0, called at 0x6C48A4). Nothing is seen yet: only `[controller+0x46C]` says "there are animations to put on" |
| Seen | 0x5456F0, called at 0x9C37A0 | once a frame for each character. If that byte is set, the four base animations are given to the model (0x547F00) and it is cleared |

All PROVEN by reading. No setting of the client that lets dying wait was found.

So a blow is early by the time from its result to its "onhit": mostly **the length of the animation up to the hit**, less the way of the message. That is why it is worst with slow, strong attacks and an enemy that dies of one. LIKELY; the numbers are OPEN.

## What the addon does

It leads the call at 0x9C37A0 through itself. If the character is dead, was seen alive within the last second, and an ability of yours still holds back a result for it that takes health, the byte at +0x46C is hidden for the length of that one call and set again right after. The rest of the round runs as ever. When the result is let go, or the longest wait is over, the byte is left alone and the client begins the fall in that very frame.

- **Nothing the client knows is changed.** Dead, target, collision, loot, experience and all messages come from the state, not from the byte. The byte is read and written only by the controller itself (0x5459E5, 0x545A5F, 0x546AAA, 0x546CFF, 0x546F52 and its making, 0x544B01). PROVEN
- **Nothing is kept.** Only numbers of characters are remembered, never addresses. Who disappears is not asked about again. Switching off at any moment leaves the byte set: the fall begins in the next frame
- **Sounds and effects** that hang on the animation of dying come with it. LIKELY. A sound that the server sends by itself comes at once as before. OPEN which there are
- **Left alone:** players, bosses and small bosses (`[[character+0x2F4]+0x18]` 3 and 2), finishing moves (`[controller+0x4B8]`, +0x4B9), who was dead when coming into view, and a blow known for more than 250 ms before the death, because then it was somebody or something else

Not only the call that enters the animation (0x6C48A4) could be put off: the base state 0x1D by itself makes the client show the lying pose (0x5465E0), so the enemy would lie there at once.

**Two short looks.** If the death comes and no result is known yet, the fall waits up to 100 ms if an unfinished ability of yours is aimed at that enemy, and one frame if it is aimed elsewhere. That is for the case that the result comes after the death. So an enemy that somebody else kills while you are striking at it can fall up to 100 ms late. If the log shows that results always come first, this can go.

**If somebody else kills it** within 250 ms after your result came and before your blow lands, it falls when your blow lands. Which of the two killed cannot be told from what was read.

## What only the game can tell

- Whether the abilities you use have an "onhit". One without counts as landed as soon as it begins (0xA02400): then the number comes early too, and nothing is there to wait for. The log says "your blow had landed already"
- Which pose a running enemy has while it waits. Its base animation stays, the way of walking may too. Up to 0.6 s
- Whether there are enemies whose fall is no base animation (scripted, or a model that is swapped)

## Others of the same kind, not built

| | Where | How much |
|---|---|---|
| Channelled abilities show each number when the message comes, not when the shot arrives | 0xA05B8F, result with +0x16 set, attacker a player | the flight of a shot; estimate below 0.2 s. PROVEN that it does not wait |
| Abilities without "onhit" show number and flinch as they begin | 0xA02400 | the whole way to the hit; how many there are is OPEN |
| A result whose ability is over already, or that is not from an ability, takes the health at once | 0xFA001A | small |
| "Killed" in the chat, the empty health bar and experience come with the death | 0xA61240 | as early as the fall is today. This is knowledge, not picture, and should stay |
