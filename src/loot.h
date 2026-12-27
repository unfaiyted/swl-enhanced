// Loot opened with the controller does not end aiming. When a bag opens, the client notes "a loot bag is open" and leaves the aim, and refuses to aim again until the bag is closed.
// The one call that does this is led through here: both are skipped while aiming, if the controller's interact key was pressed just before. With the keyboard everything stays as the game has it. See docs/loot.md.
#pragma once
#include "patch.h"
namespace loot {
static void (*g_log)(const char*, ...); static volatile bool g_on; static bool g_found, g_tried; static patch::Call g_call; static unsigned g_lines; static volatile DWORD g_usedAt; enum { MODE = 0x18, AIMING = 5, OPEN = 0x4C };
extern "C" { void* swlpad_lootWas; }
extern "C" bool __cdecl swlpad_lootStays(char* ctrl) {
    InterlockedIncrement(&patch::g_in); bool stay = g_on && *(int*)(ctrl + MODE) == AIMING && g_usedAt && GetTickCount() - g_usedAt < 5000; if (g_lines++ < 40) g_log(stay ? "loot: a bag opened, aiming goes on" : "loot: a bag opened the game's way"); InterlockedDecrement(&patch::g_in); return stay;
}
__attribute__((naked)) static void onOpen() { __asm__(PATCH_SAVE "pushl %ecx; call _swlpad_lootStays; leal 4(%esp),%esp; testb %al,%al; " PATCH_LOAD "jne 1f; jmp *_swlpad_lootWas; 1: movb $0,0x4C(%ecx); ret $4"); }
static bool find(HMODULE m) { // push 0; bag open = 1; call leave aiming; ret. Behind it the one for closing: bag open = 0, and aim again if nothing else is open
    using namespace patch; U8* p = only(m, "6A 00 C6 41 4C 01 E8 ?? ?? ?? ?? C3"); if (!p || !inside(p, 0x40) || !same(p + 16, "56 8B F1 56 C6 46 4C 00 E8 ?? ?? ?? ?? 84 C0 75 1D")) return false;
    U8* f = target(p + 6); if (!f || !same(f, "55 8B EC 83 E4 F8 83 EC 1C 53 8B D9 8B 0D") || target(p + 0x39) != f) return false; g_call = {p + 6, (void*)onOpen, f}; swlpad_lootWas = f; return true;
}
static void update(bool on) {
    if (on == g_on) return; if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("loot: this client is not as expected, so loot ends aiming as before"); }
    if (!g_found) return; if (on) { if (!patch::lead(g_call)) { g_found = false; g_log("loot: could not be switched on (%lu)", GetLastError()); return; } } else patch::undo(g_call); g_on = on; g_log(on ? "loot: ready" : "loot: off");
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) { patch::undo(g_call); g_on = false; } }
}
