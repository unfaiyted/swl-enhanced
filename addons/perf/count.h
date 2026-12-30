// How many shaders are still to be made, for the player, the log and /perf shaders: one number over all lists. Plain sums, so that test/ready_test.cpp can check them.
#pragma once
#include <stdio.h>
namespace made {
struct Count {
    enum { KEPT = 16 }; long done = 0, left = -1; double speed = 0; unsigned at[KEPT] = {}; long was[KEPT] = {}; int n = 0; // done: since the switch was put on, and never less than before. left -1: not known yet. speed: in a second, over the last 15 s of work
    // Now so many are left. anew: the lists were made again, as with another anti-aliasing or a disk that has filled up: then fewer does not mean that they were made. New ones on the way make the whole larger, never what is done smaller
    void now(long l, bool anew) { if (left >= 0 && !anew && l < left) done += left - l; left = l; }
    long all() const { return left < 0 ? 0 : done + left; }
    void pace(unsigned t, bool works) { // works: they are being made just now. A stop in between does not count as slow work, and the speed from before it stays until there is a new one
        if (!works) { n = 0; return; } if (n && t - at[n - 1] < 1000) return; if (n == KEPT) { for (int i = 1; i < KEPT; i++) { at[i - 1] = at[i]; was[i - 1] = was[i]; } n--; } at[n] = t; was[n++] = done;
        unsigned ms = t - at[0]; if (ms >= 3000 && done > was[0]) speed = (done - was[0]) * 1000. / ms;
    }
    long secs() const { if (left <= 0 || speed <= 0) return 0; double s = left / speed; return s < 1 ? 1 : s > 36000 ? 36000 : (long)(s + .99); } // 0: not known, or nothing left
};
inline const char* about(char* o, int size, long secs) { // rounded up, so that it does not jump about. Empty if not known
    if (secs <= 0) snprintf(o, size, "%s", ""); else if (secs < 90) snprintf(o, size, "about %ld s", (secs + 4) / 5 * 5); else snprintf(o, size, "about %ld min", (secs + 59) / 60); return o;
}
inline const char* grouped(char* o, int size, long v) { if (v >= 1000000) snprintf(o, size, "%ld,%03ld,%03ld", v / 1000000, v / 1000 % 1000, v % 1000); else if (v >= 1000) snprintf(o, size, "%ld,%03ld", v / 1000, v % 1000); else snprintf(o, size, "%ld", v); return o; }
}
