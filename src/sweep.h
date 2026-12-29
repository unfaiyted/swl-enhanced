// When the Flash engine cleans up. It counts the objects that may be part of a ring nobody uses any more, and once they are more than about 1,000 to 1,600 it walks through everything they reach, which with our UI loaded is
// the whole UI: about 60 ms, every 0.7 to 1 second, to free 300 to 500 small objects (measured 2026-12-29, docs/performance.md). Each of these was a stutter. So we let it run seldom, and best while you stand still.
// The rule has no Windows in it, so test/mapper_test.cpp can check it. The engine's own way through, when a window or the whole UI goes away, is not touched.
#pragma once
#include <stdint.h>
namespace sweep {
struct Rule {
    enum { FEW = 3000, MANY = 40000, REST = 60000, LONGEST = 600000, STILL = 1500 }; // objects, objects, and ms: least time between two in a quiet moment, the longest without one, how long the player must have done nothing
    uint32_t last = 0, stillAt = 0; bool begun = false, still = false;
    bool may(uint32_t waiting, uint32_t least, bool quiet, uint32_t t) { // asked once a frame. least: the engine's own lowest number, below which it would never clean up
        if (!begun) { begun = true; last = t; } if (!quiet) still = false; else if (!still) { still = true; stillAt = t; }
        if (waiting <= least) return false; uint32_t age = t - last;
        return waiting >= MANY || age >= LONGEST || (still && t - stillAt >= STILL && age >= REST && waiting >= FEW);
    }
    void done(uint32_t t) { begun = true; last = t; }
};
}
#ifdef _WIN32
#include "patch.h"
namespace sweep {
enum { WAITING = 0xC, LIMIT = 0x3C, FREED = 0x48, LEAST = 0x58, TIMES = 0x54, MOVIES = 4 }; // in the engine's collector. TIMES changes with every clean-up
typedef void (__fastcall *Step)(char*, void*, unsigned*, unsigned*); // this in ecx, two values on the stack, which it clears itself
static void (*g_log)(const char*, ...); static patch::Call g_call; static bool g_found, g_on; static volatile LONG g_wish = 1, g_quiet; static struct { char* who; Rule rule; DWORD seen; } g_all[MOVIES];
static __attribute__((force_align_arg_pointer)) void __fastcall onStep(char* c, void*, unsigned* a, unsigned* b) { // on the game's thread, once a frame for each movie
    patch::In in; auto was = (Step)g_call.was; if (!g_wish) { was(c, 0, a, b); return; }
    DWORD t = GetTickCount(); int i = 0, old = 0; for (; i < MOVIES && g_all[i].who != c; i++) if (!g_all[i].who || (g_all[old].who && t - g_all[i].seen > t - g_all[old].seen)) old = i; if (i == MOVIES) { i = old; g_all[i].who = c; g_all[i].rule = {}; } g_all[i].seen = t; Rule& r = g_all[i].rule; /* a movie that is gone gives its place to a new one */ auto at = [&](int o) -> unsigned& { return *(unsigned*)(c + o); };
    unsigned n = at(WAITING), least = at(LEAST); if (!r.may(n, least, g_quiet != 0, t)) return; // only its counters would have moved
    if (at(LIMIT) > least) at(LIMIT) = least; unsigned times = at(TIMES); LARGE_INTEGER f, x, y; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&x); was(c, 0, a, b); QueryPerformanceCounter(&y);
    if (at(TIMES) == times) return; static int lines; if (lines++ < 60) g_log("clean-up of the UI's memory: %u objects looked at, %u freed, %d ms, %u s after the last, %s", n, at(FREED), (int)((y.QuadPart - x.QuadPart) * 1000 / f.QuadPart), (unsigned)(t - r.last) / 1000, g_quiet ? "you stood still" : "it could not wait"); r.done(t);
}
static bool find(HMODULE m) {
    using namespace patch; U8* p = only(m, "55 8B EC 80 7D 08 00 74 13 8D 41 24 50 8B 41 1C 8D 51 20 8B 48 10 52 E8 ?? ?? ?? ?? 5D C2 04 00"); U8* f = p ? target(p + 23) : 0;
    if (!f || !inside(f, 0x120) || !same(f, "55 8B EC 83 EC 14 56 8B F1 8B 46 54 8B 4D 0C 39 01 74") || !same(f + 0x3B, "FF 46 50 8D 50 01 8B 46 40 57 8B 7E 0C 89 56 38 3B F8") || !same(f + 0x51, "8B 4E 58 89 46 40 85 C9 74 05 3B 7E 3C 77") || !same(f + 0xEF, "8B 56 50 8B 45 F0 89 56 54") || !same(f + 0xFF, "89 4E 4C 89 46 48")) return false;
    g_call = {p + 23, (void*)onStep, f}; return true;
}
static void start(void (*log)(const char*, ...)) { g_log = log; g_found = find(GetModuleHandleA(0)); g_on = g_found && patch::lead(g_call); g_log(g_on ? "the UI's memory is cleaned up while you stand still" : "the UI's memory: this client is not as expected, so it cleans up as it likes"); }
static void update(bool wish, bool quiet) { g_wish = wish; g_quiet = quiet; }
static void stop() { if (g_on) { patch::undo(g_call); g_on = false; } } // unhook() waits until nobody is in here
}
#endif
