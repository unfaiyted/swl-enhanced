// Is it time yet? The clock is GetTickCount (or timeGetTime): milliseconds since Windows was started, in 32 bits. After 24.9 days a difference read with a sign turns around, after 49.7 days the clock begins at 0 again. "Shut down" with Windows' fast start does not set it back, only "Restart" does, so many computers get there.
// Until 0.1.0-pre.11 a gate looked like this: (LONG)(now - next) < 0, with next = 0 for "at once". From day 25 to day 50 that said "not yet" for ever: no panel in the launcher, no controller, no setting taken over, and not a word in the logs.
// So nobody calculates with a sign outside of this file; test/clocks.py looks. A time of 0 is "never", a time that lies ahead is at most three days away.
#pragma once
#include <stdint.h>
namespace due {
inline bool reached(uint32_t now, uint32_t when) { return when - now - 1 >= 0x0FFFFFFF; }                 // for a time that has been set
inline bool at(uint32_t now, uint32_t when) { return !when || reached(now, when); }                       // for a gate: one that was never set is open
inline uint32_t stamp(uint32_t now) { return now ? now : 1; }                                             // to keep a time where 0 means none
inline uint32_t in(uint32_t now, uint32_t ms) { return stamp(now + ms); }                                 // the same for a time ahead
inline int32_t age(uint32_t now, uint32_t then) { uint32_t d = now - then; return d >= 0xF0000000 ? 0 : d > 0x7FFFFFFF ? 0x7FFFFFFF : (int32_t)d; } // ms since a time that has been set. One just ahead (another thread has looked at the clock later) is now, not 49 days ago
inline int32_t since(uint32_t now, uint32_t then) { return then ? age(now, then) : 0x7FFFFFFF; }          // the same where 0 means never: longer ago than anything
}
