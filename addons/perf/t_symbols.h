// symbols: when it starts, the client reads the names of the functions of every loaded DLL with Windows' dbghelp, to be able to name them in a crash report. That stays in memory until the end: about 100 MB under Wine. This lets go of it, once.
//  - The crash report is as before: the client asks "are they there?" (0x468990) each time before it uses them, and reads them again if not. That then takes a moment, see tell.
//  - dbghelp allows one thread at a time. The client has a lock (0x468C80), but holds it only while it reads them; its two users, 0x468F50 (where are we?) and 0x468CC0 (what is the name of this?), work without it. So all 20 calls of these two go through us for some seconds, counted.
//    We wait until any that began before is long over, and until nobody is inside; whoever comes in the few milliseconds after that waits for us. Then the calls are put back.
//  - The client has a function for this itself (0x468C00), called at its end. We do the same by hand, because it also throws the lock away and never makes another: from then on two threads could read the names at the same time.
//  - Where: on our own thread. No thread of the client waits for it.
// Switched off, nothing is to be put back.
#pragma once
namespace tweak { namespace symbols {
using patch::U8; enum { SITES = 20, BEFORE = 5000, WAITS = 0, WORKED, NONE, REFUSED };
typedef int(__cdecl* Walk)(void*, void*, void*, void*); // both take four values from the stack and nothing in registers
static patch::Call g_call[SITES]; static int g_n; static Walk g_walk, g_name; static U8 **g_dll, **g_clean, **g_lock; static DWORD* g_there; static volatile LONG g_inside, g_gate; static DWORD g_since, g_before = BEFORE; static bool g_led, g_stay; // stay: one of the client's threads never came back out of ours
static struct { int state; double ms; int mb, again; bool was; } g_did;
static void enter() { for (DWORD t = GetTickCount();;) { InterlockedIncrement(&g_inside); if (!g_gate || GetTickCount() - t > 10000) return; InterlockedDecrement(&g_inside); Sleep(1); } }
template <Walk* F> static int __cdecl counted(void* a, void* b, void* c, void* d) { enter(); int r = (*F)(a, b, c, d); InterlockedDecrement(&g_inside); return r; } // an error that jumps out of it leaves it counted: then we never let go
static bool find() {
    using namespace patch; HMODULE m = client();
    U8* end = only(m, "A1 ?? ?? ?? ?? 56 57 33 FF 85 C0 74 43 E8 ?? ?? ?? ?? 8B F0 3B F7 74 07 56 FF 15 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 50 FF 15 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 51 FF 15 ?? ?? ?? ?? 89 3D ?? ?? ?? ?? 89 3D ?? ?? ?? ?? 3B F7 74 07 56 FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 8B F0 3B C7 74 10 50 FF 15");
    U8* name = only(m, "55 8B EC 83 E4 F0 81 EC 44 0A 00 00 A1 ?? ?? ?? ?? 33 C4 89 84 24 40 0A 00 00 8B 45 0C 53 8B 5D 08 56 57 68 00 04 00 00 8D 4C 24 4C 6A 00 51"); U8* walk = only(m, "55 8B EC 81 EC 18 04 00 00 A1 ?? ?? ?? ?? 33 C5 89 45 F8 56 57 C7 85 1C FC FF FF 00 00 00 00 FF 15 ?? ?? ?? ?? 89 45 FC 83 7D 14 00 75 09");
    if (!end || !name || !walk) return false; U8* read = target(name + 0x72); if (!read || read != target(walk + 0x37) || !code(read, 0x210) || !same(read, "55 8B EC B8 08 20 00 00 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 33 C5 89 45 FC A1 ?? ?? ?? ?? 56 57 85 C0 0F 85 DF 01 00 00 E8")) return false; // both ask for the names first
    g_there = *(DWORD**)(end + 1); g_clean = *(U8***)(end + 0x28); g_dll = *(U8***)(end + 0x2E); g_lock = *(U8***)(end + 0x51); // are they there, dbghelp's SymCleanup, dbghelp, the lock
    if (*(DWORD**)(read + 0x18) != g_there || target(read + 0x26) != target(end + 13) || *(DWORD**)(end + 0x41) != g_there || *(U8***)(end + 0x3B) != g_dll) return false; for (void* p : {(void*)g_there, (void*)g_clean, (void*)g_dll, (void*)g_lock}) if (!inside(p)) return false;
    g_name = (Walk)name; g_walk = (Walk)walk; g_n = 0; Text t[8]; for (int i = 0, k = texts(m, t, 8); i < k; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) { U8* to = p + 5 + *(int*)(p + 1); if (to != name && to != walk) continue; if (g_n == SITES) return false; g_call[g_n++] = {p, to == walk ? (void*)counted<&g_walk> : (void*)counted<&g_name>, to}; }
    return g_n == SITES;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, ok ? "some seconds from now" : "this client is not as expected"); return ok; }
static int taken() { MEMORY_BASIC_INFORMATION m; unsigned long long n = 0; for (U8* p = 0; VirtualQuery(p, &m, sizeof m); p += m.RegionSize) { if (m.State != MEM_FREE) n += m.RegionSize; if (p + m.RegionSize <= p) break; } return (int)(n >> 20); } // MB of addresses
static bool unhook() { if (g_led) { g_led = false; for (int i = g_n; i--;) patch::undo(g_call[i]); g_stay = !patch::quiet(g_inside); } return !g_stay; }
static bool clean() { // false: try again later
    int before = *g_there ? taken() : 0; InterlockedExchange(&g_gate, 1); bool ok = false; auto l = *(CRITICAL_SECTION**)g_lock;
    if (!g_inside && l && TryEnterCriticalSection(l)) { ok = true; auto dll = (HMODULE)*g_dll; auto f = (BOOL(WINAPI*)(HANDLE))*g_clean;
        if (!*g_there || !dll || !f) g_did.state = NONE; else if ((void*)f != (void*)GetProcAddress(dll, "SymCleanup")) g_did.state = REFUSED;
        else { LARGE_INTEGER a, b, q; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&a); f(GetCurrentProcess()); *g_dll = 0; *g_there = 0; FreeLibrary(dll); QueryPerformanceCounter(&b); g_did.ms = (b.QuadPart - a.QuadPart) * 1e3 / q.QuadPart; g_did.state = WORKED; }
        LeaveCriticalSection(l); }
    InterlockedExchange(&g_gate, 0); if (g_did.state == WORKED) g_did.mb = before - taken(); return ok;
}
static bool set(bool on) {
    if (!on) return unhook(); g_did = {}; if (!*g_there) { g_did.state = NONE; return true; } // also when the addon starts anew and it was done before
    g_since = GetTickCount(); g_led = true; for (int i = 0; i < g_n; i++) if (!patch::lead(g_call[i])) { unhook(); return false; } return true;
}
static int tell(char* o, int size) {
    static const char* const S[] = {"waits until nobody uses the names", "", "the names are not in memory, nothing to do", "nothing done: not the library that was expected"}; if (g_did.state != WORKED) return snprintf(o, size, "%s", S[g_did.state]);
    char again[60] = ""; if (g_did.again) snprintf(again, sizeof again, "; read again %d times since", g_did.again); return snprintf(o, size, "let go of the names, %d MB of addresses came back, took %.1f ms%s", g_did.mb, g_did.ms, again);
}
static void tick() {
    if (g_did.state == WORKED) { bool is = *g_there != 0; g_did.again += is && !g_did.was; g_did.was = is; return; } if (g_did.state != WAITS || GetTickCount() - g_since < g_before || !clean()) return;
    unhook(); char b[200], o[240]; tell(b, sizeof b); snprintf(o, sizeof o, "symbols: %s", b); if (g_say) g_say(o);
}
} }
