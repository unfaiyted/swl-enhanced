// The end of the game, for the log: how long it takes until the window is gone, and how long the client then stands there. Read in docs/client/loading.md, "Closing the game".
// At its very end (0x420960) the client asks whether anything is still being loaded, and as long as that is so it goes round and waits (0x420A41, 0x420A60). The window is gone by then, so the player sees black. A request that gets no answer holds it until it is 120 s old.
// Both calls go through us. The client's own answer is given as it is: nothing is changed here, only measured. Until the game ends none of this runs, but for a look at the window once a second.
#pragma once
#include <windows.h>
#include <stdio.h>
#include "patch.h"
#include "due.h"
namespace parting {
using patch::U8; typedef bool (__cdecl *Loading)(); enum { M_HEAD = 0x1C, M_LOCK = 0x44, N_NIL = 0x29, N_WHAT = 0x24, W_ASK = 0x88, A_KIND = 0x2C, A_ID = 0x28, A_SINCE = 0x78, LIMIT = 120 /* s, the client's own */, NAMES = 4 };
static void (*g_log)(const char*, ...); static patch::Call g_first, g_again; static U8** g_manager; static bool g_on, g_said; static DWORD g_from, g_gone, g_left; static int g_was = -1, g_open; // left: when the login state changed last; gone: when the window was first seen to be gone
template <class T> static T& of(void* p, int at) { return *(T*)((U8*)p + at); }
static U8* next(U8* n) { U8* r = of<U8*>(n, 8); if (!of<U8>(r, N_NIL)) { while (!of<U8>(of<U8*>(r, 0), N_NIL)) r = of<U8*>(r, 0); return r; } U8* p = of<U8*>(n, 4); while (!of<U8>(p, N_NIL) && n == of<U8*>(p, 8)) n = p, p = of<U8*>(p, 4); return p; } // of the client's map, as it goes through it
static LONGLONG seconds() { FILETIME f; GetSystemTimeAsFileTime(&f); return (LONGLONG)(((ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000000) - 11644473600LL; }
static int open(char* o, int size) { // the requests that the client counts, and the first of them by name: on its own thread and under its own lock, as it has just done itself
    *o = 0; U8* m = *g_manager; if (!m) return 0; auto l = (CRITICAL_SECTION*)(m + M_LOCK); EnterCriticalSection(l); const LONGLONG t = seconds(); int n = 0, k = 0; U8* const head = of<U8*>(m, M_HEAD);
    for (U8* i = of<U8*>(head, 0); i != head; i = next(i)) { U8* w = of<U8*>(i, N_WHAT); U8* a = w ? of<U8*>(w, W_ASK) : 0; if (!a) continue; const LONGLONG age = t - of<LONGLONG>(a, A_SINCE); if (age <= LIMIT && n++ < NAMES && k < size) k += snprintf(o + k, size - k, "%s%u:%u, %d s old", k ? "; " : "", of<unsigned>(a, A_KIND), of<unsigned>(a, A_ID), (int)age); }
    LeaveCriticalSection(l); return n; }
static void window(HWND w, int state, DWORD now) { // once a second, on our own thread; and at the end
    if (state != g_was) g_was = state, g_left = now; if (!g_gone && w && !IsWindow(w)) g_gone = due::stamp(now); }
static void over(DWORD now) { if (g_said) return; g_said = true; char w[48] = "window gone"; if (g_gone && g_left) snprintf(w, sizeof w, "window gone after %.1f s", (g_gone - g_left) / 1000.); g_log("quit, %s, the client waited %.1f s for %d downloads", w, (now - g_from) / 1000., g_open); }
static HWND (*g_window)(); static int (*g_state)();
__attribute__((force_align_arg_pointer)) static bool __cdecl onFirst() { patch::In in; const bool r = ((Loading)g_first.was)(); const DWORD now = GetTickCount(); window(g_window(), g_state(), now); g_from = now; if (r) { char o[200]; g_open = open(o, sizeof o); g_log("quit: the client waits for %d downloads before it ends: %s", g_open, o); } else over(now); return r; }
__attribute__((force_align_arg_pointer)) static bool __cdecl onAgain() { patch::In in; const bool r = ((Loading)g_again.was)(); if (!r) over(GetTickCount()); return r; }
static bool find(HMODULE m) {
    using namespace patch; U8* p = only(m, "39 35 ?? ?? ?? ?? 74 28 E8 ?? ?? ?? ?? 84 C0 74 1F 8B 3D ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 51 E8 ?? ?? ?? ?? 56 56 FF D7 E8 ?? ?? ?? ?? 84 C0 75 E7"); U8* f = p ? target(p + 8) : 0; if (!f || target(p + 39) != f || !inside(*(U8***)(p + 2))) return false;
    if (!same(f, "55 8B EC 83 E4 F8 81 EC EC 00 00 00 53 56 8B 35 ?? ?? ?? ?? 57 8D 7E 44 89 74 24 10 89 7C 24 14 85 FF 74 07 57 FF 15 ?? ?? ?? ?? 6A 00 E8 ?? ?? ?? ?? 89 44 24 1C 8B 46 1C 8B 30") || !same(f + 0x4E, "8B 46 24 85 C0 0F 84 ?? ?? ?? ?? 8B B8 88 00 00 00 85 FF") || *(U8***)(p + 2) != *(U8***)(f + 0x10)) return false;
    g_manager = *(U8***)(p + 2); g_first = {p + 8, (void*)onFirst, f}; g_again = {p + 39, (void*)onAgain, f}; return true; }
static void begin(HMODULE m, void (*log)(const char*, ...), HWND (*window)(), int (*state)()) { g_log = log; g_window = window; g_state = state; if (!find(m)) { log("quit: this client is not as expected, so its end is not measured"); return; } g_on = patch::lead(g_again) && patch::lead(g_first); }
static void stop() { if (!g_on) return; patch::undo(g_first); patch::undo(g_again); g_on = false; }
}
