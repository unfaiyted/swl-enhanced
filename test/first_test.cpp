// Which of two games from one folder has the files (src/first.h): one that hangs, one that wakes up again, a computer that sleeps, the clock turning over, and many that want them at the same moment.
#include <stdio.h>
#include <atomic>
#include <thread>
#include <vector>
#include "../src/first.h"
using namespace first; static int bad; static void ok(const char* what, bool yes) { printf("%s first: %s\n", yes ? "ok  " : "FAIL", what); bad |= !yes; }
static bool yes(uint32_t) { return true; } static bool no(uint32_t) { return false; }
int main() {
    for (uint32_t t : {5000u, 0x7FFFFFF0u - 9000, 0xFFFFFFF0u - 9000}) { // also where a difference turns its sign, and where the clock begins anew
        Place p = {}; Turn a, b; printf("     from %08x\n", t); bool two = false; auto both_ = [&](uint32_t now, bool aLives = true) { const bool x = a.step(&p, 11, now, aLives, yes) == MINE, y = b.step(&p, 22, now, true, yes) == MINE; two |= x && y; return y ? 2 : x ? 1 : 0; };
        ok("the first one has them", both_(t) == 1); int who_ = 1; for (uint32_t i = 500; i <= 60000; i += 500) if (both_(t + i) != 1) who_ = 0; ok("and keeps them for as long as it says so, whatever the game is loading", who_ == 1);
        uint32_t at = 0; for (uint32_t i = 0; i <= 30000 && !at; i += 500) if (b.step(&p, 22, t + 60000 + i, true, yes) == MINE) at = i; ok("it hangs: after 15 s and 3 more the other one has them", at >= 18000 && at <= 18500);
        ok("it wakes up: it is the second", a.step(&p, 11, t + 79000, true, yes) == THEIRS && first::who(&p) == 22); ok("and stays that", both_(t + 79500) == 2 && both_(t + 95000) == 2 && !two);
    }
    { Place p = {}; Turn a, b; a.step(&p, 11, 5000, true, yes); b.step(&p, 22, 5100, true, yes); const uint32_t w = 5000 + 8 * 3600000; ok("the computer has slept, and the second looks first: it does not take them", b.step(&p, 22, w, true, yes) == SILENT && a.step(&p, 11, w + 400, true, yes) == MINE && b.step(&p, 22, w + 500, true, yes) == THEIRS && b.step(&p, 22, w + 9000, true, yes) == THEIRS); }
    { Place p = {}; Turn a, b; a.step(&p, 11, 5000, true, yes); int i = 0; Is s = MINE; for (; i < 60; i++) { a.step(&p, 11, 5500 + i * 500, false, yes); s = b.step(&p, 22, 5500 + i * 500, true, yes); if (s == MINE) break; } ok("its window is gone and its threads go on: that is a game that hung when it was closed", s == MINE && i >= 30 && a.step(&p, 11, 50000, false, yes) == THEIRS); }
    { Place p = {}; Turn a, b; a.step(&p, 11, 5000, true, yes); ok("it has ended: at once", b.step(&p, 22, 5500, true, no) == MINE); Turn c; ok("a new core of the same game goes on with them", c.step(&p, 22, 5600, true, yes) == MINE); }
    { int most = 0, least = 9; for (int round = 0; round < 300; round++) { Place p; p.v = both(11, 5000); std::atomic<int> go{0}, have{0}; std::vector<std::thread> all; for (uint32_t n = 1; n <= 6; n++) all.emplace_back([&, n] { Turn t; t.silent = both(11, 5000); t.since = 30000; go++; while (go < 6) {} if (n == 6) { Turn o; if (o.step(&p, 11, 40000, true, yes) == MINE) have++; } else if (t.step(&p, 100 + n, 40000, true, yes) == MINE) have++; }); for (auto& t : all) t.join(); most = std::max(most, have.load()); least = std::min(least, have.load()); }
      ok("five want them at the same moment in which the first wakes up: always exactly one", most == 1 && least == 1); }
    return bad;
}
