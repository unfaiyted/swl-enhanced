// Keeps your enemy. Mode 1: the reticle never drops a target when it finds nobody, it only takes another one it moves onto. Mode 2: it does not replace one the player chose either. While aiming, the client makes whoever is under the reticle the target, and drops the target when the reticle has left it for a while.
// Both go through one function; those two calls, and the one behind the UI's SetTarget that tells what the player chose, are led through here. See docs/movement.md.
#pragma once
#include "patch.h"
namespace keep {
struct Ref { int type, id; void* dynel; int count; }; // the client's shared reference to somebody
static void (*g_log)(const char*, ...); static volatile int g_mode; static volatile DWORD g_choseAt; static volatile int g_over; static bool g_found, g_tried; static volatile int g_type, g_id; static int g_other; static unsigned g_kept, g_lines;
static patch::Call g_calls[3]; // reticle on another, reticle gone, the player's choice
static void say(const char* what) { if (g_lines++ < 60) g_log("keep: %s", what); }
extern "C" { void* swlpad_keepWas[3]; }
extern "C" bool __cdecl swlpad_keepIt(char* holder, Ref* want, int lost) { // true: leave the target as it is. lost: the reticle finds nobody any more, otherwise it is on somebody else
    InterlockedIncrement(&patch::g_in); bool stay = false; Ref* now = holder ? *(Ref**)(holder + 0x1C) : 0;
    if (g_mode && now && want) {
        bool there = now->type && now->dynel && want->count > 1, mine = g_type && now->type == g_type && now->id == g_id;
        if (g_type && !mine) { say("your target is gone or was changed by the game, the reticle chooses again"); g_type = g_id = 0; }
        if (lost) { stay = there && (mine || g_mode == 1); g_over = 0; }
        else if (there && mine) { stay = g_mode == 2 || want->id == g_over || GetTickCount() - g_choseAt < 500; if (stay) g_over = want->id; else g_type = g_id = 0; } // somebody under the reticle when you chose another does not count, only one it moves onto
        if (stay) { want->count--; g_kept++; if (want->id != g_other) { g_other = want->id; say(lost ? "the reticle left your target, still kept" : "the reticle is on another, yours kept"); } } // the call would have given the reference back
        else g_other = want->id;
    }
    InterlockedDecrement(&patch::g_in); return stay;
}
extern "C" void __cdecl swlpad_chose(Ref* r) {
    InterlockedIncrement(&patch::g_in); if (r) { bool some = r->type && r->dynel; g_type = some ? r->type : 0; g_id = some ? r->id : 0; g_other = g_id; g_over = 0; g_choseAt = GetTickCount(); say(some ? "chosen" : "let go"); } InterlockedDecrement(&patch::g_in);
}
// Both take the holder in ecx and four values on the stack, the last one the reference, and clear the stack themselves.
#define KEEP_THUNK(name, n, lost) __attribute__((naked)) static void name() { __asm__(PATCH_SAVE "pushl $" #lost "; pushl 180(%esp); pushl %ecx; call _swlpad_keepIt; leal 12(%esp),%esp; testb %al,%al; " PATCH_LOAD "jne 1f; jmp *_swlpad_keepWas+" #n "; 1: xorl %eax,%eax; ret $16"); }
KEEP_THUNK(onOther, 0, 0) KEEP_THUNK(onLost, 4, 1)
__attribute__((naked)) static void onChoice() { __asm__(PATCH_SAVE "pushl 176(%esp); call _swlpad_chose; leal 4(%esp),%esp; " PATCH_LOAD "jmp *_swlpad_keepWas+8"); }
static bool find(HMODULE m) {
    using namespace patch; U8 *a = only(m, "8B 44 24 1C 8B 88 38 04 00 00 6A 00 6A 00 33 C0 E8 ?? ?? ?? ?? F6 05 ?? ?? ?? ?? 01"), *b = only(m, "FF 40 0C 8B 8F 38 04 00 00 6A 00 6A 00 33 C0 E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C3"),
        *c = only(m, "8B B0 B0 02 00 00 8B 45 08 83 EC 08 54 E8 ?? ?? ?? ?? 6A 00 56 E8 ?? ?? ?? ?? 5E 8B E5 5D C3"); if (!a || !b || !c) return false;
    U8 *f = target(a + 16), *g = target(b + 15), *h = target(c + 21); if (!f || f != g || !h || !inside(h, 0xC8) || !same(f, "55 8B EC 8B 55 0C 53 57 6A 01 50 8B 45 08 52 8B 55 10 50 83 EC 08 8B C4 89 10 8B 55 14 89 50 04 8B 45 14 FF 40 0C")) return false;
    if (!same(h, "55 8B EC 83 EC 0C 53 56 8B 75 08") || target(h + 0xBD) != f) return false; // the UI's way ends in the same function
    g_calls[0] = {a + 16, (void*)onOther, f}; g_calls[1] = {b + 15, (void*)onLost, f}; g_calls[2] = {c + 21, (void*)onChoice, h}; for (int i = 0; i < 3; i++) swlpad_keepWas[i] = g_calls[i].was; return true;
}
static void update(int mode) { // about once a second, and when a setting changes
    bool on = mode > 0; if (on && g_mode) { g_mode = mode; return; } if (on == (g_mode != 0)) return; if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("keep: this client is not as expected, so targets are left to the reticle"); }
    if (!g_found) return; g_type = g_id = 0; if (on) { int n = 0; while (n < 3 && patch::lead(g_calls[n])) n++; if (n < 3) { while (n--) patch::undo(g_calls[n]); g_found = false; g_log("keep: could not be switched on (%lu)", GetLastError()); return; } } else for (auto& c : g_calls) patch::undo(c);
    g_mode = mode; g_log(on ? "keep: on" : "keep: off, kept %u times", g_kept);
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_mode) { for (auto& c : g_calls) patch::undo(c); g_mode = 0; } }
}
