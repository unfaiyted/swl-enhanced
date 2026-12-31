// Playing with the mouse as in The Secret World of 2012 ([Style1] ClassicMouse, only with Mode=1; docs/classic.md): the pointer is always there, the left button held turns the camera, the right one camera and character, both run, a click chooses a target.
// The client still has all of that: it is what it does while its pointer is up (Alt). Only it goes back to aiming with every step. So nothing is imitated here: the client is kept from aiming, and stays in its own modes 0 (pointer), 1 (camera) and 2 (camera and character).
// Single calls are led through here and put back when it is switched off; then the next step, or Alt, brings the game's own way back. Whatever goes wrong with our UI or in another window switches it off too, see classicMay() in core.cpp.
#pragma once
#include "patch.h"
#include "classicrules.h"
extern "C" { volatile int swlpad_classicOn, swlpad_classicSkip, swlpad_classicMode = -1; volatile LONG swlpad_classicMoves; void *swlpad_classicSet, *swlpad_classicShut, *swlpad_classicOver, *swlpad_classicDrop, *swlpad_classicTurn; } // Skip: a click on nothing keeps the target
namespace classic {
using patch::U8; enum { MODES = 14, SHUTS = 8, OVERS = 3, KEYS = 6, DODGES = 7, SIDES = 3, MANY = MODES + SHUTS + OVERS + KEYS + DODGES + 3 };
static void (*g_log)(const char*, ...); static bool g_found, g_tried; static volatile bool g_on; static patch::Call g_calls[MANY]; static int g_many;
static volatile bool g_both, g_turns, g_cast; // both buttons are down; A and D turn unless the right button is held; abilities and the dodge without the reticle
static volatile int& g_mode = swlpad_classicMode; static char** g_ctrl; static void *g_enter, *g_ask, *g_get; static U8* g_side[SIDES]; static int g_fake[16] = {0, 0, 0, 0, 0, 0, AIM}; static int* const g_pretend = g_fake;

// ---- on the client's own thread ----
// All of its ways into another mode: ctrl, from, to. Aiming is refused; from the modes of a scene or a circle on the ground it goes to the pointer instead
__attribute__((naked)) static void onSet() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; cmpl $5,12(%esp); jne 1f; movl 4(%esp),%ecx; cmpl $2,0x18(%ecx); ja 2f; movb $1,%al; ret $12; 2: movl $0,12(%esp); 1: movl 12(%esp),%ecx; movl %ecx,_swlpad_classicMode; jmp *_swlpad_classicSet"); }
__attribute__((naked)) static void onShut() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; ret; 1: jmp *_swlpad_classicShut"); } // before it aims it closes the bags and other windows
__attribute__((naked)) static void onShutAny() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; cmpl $5,%edi; jne 1f; ret; 1: jmp *_swlpad_classicShut"); } // the same where the mode is in edi
__attribute__((naked)) static void onOver() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; ret; 1: jmp *_swlpad_classicOver"); } // the game's sign "the mouse is free", which would never go away
__attribute__((naked)) static void onDrop() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; cmpl $0,_swlpad_classicSkip; je 1f; ret; 1: jmp *_swlpad_classicDrop"); }
__attribute__((naked)) static void onTurn() { __asm__("lock; incl _swlpad_classicMoves; jmp *_swlpad_classicTurn"); }
static int now() { char* c = g_ctrl ? *g_ctrl : 0; return c ? *(int*)(c + 0x18) : -1; }
extern "C" __attribute__((force_align_arg_pointer)) int __stdcall swlpad_classicKey(void* input, int cmd) {
    patch::In in; auto ask = [&](int c) { return (((int(__stdcall*)(void*, int))g_ask)(input, c) & 0xFF) != 0; }; if (!g_on) return ask(cmd); int m = g_mode = now(); return key(cmd, m, g_both, g_turns, ask);
}
static bool lifts() { return g_on && g_cast && (unsigned)now() <= CHARACTER; }
extern "C" __attribute__((force_align_arg_pointer)) void* __cdecl swlpad_classicSlot(void* out, U8* from) { // which mode is it? asked before a slot is used. from: who uses it; the middle button over the world stays without an ability, as ever with the pointer
    patch::In in; void* r = ((void* (*)(void*))g_get)(out); if (!lifts()) return r; for (U8* s : g_side) if (s == from) return r; return (void*)&g_pretend;
}
extern "C" __attribute__((force_align_arg_pointer)) void* __cdecl swlpad_classicDodge(void* out) { patch::In in; void* r = ((void* (*)(void*))g_get)(out); return lifts() ? (void*)&g_pretend : r; }
__attribute__((naked)) static void onSlot() { __asm__("pushl 4(%ebp); pushl 8(%esp); call _swlpad_classicSlot; addl $8,%esp; ret"); }
static void enter() { char* c = g_ctrl ? *g_ctrl : 0; if (!g_on || !c) return; g_mode = now(); if (g_mode != AIM) return; ((void(__attribute__((thiscall))*)(void*, int))g_enter)(c, POINTER); g_mode = now(); } // as Alt does it

// ---- finding the places ----
template <class F> static void calls(HMODULE m, U8* to, F f) { patch::Text t[8]; int n = patch::texts(m, t, 8); for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == to) f(p); }
static bool find(HMODULE m) {
    using namespace patch; auto miss = [](const char* what) { g_log("classic: not found as expected: %s", what); return false; }; g_many = 0; auto add = [](U8* at, void* to, void* was) { if (g_many < MANY) g_calls[g_many] = {at, to, was}; g_many++; };
    U8 *set = only(m, "55 8B EC 8B 45 08 53 8B 5D 10 56 57 39 58 18 74 64 8B 7D 0C 89 58 18 8B 40 14"), *go = only(m, "55 8B EC 83 E4 F8 83 EC 1C 53 8B D9 8B 0D ?? ?? ?? ?? 56 C7 43 40 01 00 00 00 8B 01 8B 50 10 57 33 F6 FF D2"); if (!set || !go || !inside(go, 0x100)) return miss("the modes of the mouse");
    if (target(go + 0x85) != set || target(go + 0xF4) != set || !same(go + 0xE3, "8B CB E8 ?? ?? ?? ?? C6 43 52 00 8B 53 18 57 52 53 E8")) return miss("the way into a mode"); g_enter = go;
    U8 *shut = target(go + 0xE5), *over = target(go + 0x7A); if (!shut || !same(shut, "55 8B EC 83 E4 F8 83 EC 5C") || !over || !same(over + 0x22, "50 68 00 04 00 00 E8")) return miss("the windows and the sign"); U8* sign = target(over + 0x28); if (!sign) return miss("the sign");
    int n = 0, k = 0; calls(m, set, [&](U8* p) { n++; add(p, (void*)onSet, set); if (same(p - 0x10, "E8 ?? ?? ?? ?? 8B 53 18 6A 05 52 53 C6 43 52 00 E8")) if (target(p - 0x10) == shut) { k++; add(p - 0x10, (void*)onShut, shut); } }); if (n != MODES) return miss("every way into a mode");
    k++; add(go + 0xE5, (void*)onShutAny, shut); if (k != SHUTS) return miss("every place that closes windows"); n = 0; calls(m, sign, [&](U8* p) { if (same(p - 5, "68 00 04 00 00 E8")) { n++; add(p, (void*)onOver, sign); } }); if (n != OVERS) return miss("every place that shows the sign");
    U8* w = only(m, "6A 09 56 E8 ?? ?? ?? ?? 6A 0A 8A D8 56 88 5C 24 29 E8 ?? ?? ?? ?? 6A 0C 56 88 44 24 2A E8 ?? ?? ?? ?? 6A 0B 56 88 44 24 24 E8 ?? ?? ?? ?? 6A 0E 56 88 44 24 25 E8 ?? ?? ?? ?? 6A 0D 56 88 44 24 27 E8"); if (!w) return miss("the walking keys");
    U8* ask = target(w + 3); if (!ask || !same(ask, "55 8B EC 8B 45 0C 83 EC 1C 53 56 8B 75 08")) return miss("the question for a key"); g_ask = ask; for (int at : {3, 17, 29, 41, 53, 65}) { if (target(w + at) != ask) return miss("a walking key"); add(w + at, (void*)swlpad_classicKey, ask); }
    U8* d = only(m, "72 14 80 BE 38 01 00 00 00 75 0B 83 7D 08 00 75 05 E8"); U8* drop = d ? target(d + 17) : 0; if (!drop || !same(drop, "55 8B EC 8B 0D ?? ?? ?? ?? 8B 01 8B 50 10 83 EC 08 56 57 FF D2")) return miss("a click on nothing"); add(d + 17, (void*)onDrop, drop); swlpad_classicDrop = drop;
    U8* use = only(m, "55 8B EC 83 EC 0C 8B 0D ?? ?? ?? ?? 8B 01 8B 50 10 53 8B 5D 08 56 57 C7 45 08 00 00 00 00 FF D2 8B F0 85 F6 0F 84 ?? ?? ?? ?? 8D 45 F8 50 E8 ?? ?? ?? ?? 8B 08 83 C4 04 83 79 18 05"); U8* get = use ? target(use + 0x2E) : 0;
    if (!get || !same(get, "55 8B EC 83 E4 F8 83 EC 08 83 3D ?? ?? ?? ?? 00 56 57 75")) return miss("the use of a slot"); g_get = get; g_ctrl = *(char***)(get + 11); if (!inside(g_ctrl)) return miss("the mouse itself"); add(use + 0x2E, (void*)onSlot, get);
    n = 0; calls(m, use, [&](U8* p) { if (same(p - 3, "6A 64 57 E8")) { if (n < SIDES) g_side[n] = p + 5; n++; } }); if (n != SIDES) return miss("the middle button");
    U8* e = only(m, "8D 44 24 18 50 E8 ?? ?? ?? ?? 8B 08 8B 44 24 1C 83 C4 04 83 79 18 05 0F 94 C3 3B C6 74 0B 8B F8 89 74 24 18 E8 ?? ?? ?? ?? 84 DB 0F 84"); if (!e || target(e + 5) != get) return miss("the key for the dodge"); add(e + 5, (void*)swlpad_classicDodge, get); // and right behind it, the same by pressing a direction twice
    n = 1; calls(m, get, [&](U8* p) { if (p > e + 5 && p < e + 0x700 && same(p + 5, "8B 08 8B 45 ?? 83 C4 04 83 79 18 05 0F 94 C3 85 C0")) { n++; add(p, (void*)swlpad_classicDodge, get); } }); if (n != DODGES) return miss("every dodge");
    U8* r = only(m, "F3 0F 10 45 0C 83 EC 08 F3 0F 11 44 24 04 F3 0F 10 45 08 F3 0F 11 04 24 E8 ?? ?? ?? ?? 83 C4 08 5E 5B 8B E5 5D C2 08 00 CC CC CC CC CC 55 8B EC 80 7D 0C 00"); U8* turn = r ? target(r + 24) : 0; if (!turn) return miss("the turn of the view"); add(r + 24, (void*)onTurn, turn); swlpad_classicTurn = turn;
    swlpad_classicSet = set; swlpad_classicShut = shut; swlpad_classicOver = sign; if (g_many != MANY) return miss("the number of places"); return true;
}

