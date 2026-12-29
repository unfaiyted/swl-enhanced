// What the eight sliders of the game's graphics options hide: some forty values, of which these cost the render thread most. Each switch lowers a few of them, to what the game itself takes at a slider in the middle; "lean" lowers most of them a little.
// The client reads them anew all the time and works them out from the sliders at every start. It never saves them, and we never touch the sliders: whatever happens here, the saved settings stay as they are.
// A value is never raised above what the player's sliders ask for, and a slider moved meanwhile counts at once.
#pragma once
#include "draw.h"
namespace tweak { namespace looks {
using patch::U8; enum { LEAN = 1, SMALL = 2, DETAIL = 4, GRASS = 8, RANGE = 16, PEOPLE = 32 }; static int g_on;
struct Value { const char* sig; int at; bool object; float lean, less; bool more; int group; float** where; float* p; perf::Held<float> h; }; // at: the address in the bytes found. object: there is a pointer to an object, which holds it at 0x60. lean 0: not part of it
#define SWLPAD_CULL "F3 0F 10 05 ?? ?? ?? ?? EB 08 F3 0F 10 05 ?? ?? ?? ?? F3 0F 59 45 0C F3 0F 10 56 24 F3 0F 59 56 20 F3 0F 59 15 ?? ?? ?? ?? 8A 5E 44 0F 28 C8 F3 0F 10 45 08 F3 0F 5C C2 0F 2F 05 ?? ?? ?? ?? F3 0F 11 4D 0C 76 0D F3 0F 5E 0D ?? ?? ?? ?? F3 0F 11 4D 0C F3 0F 10 15 ?? ?? ?? ?? 0F 2F D1 76 0E 0F 2F 05 ?? ?? ?? ?? 76 05 80 CB FF EB 6F F3 0F 10 15 ?? ?? ?? ?? 0F 2F D1 76 0E 0F 2F 05 ?? ?? ?? ?? 76 05 80 CB FF EB 54 F3 0F 10 15 ?? ?? ?? ?? 0F 2F D0 76 04 32 DB"
static Value g_v[] = {
    {SWLPAD_CULL, 87, false, 12 * 12, 15 * 15, true, SMALL},   // things smaller than this on the screen (squared) ...
    {SWLPAD_CULL, 99, false, 50, 40, false, SMALL},            // ... and farther than this are left out
    {SWLPAD_CULL, 114, false, 75 * 75, 100 * 100, true, SMALL}, // the same once more, for what is far away
    {SWLPAD_CULL, 126, false, 150, 125, false, SMALL},
    {SWLPAD_CULL, 14, false, .9f, .8f, false, DETAIL},         // how large things count when the simpler model is chosen
    {SWLPAD_CULL, 4, false, .8f, .6f, false, DETAIL},          // the same for trees
    {SWLPAD_CULL, 141, false, 40, 30, false, DETAIL},          // nearer than this always the best model
    {"8B 15 ?? ?? ?? ?? F3 0F 10 45 14 0F 2F 42 60 77 09 80 3D ?? ?? ?? ?? 00", 2, true, 25, 20, false, DETAIL},                       // all bones of a figure up to here
    {"A1 ?? ?? ?? ?? F3 0F 10 40 60 F3 0F 59 83 9C 00 00 00 F3 0F 10 4D 14 0F 2F C8 77 09 80 3D", 1, true, 25, 20, false, DETAIL},      // its full movements up to here
    {"8B 55 08 A1 ?? ?? ?? ?? F3 0F 10 82 9C 00 00 00 F3 0F 10 48 60 0F 2F C8 76 05 0F 28 D0 EB 03 0F 28 D1", 4, true, 100, 40, false, GRASS},
    {"F3 0F 10 05 ?? ?? ?? ?? F3 0F 10 0D ?? ?? ?? ?? 0F 2F C8 76 1A 85 F6 74 0A", 12, false, 30, 0, false, GRASS},                    // the finer grass
    {"8D 4C 24 10 77 04 8D 4C 24 2C F3 0F 10 05 ?? ?? ?? ?? 0F 2F 01 0F 82", 14, false, 150, 100, false, RANGE},                     // marks and dirt on surfaces
    {"80 3D ?? ?? ?? ?? 00 F3 0F 10 05 ?? ?? ?? ?? F3 0F 11 44 24 30 74 4B 85 F6 74 47", 11, false, 150, 100, false, RANGE},          // smoke, sparks, spells
    {"F3 0F 10 05 ?? ?? ?? ?? F3 0F 59 C0 F3 0F 11 44 24 28 E8 ?? ?? ?? ?? F3 0F 10 40 08", 4, false, 0, 100, false, PEOPLE},
};
static bool find() { static bool looked, found; if (!looked) { looked = found = true; const char* s = 0; U8* p = 0; for (auto& v : g_v) { if (v.sig != s) p = patch::only(client(), s = v.sig); void* a = p ? *(void**)(p + v.at) : 0; if (!a || !patch::inside(a) || (uintptr_t)a & 3) { found = false; break; } if (v.object) v.where = (float**)a; else v.p = (float*)a; } } return found; }
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, ok ? "changes how it looks" : "this client is not as expected"); return ok; }
static void tick() { // only ever writes over the value it has just looked at, so what the client sets in the same moment is not lost
    for (auto& v : g_v) { float* p = v.object ? (*v.where ? *v.where + 0x60 / 4 : 0) : v.p; if (!p) continue; bool less = g_on & v.group, on = less || (g_on & LEAN && v.lean > 0);
        for (int i = 0; i < 4; i++) { LONG was = *(volatile LONG*)p, to; float now; memcpy(&now, &was, 4); if (!(now >= 0)) break; auto h = v.h; float f = perf::follow(h, now, less ? v.less : v.lean, v.more, on); memcpy(&to, &f, 4); if (to == was || InterlockedCompareExchange((LONG*)p, to, was) == was) { v.h = h; break; } } }
}
template <int G> static bool set(bool on) { if (on) g_on |= G; else g_on &= ~G; tick(); return true; }
} }
