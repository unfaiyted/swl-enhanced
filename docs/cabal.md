# Cabal and friends

`SwlPadCabal.as` (screen 25, root depth 39, clock 52) draws the window, `SwlPadCabalData.as` reads the game. Pages: Overview, Members, Ranks, Log, Friends.

## Where the data comes from

- **People:** `Friends.m_GuildFriends` and `Friends.m_Friends`, objects keyed by the character's number. The rank in them counts from 0, `GuildRank.m_rankNr` from 1.
- **Cabal:** the game's `Guild` object exists only after its cabal or bank window was open once. Until then we make a `GuildBase` of our own and ask with `GetGeneralGuildInfo` and `GetGuildMembers`. We look at the data once a second instead of listening to signals, so late and changing data need no special case.
- **Rights:** `Friends.CanPromote`, `CanDemote`, `CanRemoveFromGuild` and so on answer for each person; what they refuse is not shown. `m_access` of a rank is a set of bits; 1 is closing the cabal. The game's window leaves out 128 and 1024, and so do we.
- **Log:** `GuildLog.RequestGuildLog(bank, membership, government, newest first, 0, 100)`, answer in `m_LogRecords`.

## Decisions

- **No money.** The client has functions and a dialog for paying in and out, but no window of the game opens that dialog or shows the cabal's money. We do not call functions the game itself has stopped using.
- **No bank from here.** The game's cabal window has no way to it either; it opens at a bank.
- **Names, message, ranks and rights are read only.** `UpdateGuildInfo` replaces all five ranks at once, so a mistake there would hit everybody. The game's window (Triangle) does it.
- **Whoever leads cannot leave here,** as that may close the cabal. The same as long as the own rank is unknown.
- Promote, demote, remove, leave, ignore, removing friends, inviting to the cabal: a second press (`SwlPadSure`). Inviting to the group, meeting up and adding a friend go at once. Before acting we look again whether the person still has the same rank. One change at a time; whether it happened is read from the list.

## Taking over

`cabalmanagement` (`guild_window`) is the name seen in the live game, `friends` (`friends_window`) is derived from the file name `Friends.swf` in `Modules.xml`. The main menu taps the friends key, so that entry comes the same way. When one appears we ask for the pad, and close it once ours is up. Its key again closes ours. `OurCabal=0` leaves both to the pointer.
