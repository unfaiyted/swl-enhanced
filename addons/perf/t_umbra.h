// Not a switch: what the search for the visible does in a frame. The library the client uses for it counts its own work, in numbers that only ever grow, and nobody reads them. /perf says them, and perf.csv has them for every line (docs/client/visibility.md, 1).
// The numbers lie in one row in the order of a table of names in the client (STAT_...). Three places of its code that raise one of them are found by their bytes, and must agree about where the row lies. Only the drawing thread raises them; reading one while it is raised gives the old or the new number.
#pragma once
namespace tweak { namespace umbra {
enum { VIEWS = 11, THINGS = 72, OUT_ = 74, OUTSIDE = 76, SEEN = 77, HIDDEN = 124, ASKED = 125, DEPTHS = 127, GROUPS = 128 }; // their places in the row
enum { N = 8 }; static const int g_which[N] = {VIEWS, THINGS, OUT_, OUTSIDE, SEEN, ASKED, HIDDEN, DEPTHS}; struct Count { unsigned v[N]; bool is; }; struct Each { double v[N]; bool is; };
static const volatile unsigned* row() {
    using namespace patch; static bool looked; static const volatile unsigned* at; if (looked) return at; looked = true; HMODULE m = client();
    U8 *a = only(m, "BE 01 00 00 00 01 35 ?? ?? ?? ?? 8B 43 04 8B C8 C1 E9 12 F6 C1 01"), *b = only(m, "B8 01 00 00 00 66 01 45 04 01 05 ?? ?? ?? ?? 5E 5D 5B C2 08 00"), *c = only(m, "81 4C 24 10 00 00 64 00 83 05 ?? ?? ?? ?? 01 5F 5D 5B"); if (!a || !b || !c) return 0; // an answer "hidden", a question, a question about a group
    U8 *h = *(U8**)(a + 7), *q = *(U8**)(b + 11), *g = *(U8**)(c + 10); if (q - h != (ASKED - HIDDEN) * 4 || g - h != (GROUPS - HIDDEN) * 4 || (size_t)h & 3 || !inside(h - HIDDEN * 4, (GROUPS + 1) * 4)) return 0; return at = (const volatile unsigned*)h - HIDDEN;
}
static Count now() { Count c = {}; if (auto r = row()) { for (int i = 0; i < N; i++) c.v[i] = r[g_which[i]]; c.is = true; } return c; }
static Each each(const Count& from, int frames) { Each e = {}; Count c = now(); if (!c.is || !from.is || frames < 1) return e; for (int i = 0; i < N; i++) e.v[i] = (double)(c.v[i] - from.v[i]) / frames; e.is = true; return e; } // they may run over
static const char HEAD[] = ",vis_views,vis_things,vis_out,vis_seen,vis_asked,vis_hidden,vis_depths"; // out: tested against the view and not in it
static void line(char* o, int size, const Each& e) { if (e.is) snprintf(o, size, ",%.1f,%.0f,%.0f,%.0f,%.1f,%.1f,%.1f", e.v[0], e.v[1], e.v[2] + e.v[3], e.v[4], e.v[5], e.v[6], e.v[7]); else snprintf(o, size, ",,,,,,,"); }
static bool say(char* o, int size, const Each& e) { if (!e.is) return false; snprintf(o, size, "What is visible, a frame: %.1f views, %.0f things looked at, %.0f of them outside, %.0f seen. %.0f questions to the graphics card, %.0f answered \"hidden\"; %.0f things drawn into the depth for it.", e.v[0], e.v[1], e.v[2] + e.v[3], e.v[4], e.v[5], e.v[6], e.v[7]); return true; }
} }
