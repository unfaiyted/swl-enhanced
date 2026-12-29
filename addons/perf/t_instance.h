// The client can draw equal things (same model, same material) with one call, up to a few dozen at a time, and ships everything for it, but leaves it off: then each is a call of its own with its own constants.
// It decides anew for every batch, so it can be switched at any time. The first time it needs shaders of another kind, which nobody has compiled yet: it does that on its own worker, keeps them in its local cache, and leaves such a batch out of the picture until they are ready.
#pragma once
namespace tweak { namespace instance {
static volatile LONG *g_mode, *g_level; static LONG g_was;
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); // the client's own way to set it, and two places that ask for it
        U8 *p = only(m, "55 8B EC 56 8B 75 08 39 35 ?? ?? ?? ?? 74 52 83 3D ?? ?? ?? ?? 02 7C 49 68 ?? ?? ?? ?? FF 15"), *q = only(m, "39 05 ?? ?? ?? ?? 75 09 39 45 0C 7E 04 B0 01 EB 02 32 C0"), *r = only(m, "83 3D ?? ?? ?? ?? 01 89 74 24 54 75 14 83 F9 01 7E 0F");
        if (p && q && r) { LONG* a = *(LONG**)(p + 9); if (a == *(LONG**)(q + 2) && a == *(LONG**)(r + 2) && inside(a) && inside(*(LONG**)(p + 17))) { g_mode = a; g_level = *(LONG**)(p + 17); } } }
    snprintf(why, size, g_mode ? "the client has it, unused" : "this client is not as expected"); return g_mode != 0;
}
static bool set(bool on) {
    if (on) { if (*g_level && *g_level < 2) return false; g_was = InterlockedExchange(g_mode, 1); return true; } // below that the graphics card cannot; the client's own way refuses, too
    InterlockedCompareExchange(g_mode, g_was, 1); return true;
}
} }
