// The dodge without a key: what the client does when its hotkey for the dodge goes down is done here directly, on its own thread. So it does not matter which key the player has given it, or whether it has one.
// One press of the button is at most one call. The call goes in where the client's hotkeys go in, one step before the command itself, so all of the client's own questions stay: whether the character may act now, whether it aims, whether it is
// in the world. What its hotkeys ask before that is asked here. The client looks which walking keys are down and sends one of four ways; for our call, and only then, the answer is the stick's way. See docs/movement.md.
#pragma once
#include "patch.h"
#include "legacy.h"
extern "C" { void* swlpad_rollWas; volatile LONG swlpad_rollWay; bool __stdcall swlpad_rollAsk(char* keys, int id); }
namespace roll {
enum { COMMAND = 0x12, LATE = 1000, ALIVE = 0x3BAA0C40 }; // LATE: ms after which a dodge nobody has carried out is no longer wanted. The key has no limit at all, and a dodge that gets lost in a hitch looks like a button that does nothing
static void (*g_log)(const char*, ...); static bool g_found, g_tried, g_on; static patch::Call g_calls[6]; static void *g_send, *g_turned, *g_object; static char **g_keys, **g_gui; static bool g_hit; static unsigned g_lines;
enum { NONE, WAITS, RUNS, DONE }; static volatile LONG g_state; static float g_stick; static bool g_out; static DWORD g_since; enum { SENT, KEYS, REFUSED, BUSY, TOOLATE }; static int g_result; // handed over to the client's thread and back
static int turned(char* keys, int id) { int a, c, d; __asm__ volatile("pushl %[i]; call *%[f]" : "=a"(a), "=c"(c), "=d"(d) : "a"(keys), [i] "S"(id), [f] "m"(g_turned) : "memory", "cc"); return a; } // something in the world may have swapped the player's ways: then that counts for the stick as for the keys
static void command() { int a, c, d; __asm__ volatile("pushl $0; pushl $0x12; call *%%ebx" : "=a"(a), "=c"(c), "=d"(d) : "S"(g_object), "b"(g_send) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
__attribute__((naked)) static void onAsk() { __asm__("cmpl $0,_swlpad_rollWay; jne 1f; jmp *_swlpad_rollWas; 1: jmp _swlpad_rollAsk@8"); }
static bool asks(char* gui) { // a question of the game is open: its hotkeys rest
    if (!gui) return false; char *k = *(char**)(gui + 0x240), *w = *(char**)(gui + 0x244); if (!k || !*(int*)(k + 0x10) || !w) return false; int n = *(int*)(w + 8); return n == ALIVE || n > 0; }
static int act() { // on the client's thread
    if (GetTickCount() - g_since > LATE) return TOOLATE; char* k = *g_keys; if (!k || k[0xC] || k[0xD] || asks(*g_gui)) return BUSY; // no hotkeys now, or its options wait for a new key
    g_hit = false; const bool ours = g_out; if (ours) swlpad_rollWay = steer::dodge(legacy::live() ? steer::wrap(legacy::g_camera + g_stick - legacy::g_heading) : g_stick); /* while it aims and the camera is the client's own, the character looks where the camera does */ command(); swlpad_rollWay = 0; return !ours ? KEYS : g_hit ? SENT : REFUSED;
}
static void run() { if (InterlockedCompareExchange(&g_state, RUNS, WAITS) != WAITS) return; g_result = act(); InterlockedExchange(&g_state, DONE); }
static bool find(HMODULE m) {
    using namespace patch; U8 *a = only(m, "6A 0E 57 E8 ?? ?? ?? ?? 84 C0 75 6C 6A 0C 57 E8"), *s = only(m, "6A 00 51 50 8B 45 08 E8 ?? ?? ?? ?? 83 C4 04 50 BE ?? ?? ?? ?? E8 ?? ?? ?? ?? 84 C0 0F 85"); if (!a || !s || !inside(a - 0x172, 0x230) || !inside(s - 0x11E, 0x150)) return false; U8* f = a - 0x172;
    if (!same(f, "55 8B EC 83 E4 F8 83 EC 1C 53 56 33 F6 F6 05 ?? ?? ?? ?? 01 57 89 74 24 24 75 19") || !same(f + 0x7B, "A1 ?? ?? ?? ?? 3B C6") || !same(a - 0xB, "80 7C 24 0F 00 0F 84 81 00 00 00")) return false;
    if (!same(a + 0xC, "6A 0C 57 E8 ?? ?? ?? ?? 84 C0 75 60 6A 0D 57 E8 ?? ?? ?? ?? 84 C0 75 44 6A 0B 57 E8 ?? ?? ?? ?? 84 C0 75 38 6A 09 57 E8 ?? ?? ?? ?? 84 C0 74 10 6A 00 8B C6 E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C3 6A 0A 57 E8 ?? ?? ?? ?? 84 C0 74 29 6A 01 8B C6 E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C3 6A 02 8B C6 E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C3 6A 03 8B C6 E8")) return false; // which walking command gives which way
    static const int at[6] = {3, 0xF, 0x1B, 0x27, 0x33, 0x4F}, to[4] = {0x40, 0x5C, 0x6C, 0x7C}; U8 *q = target(a + 3), *d = target(a + 0x40); if (!q || !d || !same(q, "55 8B EC 8B 45 0C 83 EC 1C 53 56 8B 75 08 57 50 8B C6 E8") || !same(d, "55 8B EC 83 E4 F8 51 80 B8 2B 03 00 00 00 56 0F 84")) return false;
    for (int i = 0; i < 6; i++) { if (target(a + at[i]) != q) return false; g_calls[i] = {a + at[i], (void*)onAsk, q}; } for (int t : to) if (target(a + t) != d) return false;
    U8 *t = target(s + 7), *g = target(s + 21); if (!t || !g || target(q + 0x12) != t || !same(t, "55 8B EC 51 83 B8 B0 00 00 00 00 56 57 8B 7D 08") || !same(g, "55 8B EC 83 EC 20 8B 45 08 53 57 8B 7D 0C 57 50 56 E8")) return false;
    U8* e = s - 0x11E; if (!same(e, "A1 ?? ?? ?? ?? 33 DB 85 C0 74 24") || !same(e + 0x2F, "8B B3 40 02 00 00") || !same(e + 0x82, "8B 83 40 02 00 00 83 78 10 00 74 15 8B 8B 44 02 00 00")) return false; // the client asks here whether a question is open
    U8* w = only(m, "80 78 0D 00 75 0E 8B 55 0C 8B 4D 08 52 51 50 E8 ?? ?? ?? ?? 80 7C 24 15 00"); if (!w || !same(w - 5, "A3 ?? ?? ?? ??")) return false; char** keys = *(char***)(f + 0x7C); if (*(char***)(w - 4) != keys) return false; U8* h = target(w + 15); if (!h || !same(h + 0x2D, "38 4E 0C 74")) return false;
    U8* r = only(m, "8D 54 24 0C B8 ?? ?? ?? ?? C7 44 24 0C 12 00 00 00 E8 ?? ?? ?? ?? 53 6A 08 6A 24 8B F0 E8 ?? ?? ?? ?? 83 C4 0C 3B C3 74 24 89 70 04 89 58 08 89 58 0C 89 58 10 89 58 14 89 58 18 89 58 1C C7 00 ?? ?? ?? ?? C7 40 20"); char* o = *(char**)(s + 17); if (!r || *(U8**)(r + 0x47) != f || *(char**)(r + 5) != o + 4) return false; // command 12 is this one, and it is kept in that object
    char** gui = *(char***)(e + 1); if (!inside(keys) || !inside(gui) || !inside(o, 0x40)) return false; g_keys = keys; g_gui = gui; g_object = o; g_turned = t; g_send = g; swlpad_rollWas = q; return true;
}
static bool look() { // once, also for order.h
    if (!g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); g_log(g_found ? "dodge: goes to the game directly, whatever its key is" : "dodge: this client is not as expected, so it goes by its key"); } return g_found; }
static void update(bool on) { // from the controller thread: only while a controller plays
    if (on == g_on) return; if (on) look();
    if (!g_found) return; if (on) { for (auto& c : g_calls) if (!patch::lead(c)) { for (auto& b : g_calls) patch::undo(b); g_found = false; g_log("dodge: could not be led through (%lu), so it goes by its key", GetLastError()); return; } } else for (auto& c : g_calls) patch::undo(c); g_on = on;
}
static void step() { // from the controller thread: what has become of it
    if (g_state != DONE) return; static const char* const T[] = {"handed to the game", "handed to the game, the stick is at rest", "the game does not allow it now", "the game takes no hotkeys now", "the game's thread did not come by in time"}; if (g_lines++ < 100) g_log("dodge: %s", T[g_result]); InterlockedExchange(&g_state, NONE); }
static bool press(bool out, float stick, HWND w, bool (*later)(void (*)(), HWND)) { // false: this way is not there, so the key has to do
    if (!g_on) return false; step(); if (g_state == RUNS || (g_state == WAITS && GetTickCount() - g_since <= LATE)) return true; /* the last one is still on its way: two presses do not become two at once */ InterlockedCompareExchange(&g_state, NONE, WAITS); step(); if (g_state != NONE) return true;
    g_out = out; g_stick = stick; g_since = GetTickCount(); InterlockedExchange(&g_state, WAITS); if (later(run, w)) return true; return InterlockedCompareExchange(&g_state, NONE, WAITS) != WAITS; // nobody comes by there
}
static void forget() { InterlockedCompareExchange(&g_state, NONE, WAITS); } // from the controller thread, with order::clear(): the one that still waits is not wanted any more
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) for (auto& c : g_calls) patch::undo(c); g_on = false; }
}
bool __stdcall swlpad_rollAsk(char* keys, int id) { bool yes = roll::turned(keys, id) == swlpad_rollWay; if (yes) roll::g_hit = true; return yes; }
