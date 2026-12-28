# The teleport window

`ui/SwlPadTravel.as`, screen 6. The same places as the game's own window (Shift+T, module `RegionTeleport`), sorted by region.

## What the game tells

- The places are lore tags below `e_HeaderTeleports`: regions, and in them the places. A region without places of its own is a place. Tags with a tweak value `HideTeleport_<id>` above 0 are left out. The live client lists 18 places in 7 regions.
- Price: `ShopInterface.GetTagPriceInfo(id)` is `[currency, amount]`. Members (`IsMember()`) pay nothing; the game's window hides the price for them.
- Cooldown: `GetTagTeleportLockout(id)` names a buff. While it is in the character's `m_InvisibleBuffList` the place is closed. `m_TotalTime` is when it ends, in milliseconds of `Utils.GetNormalTime()`.
- Picture: `GetIcon(id)`, or that of the region, is a picture of type `e_RDB_GUI_Image` (1000636). The game loads it by its `rdb:` path while running, so nothing is copied at build time. They are PNG files of about 300 by 169.
- Neither the game's window nor the texts of the client hold a question before a paid teleport: `CastTeleportFromTag` is called at once. So ours asks if the price is above zero or unknown, and goes at once otherwise.
- "Return to Agartha" takes the first Agartha place that is unlocked and ready. It does not ask.

## Where you are

The game does not link places to playfields, so the names are compared (`Playfieldnames`): the same name without "The"; or the part after the dash inside the playfield's name (London - Museum of the Occult, British Museum of the Occult). Where only the part before the dash fits (Kaidan has three places) only the region is marked.

## In the log

`ClientLog.txt` says `teleport: no usable price for ...` or `teleport: picture ... not loaded` if the client differs from its sources.
