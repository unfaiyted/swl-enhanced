// Two games from one folder: only one of them may have the files, or they would answer each other's presses. A place in memory that both see holds the number of the process that has them, and when it last said that it lives. It says so twice a second, from the thread of store.h and only while its window is there.
// A process that hung when it was closed lies there for hours under Wine, with a name that nobody takes away. Who has said nothing for 15 s has nothing any more, and the other one takes over. If it wakes up after all it sees another number there, and is the second from then on.
// Both numbers are read and changed in one step, so of two that want them at the same moment one gets them, and one that says "I live" in that moment keeps them. No Windows in here: test/first_test.cpp
#pragma once
#include <stdint.h>
#include "due.h"
namespace first {
enum { SAYS = 500, GONE = 15000, SURE = 3000 }; enum Is { MINE, THEIRS, SILENT }; // SILENT: somebody has them and says nothing. Looked at for 3 s more before they are taken: after the computer has slept, the clock has gone on and nobody could say anything
struct alignas(8) Place { volatile uint64_t v; }; // the process in the upper half, the time in the lower one. All 0: nobody
inline uint64_t both(uint32_t who, uint32_t at) { return (uint64_t)who << 32 | at; }
inline bool swap(Place* p, uint64_t was, uint64_t is) { return __sync_val_compare_and_swap(&p->v, was, is) == was; }
inline uint64_t read(Place* p) { return __sync_val_compare_and_swap(&p->v, 0, 0); }
inline uint32_t who(const Place* p) { return ((const volatile uint32_t*)p)[1]; } // one plain read, for a thread that asks often
struct Turn {
    uint64_t silent = 0; uint32_t since = 0;
    Is step(Place* p, uint32_t me, uint32_t now, bool lives, bool (*runs)(uint32_t)) { // at least every 5 s
        const uint64_t is = read(p); const uint32_t has = (uint32_t)(is >> 32), at = (uint32_t)is; const auto take = [&] { silent = 0; return swap(p, is, both(me, now)) || (uint32_t)(read(p) >> 32) == me ? MINE : THEIRS; };
        if (has == me) return lives ? take() : MINE; if (!lives) return THEIRS; if (!has || !runs(has)) return take(); // mine and not alive: they stay mine until somebody wants them
        if (due::age(now, at) < GONE) { silent = 0; return THEIRS; }
        if (silent != is) { silent = is; since = now; return SILENT; } return due::age(now, since) < SURE ? SILENT : take();
    }
};
}
