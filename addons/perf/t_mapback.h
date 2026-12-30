// mapback: the pieces of the map and other pictures of the client's own windows, when they are given back. Their number of users is guarded by the one lock the drawing thread holds while it draws a frame, so giving one back in the middle of the main thread's work means waiting until the frame is drawn: 213 ms once, at the end of a cutscene (docs/client/loading.md).
// Here the main thread asks for the lock without waiting. If it is taken, the picture is noted, with the use that was to be given back, and the main thread goes on. The same frame still, right after the main thread has waited for the drawing thread anyway, the client takes this lock itself to look through pictures it keeps for three more frames (0xD4CFE0). There the noted ones are given back, in their order, just before that: so the client's own three frames count as ever.
// Nothing else holds on to a noted picture, and nobody can find it by the window that had it, as that is gone. By its name it can still be found: then it gets another user, under the lock, as at any time.
// Not everything of the 213 ms is won: the main thread waits for the drawing thread at the end of its frame in any case. What is won is what it gets done until then, and that is what /perf says.
#pragma once
extern "C" { __attribute__((used)) volatile int swlpad_mbNoted; __attribute__((used)) void* swlpad_mbWas; } // how many are noted; what the client calls at the start of handing over a frame
namespace tweak { namespace mapback {
using patch::U8; enum { MOST = 256, QUIET = 3000 }; // QUIET, ms: no round for so long, then there may be none (leaving, a loading picture), and everything goes the client's way
typedef void (__fastcall *End)(U8*); typedef void (__cdecl *Plain)(); typedef void (WINAPI *Lock)(CRITICAL_SECTION*); typedef void (__thiscall *Free)(void*, int);
static patch::Call g_call[3]; static CRITICAL_SECTION* g_lock; static Lock *g_enter, *g_leave; static volatile LONG *g_depth; static volatile DWORD* g_owner; // the client's lock, how it takes it, how often it is taken and by whom, as the client notes it
static volatile bool g_want; static U8* g_kept[MOST]; static volatile int& g_n = swlpad_mbNoted; static volatile DWORD g_main, g_seen; static double g_from; static volatile unsigned g_all, g_free, g_put, g_most, g_full; static volatile double g_ms, g_longest; // all only on the main thread
static double now() { static LARGE_INTEGER f; LARGE_INTEGER t; if (!f.QuadPart) QueryPerformanceFrequency(&f); QueryPerformanceCounter(&t); return t.QuadPart * 1e3 / f.QuadPart; }
__attribute__((force_align_arg_pointer)) static void __fastcall onEnd(U8* node) { // the holder of a picture goes
    patch::In in; U8** at = (U8**)(node + 0x24); if (g_want && !g_short && *at && !*(DWORD*)(node + 0x20) && GetCurrentThreadId() == g_main && GetTickCount() - g_seen < QUIET) {
        g_all = g_all + 1; if (TryEnterCriticalSection(g_lock)) { LeaveCriticalSection(g_lock); g_free = g_free + 1; } else if (g_n < MOST) { if (!g_n) g_from = now(); g_kept[g_n] = *at; *at = 0; g_n = g_n + 1; g_put = g_put + 1; } else g_full = g_full + 1;
    } ((End)g_call[0].was)(node); // without its picture it asks for no lock
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_mbWait() { // the main thread has done its work and is about to wait for the drawing thread
    if (g_from > 0) { double t = now() - g_from; if (TryEnterCriticalSection(g_lock)) LeaveCriticalSection(g_lock); else { g_ms = g_ms + t; if (t > g_longest) g_longest = t; } g_from = 0; } // still taken: all of this time it would have waited
}
__attribute__((naked)) static void onWait() { __asm__("cmpl $0,_swlpad_mbNoted; je 1f; " PATCH_IN PATCH_SAVE "call _swlpad_mbWait; " PATCH_LOAD PATCH_OUT "1: jmp *_swlpad_mbWas"); } // al, edi: for the client's function
static void give() { // as the client does it at 0xB875B3
    (*g_enter)(g_lock); if (++*g_depth == 1) *g_owner = GetCurrentThreadId(); int n = g_n; if ((unsigned)n > g_most) g_most = n; for (int i = 0; i < n; i++) { U8* t = g_kept[i]; if (!--*(LONG*)(t + 4)) (*(Free**)t)[0](t, 1); } g_n = 0; if (!--*g_depth) *g_owner = 0; (*g_leave)(g_lock);
}
__attribute__((force_align_arg_pointer)) static void __cdecl onRound() { patch::In in; g_main = GetCurrentThreadId(); g_seen = GetTickCount(); if (g_n) give(); ((Plain)g_call[1].was)(); }
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false; void** table = vtable(m, ".?AVViewTextureNode_c@@"); if (!table || !inside(table[0], 40)) return false; U8 *gone = (U8*)table[0], *end = target(gone + 6);
    if (!same(gone, "55 8B EC 56 8B F1 E8 ?? ?? ?? ?? F6 45 08 01") || !end || !same(end, "55 8B EC 51 53 8B 1D ?? ?? ?? ?? 56 8B F1 83 7E 20 01")) return false;
    U8* f = end + 0x77; if (!same(f, "83 7E 20 00 75 5C 83 7E 24 00 74 56 68 ?? ?? ?? ?? FF D3 A1 ?? ?? ?? ?? 40 A3 ?? ?? ?? ?? 83 F8 01 75 0B FF 15 ?? ?? ?? ?? A3 ?? ?? ?? ?? 8B 7E 24 E8 ?? ?? ?? ?? FF 4F 04 75 0A 8B 07 8B 10 6A 01 8B CF FF D2 33 C0 FF 0D") || !same(f + 0x57, "68 ?? ?? ?? ?? FF 15")) return false; // how it gives a picture back
    U8 *wait = only(m, "0F 31 A3 ?? ?? ?? ?? 89 15 ?? ?? ?? ?? E8 ?? ?? ?? ?? 8B 55 0C F3 0F 10 45 08 52 E8 ?? ?? ?? ?? 83 C4 04 E8"), *hand = only(m, "89 70 40 74 0C 8B 4D 08 51 E8 ?? ?? ?? ?? 83 C4 04 E8"); if (!wait || !hand) return false; U8 *round = hand + 0x11, *look = target(round), *begins = wait - 0xE1, *first = target(begins);
    g_lock = *(CRITICAL_SECTION**)(f + 13); g_depth = *(volatile LONG**)(f + 20); g_owner = *(volatile DWORD**)(f + 42); g_enter = *(Lock**)(end + 7); g_leave = *(Lock**)(f + 0x5E); if (!inside(g_lock, sizeof *g_lock) || !inside((void*)g_depth) || !inside((void*)g_owner) || !inside(g_enter) || !inside(g_leave)) return false;
    if (!look || !first || !same(look, "51 56 8B 35 ?? ?? ?? ?? 57 68") || *(void**)(look + 4) != g_enter || *(void**)(look + 10) != g_lock || !same(begins - 0x11, "55 8B EC 83 E4 F8 83 EC 10 56 57 B0 41 8D 7C 24 0C")) return false; // the round takes the same lock in the same way
    g_call[0] = {gone + 6, (void*)onEnd, end}; g_call[1] = {round, (void*)onRound, look}; g_call[2] = {begins, (void*)onWait, first}; swlpad_mbWas = first; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { g_all = g_free = g_put = g_most = g_full = 0; g_ms = g_longest = 0; g_main = 0; if (lead(g_call[1]) && lead(g_call[2]) && lead(g_call[0])) { g_want = true; return true; } }
    g_want = false; for (int i = 0; i < 100 && g_n; i++) Sleep(50); if (g_n) return false; // the next round gives back what is left
    bool ok = true; for (auto& c : g_call) ok = undo(c) && ok; return quiet() && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    unsigned a = g_all, f = g_free, p = g_put, m = g_most, l = g_full; double t = g_ms, g = g_longest; g_all = g_free = g_put = g_most = g_full = 0; g_ms = g_longest = 0;
    return snprintf(o, size, "%u pictures of windows given back, for %u the lock was free, %u put off to the end of the frame, at most %u at once, %u not for want of room; the main thread worked on for %.0f ms instead of waiting, at most %.0f in a frame", a, f, p, m, l, t, g);
}
} }
