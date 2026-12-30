// depth: how much of its stack the drawing thread has ever used, and how long the client's list of the sun's shadow tiles is and how deep its tree. Only looked at, from a thread of ours; nothing is stopped or changed. For the freeze at changing characters, docs/client/loading.md.
//  - The stack: Wine makes all of it ready at once, so Windows' own mark says nothing there. But a new stack is all zero, so the lowest place that is not zero has been used. What was used and left zero is not seen, so it is this much or a little more. Each look goes only through what was unused the last time.
//  - The tiles: the client's 0xD73830 takes 131,880 bytes of the stack at once and 264 more for each tile without another above it. Three functions go down the tree by calling themselves. Each tile has four places for those below it, from +0x1C on. The drawing thread may change all this while we read, so a number can be off by some, and every address is asked for with care.
#pragma once
#include <windows.h>
#include <stdio.h>
#include "patch.h"
namespace depth {
enum { LEVELS = 64, NODES = 20000, FIXED = 131880, EACH = 264 };
struct Tiles { unsigned roots, all; int levels; bool cut; }; // roots: without another above. all, levels: of the longer of the two trees. cut: too many or too deep to be right, so we stopped
static DWORD g_low, g_base, g_used; static const DWORD* const* g_set[2]; static const char* const* g_session; static unsigned g_most; // used: the lowest place found so far. set: the client's pointers to near and far shadow. most: the longest list so far
static bool get(DWORD at, void* to, DWORD n) { SIZE_T r = 0; return at >= 0x10000 && ReadProcessMemory(GetCurrentProcess(), (void*)at, to, n, &r) && r == n; }
static void begin(DWORD low, DWORD base) { if (low != g_low || base != g_base) { g_low = low; g_base = g_used = base; } }
static int used() { // KB, -1: not known. One thread of ours at a time
    if (!g_base) return -1; static DWORD page[1024]; for (DWORD at = g_low; at < g_used;) {
        MEMORY_BASIC_INFORMATION m; if (!VirtualQuery((void*)at, &m, sizeof m)) return -1; DWORD end = (DWORD)m.BaseAddress + m.RegionSize; if (end > g_used) end = g_used; if (m.State != MEM_COMMIT || m.Protect != PAGE_READWRITE) { at = end; continue; } // its end that warns, or not there yet
        for (; at < end; at += 4096) { if (!get(at, page, 4096)) continue; for (int i = 0; i < 1024; i++) if (page[i] && at + i * 4 < g_used) { g_used = at + i * 4; return (int)((g_base - g_used + 1023) >> 10); } } }
    return (int)((g_base - g_used + 1023) >> 10);
}
static void down(DWORD node, int level, Tiles& t) { if (++t.all > NODES || level > LEVELS) { t.cut = true; return; } if (level > t.levels) t.levels = level; DWORD below[4]; if (!get(node + 0x1C, below, sizeof below)) return; for (DWORD b : below) if (b && !t.cut) down(b, level + 1, t); }
static bool list(int k, DWORD* from, unsigned* n) { DWORD s = 0, r[2]; if (!g_set[k] || !get((DWORD)g_set[k], &s, 4) || !get(s + 0x1A0, r, 8) || r[1] < r[0] || r[1] - r[0] > 4u << 20) return false; *from = r[0]; *n = (r[1] - r[0]) / 4; return true; }
static unsigned roots() { unsigned most = 0, n; DWORD from; for (int k = 0; k < 2; k++) if (list(k, &from, &n) && n > most) most = n; if (most > g_most) g_most = most; return most; } // cheap: how long the longer list is
static Tiles tiles() { Tiles best = {}; roots(); for (int k = 0; k < 2; k++) { DWORD from; unsigned n; if (!list(k, &from, &n)) continue; Tiles t = {n, 0, 0, false}; for (unsigned i = 0; i < n && !t.cut; i++) { DWORD a; if (get(from + i * 4, &a, 4) && a) down(a, 1, t); } if (t.all > best.all) best = t; } return best; }
static int state() { // the client's login state, see src/early.h
    DWORD s = 0; int v = -1; return g_session && get((DWORD)g_session, &s, 4) && get(s + 0x24, &v, 4) && v >= 0 && v < 16 ? v : -1;
}
static bool find(HMODULE m) {
    using namespace patch; g_set[0] = g_set[1] = 0; g_session = 0; g_most = 0; if (!m) return false;
    U8* a = only(m, "8B 15 ?? ?? ?? ?? 52 E8 ?? ?? ?? ?? F3 0F 10 05 ?? ?? ?? ?? 0F 2F 05 ?? ?? ?? ?? 76 0B A1 ?? ?? ?? ?? 50 E8"); // the shadow's index picture, near and far
    if (a && target(a + 7) && target(a + 7) == target(a + 39) && inside(*(U8**)(a + 2)) && inside(*(U8**)(a + 34))) { g_set[0] = *(const DWORD* const**)(a + 2); g_set[1] = *(const DWORD* const**)(a + 34); }
    U8* p = only(m, "A1 ?? ?? ?? ?? 85 C0 75 24 50 6A 08 68 B0 01 00 00 E8 ?? ?? ?? ?? 83 C4 0C 85 C0 74 09 8B F0 E8 ?? ?? ?? ?? EB 02 33 C0 A3 ?? ?? ?? ?? 8B 40 24 83 F8 0C 75"); if (p && inside(*(U8**)(p + 1))) g_session = *(const char* const**)(p + 1); return g_set[0] && g_session;
}
static volatile LONG g_busy;
static int say(char* o, int size) { // two threads of ours ask; nobody waits
    if (InterlockedExchange(&g_busy, 1)) return snprintf(o, size, "the drawing thread's stack: being looked at"); struct Free { ~Free() { InterlockedExchange(&g_busy, 0); } } free_; int kb = used(); Tiles t = tiles(); char s[60] = "not known"; if (kb >= 0) snprintf(s, sizeof s, "%d of %lu KB", kb, (g_base - g_low) >> 10); if (!g_set[0]) return snprintf(o, size, "the drawing thread's stack: used %s at most so far; the sun's shadow tiles were not found", s);
    return snprintf(o, size, "the drawing thread's stack: used %s at most so far; the sun's shadow: %u tiles at the top, %u at most so far (they take %u KB of it), %u in all, %d levels%s", s, t.roots, g_most, (FIXED + g_most * EACH) >> 10, t.all, t.levels, t.cut ? ", TOO MANY OR A RING" : "");
}
}
