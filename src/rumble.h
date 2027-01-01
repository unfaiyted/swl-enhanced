// Rumble: what several events at once add up to, and when the controller has to be told. No Windows calls, so it can be tested natively; motors.h connects it.
#pragma once
#include <stdint.h>
#include <string.h>
#include "due.h"
namespace rumble {
struct Step { uint8_t low, high; uint16_t ms; }; // low: the strong, slow motor on the left; high: the light, quick one on the right. The same layout as AddonRumble in addon.h
enum { STEPS = 16, VOICES = 8, LONGEST = 2000, LATE = 60, NONSTOP = 3000, PAUSE = 500, GAP = 12, STALE = 250, FROZEN = 700 };
inline bool frozen(uint32_t tick, uint32_t drawn) { return due::since(tick, drawn) >= FROZEN; } // never drawn is frozen, too. The picture may be newer than the time the round began with: once that was "not drawn for 49 days", and until 2026-12-30 it threw away what was playing, a few in a hundred clicks
inline bool past(uint32_t now, uint32_t t) { return due::reached(now, t); }

// Everything that plays at the moment, each with its owner. The strongest wins, per motor; the click of a button comes on top of it, or it would be lost under everything longer. Nothing lasts longer than LONGEST, and after NONSTOP without a pause everything ends.
class Mixer {
    struct Voice { const void* owner; Step s[STEPS]; int n; uint32_t from, end; bool felt; } v[VOICES] = {}; int count = 0; bool on = false, tired = false; uint32_t since = 0, rest = 0;
    struct Click { const void* owner; Step s[STEPS + 1]; int n, k; uint32_t at, asked; bool told; } c = {}; // the button's; n = 0: none. Step k since at. A step only counts from when the controller was really told, so neither a round that took long nor a controller that is busy can swallow one
    void remove(int i) { v[i] = v[--count]; }
public:
    bool play(const void* owner, const Step* s, int n, uint32_t now) {
        if (!s || n < 1 || n > STEPS) return false; if (tired && !past(now, rest)) return false; Voice q = {}; q.owner = owner; uint32_t t = 0;
        for (int i = 0; i < n && t < LONGEST; i++) { Step a = s[i]; if (a.ms > LONGEST - t) a.ms = (uint16_t)(LONGEST - t); t += a.ms; q.s[q.n++] = a; }
        if (!t) return false; q.from = now; q.end = now + t;
        int at = count; if (count == VOICES) { at = 0; for (int i = 1; i < count; i++) if ((int32_t)(v[i].end - v[at].end) < 0) at = i; } else count++; // the one that ends first makes room
        v[at] = q; return true;
    }
    bool click(const void* owner, const Step* s, int n, uint32_t now) { // a new one ends the one before, with a gap, so that two are always two
        if (!s || n < 1 || n > STEPS || (tired && !past(now, rest))) return false; uint32_t t = 0; for (int i = 0; i < n; i++) t += s[i].ms; if (!t || t > LONGEST) return false;
        bool rang = c.n > 0; c = {}; if (rang) c.s[c.n++] = {0, 0, GAP}; for (int i = 0; i < n; i++) c.s[c.n++] = s[i]; c.owner = owner; c.at = c.asked = now; return true;
    }
    void told(uint32_t now) { if (c.n && !c.told) { c.told = true; c.at = now; } } // what at() gave last is what the controller plays now
    void drop(const void* owner) { for (int i = count; i--;) if (v[i].owner == owner) remove(i); if (c.owner == owner) c = {}; }
    void clear() { count = 0; c = {}; on = false; }
    bool any() const { return count > 0 || c.n > 0; }
    void at(uint32_t now, uint8_t* low, uint8_t* high) {
        *low = *high = 0;
        for (int i = count; i--;) { uint32_t late = now - v[i].from; if (!v[i].felt && late <= LATE) { v[i].from = now; v[i].end += late; } v[i].felt = true; // it begins when the controller is first told, or a short one would be over before that
            if (past(now, v[i].end)) { remove(i); continue; } uint32_t t = now - v[i].from; int k = 0; while (k < v[i].n - 1 && t >= v[i].s[k].ms) t -= v[i].s[k++].ms;
            const Step& a = v[i].s[k]; if (a.low > *low) *low = a.low; if (a.high > *high) *high = a.high; }
        if (c.n) { if (c.told ? now - c.at >= c.s[c.k].ms : now - c.asked > STALE) { if (!c.told || ++c.k >= c.n) c = {}; else { c.told = false; c.asked = now; } }
            if (c.n) { int l = *low + c.s[c.k].low, h = *high + c.s[c.k].high; *low = (uint8_t)(l > 255 ? 255 : l); *high = (uint8_t)(h > 255 ? 255 : h); } }
        if (!*low && !*high) { on = false; return; } if (!on) { on = true; since = now; }
        if (now - since >= NONSTOP) { clear(); *low = *high = 0; tired = true; rest = now + PAUSE; }
    }
};

// Decides when to write to the controller. What begins after silence is sent twice: a DualSense may need two orders until its actuators have changed over from sound to motors (SDL does the same), and one lost here was a click not felt. Nothing at all before the first rumble. A stop is sent twice, as a lost one would leave the motors on, and what goes on is repeated in case another program wrote in between.
class Output {
    uint8_t low = 0, high = 0; uint32_t sent = 0; int stops = 0, starts = 0, fails = 0;
public:
    enum { APART = 8, REPEAT = 400, STOPS = 2, SECOND = 120, RETRY = 100, GIVEUP = 5 };
    bool idle() const { return !low && !high && !stops; }
    bool broken() const { return fails >= GIVEUP; }
    bool plays(uint8_t l, uint8_t h) const { return l == low && h == high; }
    void forget() { *this = Output(); } // another controller, or none
    bool due(uint8_t l, uint8_t h, uint32_t now) const {
        if (broken()) return false; if (fails && now - sent < RETRY) return false; bool change = l != low || h != high, off = !l && !h;
        if (change) return off || fails || idle() || now - sent >= APART; return off ? stops > 0 && now - sent >= SECOND : now - sent >= (starts ? (uint32_t)APART : (uint32_t)REPEAT);
    }
    void done(uint8_t l, uint8_t h, uint32_t now, int result) { // 1 sent, 0 busy: ask again, -1 refused
        if (!result) return; sent = now; if (result < 0) { if (++fails >= GIVEUP) stops = low = high = 0; return; }
        fails = 0; bool began = !low && !high; low = l; high = h; if (l || h) { stops = STOPS; starts = began ? 1 : 0; } else { starts = 0; if (stops) stops--; }
    }
};
}
