// soundroom: when the sound starts, the client takes one piece of memory for it, 2.5% of the computer's memory but 100 MB at most, so 100 on every computer of today. About 36 MB of it were in use after 45 minutes. This makes it 64 at most.
//  - Only when the game starts: the size is worked out once, in the constructor of the client's sound (0x97D7A6), about three seconds after our DLLs are there. If the piece exists already we change nothing and say so.
//  - Too small does not mean silence: the piece is a heap of the client's own kind, which takes more from Windows when it is full (0x8B6B80, 0x8B5170). tell says what it holds now.
//  - The client lets go of sounds nobody plays above a limit: 90% of the size, but then AudioCacheSize in the saved settings overrides it (0x988F60, 10 to 200 MB; what is saved is 90, the client's own number for 100). With that the heap would grow back. So that number counts up to 57 here, 90% of 64. The saved setting itself is not touched.
#pragma once
namespace tweak { namespace soundroom {
using patch::U8; enum { MOST = 100 << 20, OURS = 64 << 20, ABOVE = 200 << 20, LIMIT = 57 << 20 };
static U8* g_at[4]; static DWORD* g_size; static U8** g_heap; // the size in two places, the limit in two; the size it was made with, 0 before; the heap
static bool find() {
    using namespace patch; HMODULE m = client(); U8* make = only(m, "3D 00 00 40 01 77 07 B9 00 00 40 01 EB 0E B9 00 00 40 06 3D 00 00 40 06 73 02 8B C8 B8 CD CC CC CC F7 E1 C1 EA 03 8B C1 2B C2 89 86 94 01 00 00 8B C1 89 4E 44 E8"); U8* limit = only(m, "C1 E0 14 3D 00 00 A0 00 77 10 B8 00 00 A0 00 89 86 94 01 00 00 5E 5D C2 04 00 3D 00 00 80 0C 72 05 B8 00 00 80 0C 89 86 94 01 00 00 5E 5D C2 04 00"); if (!make || !limit) return false;
    U8* heap = target(make + 0x35); if (!heap || !code(heap, 0xB4) || !same(heap, "55 8B EC 51 53 56 57 8B F0 B0 3E 8D 7D FC E8") || !same(heap + 0x98, "83 A7 B4 01 00 00 FD C7 87 C8 01 00 00 08 00 00 00 89 3D")) return false; U8* take = target(heap + 0x13); if (!take || !code(take, 0x72) || !same(take + 0x4F, "6A 04 68 00 30 10 00 56 6A 00 89 35")) return false;
    g_size = *(DWORD**)(take + 0x5B); g_heap = *(U8***)(heap + 0xAB); if (!inside(g_size) || !inside(g_heap)) return false; g_at[0] = make + 15; g_at[1] = make + 20; g_at[2] = limit + 27; g_at[3] = limit + 34; return true;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static bool can(char* why, int size) { if (!found()) { snprintf(why, size, "this client is not as expected"); return false; } if (DWORD n = *g_size) { snprintf(why, size, "the sound runs already, with %lu MB", n >> 20); return false; } snprintf(why, size, "the sound has not started yet"); return true; }
static bool put(int i, DWORD v) { DWORD o; U8* p = g_at[i]; if (!VirtualProtect(p, 4, PAGE_EXECUTE_READWRITE, &o)) return false; *(volatile DWORD*)p = v; VirtualProtect(p, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), p, 4); return true; }
static bool set(bool on) { bool ok = true; for (int i = 0; i < 4; i++) ok = put(i, i < 2 ? on ? OURS : MOST : on ? LIMIT : ABOVE) && ok; if (on && !ok) set(false); return ok; }
static int tell(char* o, int size) {
    DWORD n = *g_size; U8* h = *g_heap; if (!n || !h) return snprintf(o, size, "the sound has not started yet"); DWORD holds = *(volatile DWORD*)(h + 0x1AC); if (n != OURS) return snprintf(o, size, "came too late or was not needed: the sound has %lu MB", n >> 20);
    return snprintf(o, size, "the sound began with 64 MB instead of 100 and holds %lu now, so %d MB of addresses came back", holds >> 20, std::max(0, (int)(MOST - (int)holds)) >> 20);
}
} }
