// Which button does what while an ability waits for its place on the ground (the circle). No Windows calls, so it can be unit-tested natively.
// Cross, or the ability's own button once more: set it down. Circle: give it up. Everything else goes on to the game as always. One press, one action.
#pragma once
#include "mapper.h"
namespace pad {
struct Placing {
    enum { NONE_, PLACE, CANCEL }; enum { FRESH = 3000 }; // how long after a press of the hotbar a circle still belongs to it
    bool up = false; int from = -1; // the place on the hotbar the circle came from, -1: not from the controller
    int step(const Config& c, bool now, uint32_t& btn, int page, uint32_t t) { // now: the circle is up. Takes the buttons that are ours out of btn, until they are let go
        uint32_t hit = btn & ~prev; prev = btn; mine &= btn; if (now && !up) from = last >= 0 && t - at < FRESH ? last : -1; up = now; int act = NONE_;
        int l = Mapper::pick(c, btn); uint32_t m = c.layer[l].mask; int side = m == 1u << LT ? 1 : m == 1u << RT ? 2 : 0;
        for (int i = 0; i < NBTN; i++) if (hit >> i & 1) {
            if (side && slot(i)) { int s = page * 64 + side * 32 + i; if (up && s == from) { act = PLACE; mine |= 1u << i; } else { last = s; at = t; } }
            else if (up && !l && (i == CROSS || i == ROUND)) { if (act != PLACE) act = i == CROSS ? PLACE : CANCEL; mine |= 1u << i; }
        }
        btn &= ~mine; return act;
    }
    void forget() { up = false; from = last = -1; mine = 0; } // the buttons stay known: one that is down now is no press later
private:
    enum { CROSS = 12, ROUND = 13 }; uint32_t prev = 0, mine = 0, at = 0; int last = -1;
};
}
