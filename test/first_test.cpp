// Which of two games from one folder has the files (src/first.h): one that hangs, one that wakes up again, a computer that sleeps, the clock turning over, and many that want them at the same moment.
#include <stdio.h>
#include <atomic>
#include <thread>
#include <vector>
#include "../src/first.h"
using namespace first; static int bad; static void ok(const char* what, bool yes) { printf("%s first: %s\n", yes ? "ok  " : "FAIL", what); bad |= !yes; }
static How yes(uint32_t, uint32_t, uint32_t) { return LIVES; } static How no(uint32_t, uint32_t, uint32_t) { return ENDED; } static How shut(uint32_t, uint32_t w, uint32_t) { return w ? CLOSING : LIVES; }
int main() {
    for (uint32_t t : {5000u, 0x7FFFFFF0u - 9000, 0xFFFFFFF0u - 9000}) { // also where a difference turns its sign, and where the clock begins anew
        Area p = {}; Turn a, b; printf("     from %08x\n", t); bool two = false; auto both_ = [&](uint32_t now, bool aLives = true) { const bool x = a.step(&p, 11, now, aLives, 0, yes) == MINE, y = b.step(&p, 22, now, true, 0, yes) == MINE; two |= x && y; return y ? 2 : x ? 1 : 0; };
        ok("the first one has them", both_(t) == 1); int who_ = 1; for (uint32_t i = 500; i <= 60000; i += 500) if (both_(t + i) != 1) who_ = 0; ok("and keeps them for as long as it says so, whatever the game is loading", who_ == 1);
        uint32_t at = 0; for (uint32_t i = 0; i <= 30000 && !at; i += 500) if (b.step(&p, 22, t + 60000 + i, true, 0, yes) == MINE) at = i; ok("it hangs: after 15 s and 3 more the other one has them", at >= 18000 && at <= 18500);
        ok("it wakes up: it is the second", a.step(&p, 11, t + 79000, true, 0, yes) == THEIRS && first::who(&p.place) == 22); ok("and stays that", both_(t + 79500) == 2 && both_(t + 95000) == 2 && !two);
    }
    { Area p = {}; Turn a, b; a.step(&p, 11, 5000, true, 0, yes); b.step(&p, 22, 5100, true, 0, yes); const uint32_t w = 5000 + 8 * 3600000; ok("the computer has slept, and the second looks first: it does not take them", b.step(&p, 22, w, true, 0, yes) == SILENT && a.step(&p, 11, w + 400, true, 0, yes) == MINE && b.step(&p, 22, w + 500, true, 0, yes) == THEIRS && b.step(&p, 22, w + 9000, true, 0, yes) == THEIRS); }
    { Area p = {}; Turn a, b; a.step(&p, 11, 5000, true, 0, yes); int i = 0; Is s = MINE; for (; i < 60; i++) { a.step(&p, 11, 5500 + i * 500, false, 0, yes); s = b.step(&p, 22, 5500 + i * 500, true, 0, yes); if (s == MINE) break; } ok("its window is gone and its threads go on: that is a game that hung when it was closed", s == MINE && i >= 30 && a.step(&p, 11, 50000, false, 0, yes) == THEIRS); }
    { Area p = {}; Turn a, b; a.step(&p, 11, 5000, true, 0, yes); ok("it has ended: at once", b.step(&p, 22, 5500, true, 0, no) == MINE); Turn c; ok("a new core of the same game goes on with them", c.step(&p, 22, 5600, true, 0, yes) == MINE); }
    { Area p = {}; Turn a, b; a.step(&p, 11, 5000, true, 7, yes); ok("its window is gone: a second after its last word, and until then nobody is told of another game", p.window == 7 && b.step(&p, 22, 5400, true, 8, shut) == CLOSED && b.step(&p, 22, 5900, true, 8, shut) == CLOSED && b.step(&p, 22, 6000, true, 8, shut) == MINE && p.window == 8); ok("and it does not get them back", a.step(&p, 11, 6100, true, 7, yes) == THEIRS); }
    { Area p = {}; Turn a, b; a.step(&p, 11, 5000, true, 7, yes); p.window = 7; ok("a window that is new for a moment costs it nothing", b.step(&p, 22, 5400, true, 8, shut) == CLOSED && a.step(&p, 11, 5500, true, 9, yes) == MINE && p.window == 9 && b.step(&p, 22, 5900, true, 8, yes) == THEIRS); }
    { Area p = {}; Turn a, b; a.step(&p, 11, 5000, true, 7, yes); p.over = 11; ok("it crashes, and its threads go on while a box of Windows is there: at once", a.step(&p, 11, 5500, true, 7, yes) == MINE && p.place.v == both(11, 5000) && b.step(&p, 22, 5501, true, 8, yes) == MINE && a.step(&p, 11, 30000, true, 7, yes) == THEIRS); ok("also if the other one hangs afterwards", a.step(&p, 11, 60000, true, 7, yes) == THEIRS); }
    { int most = 0, least = 9; for (int round = 0; round < 300; round++) { Area p = {}; p.place.v = both(11, 5000); std::atomic<int> go{0}, have{0}; std::vector<std::thread> all; for (uint32_t n = 1; n <= 6; n++) all.emplace_back([&, n] { Turn t; t.silent = both(11, 5000); t.since = 30000; go++; while (go < 6) {} if (n == 6) { Turn o; if (o.step(&p, 11, 40000, true, 0, yes) == MINE) have++; } else if (t.step(&p, 100 + n, 40000, true, 0, yes) == MINE) have++; }); for (auto& t : all) t.join(); most = std::max(most, have.load()); least = std::min(least, have.load()); }
      ok("five want them at the same moment in which the first wakes up: always exactly one", most == 1 && least == 1); }
    return bad;
}
