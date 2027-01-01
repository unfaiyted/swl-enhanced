// How long the client has neither drawn nor looked for messages: looked at twice a second, on a thread of ours (loader.cpp, still()). Loading screens count, too: the steps around it tell.
// No Windows calls in here: test/selfcheck_test.cpp.
#pragma once
#include <stdint.h>
namespace still {
struct Look {
    enum Is { NO, STANDS, OVER, SLEPT }; enum { LONG_ = 3000 /* from here on it counts */, STEP = 2000 /* more between two looks: we have stood, too, so the computer slept. That is no fault of the game */ }; uint32_t from = 0, ms = 0, looked = 0;
    Is step(uint32_t now, uint32_t last) { // ms since the start: now, and the client's last sign of life. STANDS, OVER: for ms, since from
        const bool slept = looked && now - looked > STEP; looked = now; if (slept) { from = 0; return SLEPT; }
        if (!from) { if (now <= last || now - last < LONG_) return NO; from = last; } const bool over = last > from; ms = (over ? last : now) - from; return over ? OVER : STANDS; }
};
}
