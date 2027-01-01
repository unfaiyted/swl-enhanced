// Who in the client has the keyboard. Its own windows (the chat line, names of chat tabs, its forms) are no Flash, so our UI cannot see them: Selection.getFocus() stays empty while somebody writes there. The client keeps what has the keyboard in one
// place: a reference, and behind it a stack of earlier ones; while there is none, keys go to its hotkeys. All of its Flash windows together are one of them, and a byte says that it is their turn. That one tells us little, as a button there has the
// keyboard as well as a text: for Flash our UI knows more (typing::g_field). Only looked at, nothing is changed and no call is led through us. See docs/chat-input.md.
#pragma once
#include "patch.h"
namespace focus {
enum { UNKNOWN = -1, NOBODY, CLIENT, FLASH, ALIVE = 0x3BAA0C40 }; // CLIENT: a window of the client that is no Flash
struct Ref { char *alive, *what; }; static void (*g_log)(const char*, ...); static Ref* volatile g_one; static Ref *volatile *g_from, *volatile *g_to; static volatile unsigned char* g_flash; static volatile bool g_ready; static bool g_tried;
static bool get(const void* at, void* to, DWORD n) { SIZE_T r = 0; return ReadProcessMemory(GetCurrentProcess(), at, to, n, &r) && r == n; }
static bool lives(const Ref& r) { int held = 0, n = 0; return r.alive && r.what && get(r.alive + 0x10, &held, 4) && held && get(r.what + 8, &n, 4) && (n == ALIVE || n > 0); }
static int now() { // from any thread: as a rule nobody has it, and then it is three looks at memory of ours and the client's
    if (!g_ready) return UNKNOWN; static volatile bool free_; Ref r = {((Ref volatile*)g_one)->alive, ((Ref volatile*)g_one)->what}; bool is = r.alive && lives(r);
    if (!is) { Ref *a = *g_from, *b = *g_to; is = a && b > a && get(b - 1, &r, sizeof r) && lives(r); } if (!is) { free_ = true; return NOBODY; } if (*g_flash) return FLASH; return free_ ? CLIENT : UNKNOWN; } // if somebody had it ever since the start, we have misunderstood something, and the hotbars must not stay dead for it
static bool find(HMODULE m) {
    using namespace patch; U8* a = only(m, "55 8B EC 53 8B 5D 08 56 8B 35 ?? ?? ?? ?? 57 33 FF 85 F6 74 7C E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 33 F6 39 70 10 74 15 8B 0D ?? ?? ?? ?? E8 ?? ?? ?? ?? 84 C0 74 06 8B 3D"), *b = only(m, "55 8B EC 83 E4 F8 A1 ?? ?? ?? ?? 83 EC 1C 53 8A 5D 0C 56 57 88 1D ?? ?? ?? ?? 85 C0 74 11 84 DB 74 11 6A 00 6A 04 6A 15 50 FF 15");
    if (!a || !b || !same(a + 0x91, "8B 0D ?? ?? ?? ?? A1 ?? ?? ?? ?? 3B C8 74 16 2B C1 C1 F8 03 53 8D 7C C1 F8 E8")) return false; U8* l = target(a + 0xAA); if (!l || !same(l, "55 8B EC 51 53 8B 5D 08 56 8B 37 C7 03 00 00 00 00 85 F6 74 3A E8 ?? ?? ?? ?? 8B 07 33 F6 39 70 10 74 11 8B 4F 04")) return false;
    char *one = *(char**)(a + 10), *what = *(char**)(a + 40), *from = *(char**)(a + 0x93), *to = *(char**)(a + 0x98), *flash = *(char**)(b + 22); if (*(char**)(a + 27) != one || what != one + 4 || from != one + 8 || to != one + 12 || !inside(one, 16) || !inside(flash, 1)) return false;
    g_one = (Ref*)one; g_from = (Ref* volatile*)from; g_to = (Ref* volatile*)to; g_flash = (unsigned char*)flash; return true; }
static void look() { if (g_tried) return; g_tried = true; g_ready = find(GetModuleHandleA(0)); g_log(g_ready ? "typing: the client shows when a window of its own has the keyboard" : "typing: the client does not show when its own chat line has the keyboard, so after Enter the keys of the hotbars wait until the writing stops"); }
static void note() { static int was = NOBODY, lines; const int n = now(); if (n == was) return; was = n; if (lines++ < 24) g_log(n == CLIENT ? "typing: the keyboard belongs to a window of the client, as its chat line" : n == FLASH ? "typing: the keyboard belongs to a Flash window of the game" : n == NOBODY ? "typing: the keyboard belongs to the game itself" : "typing: nobody knows whom the keyboard belongs to"); } // who, and never what is written
}
