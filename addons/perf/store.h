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
struct Limit { // how many MB may be kept now. Looked at in each round with the largest free piece of addresses: under STOP the limit goes down from what is really held, a quarter each time, so that the client can use that memory again; under NONE nothing is kept; from GO on it grows back in steps to what is wished. In between it stays
    enum { NONE = 128, STOP = 256, GO = 384, STEP = 32 }; unsigned now = 0;
    unsigned look(unsigned gap, unsigned held, unsigned most) { if (now > most) now = most; if (gap < NONE) now = 0; else if (gap < STOP) { if (now > held) now = held; now = now * 3 / 4; if (now < STEP) now = 0; } else if (gap >= GO) now = now + STEP < most ? now + STEP : most; return now; }
};
struct Room { // may anything be kept? Not while the largest free piece of addresses (MB) is small, and not again before it is clearly larger
    enum { STOP = 256, GO = 384 }; bool low = false; bool look(unsigned mb) { low = mb < (low ? (unsigned)GO : (unsigned)STOP); return !low; }
};
}
