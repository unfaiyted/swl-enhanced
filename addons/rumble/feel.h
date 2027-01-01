// Which event deserves which pattern. No Windows calls, tested in test/mapper_test.cpp.
#pragma once
#include <stdint.h>
#include "patterns.h"
#include "../../src/due.h"
namespace feel {
// What the UI reports (ui/SwlPadFeel.as), -1 if not known yet. n...: a number that is another one for each new event.
struct Seen { int nHit = -1, share = 0, life = -1, fight = -1, alive = -1, nDodge = -1, dodge = 0, nLoot = -1, nReward = -1, cast = -1; }; // share: of all your health, in thousandths. life: percent. dodge: 1 used, 2 ready again. cast: 0 none, 1 to 4 how far one of yours is
struct Options { bool hits = true, low = true, dodge = true, loot = true, rewards = true, casts = false; int least = 2, lowAt = 30; }; // least, lowAt: percent of your health
struct Play { int pattern, percent; };
class Feel {
    Seen was; bool first = true, low = false; uint32_t since = 0, beat = 0;
    static bool fresh(int now, int then) { return now >= 0 && now != then; }
public:
    enum { MOST = 7, TIRED = 20000 }; // the heart is heard for 20 seconds at most, then only after you have recovered in between
    int step(const Seen& s, const Options& o, uint32_t now, Play* out) { // out: room for MOST
        int n = 0; if (first) { first = false; was = s; } // what is known at the start has happened long ago
        if (o.hits && fresh(s.nHit, was.nHit) && s.share >= o.least * 10 && s.alive != 0) out[n++] = s.share < 80 ? Play{LIGHT, 60 + s.share / 2} : s.share < 200 ? Play{MEDIUM, 70 + (s.share - 80) / 4} : Play{HEAVY, s.share >= 400 ? 100 : 90 + (s.share - 200) / 20};
        if (o.hits && s.alive == 0 && was.alive == 1) out[n++] = {DEAD, 100};
        if (o.dodge && fresh(s.nDodge, was.nDodge)) out[n++] = {s.dodge == 2 ? READY : DODGED, 100};
        if (o.loot && fresh(s.nLoot, was.nLoot)) out[n++] = {LOOT, 100};
        if (o.rewards && fresh(s.nReward, was.nReward)) out[n++] = {REWARD, 100};
        if (o.casts && s.cast > 1 && s.cast > was.cast) out[n++] = {CAST, s.cast}; // percent: which of the three
        was = s;
        bool is = o.low && s.life > 0 && s.life <= o.lowAt && s.fight == 1 && s.alive != 0; if (!is) { low = false; return n; }
        if (!low) { low = true; since = beat = now; }
        if (now - since < TIRED && due::at(now, beat) && n < MOST) { out[n++] = {HEART, 100}; beat = now + 700 + 500 * s.life / (o.lowAt > 0 ? o.lowAt : 1); } // quicker the less is left
        return n;
    }
};
}
