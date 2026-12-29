// Which of the files nobody uses at the moment stay in the client's store. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <vector>
namespace store {
struct Thing { unsigned last, life, bytes; bool failed; }; // last use and time to live in seconds
enum { MOST = 8192, LEAST = 256 }; // so many things at most, and what each counts at least: some say 0 and still take room
// `t` has the latest first. How much of `most` bytes the kept ones take; keep[i] says which. What does not fit is passed over, but nothing older takes its place: else many small old things would stay for ever
static unsigned long long choose(const std::vector<Thing>& t, unsigned now, unsigned long long most, std::vector<char>& keep, unsigned& full) {
    unsigned long long sum = 0; unsigned n = 0; full = 0; bool over = false; keep.assign(t.size(), 0);
    for (size_t i = 0; i < t.size(); i++) { if (t[i].failed || (unsigned long long)t[i].last + t[i].life < now) continue; unsigned b = t[i].bytes < LEAST ? (unsigned)LEAST : t[i].bytes; if (over || sum + b > most || n >= MOST) { over = true; full++; continue; } sum += b; n++; keep[i] = 1; }
    return sum;
}
struct Limit { // how many MB may be kept now. Looked at in each round, with the largest free piece of addresses and what the client's allocator has free inside (-1: not known), both in MB
    // What the store lets go of returns to that allocator and not to Windows, so the free piece does not grow from it: the client uses it again instead of taking more. So under STOP one step down, by a quarter of what is really held, and the next only when the piece has shrunk by LOST again.
    // No step while much is free inside, as the client then takes nothing new. Back up in steps with a large free piece, or while plenty is free inside. Under NONE nothing is kept.
    enum { NONE = 128, STOP = 256, GO = 384, STEP = 32, LOST = 16, SOME = 96, PLENTY = 192, REST = 4, ZONE = 704 }; unsigned now = 0, at = 0, rest = 0; // at: the free piece at the last step down. rest: rounds without growing
    unsigned look(unsigned gap, int inside, unsigned held, unsigned most) {
        if (now > most) now = most; if (gap >= GO) at = 0; if (gap < NONE) { now = 0; at = gap; return 0; }
        if (gap < STOP && inside <= SOME && (!at || gap + LOST <= at)) { if (now > held) now = held; now = now * 3 / 4; if (now < STEP) now = 0; at = gap; return now; }
        if (rest) rest--; else if (gap >= GO || inside > PLENTY) now = now + STEP < most ? now + STEP : most; return now;
    }
    void moved(unsigned gap, int inside, unsigned held) { if (gap + (inside > 0 ? inside : 0) >= ZONE) return; if (now > held) now = held; now /= 4; rest = REST; } // another zone: most of the old one is not needed there. Its room is for the new one, before the client takes more. A first visit took 420 MB within 30 s in the game (2026-12-29), so it is done while there is not room for that and STOP. It costs about a quarter of what comes back
};
struct Room { // may anything be kept? Not while the largest free piece of addresses (MB) is small, and not again before it is clearly larger
    enum { STOP = 256, GO = 384 }; bool low = false; bool look(unsigned mb) { low = mb < (low ? (unsigned)GO : (unsigned)STOP); return !low; }
};
}
