// Asking for an inventory whose owner has just been taken away ends the client. When it goes to another server (after character creation, a scene, some teleports) the old character goes first, while the UI is already
// there and holds inventories of it. The client then calls a function that is no longer there, throws, and nobody catches it. The script cannot see this: IsInitialized() still says yes, and GetMaxItems() ends the client too.
// Three calls, behind GetItemAt, GetMaxItems and GetFirstFreeItemSlot, go through here: with nothing behind them the answer is "nothing", "none", "no space". Good for the game's own windows as well. See docs/findings.md.
#pragma once
#include "patch.h"
namespace gone {
static void (*g_log)(const char*, ...); static patch::Call g_calls[3]; static bool g_on; static LONG g_told; extern "C" { void* swlpad_goneWas[3]; volatile LONG swlpad_gone; }
// eax: where the pointer to what answers lies. Its fourth word says how it is called; anything but the kinds the client knows, or no pointer, is what it throws for
#define GONE_THUNK(name, n, kind, answer, back) __attribute__((naked)) static void name() { __asm__(PATCH_IN "movl (%eax),%ecx; testl %ecx,%ecx; je 1f; cmpl $" #kind ",12(%ecx); ja 1f; " PATCH_OUT "jmp *_swlpad_goneWas+" #n "; 1: lock; incl _swlpad_gone; " PATCH_OUT "movl $" #answer ",%eax; ret $" #back); }
GONE_THUNK(onItem, 0, 1, 0, 4) GONE_THUNK(onMost, 4, 0, 0, 0) GONE_THUNK(onFree, 8, 1, -1, 0)
static bool find(HMODULE m) {
    using namespace patch; U8 *a = only(m, "55 8B EC 56 8B F1 8B 86 00 01 00 00 57 85 C0 74 19 8B 7D 08 57 83 C0 34 E8 ?? ?? ?? ?? 84 C0 74 09 8B D7 8B CE E8"), *b = only(m, "8B 81 00 01 00 00 85 C0 74 08 83 C0 44 E9 ?? ?? ?? ?? 33 C0 C3"), *c = only(m, "8B 81 00 01 00 00 85 C0 74 08 83 C0 48 E9 ?? ?? ?? ?? 83 C8 FF C3");
    if (!a || !b || !c) return false; U8* at[3] = {a + 24, b + 13, c + 13}; void* to[3] = {(void*)onItem, (void*)onMost, (void*)onFree};
    static const char* const is[3] = {"55 8B EC 83 EC 0C 53 56 8B F0 8B 06 85 C0 74 3B", "55 8B EC 83 EC 10 56 8B F0 8B 06 85 C0 74 36", "55 8B EC 83 EC 0C 56 8B F0 8B 06 57 85 C0 74 3B"}; // and how each tells the kinds apart
    static const char* const kind[3] = {"8B 0E 8B 41 0C 83 E8 00 74 2F 48 74 0D", "8B 0E 83 79 0C 00 74 30", "8B 0E 8B 41 0C 83 E8 00 74 2B 48 74 0D"}; static const int where[3] = {0x36, 0x35, 0x36};
    for (int i = 0; i < 3; i++) { U8* f = at[i] + 5 + *(int*)(at[i] + 1); if (!inside(f, 0x60) || !same(f, is[i]) || !same(f + where[i], kind[i])) return false; g_calls[i] = {at[i], to[i], f}; swlpad_goneWas[i] = f; }
    return true;
}
static void start(void (*log)(const char*, ...)) {
    g_log = log; if (!find(GetModuleHandleA(0))) { log("gone: this client is not as expected, nothing changed"); return; }
    int n = 0; while (n < 3 && patch::lead(g_calls[n])) n++; if (n < 3) { while (n--) patch::undo(g_calls[n]); log("gone: could not be switched on (%lu)", GetLastError()); return; } g_on = true; log("gone: ready");
}
static void update() { LONG n = swlpad_gone; if (n != g_told) { if (!g_told) g_log("gone: asked for the inventory of a character who has left, answered with nothing"); g_told = n; } }
static void stop() { if (g_on) for (auto& c : g_calls) patch::undo(c); g_on = false; }
}
