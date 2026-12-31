// What a button or a slot stands for, without a key: the number of the command goes in where the client's own hotkeys end up (0xB22D60, see roll.h), on its own thread. All of its hotkeys leave there, by a key as by a second key, so the command cannot tell the difference,
// and it does not matter which key the player has given it, or whether it has one. The numbers are asked from the client by name (0x4331B0, which reads its file of hotkeys). One press is one press and one release, in order, and nothing repeats. See docs/controls.md.
// Order: the client empties its queue of keys once a frame. Some things still go as keys (abilities 2 and 4, walking), so each command knows how many keys of ours went out before it, and goes when the client has taken those (typing.h). The dodge (roll.h) stands in the same line.
#pragma once
#include "roll.h"
namespace order {
enum { SIZE = 64, KEEP = 16, LATE = 1500, MOST = 128 }; // KEEP: places that only releases may have. LATE: ms. A key would wait out any hitch, so this does too; what is older than that nobody wants any more
struct Item { int what; bool down; DWORD at; LONG after, era; void (*f)(); }; static Item g_q[SIZE]; static volatile LONG g_in, g_out, g_done, g_refused, g_era; // g_era: goes up when what waits is no longer wanted
static int (*g_number)(const char*); static bool g_tried, g_known, g_direct; static short g_id[MOST]; static bool g_isDown[MOST]; static const char* (*g_name)(int); // g_isDown: the client has got its press and not yet its release. Only its thread looks
static bool find(HMODULE m) { auto f = patch::only(m, "55 8B EC 83 E4 F8 51 53 8B 5D 08 56 57 85 DB 74 65 83 3D ?? ?? ?? ?? 00 75 05 E8 ?? ?? ?? ?? 33 F6 8D 7C 24 0C"); g_number = (int (*)(const char*))f; return f != 0; }
static void hand(int id, int kind) { int a, c, d; __asm__ volatile("pushl %[k]; pushl %%edi; call *%%ebx" : "=a"(a), "=c"(c), "=d"(d) : "S"(roll::g_object), "b"(roll::g_send), "D"(id), [k] "a"(kind) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
static bool always(const char* n) { for (auto s : {"Toggle_Options", "TakeScreenShot", "TakeScreenShotJpeg", "SendBugReport"}) if (!strcmp(s, n)) return true; return false; } // ignore_modal in the client's Hotkeys.xml: also while it asks a question
static bool may(int what, char* k) { return k && !k[0xC] && !k[0xD] && (always(g_name(what)) || !roll::asks(*roll::g_gui)); } // what the client asks before each of its hotkeys
static void run(LONG seen) { // on the client's thread. seen: how many keys of ours it has taken. The place in the line is given up before the call, as a command may take messages itself
    while (g_out != g_in) { const Item q = g_q[g_out % SIZE]; if (q.after - seen > 0) return; InterlockedIncrement(&g_out); const bool old = q.era != g_era; if (q.f) { if (!old) q.f(); continue; } bool& is = g_isDown[q.what];
        if (q.down ? old || GetTickCount() - q.at > LATE : !is) { if (q.down) InterlockedIncrement(&g_refused); continue; } // a release is never late, and belongs to a press that went out
        short& id = g_id[q.what]; if (!id) { int n = g_number(g_name(q.what)); id = n > 0 ? (short)n : -1; } char* k = *roll::g_keys; if (id < 0 || !k || (q.down && !may(q.what, k))) { InterlockedIncrement(&g_refused); continue; }
        is = q.down; hand(roll::turned(k, id), q.down ? 0 : 1); InterlockedIncrement(&g_done); } }
static bool put(int what, bool down, void (*f)(), LONG after) { if (g_in - g_out >= (down || f ? SIZE - KEEP : SIZE)) return false; Item& q = g_q[g_in % SIZE]; q = {what, down, GetTickCount(), after, g_era, f}; InterlockedIncrement(&g_in); return true; } // from the controller thread, and from no other
static bool can(int what) { return g_known && g_direct && what >= 0 && what < MOST && g_id[what] >= 0; }
static bool send(int what, bool down, LONG after) { return (down ? can(what) : g_known && what >= 0 && what < MOST) && put(what, down, 0, after); } // after: the keys we have sent so far. false: this way is not there, so a key has to do. A release goes also when the way has been switched off meanwhile
static void clear() { InterlockedIncrement(&g_era); } // out of the world, another window, somebody writes: presses that still wait are not carried out later. Releases are
static void finish() { clear(); run(g_q[(g_in - 1) % SIZE].after); for (int i = 0; i < MOST; i++) if (g_isDown[i]) { g_isDown[i] = false; if (g_id[i] > 0 && *roll::g_keys) hand(roll::turned(*roll::g_keys, g_id[i]), 1); } } // on the client's thread, before this core goes away: nothing stays pressed
static void look(const char* (*name)(int), bool direct) { // from the controller thread, now and then. direct: what the player has set (DirectCommands)
    if (g_tried && direct == g_direct) return; if (!g_tried) { g_tried = true; g_name = name; g_known = roll::look() && find(GetModuleHandleA(0)); } g_direct = direct;
    roll::g_log(!g_known ? "buttons: the game's commands go by their keys, their place in this client was not found" : direct ? "buttons: the game's commands are given directly, whatever their keys are" : "buttons: the game's commands go by their keys, as set (DirectCommands=0)"); }
}
