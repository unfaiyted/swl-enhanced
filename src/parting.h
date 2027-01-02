// The end of the game, for the log: how long the window is gone already when the client has taken leave of its files, and how much of that it waited for downloads. Read in docs/client/loading.md, "Closing the game".
// At its very end (0x420960) the client asks whether anything is still being loaded, and as long as that is so it goes round and waits (0x420A41, 0x420A60). The window is gone by then, so the player sees black. A request that gets no answer holds it until it is 120 s old.
// Both calls go through us, and so do two more that ask the same a little later: 0xC70F00, when it lets go of the graphics (20,000 rounds at most), and 0x94AE4E, when it lets go of its files (without an end). Until the game ends none of this runs, but a look at the window, 20 times a second.
// Perf's switch givenup knows which downloads were given up. Is it on, we ask it, and only such requests left is as good as none: nobody works on them any more, so nothing is cut off. For everything else the client's own answer stands. Without it the client's own answer is given as it is.
#pragma once
#include <windows.h>
#include <stdio.h>
#include "patch.h"
#include "due.h"
namespace parting {
using patch::U8; typedef bool (__cdecl *Loading)(); enum { M_HEAD = 0x1C, M_LOCK = 0x44, N_NIL = 0x29, N_WHAT = 0x24, W_ASK = 0x88, A_KIND = 0x2C, A_ID = 0x28, A_SINCE = 0x78, LIMIT = 120 /* s, the client's own */, NAMES = 4 };
static void (*g_log)(const char*, ...); static patch::Call g_first, g_again; static U8** g_manager; static bool g_on, g_said; static patch::Call g_late[4]; static int g_lates; typedef int (__cdecl *Given)(int*); static int g_given; static bool g_asked; static DWORD g_looked; static bool g_held; static DWORD g_from, g_gone; static int g_open; // gone: when the window was first seen to be gone
template <class T> static T& of(void* p, int at) { return *(T*)((U8*)p + at); }
static U8* next(U8* n) { U8* r = of<U8*>(n, 8); if (!of<U8>(r, N_NIL)) { while (!of<U8>(of<U8*>(r, 0), N_NIL)) r = of<U8*>(r, 0); return r; } U8* p = of<U8*>(n, 4); while (!of<U8>(p, N_NIL) && n == of<U8*>(p, 8)) n = p, p = of<U8*>(p, 4); return p; } // of the client's map, as it goes through it
static LONGLONG seconds() { FILETIME f; GetSystemTimeAsFileTime(&f); return (LONGLONG)(((ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000000) - 11644473600LL; }
static int open(char* o, int size) { // the requests that the client counts, and the first of them by name: on its own thread and under its own lock, as it has just done itself
    *o = 0; U8* m = *g_manager; if (!m) return 0; auto l = (CRITICAL_SECTION*)(m + M_LOCK); EnterCriticalSection(l); const LONGLONG t = seconds(); int n = 0, k = 0; U8* const head = of<U8*>(m, M_HEAD);
    for (U8* i = of<U8*>(head, 0); i != head; i = next(i)) { U8* w = of<U8*>(i, N_WHAT); U8* a = w ? of<U8*>(w, W_ASK) : 0; if (!a) continue; const LONGLONG age = t - of<LONGLONG>(a, A_SINCE); if (age <= LIMIT && n++ < NAMES && k < size) k += snprintf(o + k, size - k, "%s%u:%u, %d s old", k ? "; " : "", of<unsigned>(a, A_KIND), of<unsigned>(a, A_ID), (int)age); }
    LeaveCriticalSection(l); return n; }
static void window(HWND w, DWORD now) { // 20 times a second, on our own thread; and at the end
    if (!g_gone && w && !IsWindow(w)) g_gone = due::stamp(now); }
static void over(DWORD now) { if (g_said) return; g_said = true; char w[48] = "the window is still there"; if (g_gone) snprintf(w, sizeof w, "window gone for %.1f s", (now - g_gone) / 1000.); g_log("quit, %s, of these the client waited %.1f s; %d downloads were open, %d of them given up and not waited for", w, (now - g_from) / 1000., g_open, g_given); }
static Given given() { char b[32]; const DWORD n = GetEnvironmentVariableA("SWLPAD_GIVENUP", b, sizeof b); unsigned long pid = 0, at = 0; return n && n < sizeof b && sscanf(b, "%lu %lx", &pid, &at) == 2 && pid == GetCurrentProcessId() ? (Given)at : 0; } // the number of the process: a program the game starts has the same variable
static bool still() { // the client says that something still loads. 20 times a second is enough to ask, it goes round without a pause
    const DWORD now = GetTickCount(); if (g_looked && now - g_looked < 50) return g_held; g_looked = due::stamp(now); g_held = true; if (const Given f = given()) { int n = 0; if (!f(&n)) g_held = false, g_given = n; } return g_held; }
static HWND (*g_window)();
__attribute__((force_align_arg_pointer)) static bool __cdecl onFirst() { patch::In in; const bool r = ((Loading)g_first.was)(); const DWORD now = GetTickCount(); window(g_window(), now); g_from = now; if (r) { char o[200]; g_open = open(o, sizeof o); g_log("quit: %d downloads are still open: %s", g_open, o); } g_asked = true; if (!r) if (const Given f = given()) { int n = 0; f(&n); } /* Perf hears in any case that the game ends */ if (r && still()) return true; over(GetTickCount()); return false; }
__attribute__((force_align_arg_pointer)) static bool __cdecl onAgain() { patch::In in; if (((Loading)g_again.was)() && still()) return true; over(GetTickCount()); return false; }
__attribute__((force_align_arg_pointer)) static bool __cdecl onLate() { patch::In in; return ((Loading)g_first.was)() && (!g_asked || still()); } // only once the game has begun to end
static bool find(HMODULE m) {
    using namespace patch; U8* p = only(m, "39 35 ?? ?? ?? ?? 74 28 E8 ?? ?? ?? ?? 84 C0 74 1F 8B 3D ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 51 E8 ?? ?? ?? ?? 56 56 FF D7 E8 ?? ?? ?? ?? 84 C0 75 E7"); U8* f = p ? target(p + 8) : 0; if (!f || target(p + 39) != f || !inside(*(U8***)(p + 2))) return false;
    if (!same(f, "55 8B EC 83 E4 F8 81 EC EC 00 00 00 53 56 8B 35 ?? ?? ?? ?? 57 8D 7E 44 89 74 24 10 89 7C 24 14 85 FF 74 07 57 FF 15 ?? ?? ?? ?? 6A 00 E8 ?? ?? ?? ?? 89 44 24 1C 8B 46 1C 8B 30") || !same(f + 0x4E, "8B 46 24 85 C0 0F 84 ?? ?? ?? ?? 8B B8 88 00 00 00 85 FF") || *(U8***)(p + 2) != *(U8***)(f + 0x10)) return false;
    g_manager = *(U8***)(p + 2); g_first = {p + 8, (void*)onFirst, f}; g_again = {p + 39, (void*)onAgain, f};
    g_lates = 0; U8* a = only(m, "55 8B EC 83 E4 F8 83 EC 08 53 56 BE 20 4E 00 00 E8 ?? ?? ?? ?? 84 C0 74"); U8* b = only(m, "55 8B EC 83 E4 F8 83 3D ?? ?? ?? ?? 00 74 6F B8 01 00 00 00 84 05"); if (a && b) { U8* at[4] = {a + 0x10, a + 0x33, b + 0x3E, b + 0x5D}; bool all = true; for (U8* x : at) all &= *x == 0xE8 && target(x) == f; if (all) for (U8* x : at) g_late[g_lates++] = {x, (void*)onLate, f}; } return true; }
static void begin(HMODULE m, void (*log)(const char*, ...), HWND (*window)()) { g_log = log; g_window = window; if (!find(m)) { log("quit: this client is not as expected, so its end is not measured"); return; } if (!g_lates) log("quit: two later places of the client are not as expected, so files that were given up are waited for there"); g_on = patch::lead(g_again) && patch::lead(g_first); for (int i = 0; i < g_lates; i++) patch::lead(g_late[i]); }
static void stop() { if (!g_on) return; patch::undo(g_first); patch::undo(g_again); for (int i = 0; i < g_lates; i++) patch::undo(g_late[i]); g_on = false; }
}
