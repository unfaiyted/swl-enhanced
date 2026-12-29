// loadwait: where the main thread waits for a file, the client looks only now and then whether it is there: windows of the UI and their kind every 20 ms (two places, sleeping in between), everything else every 50 ms if the loader does not wake it earlier, which it normally does.
// With 1 and 2 ms it goes on as soon as the file is there. Nothing else changes: who loads, in what order, and what happens then. While nothing is waited for, none of this runs.
#pragma once
namespace tweak { namespace loadwait {
static struct { patch::U8 *at, was, now; } g_at[3] = {{0, 20, 1}, {0, 20, 1}, {0, 50, 2}};
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* a = only(m, "56 E8 ?? ?? ?? ?? 6A 14 89 83 F0 00 00 00 FF 15 ?? ?? ?? ?? 83 BB F0 00 00 00 02 74 B0"); // asks, sleeps, still under way? again
        U8* b = only(m, "8B 35 ?? ?? ?? ?? 90 8B 83 FC 00 00 00 8B 48 68 83 C0 68 83 F9 07 74 24 8B 83 FC 00 00 00 8B 50 68 83 C0 68 83 FA 06 74 13 6A 14 FF D6 8B 83 FC 00 00 00 83 B8 90 00 00 00 00 74 CB"); // ready, failed, or sleep
        U8* c = only(m, "8B 1D ?? ?? ?? ?? 8B 75 08 56 E8 ?? ?? ?? ?? 8B 46 40 85 C0 74 05 6A 32 50 FF D3 83 BF 88 00 00 00 00 75 E5"); // takes in what has arrived, waits for the loader's signal, still under way? again
        ok = a && b && c && *(void**)(a + 16) == *(void**)(b + 2); if (ok) { g_at[0].at = a + 7; g_at[1].at = b + 42; g_at[2].at = c + 23; } }
    snprintf(why, size, ok ? "the three waits were found" : "this client is not as expected"); return ok;
}
static bool set(bool on) { bool ok = true; for (auto& p : g_at) ok = byte(p.at, on ? p.now : p.was) && ok; if (on && !ok) for (auto& p : g_at) byte(p.at, p.was); return ok; }
} }
