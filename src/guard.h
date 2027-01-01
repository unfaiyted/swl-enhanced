// May our part go into Funcom's launcher this time? It is loaded at every start of the launcher, so a fault of ours would come back every time, and who has it cannot know that it is us. So the loader looks at the box of the start before (session.h): if that one ended badly with this same DLL, our part is left out once, and after a second bad end until there is another version or the player asks for it in the game (/padlauncher).
// No Windows here, so test/guard_test.cpp plays all of it through. Who writes what: docs/client/launcher.md.
#pragma once
#include <stdint.h>
namespace guard {
enum Part { UNKNOWN, TRIED /* before it is loaded */, GOOD /* ran for a while, or ended in its own way */, LEFT /* left out this time */, BAD /* it stood or was slow, and has let go by itself */ }; // as session::Part
enum { TIMES = 2, STUCK = 2000, SLOW = 50, SLOWS = 5, WITHIN = 10000, SOUND = 20000 }; // ms, but for TIMES and SLOWS
struct Before { bool there /* a box we can read, with the fields for this */, same /* the same swlpad_launcher.dll in the same launcher */, runs /* that launcher is still open */, closed /* the program ended in its own way */; uint32_t part, bad, stage; /* where in our part it broke, 0: not in it */ };
struct Now { bool load; uint32_t bad; bool fell; /* the start before ended badly */ };
inline bool fell(uint32_t part, bool closed, uint32_t stage) { const bool with = part == TRIED || part == GOOD; return part == BAD || (with && stage) /* however it ended then: the launcher may have dealt with our crash itself and closed in order */ || (!closed && part == TRIED); } // did that start, which is over, end badly with our part? The report asks the same (gather.h)
inline Now next(const Before& b) {
    if (!b.there || !b.same) return {true, 0, false}; if (b.runs) return {b.part != LEFT && b.part != BAD, b.bad, false}; // two at once say nothing about each other, but what is out stays out
    if (fell(b.part, b.closed, b.stage)) { const uint32_t n = b.bad < 1000 ? b.bad + 1 : 1000; return {false, n, true}; }
    if (b.part == LEFT) return {b.bad < TIMES, b.bad, false}; return {true, b.part == UNKNOWN ? b.bad : 0, false}; }
// Five pictures within ten seconds for which our part needed more than 50 ms each. Not counted are those while the whole computer was late
struct Slow { uint32_t since = 0; int n = 0; bool took(uint32_t now, uint32_t ms, bool busy) { if (ms <= SLOW || busy) return false; if (!n || now - since > WITHIN) { since = now; n = 0; } return ++n >= SLOWS; } };
// Does the launcher stand in our part? Counted in looks, each worth a tenth of a second at most, so neither sleep nor a busy computer looks like it
struct Stuck { uint32_t steps = 0, sum = 0; bool look(bool ours, uint32_t steps_, uint32_t passed) { if (!ours || steps_ != steps) { steps = steps_; sum = 0; return false; } sum += passed < 100 ? passed : 100; return sum > STUCK; } };
}
