// Keeps the game's own chat window unseen while our chat stands in for it. On some clients that window has to be open for a moment before a line can be sent (see SwlPadLog.work), and the game itself brings it back at times.
// The window is drawn and asked for the mouse by the client's own small set of calls; they are led through here, and for a window of that class, and no other, they do nothing. Nothing in the game's objects is changed, so it still
// takes the keyboard and Enter, clicks go to what is behind it, and it is back as it was the moment we let go. See docs/chat-input.md.
#pragma once
#include "patch.h"
namespace veil {
enum { SITES = 8, TOOLONG = 4000 };
static void (*g_log)(const char*, ...); static bool g_on, g_found, g_tried, g_gaveUp; static patch::Call g_calls[SITES]; static DWORD g_since, g_last; static LONG g_seen; static int g_lines;
extern "C" { void *swlpad_drawWas, *swlpad_hitWas, *swlpad_chatWindow; volatile LONG swlpad_veiled; }
// ecx: the part of the screen, its first word tells the class. Drawing takes three values and gives the depth it was handed back; A part the client has hidden (0xB8) is offered for drawing as well and turned away in there, so that does not count as seen. Asking for the mouse takes three and gives nothing: an answer is only written down by a part that is hit.
__attribute__((naked)) static void onDraw() { __asm__(PATCH_IN "pushl %eax; movl _swlpad_chatWindow,%eax; cmpl %eax,(%ecx); popl %eax; je 1f; " PATCH_OUT "jmp *_swlpad_drawWas; 1: cmpl $0,0xB8(%ecx); jg 2f; lock; incl _swlpad_veiled; 2: flds 4(%esp); " PATCH_OUT "ret $12"); }
__attribute__((naked)) static void onHit() { __asm__(PATCH_IN "pushl %eax; movl _swlpad_chatWindow,%eax; cmpl %eax,(%ecx); popl %eax; je 1f; " PATCH_OUT "jmp *_swlpad_hitWas; 1: " PATCH_OUT "ret $12"); }
static bool find(HMODULE m) { // all of them or none
    using namespace patch; swlpad_chatWindow = vtable(m, ".?AVChatWindow_c@@"); if (!swlpad_chatWindow) return false;
    U8 *a = only(m, "6A 00 51 8B 8B 04 01 00 00 F3 0F 11 04 24 E8 ?? ?? ?? ?? DD D8 80 7D 09 00 74 3C"), *b = only(m, "57 C0 6A 00 6A 01 51 8B CE F3 0F 11 04 24 E8 ?? ?? ?? ?? DD D8 B8"), *h = only(m, "24 18 8B 48 6C 52 8B 54 24 44 51 52 8B CF E8 ?? ?? ?? ?? 85 FF 74 05"); if (!a || !b || !h) return false;
    U8 *f = target(a + 14), *g = target(h + 14); if (!f || !g || !inside(f, 0x280) || !inside(g, 0x100)) return false;
    if (!same(f, "55 8B EC 83 E4 F8 83 EC 1C 0F 57 C0 53 8B D9 83 BB B8 00 00 00 00 56 57 F3 0F 11 44 24 18 0F 8F") || !same(g, "55 8B EC 83 EC 40 53 56 8B F1 F3 0F 10 86 1C 03 00 00 33 DB 0F 2F 86 20 03 00 00 57")) return false;
    U8* at[SITES] = {a + 14, b + 14, f + 0x198, f + 0x1B5, f + 0x24C, f + 0x269, h + 14, g + 0xE0}; // a part draws and asks its own parts in the same two functions
    for (int i = 0; i < SITES; i++) { U8* to = i < 6 ? f : g; if (target(at[i]) != to) return false; g_calls[i] = {at[i], i < 6 ? (void*)onDraw : (void*)onHit, to}; } swlpad_drawWas = f; swlpad_hitWas = g; return true;
}
static void set(bool on) {
    if (on == g_on) return; if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("chat: the game's window cannot be kept unseen on this client, so it shows for a moment if it is needed for sending"); }
    if (!g_found) return; if (on) { int n = 0; while (n < SITES && patch::lead(g_calls[n])) n++; if (n < SITES) { while (n--) patch::undo(g_calls[n]); g_found = false; g_log("chat: the game's window could not be made unseen (%lu)", GetLastError()); return; } } else for (auto& c : g_calls) patch::undo(c);
    g_on = on; g_seen = swlpad_veiled; g_since = 0; if (g_lines++ < 40) g_log(on ? "chat: the game's window is kept unseen, also while it is open for sending" : "chat: the game's window can be seen again");
}
static void told() { g_gaveUp = false; g_since = 0; } // the UI has just said how things stand
static void update(bool wanted, DWORD now) { // often. The window is only meant to be there for a moment: if it stays, something is not as we think, and the player gets it back
    if (g_on) { LONG n = swlpad_veiled; if (n != g_seen) { g_seen = n; if (!g_since || now - g_last > 500) g_since = now ? now : 1; g_last = now; if (now - g_since > TOOLONG) { g_gaveUp = true; g_log("chat: the game's window stays open, so it is shown"); } } }
    set(wanted && !g_gaveUp);
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) { for (auto& c : g_calls) patch::undo(c); g_on = false; } }
}
