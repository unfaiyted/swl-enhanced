// Which of the files nobody uses at the moment stay in the client's store. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <vector>
namespace store {
struct Thing { unsigned last, life, bytes; bool failed, away = false; }; // away: not worth keeping, see real() in t_store.h; it goes like what is too much, not all at once. last use and time to live in seconds
enum { MOST = 16384, LEAST = 256, PART = 200 }; // so many things at most, and what each counts at least: some say 0 and still take room. MOST: a first visit left 4,785 of 16 KB each (2026-12-29), so 8,192 would have ended at 134 MB; each one more makes the client's own round a little longer. PART: so many go in one round if there is no hurry, or an eighth if that is more. An eighth, else more might come in than goes. In the game 298 MB (about 3,300 things, estimated) went at once, and the longest frame of that half minute took 94 ms, whatever made it: so one costs at most about 30 us, 6 ms for 200
// Of what does not stay, `part` go, the oldest first; the others wait for the next round. What they take is added to `sum`
static void slowly(const std::vector<Thing>& t, std::vector<char>& keep, unsigned part, unsigned long long& sum) { for (size_t i = t.size(); i--;) if (!keep[i] && !t[i].failed) { if (part) part--; else { keep[i] = 1; sum += t[i].bytes < LEAST ? (unsigned)LEAST : t[i].bytes; } } }
// `t` has the latest first. How much of `most` bytes the kept ones take; keep[i] says which. What does not fit is passed over, but nothing older takes its place: else many small old things would stay for ever
static unsigned long long choose(const std::vector<Thing>& t, unsigned now, unsigned long long most, std::vector<char>& keep, unsigned& full) {
    unsigned long long sum = 0; unsigned n = 0; full = 0; bool over = false; keep.assign(t.size(), 0);
    for (size_t i = 0; i < t.size(); i++) { if (t[i].failed || t[i].away || (unsigned long long)t[i].last + t[i].life < now) continue; unsigned b = t[i].bytes < LEAST ? (unsigned)LEAST : t[i].bytes; if (over || sum + b > most || n >= MOST) { over = true; full++; continue; } sum += b; n++; keep[i] = 1; }
    return sum;
}
struct Limit { // how many MB may be kept now. Looked at in each round, with the largest free piece of addresses and what the client's allocator has free inside (-1: not known), both in MB
    // What the store lets go of returns to that allocator and not to Windows, so the free piece does not grow from it: the client uses it again instead of taking more. So under STOP one step down, by a quarter of what is really held, and the next only when the piece has shrunk by LOST again.
    // No step while much is free inside, as the client then takes nothing new. Back up in steps with a large free piece, or while plenty is free inside. Under NONE the last addresses are for the graphics driver, which cannot use what is free inside, so letting go does not help it: what counts then is only that the client takes nothing new.
    // So there the store may fill holes while more than RICH is free inside, slowly, and all of it goes at PLENTY: a first visit used 371 MB more within 30 s, 190 in a round of 15 s (how long a round is in the game is an estimate).
    enum { NONE = 128, STOP = 256, GO = 384, STEP = 32, LOST = 16, SOME = 96, PLENTY = 192, RICH = 320, REST = 4, ZONE = 704 }; unsigned now = 0, at = 0, rest = 0; // at: the free piece at the last step down. rest: rounds without growing
    unsigned look(unsigned gap, int inside, unsigned held, unsigned most) {
        if (now > most) now = most; if (gap >= GO) at = 0; if (gap < NONE && inside <= PLENTY) { now = 0; at = gap; return 0; }
        if (gap < STOP && inside <= SOME && (!at || gap + LOST <= at)) { if (now > held) now = held; now = now * 3 / 4; if (now < STEP) now = 0; at = gap; return now; }
        if (rest) rest--; else if (gap >= GO || inside > (gap < NONE ? RICH : PLENTY)) now = now + STEP < most ? now + STEP : most; if (gap < NONE && now > held + STEP) now = held + STEP; return now;
    }
    static bool hurry(unsigned gap, int inside) { return gap < GO && inside <= PLENTY; } // must what goes go at once? Else a part in each round, see PART
    void moved(unsigned gap, int inside, unsigned held) { if (gap + (inside > 0 ? inside : 0) >= ZONE) return; if (now > held) now = held; now /= 4; rest = REST; } // another zone: most of the old one is not needed there. Its room is for the new one, before the client takes more. A first visit took 420 MB within 30 s in the game (2026-12-29), so it is done while there is not room for that and STOP. It costs about a quarter of what comes back
};
// In which zone a thing was used, and whether in more than one. By its own number, so it is still known after it was let go and loaded again. Of a fixed size: the one used longest ago makes room.
// The client notes when a thing was asked for, not when its last user went. What was asked for in the last LEAD seconds before the change counts for the new zone: we hear of it only when most of that is loaded.
struct Zones {
    enum { SETS = 8192, WAYS = 4, PAST = 16, LEAD = 20 }; struct Seen { unsigned id, type, when, zone : 31, many : 1; }; Seen seen[SETS][WAYS]; struct { unsigned zone, from; } past[PAST]; int n; // times in seconds
    unsigned here() const { return n ? past[n - 1].zone : 0; }
    void moved(unsigned zone, unsigned when) { if (n && past[n - 1].zone == zone) return; if (n == PAST) { for (int i = 1; i < PAST; i++) past[i - 1] = past[i]; n--; } past[n++] = {zone, when - LEAD}; }
    unsigned at(unsigned when) const { for (int i = n; i-- > 1;) if (when >= past[i].from) return past[i].zone; return n ? past[0].zone : 0; }
    const Seen& see(unsigned id, unsigned type, unsigned when) { // a thing nobody uses now, asked for last at `when`
        Seen *s = seen[((id * 2654435761u) ^ (type * 40503u)) >> 7 & (SETS - 1)], *old = s; unsigned z = at(when) & 0x7FFFFFFF;
        for (int i = 0; i < WAYS; i++) { if (s[i].when && s[i].id == id && s[i].type == type) { if (when > s[i].when) { if (z != s[i].zone) s[i].many = 1; s[i].zone = z; s[i].when = when; } return s[i]; } if (s[i].when < old->when) old = s + i; }
        *old = {id, type, when ? when : 1, z, 0}; return *old;
    }
    bool first(const Seen& s) const { return s.many || s.zone == here(); } // to be kept before all others
};
struct Room { // may anything be kept? Not while the largest free piece of addresses (MB) is small, and not again before it is clearly larger
    enum { STOP = 256, GO = 384 }; bool low = false; 
    static unsigned every(unsigned mb) { unsigned s = mb > STOP ? (mb - STOP) / 3 : 0; return s < 30 ? 30 : s > 240 ? 240 : s; } // after how many seconds to count again: while playing at most 89 MB went in 30 s (2026-12-29), so 3 a second, and until then it cannot fall under STOP. A change of zone takes more, so there it is counted at once
    bool look(unsigned mb) { low = mb < (low ? (unsigned)GO : (unsigned)STOP); return !low; }
};
}
