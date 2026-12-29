// crowd: only the nearest other players are shown. A look, never on by itself.
// The client can hide other players by itself: every two seconds it asks for everybody within 80 m, passes over the characters of the game, and hides the players beyond its option for the distance of characters. Whether one is seen
// hangs on four marks in him, and he is seen if all are set; that distance has one of its own. When he comes or goes, the client tells whoever draws him.
// We stand at that one question. From its answer we take those out who are too many and hide them just as the client would; all others stay in it, and the client goes on with them as ever. So it also brings everybody back by itself when we are gone.
// Never hidden: characters of the game (enemies among them), the player's group and raid, his targets, whoever has him as a target, anybody within 10 m; and nobody at all where players may fight each other.
// All this is on the client's main thread. While somebody is hidden the question comes four times a second, not every two seconds, so a new member of the group or a new target is seen at once.
#pragma once
#include "crowd.h"
namespace tweak { namespace crowded {
using patch::U8; enum { MOST = 12, CLOSE = 10, ROOM = 512 }; typedef __attribute__((thiscall)) bool (*Signal)(void* signal, int seen);
struct List { void* table; char** at; unsigned n, room; }; static patch::Call g_call; static Signal g_signal; static void* g_holder; static volatile unsigned g_asked, g_players, g_hid, g_kept; // sums for the log
extern "C" { void *swlpad_crowdWas, *swlpad_crowdBack; List* swlpad_crowdList; char *swlpad_crowdField, *swlpad_crowdMe; void swlpad_crowdSift() __asm__("_swlpad_crowdSift"); }
static bool twin(const char* a, const char* b, int at) { auto x = (const DWORD*)(a + at), y = (const DWORD*)(b + at); return (x[0] || x[1]) && x[0] == y[0] && x[1] == y[1]; } // a name of two numbers: the same, and not nobody
static bool aims(const char* who, const char* at) { // has he him as one of his two targets?
    auto h = *(char* const*)(who + 0x2B0); if (!h || *(void* const*)h != g_holder) return false; for (int i : {0x1C, 0x34}) { auto t = *(const DWORD* const*)(h + i); if (t && t[0] == *(const DWORD*)(at + 4) && t[1] == *(const DWORD*)(at + 8)) return true; } return false; }
static bool together(const char* a, const char* b) { auto x = *(char* const*)(a + 0x2DC), y = *(char* const*)(b + 0x2DC); return x && y && (twin(x, y, 0x3C) || twin(x, y, 0x34)); } // group, raid
static void hide(char* c) { c[0x3C9] = 0; if (c[0x3CC]) { c[0x3CC] = 0; g_signal(c + 0x3C4, 0); } } // word for word what the client does
static volatile LONG g_near = -1; static volatile DWORD g_when; static void now(int n, int out) { g_near = n < 0 ? -1 : n << 16 | out; g_when = GetTickCount(); } // for the display: the last answer, both numbers in one
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_crowdSift() {
    List& l = *swlpad_crowdList; char *field = swlpad_crowdField, *me = swlpad_crowdMe; if (!me || !*(char**)(me + 0x20)) return now(-1, 0); if (!l.at || !l.n) return now(0, 0);
    if (*(void**)(field + 0x16C) || *(void**)(field + 0x11C)) return now(-1, 0); // here players may fight each other
    static crowd::Who w[ROOM]; const float* p = (const float*)(*(char**)(me + 0x20) + 0x38); int n = 0, kept = 0;
    for (unsigned i = 0; i < l.n && n < ROOM; i++) { char* c = l.at[i]; if (!c || c == me || c[0x24] || c[0x32B] || *(DWORD*)(c + 4) != 0xC350 || !*(char**)(c + 0x20)) continue; if (!c[0x3C8] || !c[0x3CA] || !c[0x3CB] || !c[0x1AD] || *(DWORD*)(c + 0x180) & 0x100) continue; // not to be seen for a reason of the client's
        const float* q = (const float*)(*(char**)(c + 0x20) + 0x38); float x = q[0] - p[0], y = q[1] - p[1], z = q[2] - p[2]; bool keep = together(c, me) || aims(me, c) || aims(c, me); kept += keep; w[n++] = {x * x + y * y + z * z, keep, !c[0x3C9], (int)i}; }
    int out = crowd::choose(w, n, MOST, CLOSE); for (int i = 0; i < n; i++) if (w[i].hidden) { hide(l.at[w[i].id]); l.at[w[i].id] = 0; }
    if (out) { unsigned k = 0; for (unsigned i = 0; i < l.n; i++) if (l.at[i]) l.at[k++] = l.at[i]; l.n = k; *(float*)(field + 0x1B0) = 1.75f; } // plain pointers. The clock of the question: two seconds are up in a quarter of one
    g_asked = g_asked + 1; g_players = g_players + n; g_hid = g_hid + out; g_kept = g_kept + kept; now(n, out);
}
// The question gets its list in ecx, on the stack where we are and who we are, and takes five numbers off the stack itself
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "movl %ecx,_swlpad_crowdList; pushl %eax; movl 8(%esp),%eax; movl %eax,_swlpad_crowdField; movl 12(%esp),%eax; movl %eax,_swlpad_crowdMe; popl %eax; popl _swlpad_crowdBack; call *_swlpad_crowdWas; pushl _swlpad_crowdBack; " PATCH_SAVE "cld; call _swlpad_crowdSift; " PATCH_LOAD PATCH_OUT "ret"); }
static bool find() {
    using namespace patch; static bool looked, found; if (looked) return found; looked = true; HMODULE m = client();
    U8* p = only(m, "F3 0F 10 45 08 F3 0F 58 87 B0 01 00 00 0F 2F 05 ?? ?? ?? ?? F3 0F 11 87 B0 01 00 00 0F 57 C0 0F 82 B3 01 00 00"); if (!p || !inside(p, 0x1D5)) return false; // the two seconds
    U8 *ask = p + 0xB2, *say = p + 0x1AF, *f = target(ask), *g = target(say);
    if (!same(p + 0x82, "0F 29 44 24 4C F3 0F 10 05 ?? ?? ?? ?? 56 C7 44 24 40") || !same(p + 0xA4, "57 8D 54 24 54 8D 4C 24 44 89 58 04 89 18 E8") || !same(ask + 5, "8B 44 24 34 8B 4C 24 38 8D 0C 88 8B F8") || !same(p + 0xEB, "8B 37 83 C7 04 38 5E 24 0F 85")) return false; // who is asked for and how the answer is read; whoever is a character of the game is passed over
    if (!same(p + 0x138, "88 9E C9 03 00 00 38 9E CC 03 00 00 74 6E 88 9E CC 03 00 00 53 EB 5A 8B 96 80 01 00 00 C1 EA 08 F6 C2 01 75 57 38 9E AD 01 00 00 74 4F 38 9E 2B 03 00 00 75 47 C6 86 C9 03 00 00 01 38 9E C8 03 00 00 74 14 38 9E CA 03 00 00 74 0C 38 9E CB 03 00 00 74 04") || !same(p + 0x1A9, "8D 8E C4 03 00 00 E8")) return false; // the marks, and whom it tells
    if (*(float*)*(U8**)(p + 0x8B) != 80 || !f || !g || !same(f, "55 8B EC 83 E4 F8 81 EC E0 00 00 00") || !same(g, "55 8B EC 8B 01 83 EC 0C 56 8B 75 08 85 C0 74 69")) return false;
    // what we read by ourselves, each where the client reads it: group, raid, who has whom as a target, and where players may fight
    if (!only(m, "80 78 24 00 75 2B 8B 80 DC 02 00 00 83 78 3C 00 75 14 83 78 40 00 75 0E") || !only(m, "80 78 24 00 75 2F 8B 80 DC 02 00 00 85 C0 74 25 83 78 34 00 75 14 83 78 38 00 75 0E") || !only(m, "8B 8E B0 02 00 00 8B 11 8B 52 08 8B 7F 08 8D 45 E8 50 FF D2 8B 48 04 8B 10") || !only(m, "39 B7 6C 01 00 00 75 08 39 B7 1C 01 00 00 74 07")) return false;
    void** t = vtable(m, ".?AVTargetHolder@@"); if (!t || !inside(t, 16) || !code(t[2], 32) || !code(t[3], 32) || !same((U8*)t[2], "55 8B EC 8B 51 18 8B 45 08 8B 49 1C FF 41 0C 89 10 89 48 04 5D C2 04 00") || !same((U8*)t[3], "55 8B EC 8B 51 30 8B 45 08 8B 49 34 FF 41 0C 89 10 89 48 04 5D C2 04 00")) return false;
    swlpad_crowdWas = f; g_signal = (Signal)g; g_holder = t; g_call = {ask, (void*)onAsk, f}; return found = true;
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, ok ? "changes how it looks" : NOT_FOUND); return ok; }
static bool set(bool on) { if (on) return patch::lead(g_call); patch::undo(g_call); bool ok = patch::quiet(); g_near = -1; return ok; } // the client shows them again at its next question, a quarter of a second later
static bool nearby(char* o, int size) { LONG v = g_near; if (v < 0 || GetTickCount() - g_when > 5000) return false; snprintf(o, size, "players nearby: %ld, hidden: %ld", v >> 16, v & 0xFFFF); return true; } // only while this is on: nobody else counts them
static int tell(char* o, int size) { static unsigned then[4]; unsigned v[4] = {g_asked, g_players, g_hid, g_kept}, d[4]; for (int i = 0; i < 4; i++) { d[i] = v[i] - then[i]; then[i] = v[i]; } float n = d[0] ? d[0] : 1; return snprintf(o, size, "other players within 80 m %.1f, hidden %.1f, always seen for group or target %.1f; asked %u times", d[1] / n, d[2] / n, d[3] / n, d[0]); } // since the last time
} }
