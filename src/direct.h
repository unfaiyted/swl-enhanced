// Hands a line the player has written to the client without its chat window. Off unless DirectChat=1. See docs/chat-input.md.
// The UI gives the line to SetChatInput as before, with a mark and a number in front, and asks for one Enter. The mark is taken here, and the Enter with it: at the place where the client offers a key to its windows, so on the same thread and as
// deep as a real Enter, the line goes to the function the game's own chat line calls with a finished one. Everything behind that is the client's: commands, channels, checks and limits. A line without the mark is not touched.
// One line, one Enter, one call: the line is taken away before the call, and a number is never accepted twice. If the mark ever got through, the game would see a command it does not know.
#pragma once
#include "patch.h"
#include "chat.h"
#include "due.h"
namespace direct {
enum { OFF, READY, SENT, LOST }; enum { PATIENCE = 1500, LONGEST = 1200, MOST = 8 }; static const char MARK[] = "/swlpaddirect ", ECHO[] = "/padecho"; // the second one is ours, does nothing, and tells the UI that this way works
static void (*g_log)(const char*, ...); static bool g_found, g_tried; static volatile bool g_on; static patch::Call g_calls[2]; static int g_lines;
struct Text { chat::Str s; DWORD spare; }; typedef void (__fastcall *Set)(void*, void*, const chat::Str*, int); typedef void (__stdcall *Pick)(void*, void**); typedef void (__fastcall *Input)(void*, void*, const Text*);
static Set g_setWas; static Pick g_active, g_first; static Input g_input; static void** g_node; extern "C" { void *swlpad_keyWas, *swlpad_release; }
static volatile LONG g_held, g_credit, g_state; static char g_line[LONGEST + 1]; static unsigned g_len, g_n; static DWORD g_at; static void* volatile g_ctl; static volatile DWORD g_eat; // held: 1 a line waits for its Enter, 2 somebody is busy with it. credit: how often the player has pressed send. eat: a line was refused, and the Enter that comes for it must not open the game's own chat line
static unsigned report() { return g_on ? (unsigned)g_state : 0; } // for the UI: the number of the last line, and what became of it in the last digit
static void done(int r) { g_state = (LONG)(g_n * 10 + r); }
static bool take() { return InterlockedCompareExchange(&g_held, 2, 1) == 1; }
static bool spend() { for (LONG c; (c = g_credit) > 0;) if (InterlockedCompareExchange(&g_credit, c - 1, c) == c) return true; return false; }
static void earn() { if (g_credit < MOST) InterlockedIncrement(&g_credit); }
static bool stage(const char* s, unsigned len) { // "/swlpaddirect 12 /say Hello". true: it was for us, and the game must not see it
    unsigned m = sizeof MARK - 1; if (len < m || memcmp(s, MARK, m)) return false; unsigned i = m, n = 0; for (; i < len && s[i] >= '0' && s[i] <= '9' && i < m + 5; i++) n = n * 10 + s[i] - '0'; if (i == m || i >= len || s[i++] != ' ') return true;
    s += i; len -= i; if (n == g_n) return true; if (InterlockedCompareExchange(&g_held, 2, 0) && !take()) return true; g_n = n; // one that still waited is given up
    bool ok = len > 1 && len <= LONGEST && *s == '/'; for (unsigned k = 0; ok && k < len; k++) ok = (unsigned char)s[k] >= 32 && s[k] != 127; ok = ok && ((len == sizeof ECHO - 1 && !memcmp(s, ECHO, len)) || spend());
    if (!ok) { done(LOST); g_held = 0; return true; } memcpy(g_line, s, len); g_line[len] = 0; g_len = len; g_at = GetTickCount(); InterlockedExchange(&g_held, 1); return true;
}
static void __fastcall onSet(void* ctl, void* edx, const chat::Str* s, int more) {
    patch::In in; if (g_on && chat::readable(s, sizeof *s) && s->size <= s->cap && s->size <= LONGEST + 40) { g_ctl = ctl; if (stage(s->cap < 16 ? s->in : s->out, s->size)) { g_eat = g_held == 1 ? 0 : due::stamp(GetTickCount()); return; } } g_setWas(ctl, edx, s, more);
}
__attribute__((naked)) static void __cdecl release(void*) { __asm__("pushl %edi; movl 8(%esp),%edi; call *_swlpad_release; popl %edi; ret"); }
extern "C" bool __cdecl swlpad_enter(int key) { // true: that Enter was for our line
    if (key != VK_RETURN || !g_on) return false; patch::In in; if (DWORD e = g_eat) { g_eat = 0; if (g_held != 1) return due::age(GetTickCount(), e) < PATIENCE; }
    if (!take()) return false; if (GetTickCount() - g_at > PATIENCE) { done(LOST); g_held = 0; return true; }
    void *node = 0, *ctl = g_ctl; g_active(ctl, &node); if (!node) g_first(ctl, &node); // the tab in use; behind a hidden window perhaps none is
    if (!node || *(void***)node != g_node) { if (node) release(node); done(LOST); g_held = 0; return true; }
    static char line[LONGEST + 1]; Text t = {}; t.s.size = g_len; t.s.cap = g_len < 16 ? 15 : g_len; memcpy(line, g_line, g_len + 1); if (g_len < 16) memcpy(t.s.in, line, g_len + 1); else t.s.out = line; memset(g_line, 0, sizeof g_line);
    done(SENT); g_held = 0; g_input(node, 0, &t); memset(line, 0, sizeof line); release(node); return true; // said before the call: whatever happens in there, it is not sent again
}
// Three values on the stack, the last one the key; the client's function clears them itself and says in al whether some window wanted it.
__attribute__((naked)) static void onKey() { __asm__(PATCH_SAVE "pushl 172(%esp); call _swlpad_enter; leal 4(%esp),%esp; testb %al,%al; " PATCH_LOAD "jne 1f; jmp *_swlpad_keyWas; 1: movb $1,%al; ret $12"); }
static bool find(HMODULE m) {
    using namespace patch; U8 *a = only(m, "A3 ?? ?? ?? ?? 8B 4D 08 6A 00 51 8B C8 E8 ?? ?? ?? ?? 5E 8B E5 5D C3"), *b = only(m, "8B 11 8B 42 0C FF D0 8B 4D 10 56 51 57 E8 ?? ?? ?? ?? 84 C0 75 0A 88 5C 24 13"),
        *c = only(m, "8B 44 24 0C 8D 54 24 0C 52 50 E8 ?? ?? ?? ?? 8B 7C 24 0C 85 FF 74 45 80 7F 78 01"), *d = only(m, "8B 45 08 83 C4 04 83 78 10 00 74 08 50 8B CB E8 ?? ?? ?? ?? 80 7B 7F 00 74 22"),
        *e = only(m, "55 8B EC 83 E4 F8 83 EC 4C A1 ?? ?? ?? ?? 33 C4 89 44 24 48 8B 45 0C 53 8B 5D 08 56 57 6A 00 6A 00 8D 4C 24 24 89 5C 24 1C 89 44 24 18 E8"); if (!a || !b || !c || !d || !e) return false;
    U8 *set = target(a + 13), *key = target(b + 13), *active = target(c + 10), *input = target(d + 15), *rel = input ? target(input + 0x68) : 0; if (!set || !key || !active || !rel || c < set || c > set + 0x400) return false;
    if (!same(set, "55 8B EC 83 E4 F8 81 EC AC 00 00 00 A1 ?? ?? ?? ?? 33 C4 89 84 24 A8 00 00 00 53 56 8B 75 08") || !same(key, "55 8B EC 8B 45 08 83 EC 08 83 B8 04 01 00 00 00 53 56 57 0F 84") || !same(active, "55 8B EC 51 8B 4D 08 8B 41 14 53 56 8B 30 33 DB 57 89 5D FC 3B F0 0F 84")) return false;
    if (!same(input, "55 8B EC 83 E4 F8 83 EC 24 A1 ?? ?? ?? ?? 33 C4 89 44 24 20 53 8B 5D 08 56 57 6A 00 53 51 8B F1 54 E8") || !same(rel, "55 8B EC 83 E4 F8 51 8B 47 08 56 3D 40 0C AA 3B 74 2D 8D 4F 08 83 CA FF F0 0F C1 11 4A 85 D2")) return false;
    g_node = vtable(m, ".?AVChatWindowNode_c@@"); if (!g_node) return false; g_setWas = (Set)set; swlpad_keyWas = key; g_active = (Pick)active; g_first = (Pick)e; g_input = (Input)input; swlpad_release = rel;
    g_calls[0] = {a + 13, (void*)onSet, set}; g_calls[1] = {b + 13, (void*)onKey, key}; return true;
}
static void drop() { if (take()) { done(LOST); g_held = 0; } }
static void update(bool on, unsigned sent) { // often, and before the UI hears of a new line. sent: how many the keyboard has finished. Send on the on-screen keyboard calls earn() itself
    static unsigned was, told; static bool known; if (!known) { known = true; was = sent; } if (sent != was) { was = sent; earn(); }
    if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("chat: the direct way was not found in this client, so lines go through its window"); }
    if (g_held == 1 && GetTickCount() - g_at > PATIENCE + 100) drop();
    if (unsigned r = report(); r != told) { told = r; if (r % 10 > READY && g_lines++ < 60) g_log(r % 10 == SENT ? "chat: line %u went straight to the game, once" : "chat: line %u was not taken, so it goes the other way", r / 10); }
    if (!g_found || on == g_on) return; if (on) { if (!patch::lead(g_calls[0]) || !patch::lead(g_calls[1])) { for (auto& c : g_calls) patch::undo(c); g_found = false; g_log("chat: the direct way could not be switched on (%lu)", GetLastError()); return; } g_state = g_n * 10 + READY; } else { for (auto& c : g_calls) patch::undo(c); }
    g_on = on; if (!on) drop(); g_log(on ? "chat: the direct way is ready, the UI tries it with a command of ours first" : "chat: the direct way is off");
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) { for (auto& c : g_calls) patch::undo(c); g_on = false; drop(); } }
}
