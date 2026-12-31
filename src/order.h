// What a button or a slot stands for, without a key: the number of the command goes in where the client's own hotkeys end up (0xB22D60, see roll.h), on its own thread. All of its hotkeys leave there, by a key as by a second key, so the command cannot tell the difference,
// and it does not matter which key the player has given it, or whether it has one. The numbers are asked from the client by name (0x4331B0, which reads its file of hotkeys). One press is one press and one release, in order, and nothing repeats. See docs/controls.md.
#pragma once
#include "roll.h"
namespace order {
enum { SIZE = 64, LATE = 1500, MOST = 128 }; // LATE: ms. A key would wait out a hitch, so this does too; what is older than that nobody wants any more
struct Item { volatile LONG what; bool down; DWORD at; }; static Item g_q[SIZE]; static volatile LONG g_in, g_out, g_done, g_refused; static int (*g_number)(const char*); static bool g_tried, g_known; static short g_id[MOST]; static const char* (*g_name)(int);
static bool find(HMODULE m) { auto f = patch::only(m, "55 8B EC 83 E4 F8 51 53 8B 5D 08 56 57 85 DB 74 65 83 3D ?? ?? ?? ?? 00 75 05 E8 ?? ?? ?? ?? 33 F6 8D 7C 24 0C"); g_number = (int (*)(const char*))f; return f != 0; }
static void hand(int id, int kind) { int a, c, d; __asm__ volatile("pushl %[k]; pushl %%edi; call *%%ebx" : "=a"(a), "=c"(c), "=d"(d) : "S"(roll::g_object), "b"(roll::g_send), "D"(id), [k] "a"(kind) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
static void run() { // on the client's thread. The place in the queue is given up before the call, as a command may take messages itself
    while (g_out != g_in) { Item& q = g_q[g_out % SIZE]; const LONG what = InterlockedExchange(&q.what, -1); const bool down = q.down; const DWORD at = q.at; InterlockedIncrement(&g_out); if (what < 0) continue; /* taken back */ if (GetTickCount() - at > LATE) { InterlockedIncrement(&g_refused); continue; }
        short& id = g_id[what]; if (!id) { int n = g_number(g_name(what)); id = n > 0 ? (short)n : -1; } char* k = *roll::g_keys; if (id < 0 || !k || (down && (k[0xC] || k[0xD] || roll::asks(*roll::g_gui)))) { InterlockedIncrement(&g_refused); continue; } // a release always goes on, as with a key
        hand(roll::turned(k, id), down ? 0 : 1); InterlockedIncrement(&g_done); } }
static bool send(int what, bool down, HWND w, bool (*later)(void (*)(), HWND)) { // from the controller thread. false: this way is not there, so a key has to do
    if (!g_known || what < 0 || what >= MOST || g_id[what] < 0 || g_in - g_out >= SIZE) return false; Item& q = g_q[g_in % SIZE]; q.down = down; q.at = GetTickCount(); q.what = what; InterlockedIncrement(&g_in); return later(run, w) || InterlockedExchange(&q.what, -1) < 0; } // nobody comes by there: taken back, unless it went out just now
static void look(const char* (*name)(int)) { if (g_tried) return; g_tried = true; g_name = name; g_known = roll::look() && find(GetModuleHandleA(0)); roll::g_log(g_known ? "buttons: the game's commands are given directly, whatever their keys are" : "buttons: the game's commands go by their keys"); }
}
