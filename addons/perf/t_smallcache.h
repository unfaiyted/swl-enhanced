// smallcache: the client keeps what is no longer needed (meshes, textures, animations, packed as loaded) in case it comes back: up to 512 MB of the 4 GB it can address at all. With this it keeps half of that, and lets go of the oldest at its next tidying.
// Not faster, rather a little less so, as more has to be read again. It is there for long sessions in which the free addresses run out (addons/watch warns of that).
#pragma once
namespace tweak { namespace smallcache {
static DWORD** g_manager; static DWORD g_was; enum { LIMIT = 0x98 / 4, HELD = 0xA0 / 4 }; // both are 64 bits wide, the upper halves are 0
static DWORD* manager() { // the client makes it once when it starts and keeps it
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); if (U8* p = only(m, "8B 0D ?? ?? ?? ?? C7 84 24 F8 00 00 00 0F 00 00 00 89 9C 24 F4 00 00 00 88 9C 24 E4 00 00 00 3B F3 7C 0F 8B C6 99 89 81 98 00 00 00 89 91 9C 00 00 00")) if (inside(*(void**)(p + 2))) g_manager = *(DWORD***)(p + 2); } // where a limit from the settings is written
    return g_manager ? *g_manager : 0;
}
static int held() { DWORD* m = manager(); return m && !m[HELD + 1] ? (int)(m[HELD] >> 20) : -1; }
static bool can(char* why, int size) {
    DWORD* m = manager(); if (!m) { snprintf(why, size, g_manager ? "nothing is loaded yet" : "this client is not as expected"); return false; } DWORD v = m[LIMIT]; bool ok = !m[LIMIT + 1] && v >= 64u << 20 && v <= 2048u << 20; snprintf(why, size, ok ? "%lu MB at most, now half" : "the limit is not as expected", v >> 20); return ok;
}
static bool set(bool on) { DWORD* m = manager(); if (!m) return !on; if (on) { g_was = m[LIMIT]; InterlockedExchange((LONG*)&m[LIMIT], g_was / 2); } else InterlockedCompareExchange((LONG*)&m[LIMIT], g_was, g_was / 2); return true; }
static int tell(char* o, int size) { return snprintf(o, size, "%d MB kept", held()); }
} }
