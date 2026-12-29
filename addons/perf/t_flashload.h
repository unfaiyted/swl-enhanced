// flashload: the client loads some of its files (nearly all windows of the UI) by asking "is it there?" and sleeping 20 ms before it asks again, on the main thread, one file after the other. Most are there after one or two.
// With 1 ms instead of 20 it goes on as soon as the file is there. Nothing else changes: who loads, in what order, and what happens then.
#pragma once
namespace tweak { namespace flashload {
static patch::U8* g_at[2];
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client();
        U8* a = only(m, "56 E8 ?? ?? ?? ?? 6A 14 89 83 F0 00 00 00 FF 15 ?? ?? ?? ?? 83 BB F0 00 00 00 02 74 B0"); // asks, sleeps, still under way? again
        U8* b = only(m, "8B 35 ?? ?? ?? ?? 90 8B 83 FC 00 00 00 8B 48 68 83 C0 68 83 F9 07 74 24 8B 83 FC 00 00 00 8B 50 68 83 C0 68 83 FA 06 74 13 6A 14 FF D6 8B 83 FC 00 00 00 83 B8 90 00 00 00 00 74 CB"); // ready, failed, or sleep
        if (a && b && *(void**)(a + 16) == *(void**)(b + 2)) { g_at[0] = a + 7; g_at[1] = b + 42; } }
    snprintf(why, size, g_at[0] ? "the two waits were found" : "this client is not as expected"); return g_at[0] != 0;
}
static bool set(bool on) { bool ok = byte(g_at[0], on ? 1 : 20); ok = byte(g_at[1], on ? 1 : 20) && ok; if (on && !ok) for (auto p : g_at) byte(p, 20); return ok; }
} }
