// The game's own two ways to put a link into its chat line: Ctrl and the right mouse button on an item, and "share" in its window of saved sets. While our chat stands in for the game's window, they would write into a line nobody sees and give
// that line the keyboard, so what is typed next goes there and Enter sends it. The client asks before it does that for a text of an addon (SetChatInput), but not in these two. Here they end where they look for the tab in use, before
// anything has been touched, and the link goes into our typing bar, which sends nothing by itself. Both calls are put back as soon as the game's window is no longer hidden by us. See docs/chat-links.md.
#pragma once
#include "patch.h"
#include "chat.h"
#include "typing.h"
namespace share {
enum { LONGEST = 1200 }; static void (*g_log)(const char*, ...); static bool g_on, g_found, g_tried; static patch::Call g_calls[2]; static volatile LONG g_taken, g_empty;
extern "C" { void *swlpad_itemEnd, *swlpad_buildEnd; }
static bool give(const std::string& s) { // the markup the client has just written, as strictly read as if it came from another player
    std::vector<links::Link> a; std::string name = links::plain(s, &a); if (a.size() != 1 || a[0].from || a[0].size != (int)name.size() || name.find_first_of("<>&\"|") != std::string::npos) return false;
    wchar_t w[typing::MOST]; if (!MultiByteToWideChar(CP_UTF8, 0, name.c_str(), -1, w, typing::MOST)) return false; typing::give(w, links::told(name, a)); return true;
}
extern "C" void __cdecl swlpad_share(const chat::Str* s) { patch::In in; bool ok = chat::readable(s, sizeof *s) && s->size && s->size <= s->cap && s->size <= LONGEST && (s->cap < 16 || chat::readable(s->out, s->size)); InterlockedIncrement(ok && give(std::string(s->cap < 16 ? s->in : s->out, s->size)) ? &g_taken : &g_empty); }
// Both call the same function with two values on the stack, which it clears. Behind them, at a fixed place in the caller's own frame, is the finished link. We clear the two values and go on at the caller's end, which only cleans up.
#define SHARE(name, at, end) __attribute__((naked)) static void name() { __asm__(PATCH_IN PATCH_SAVE "leal 172+" at "(%esp),%eax; pushl %eax; call _swlpad_share; leal 4(%esp),%esp; " PATCH_LOAD PATCH_OUT "leal 12(%esp),%esp; jmp *" end); }
SHARE(onItem, "0x18", "_swlpad_itemEnd") SHARE(onBuild, "0x8C", "_swlpad_buildEnd")
static bool find(HMODULE m) { // both or none
    using namespace patch; U8 *a = only(m, "8D 4C 24 14 51 50 E8 ?? ?? ?? ?? 8B 10 8B 4A 68 33 FF 8D 5F 01 85 C9 74 1F"), *b = only(m, "51 E8 ?? ?? ?? ?? 50 E8 ?? ?? ?? ?? 8B 00 8D 74 24 14 E8 ?? ?? ?? ?? 8B 08 8B 11 8B 92 08 01 00 00 8D 84 24 8C 00 00 00 50 FF D2"); if (!a || !b) return false; a += 6; b += 7;
    U8 *t = target(a), *ae = a + 0x111, *be = b + 0xD5; if (!t || t != target(b)) return false;
    if (!same(t, "55 8B EC 51 8B 4D 08 8B 41 14 53 56 8B 30 33 DB 57 89 5D FC 3B F0 0F 84")) return false;
    if (!same(a - 0x60, "55 8B EC 83 E4 F8 83 EC 2C A1 ?? ?? ?? ?? 33 C4 89 44 24 28 8B 45 08 53 56 57 50 8D 81 F8 00 00 00 8D 74 24 1C E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 83 C4 04 85 C0 75 24") || !same(ae, "8D 4C 24 18 E8 ?? ?? ?? ?? 8B 4C 24 34 5F 5E 5B 33 CC E8 ?? ?? ?? ?? 8B E5 5D C2 04 00")) return false;
    if (!same(b - 0x9D, "55 8B EC 83 E4 F8 81 EC 9C 00 00 00 53 56 57 33 DB") || !same(b - 0x1F, "53 6A 01 8B D7 8D 8C 24 94 00 00 00 E8 ?? ?? ?? ?? 8D 4C 24 18 83 C4 08 51") || !same(be, "6A 01 53 8D 54 24 20 8D 4C 24 78 E8 ?? ?? ?? ?? 83 C4 08 53 FF 15")) return false;
    swlpad_itemEnd = ae; swlpad_buildEnd = be; g_calls[0] = {a, (void*)onItem, t}; g_calls[1] = {b, (void*)onBuild, t}; return true;
}
static void update(bool on) { // often
    static LONG taken, empty; if (LONG n = g_taken; n != taken) { taken = n; g_log("chat: a link of the game's went into our typing bar"); } if (LONG n = g_empty; n != empty) { empty = n; g_log("chat: the game had a link for its hidden chat line that is none, dropped"); }
    if (on == g_on) return; if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("chat: the game's own links were not found in this client. Ctrl + right button in its bags writes into its hidden chat line"); }
    if (!g_found) return; if (!on) for (auto& c : g_calls) patch::undo(c); else if (!patch::lead(g_calls[0]) || !patch::lead(g_calls[1])) { for (auto& c : g_calls) patch::undo(c); g_found = false; g_log("chat: the game's own links could not be led to our typing bar (%lu)", GetLastError()); return; } g_on = on;
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) { for (auto& c : g_calls) patch::undo(c); g_on = false; } }
}
