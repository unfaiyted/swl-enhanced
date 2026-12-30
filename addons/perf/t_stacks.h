// stacks: Wine gives each thread of a 32-bit game three stacks, and at least 1 MB of addresses for each. The second one is for 64-bit code, which such a game does not have here: of its 1 MB only the last 4 KB are used, for a record Wine keeps there. This gives back all but the last 64 KB. See docs/client/addresses.md, 2.
//  - Each new thread does it for itself, when Windows tells our DLL that it has begun, so it cannot end meanwhile. Threads that were there before keep theirs. Nothing is put back when the switch goes off: only the next threads keep all of it again.
//  - It is Wine's own memory, so it is only touched if everything looks exactly as in the Wine this was read in; anything else is left alone and counted. Under Windows itself there is no such stack, and the switch says so.
//  - DLL_THREAD_ATTACH runs under the lock of the loader: no log, no memory taken, no waiting here.
#pragma once
namespace tweak { namespace stacks {
typedef unsigned char U8; typedef unsigned long long U64; enum { WHOLE = 1 << 20, KEEP = 1 << 16, PAGE = 4096 }; enum { DONE, OTHER, USED, REFUSED, KINDS };
static volatile LONG g_on, g_count[KINDS]; typedef LONG(WINAPI* Free)(HANDLE, void**, SIZE_T*, ULONG); static Free g_free;
static U8* wide() { U8* t = (U8*)NtCurrentTeb(); int off = *(int*)(t + 0xFDC); return off && off > -0x10000 && off < 0x10000 ? t + off : 0; } // Wine's 64-bit block of this thread, beside the one of 32 bit
static U64& at(U8* b, int o) { return *(U64*)(b + o); }
static U8* mine() { // the start of this thread's second stack, or 0 if anything is not as expected
    enum { BASE = 8, LIMIT = 0x10, SELF = 0x30, START = 0x1478, RECORD = 0x1488 }; U8* t = (U8*)NtCurrentTeb(); U8* w = wide(); MEMORY_BASIC_INFORMATION m; if (!w || !VirtualQuery(w, &m, sizeof m) || m.State != MEM_COMMIT || at(w, SELF) != (DWORD)w) return 0;
    U64 d = at(w, START), top = d + WHOLE; if (!d || d & 0xFFFF || top > 0xFFFF0000u || at(w, LIMIT) != d + 2 * PAGE || at(w, BASE) <= top - PAGE || at(w, BASE) >= top || at(w, RECORD) != at(w, BASE)) return 0; U8 *a = (U8*)(DWORD)d, *here = (U8*)__builtin_frame_address(0);
    if ((here >= a && here < a + WHOLE) || *(U8**)(t + 0xE0C) == a || !(*(DWORD*)(t + 4) <= d || *(DWORD*)(t + 0xE0C) >= top)) return 0; // not the stack we stand on
    struct { DWORD off, size, state, protect; } want[] = {{0, PAGE, MEM_RESERVE, 0}, {PAGE, PAGE, MEM_COMMIT, PAGE_READWRITE | PAGE_GUARD}, {2 * PAGE, WHOLE - 2 * PAGE, MEM_COMMIT, PAGE_READWRITE}}; for (auto& x : want) if (!VirtualQuery(a + x.off, &m, sizeof m) || m.BaseAddress != a + x.off || m.AllocationBase != a || m.RegionSize != x.size || m.State != x.state || m.Protect != x.protect || m.Type != MEM_PRIVATE) return 0;
    if (VirtualQuery(a + WHOLE, &m, sizeof m) && m.AllocationBase == a) return 0; return ((WORD*)(DWORD)at(w, RECORD))[1] == 0x14C ? a : 0; // the record says: a 32-bit program
}
static bool unused(const U8* a) { for (auto p = (const DWORD*)(a + 2 * PAGE), e = (const DWORD*)(a + WHOLE - PAGE); p < e; p += 8) if (p[0] | p[1] | p[2] | p[3] | p[4] | p[5] | p[6] | p[7]) return false; return true; } // never written to: reading it costs no memory
static int give() { // for the thread that calls
    U8* a = mine(); if (!a) return OTHER; if (!unused(a)) return USED; void* from = a; SIZE_T size = WHOLE - KEEP; if (g_free(GetCurrentProcess(), &from, &size, MEM_RELEASE) < 0) return REFUSED;
    U8* w = wide(); at(w, 0x1478) = at(w, 0x10) = (DWORD)a + WHOLE - KEEP; return DONE; // where Wine frees it when the thread ends: it has to be the start of what is left
}
static void begun() { if (g_on) InterlockedIncrement(&g_count[give()]); }
static bool look(char* why, int size) {
    HMODULE n = GetModuleHandleA("ntdll.dll"); g_free = (Free)GetProcAddress(n, "NtFreeVirtualMemory"); if (!GetProcAddress(n, "wine_get_version") || !g_free) { snprintf(why, size, "only under Linux, Windows has no such stacks"); return false; }
    bool ok = false; HANDLE t = CreateThread(0, 0, [](void* r) WINAPI -> DWORD { U8* a = mine(); *(bool*)r = a && unused(a); return 0; }, &ok, 0, 0); if (t) { WaitForSingleObject(t, INFINITE); CloseHandle(t); } snprintf(why, size, ok ? "new threads have such a stack" : "this Wine is not as expected"); return ok; // looked at on a new thread
}
static bool can(char* why, int size) { static char said[96]; static bool looked, ok; if (!looked) { looked = true; ok = look(said, sizeof said); } snprintf(why, size, "%s", said); return ok; } // once: with the switch on a new thread no longer looks like this
static bool set(bool on) { if (on) for (auto& c : g_count) c = 0; InterlockedExchange(&g_on, on); return true; }
static int tell(char* o, int size) { LONG* c = (LONG*)g_count; return snprintf(o, size, "%ld threads gave back 960 KB of addresses each, %.0f MB while all of them live; left alone: %ld not as expected, %ld in use, %ld refused", c[DONE], c[DONE] * 15 / 16., c[OTHER], c[USED], c[REFUSED]); }
} }
