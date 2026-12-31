// Playing with the mouse as in The Secret World of 2012 ([Style1] ClassicMouse, only with Mode=1; docs/classic.md): the pointer is always there, the left button held turns the camera, the right one camera and character, both run, a click chooses a target.
// The client still has all of that: it is what it does while its pointer is up (Alt). Only it goes back to aiming with every step. So nothing is imitated here: the client is kept from aiming, and stays in its own modes 0 (pointer), 1 (camera) and 2 (camera and character).
// One thing is not there any more: with the right button held Legends turns only the camera (0xAB6600), the character follows it only while aiming. So its movement code is told in mode 2 what it is told while aiming, and turns the character by itself. See docs/classic.md.
// Single calls are led through here and put back when it is switched off; then the next step, or Alt, brings the game's own way back. Whatever goes wrong with our UI or in another window switches it off too, see classicMay() in core.cpp.
#pragma once
#include "patch.h"
#include "classicrules.h"
#include "steer.h"
extern "C" { volatile int swlpad_classicOn, swlpad_classicSkip, swlpad_classicMode = -1; volatile LONG swlpad_classicTurns, swlpad_classicLooks; void *swlpad_classicSet, *swlpad_classicShut, *swlpad_classicOver, *swlpad_classicDrop, *swlpad_classicTurn, *swlpad_classicWho; } // Skip: a click on nothing keeps the target. Turns: how many points it has turned, Looks: how often it began to turn camera and character
namespace classic {
using patch::U8; enum { MODES = 14, SHUTS = 8, OVERS = 3, KEYS = 6, DODGES = 7, SIDES = 3, MANY = MODES + SHUTS + OVERS + KEYS + DODGES + 4 };
static void (*g_log)(const char*, ...); static bool g_found, g_tried; static volatile bool g_on; static patch::Call g_calls[MANY]; static int g_many;
static volatile bool g_both, g_left, g_right, g_turns, g_cast; // both buttons are down, and each of them; A and D turn unless the right button is held; abilities and the dodge without the reticle
static volatile int& g_mode = swlpad_classicMode; static char** g_ctrl; static void *g_enter, *g_ask, *g_get; static U8* g_side[SIDES]; static void *g_behind, *g_mounted; static float* g_pan; static volatile int* g_hold; static volatile unsigned char* g_unfinished; static float* g_view; static char* g_nobody; static int g_fake[16] = {0, 0, 0, 0, 0, 0, AIM}; static int* const g_pretend = g_fake;

// ---- on the client's own thread ----
// All of its ways into another mode: ctrl, from, to. Aiming is refused; from the modes of a scene or a circle on the ground it goes to the pointer instead
__attribute__((naked)) static void onSet() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; cmpl $5,12(%esp); jne 1f; movl 4(%esp),%ecx; cmpl $2,0x18(%ecx); ja 2f; movb $1,%al; ret $12; 2: movl $0,12(%esp); 1: movl 12(%esp),%ecx; movl %ecx,_swlpad_classicMode; cmpl $2,%ecx; jne 3f; lock; incl _swlpad_classicLooks; 3: testl %ecx,%ecx; jne 4f; cmpl $2,8(%esp); jne 4f; cmpl $0,_swlpad_classicOn; jne _swlpad_classicBack@12; 4: jmp *_swlpad_classicSet"); }
extern "C" __attribute__((force_align_arg_pointer)) int __stdcall swlpad_classicBack(char* c, int from, int to) { // the right button is let go. The client goes to the pointer then, though the left one may still be held: then the camera goes on, as with the left one alone
    patch::In in; const bool on = stays(g_left, GetKeyState(VK_LBUTTON) < 0, GetKeyState(VK_RBUTTON) < 0); if (on) to = CAMERA; g_mode = to; int r = ((int(__stdcall*)(void*, int, int))swlpad_classicSet)(c, from, to);
    if (on) if (char* o = (*(char***)(*(char**)(c + 0x14) + 0x30))[CAMERA]) o[0x138] = 1; /* its mark "the mouse was moved": the end of this is no click */ return r & 0xFF;
}
__attribute__((naked)) static void onShut() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; ret; 1: jmp *_swlpad_classicShut"); } // before it aims it closes the bags and other windows
__attribute__((naked)) static void onShutAny() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; cmpl $5,%edi; jne 1f; ret; 1: jmp *_swlpad_classicShut"); } // the same where the mode is in edi
__attribute__((naked)) static void onOver() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; ret; 1: jmp *_swlpad_classicOver"); } // the game's sign "the mouse is free", which would never go away
__attribute__((naked)) static void onDrop() { __asm__("cmpl $0,_swlpad_classicOn; je 1f; cmpl $0,_swlpad_classicSkip; je 1f; ret; 1: jmp *_swlpad_classicDrop"); }
extern "C" __attribute__((force_align_arg_pointer)) void __cdecl swlpad_classicTurned(float x, float y) { patch::In in; float n = (x < 0 ? -x : x) + (y < 0 ? -y : y); InterlockedExchangeAdd(&swlpad_classicTurns, n < 10000 ? (LONG)(n + .5f) : 10000); } // in points of the screen
__attribute__((naked)) static void onTurn() { __asm__("pushl 8(%esp); pushl 8(%esp); call _swlpad_classicTurned; addl $8,%esp; jmp *_swlpad_classicTurn"); }
static int now() { char* c = g_ctrl ? *g_ctrl : 0; return c ? *(int*)(c + 0x18) : -1; }
extern "C" __attribute__((force_align_arg_pointer)) int __stdcall swlpad_classicKey(void* input, int cmd) {
    patch::In in; auto ask = [&](int c) { return (((int(__stdcall*)(void*, int))g_ask)(input, c) & 0xFF) != 0; }; if (!g_on) return ask(cmd); int m = g_mode = now(); return key(cmd, m, g_both, g_turns, ask);
}
static bool mounted(char* who) { int a, c, d; __asm__ volatile("call *%[f]" : "=a"(a), "=c"(c), "=d"(d) : "a"(who), [f] "m"(g_mounted) : "memory", "cc"); return a & 0xFF; }
static int deg(float a) { return (int)lroundf(steer::wrap(a) * 180 / steer::PI); }
static void report(char* body, bool runs) { // half a second into a run with both buttons: does the character look where the camera does?
    static DWORD at; static float me, cam; static bool told; static int lines; if (!runs) { at = 0; return; } const float h = steer::yawOf((float*)(body + 0xA0)), v = steer::yawOf(g_view); const DWORD t = GetTickCount();
    if (!at) { at = t | 1; me = h; cam = v; told = false; return; } if (told || t - at < 500) return; told = true; if (lines++ < 8) g_log("classic: ran with both buttons, you look to %d, the camera to %d, %d apart; you turned %d, the camera %d", deg(h), deg(v), abs(deg(h - v)), deg(h - me), deg(v - cam));
}
// Once a frame in the client's movement code, right after it has decided whether the character turns to the camera (its local mark 0x23: while aiming, or if the character has to) and before it asks for the first walking key. f: its local variables.
// With the mark it does all the rest itself, with the questions it asks while aiming: stunned, a scene, a mount. While walking you turn at once, standing at its own speed, and what you turn by is taken off the camera, so the view stands still
extern "C" __attribute__((force_align_arg_pointer)) void __cdecl swlpad_classicFace(char* f, char* who) {
    patch::In in; if (!g_on) return; const int m = now(); static bool held; static int was; static float from;
    if (m == CAMERA) { if (!held) { held = true; was = *g_hold; from = *g_pan; } *g_hold = 1; } else if (held) { held = false; *g_hold = *g_pan == from ? was : 0; } // no swinging back behind you while the left button is held, also if the hand rests; afterwards as the client has it
    char* body = *(char**)(who + 0x20); const bool turn = m == CHARACTER && g_right; report(body, turn && g_both); if (!turn) return; f[0x23] = 1; (*g_ctrl)[0x52] = 0; // as every way into aiming does it. After Alt it is 1, and the camera would not be put behind you when you turn: it would run away
    if (fabsf(steer::wrap(*g_pan)) > .02f && !mounted(who)) *g_unfinished = 1; // standing, it waits for a larger angle by itself; an ability makes it begin at once with this
}
__attribute__((naked)) static void onStep() { __asm__("pushl 8(%ebp); leal 16(%esp),%eax; pushl %eax; call _swlpad_classicFace; addl $8,%esp; jmp _swlpad_classicKey@8"); }
static bool lifts() { return g_on && g_cast && (unsigned)now() <= CHARACTER; }
extern "C" __attribute__((force_align_arg_pointer)) void* __cdecl swlpad_classicSlot(void* out, U8* from) { // which mode is it? asked before a slot is used. from: who uses it; the middle button over the world stays without an ability, as ever with the pointer
    patch::In in; void* r = ((void* (*)(void*))g_get)(out); if (!lifts()) return r; for (U8* s : g_side) if (s == from) return r; return (void*)&g_pretend;
}
extern "C" __attribute__((force_align_arg_pointer)) void* __cdecl swlpad_classicDodge(void* out) { patch::In in; void* r = ((void* (*)(void*))g_get)(out); return lifts() ? (void*)&g_pretend : r; }
__attribute__((naked)) static void onSlot() { __asm__("pushl 4(%ebp); pushl 8(%esp); call _swlpad_classicSlot; addl $8,%esp; ret"); }
// Whom does the ability of a slot go to? The client itself refuses what is out of range (0x9F3CF0), out of sight (0x834650) or behind you (0x675AB0), however the mouse is, but some abilities may skip the last one. While it aims that means nothing, since the reticle has no enemy behind you.
// Here a chosen enemy stays chosen when you turn away, so for the ability there is nobody then, as while aiming. The enemy stays chosen
struct Who { int type, id; char* body; int count; }; // the client's shared reference to somebody
static bool behind(char* me, char* them) { char r; void* own = me; __asm__ volatile("pushl %2; call *%3; addl $4,%%esp" : "=a"(r), "+D"(own) : "S"(them), "b"(g_behind) : "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return r; }
extern "C" __attribute__((force_align_arg_pointer)) void** __cdecl swlpad_classicFront(void** out, char* me) { // out: whom it found, and the reference, one count of which is ours
    patch::In in; char* holder = me ? *(char**)(me + 0x2B0) : 0; Who* w = out ? (Who*)out[1] : 0; if (!lifts() || !holder || !w || !out[0] || w != *(Who**)(holder + 0x1C) || w->count < 2) return out; // only the chosen enemy, who the client holds too
    char* them = w->body; if (!them || them == me || !*(void**)(them + 0x20) || !*(void**)(me + 0x20) || !behind(me, them)) return out; w->count--; out[0] = 0; out[1] = g_nobody; ((Who*)g_nobody)->count++; return out;
}
__attribute__((naked)) static void onWho() { __asm__("pushl %eax; pushl 8(%esp); call *_swlpad_classicWho; pushl %eax; call _swlpad_classicFront; addl $8,%esp; ret $4"); } // in: ecx the ability, eax you, the place for the answer on the stack, which the client's function clears
static void enter() { char* c = g_ctrl ? *g_ctrl : 0; if (!g_on || !c) return; g_mode = now(); if (g_mode != AIM) return; ((void(__attribute__((thiscall))*)(void*, int))g_enter)(c, POINTER); g_mode = now(); } // as Alt does it
static void release() { char* c = g_ctrl ? *g_ctrl : 0; if (!g_on || !c) return; g_mode = now(); if ((g_mode != CAMERA && g_mode != CHARACTER) || GetKeyState(VK_LBUTTON) < 0 || GetKeyState(VK_RBUTTON) < 0) return; ((void(__attribute__((thiscall))*)(void*, int))g_enter)(c, POINTER); g_mode = now(); } // as the end of the button does it
static Tap g_tap; static volatile LONG g_taps, g_tapLooks, g_tapX, g_tapY; // the last of them that may be a click: how often the client had begun to turn before it, and where it was
static void see(UINT e, POINT p, DWORD t, HWND w, bool circle) { // from mouse.h, a real message of the mouse just before the client gets it. circle: an ability waits for its place on the ground, which a click with the left button would set down
    if (e == WM_MOUSEMOVE) { if (g_tap.down) g_tap.move(p.x, p.y); return; } if (e == WM_LBUTTONDOWN || e == WM_LBUTTONDBLCLK) { g_tap.left(); return; }
    if (e == WM_RBUTTONDOWN || e == WM_RBUTTONDBLCLK) { if (g_tap.down && g_tap.at == t) return; RECT r = {}; GetClientRect(w, &r); g_tapX = p.x; g_tapY = p.y; g_tapLooks = swlpad_classicLooks; g_tap.press(p.x, p.y, t, circle || GetKeyState(VK_LBUTTON) < 0, swlpad_classicTurns, r.bottom); }
    else if (e == WM_RBUTTONUP && g_tap.release(p.x, p.y, t, swlpad_classicTurns)) InterlockedIncrement(&g_taps);
}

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
    U8* ask = target(w + 3); if (!ask || !same(ask, "55 8B EC 8B 45 0C 83 EC 1C 53 56 8B 75 08")) return miss("the question for a key"); g_ask = ask; for (int at : {3, 17, 29, 41, 53, 65}) { if (target(w + at) != ask) return miss("a walking key"); add(w + at, at == 3 ? (void*)onStep : (void*)swlpad_classicKey, ask); }
    U8* f = w - 0x1B8; if (!inside(f, 0x15E0) || !same(f, "55 8B EC 83 E4 F0 81 EC B4 00 00 00")) return miss("the way you walk"); static const struct { int at; const char* sig; } K[] = { // the parts we rely on, as far from its start as in the installed client. Not the calls that legacy.h leads
        {0x41, "8B 5D 08"}, {0x84, "8B 7B 20"}, {0x195, "C6 44 24 23 00 84 C0 74 05 C6 44 24 23 01 8B 7C 24 24"}, {0xAAC, "80 7C 24 23 00"}, {0xB93, "80 7C 24 23 00 F3 0F 11 83 E0 01 00 00 74 0F C7 05 ?? ?? ?? ?? 01 00 00 00"}, {0xBBC, "8B 45 08 E8 ?? ?? ?? ?? 84 C0 75"},
        {0xC18, "80 7A 52 00 0F 94 C3"}, {0xCA9, "C7 40 64 01 00 00 00 E8"}, {0xF38, "80 7A 52 00 0F 94 C3"}, {0xF87, "80 3D ?? ?? ?? ?? 00 75"}, {0x136D, "BE ?? ?? ?? ?? E8"}}; for (auto& k : K) if (!same(f + k.at, k.sig)) return miss("how you turn to the camera");
    char* cam = *(char**)(f + 0x136E); g_unfinished = *(U8**)(f + 0xF89); U8 *mo = target(f + 0xBBF), *vi = target(f + 0x15D1); if (!inside(cam, 0x100) || !inside((void*)g_unfinished) || *(U8**)(f + 0xBA4) + 5 != g_unfinished) return miss("the camera");
    if (!mo || !same(mo, "83 B8 A8 00 00 00 00 74 18 80 B8 C4 00 00 00 00") || !vi || !same(vi, "51 B8 01 00 00 00 84 05") || !same(vi + 0x19, "B8 ?? ?? ?? ?? 59 C3")) return miss("a mount, or where you look"); g_mounted = mo; g_pan = (float*)(cam + 0x5C); g_hold = (int*)(cam + 0x64); g_view = (float*)(*(char**)(vi + 0x1A) + 0x14); if (!inside(g_view, 16)) return miss("where you look");
    U8* mob = target(set + 0x1E); if (!mob || !same(mob, "55 8B EC 53 8B 5D 08 85 FF 78 0D 8B 43 34 2B 43 30") || !same(mob + 0x2E, "8B 4B 30 8B 0C B9")) return miss("what belongs to a mode");
    U8* d = only(m, "72 14 80 BE 38 01 00 00 00 75 0B 83 7D 08 00 75 05 E8"); U8* drop = d ? target(d + 17) : 0; if (!drop || !same(drop, "55 8B EC 8B 0D ?? ?? ?? ?? 8B 01 8B 50 10 83 EC 08 56 57 FF D2")) return miss("a click on nothing"); add(d + 17, (void*)onDrop, drop); swlpad_classicDrop = drop;
    U8* use = only(m, "55 8B EC 83 EC 0C 8B 0D ?? ?? ?? ?? 8B 01 8B 50 10 53 8B 5D 08 56 57 C7 45 08 00 00 00 00 FF D2 8B F0 85 F6 0F 84 ?? ?? ?? ?? 8D 45 F8 50 E8 ?? ?? ?? ?? 8B 08 83 C4 04 83 79 18 05"); U8* get = use ? target(use + 0x2E) : 0;
    if (!get || !same(get, "55 8B EC 83 E4 F8 83 EC 08 83 3D ?? ?? ?? ?? 00 56 57 75")) return miss("the use of a slot"); g_get = get; g_ctrl = *(char***)(get + 11); if (!inside(g_ctrl)) return miss("the mouse itself"); add(use + 0x2E, (void*)onSlot, get);
    n = 0; calls(m, use, [&](U8* p) { if (same(p - 3, "6A 64 57 E8")) { if (n < SIDES) g_side[n] = p + 5; n++; } }); if (n != SIDES) return miss("the middle button");
    U8* e = only(m, "8D 44 24 18 50 E8 ?? ?? ?? ?? 8B 08 8B 44 24 1C 83 C4 04 83 79 18 05 0F 94 C3 3B C6 74 0B 8B F8 89 74 24 18 E8 ?? ?? ?? ?? 84 DB 0F 84"); if (!e || target(e + 5) != get) return miss("the key for the dodge"); add(e + 5, (void*)swlpad_classicDodge, get); // and right behind it, the same by pressing a direction twice
    n = 1; calls(m, get, [&](U8* p) { if (p > e + 5 && p < e + 0x700 && same(p + 5, "8B 08 8B 45 ?? 83 C4 04 83 79 18 05 0F 94 C3 85 C0")) { n++; add(p, (void*)swlpad_classicDodge, get); } }); if (n != DODGES) return miss("every dodge");
    U8* r = only(m, "F3 0F 10 45 0C 83 EC 08 F3 0F 11 44 24 04 F3 0F 10 45 08 F3 0F 11 04 24 E8 ?? ?? ?? ?? 83 C4 08 5E 5B 8B E5 5D C2 08 00 CC CC CC CC CC 55 8B EC 80 7D 0C 00"); U8* turn = r ? target(r + 24) : 0; if (!turn) return miss("the turn of the view"); add(r + 24, (void*)onTurn, turn); swlpad_classicTurn = turn;
    U8 *pick = only(m, "50 6A 00 83 EC 08 54 8B C7 8B CE E8 ?? ?? ?? ?? 8B 46 40 8B 4C 24 20 8B 53 14 50 FF D2"), *who = pick ? target(pick + 11) : 0, *none = who ? who + 0x12A : 0; if (!who || !same(who, "55 8B EC 83 EC 20 53 8B 5D 08 56 8B F0 8B 01 8B 50 30 57 6A 7E") || !same(none, "F6 05 ?? ?? ?? ?? 01 C7 03 00 00 00 00 75 19") || !same(none + 0x28, "C7 43 04 ?? ?? ?? ?? FF 05")) return miss("the target of an ability");
    g_nobody = *(char**)(none + 0x2B); if (!inside(g_nobody, 16) || *(char**)(none + 0x31) != g_nobody + 12) return miss("nobody"); add(pick + 11, (void*)onWho, who); swlpad_classicWho = who;
    U8* back = only(m, "8B 4C 24 10 8B 7B 34 51 E8 ?? ?? ?? ?? 83 C4 04 C6 44 24 1B 01 84 C0 75 05"); g_behind = back ? target(back + 8) : 0; if (!g_behind || !same((U8*)g_behind, "55 8B EC 83 E4 F0 83 EC 28 53 8B 5D 08 56 85 DB 0F 84 ?? ?? ?? ?? 85 FF 0F 84")) return miss("who is behind you");
    swlpad_classicSet = set; swlpad_classicShut = shut; swlpad_classicOver = sign; if (g_many != MANY) return miss("the number of places"); return true;
}

// ---- from the controller thread, every time round ----
static bool lead() { for (int i = 0; i < g_many; i++) if (!patch::lead(g_calls[i])) { while (i--) patch::undo(g_calls[i]); return false; } return true; }
static void update(bool on, bool turns, bool drops, bool cast) { g_turns = turns; g_cast = cast; swlpad_classicSkip = !drops;
    if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("classic: this client is not as expected, so the mouse stays as the game has it"); } if (on == g_on || !g_found) return;
    if (on) { if (!lead()) { g_found = false; g_log("classic: could not be switched on (%lu)", GetLastError()); return; } g_mode = -1; g_on = true; swlpad_classicOn = 1; } else { g_on = false; swlpad_classicOn = 0; g_both = g_left = g_right = false; for (int i = 0; i < g_many; i++) patch::undo(g_calls[i]); }
    g_log(on ? "classic: on, the pointer stays%s" : "classic: off, the next step aims again", cast ? ", abilities without the reticle" : "");
}
static bool step(bool left, bool right, bool front, bool (*errand)(void (*)(), HWND), HWND w, DWORD t) { // left, right: the real buttons. true: a short click with the right one on the world, which shall do what a click with the left one does
    static DWORD next, tapAt; static LONG taps; static bool waits; static Lost lost; if (!g_on) { g_both = g_left = g_right = waits = false; taps = g_taps; next = lost.since = t; return false; } g_left = front && left; g_right = front && right; g_both = g_left && g_right;
    if ((LONG)(t - next) >= 0) { next = t + 500; if (g_mode < 0 || g_mode == AIM) errand(enter, w); } // only while it still aims: at first, and after a loading screen
    if (lost.step(left || right || !front, g_mode, t) && errand(release, w)) { static int lines; if (lines++ < 10) g_log("classic: a button is up and the client still turned the view, so it was told"); }
    if (LONG n = g_taps; n != taps) { taps = n; tapAt = t; waits = true; } if (!waits) return false; if (swlpad_classicLooks != g_tapLooks) { waits = false; return front; } if (right || t - tapAt > 100) waits = false; return false; // on a window it never turns the view
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { update(false, false, true, false); }
}
