// smallcache: the client keeps what is no longer needed (meshes, textures, animations, packed as loaded) in case it comes back: up to 512 MB of the 4 GB it can address at all. With this it keeps half of that, and lets go of the oldest at its next tidying.
// Not faster, rather a little less so, as more has to be read again. It is there for long sessions in which the free addresses run out (addons/watch warns of that).
// What is let go goes back to the client's own allocator, which may keep the addresses for itself. So look at store_mb and open_mb in perf.csv before and after: only open_mb says whether it helped.
#pragma once
namespace tweak { namespace smallcache {
static DWORD** g_manager; static DWORD g_was; enum { LIMIT = 0x98 / 4, HELD = 0xA0 / 4 }; // both are 64 bits wide, the upper halves are 0
static DWORD* manager() { // the client makes it once when it starts and keeps it
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); if (U8* p = only(m, "8B 0D ?? ?? ?? ?? C7 84 24 F8 00 00 00 0F 00 00 00 89 9C 24 F4 00 00 00 88 9C 24 E4 00 00 00 3B F3 7C 0F 8B C6 99 89 81 98 00 00 00 89 91 9C 00 00 00")) if (inside(*(void**)(p + 2)) && only(m, "33 C9 03 86 A0 00 00 00 13 8E A4 00 00 00 3B 8E 9C 00 00 00 77 ?? 72 ?? 3B 86 98 00 00 00")) g_manager = *(DWORD***)(p + 2); } // where a limit from the settings is written, and the tidying, which adds up what is held and compares it with the limit
    return g_manager ? *g_manager : 0;
}
static int held() { // the tidying starts again from 0 while it counts, so take the most of a few looks
    DWORD* m = manager(); if (!m) return -1; DWORD most = 0; for (int i = 0; i < 6; i++) { if (i) Sleep(3); most = std::max<DWORD>(most, m[HELD]); } return (int)(most >> 20);
}
static bool can(char* why, int size) {
    DWORD* m = manager(); if (!m) { snprintf(why, size, g_manager ? "nothing is loaded yet" : "this client is not as expected"); return false; } DWORD v = m[LIMIT]; bool ok = !m[LIMIT + 1] && v >= 64u << 20 && v <= 2048u << 20; snprintf(why, size, ok ? "%lu MB at most, now half" : "the limit is not as expected", v >> 20); return ok;
}
static bool set(bool on) { DWORD* m = manager(); if (!m) return !on; if (on) { g_was = m[LIMIT]; InterlockedExchange((LONG*)&m[LIMIT], g_was / 2); } else InterlockedCompareExchange((LONG*)&m[LIMIT], g_was, g_was / 2); return true; }
static int tell(char* o, int size) { return snprintf(o, size, "%d MB kept", held()); }
} }