// ---- from the controller thread, every time round ----
static bool lead() { for (int i = 0; i < g_many; i++) if (!patch::lead(g_calls[i])) { while (i--) patch::undo(g_calls[i]); return false; } return true; }
static void update(bool on, bool turns, bool drops, bool cast) { g_turns = turns; g_cast = cast; swlpad_classicSkip = !drops;
    if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("classic: this client is not as expected, so the mouse stays as the game has it"); } if (on == g_on || !g_found) return;
    if (on) { if (!lead()) { g_found = false; g_log("classic: could not be switched on (%lu)", GetLastError()); return; } g_mode = -1; g_on = true; swlpad_classicOn = 1; } else { g_on = false; swlpad_classicOn = 0; g_both = false; for (int i = 0; i < g_many; i++) patch::undo(g_calls[i]); }
    g_log(on ? "classic: on, the pointer stays%s" : "classic: off, the next step aims again", cast ? ", abilities without the reticle" : "");
}
static bool step(bool left, bool right, bool (*errand)(void (*)(), HWND), HWND w, DWORD t) { // left, right: the real buttons. true: a short click with the right one, which shall do what a click with the left one does
    static Tap tap; static DWORD next; if (!g_on) { g_both = false; tap = Tap(); next = t; return false; } g_both = left && right; if ((LONG)(t - next) >= 0) { next = t + 500; if (g_mode < 0 || g_mode == AIM) errand(enter, w); } // only while it still aims: at first, and after a loading screen
    return tap.step(right, left, g_mode == CHARACTER, swlpad_classicMoves, t);
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { update(false, false, true, false); }
}
