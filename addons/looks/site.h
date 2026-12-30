// The one place in the client that puts a character's animations on, and what is read beside it. Findings and addresses: docs/client/deaths.md
// Nothing is kept of the client's but numbers: every address used here is one the client has just handed us, or hangs on it, and is not used after its own call returns. Somebody who is gone is simply never asked about again.
// Held back is only "there are animations to put on" (one byte of the controller), for the length of the client's own round. The byte stands again afterwards, so whoever ends this, however early, leaves the client with an ordinary fall to begin in its next frame.
#pragma once
#include "patch.h"
#include "falls.h"
namespace site {
static falls::Falls g_falls; static patch::Call g_call; static volatile bool g_on, g_hold; static DWORD g_thread; static LONGLONG g_freq; static CRITICAL_SECTION g_cs; // g_cs: the counts, which /looks and the log read from another thread
struct Note { falls::Fall f; double fall; }; static Note g_note[64]; static unsigned g_notes; // what was decided, for the log
static double now() { LARGE_INTEGER q; QueryPerformanceCounter(&q); return q.QuadPart * 1000.0 / g_freq; }
template <class T> static T& at(char* p, int o) { return *(T*)(p + o); }
static void you(char* me, double t) { // the commands of your own character: what they still hold back, and which have not landed
    falls::Blow b[48]; falls::Swing s[16]; int n = 0, m = 0; char* q = at<char*>(me, 0x2C8);
    if (q) for (int part = 0x58; part <= 0x68; part += 0x10) { char** list = at<char**>(q, part + 4); int k = at<int>(q, part + 8); if (!list || k < 0 || k > 256) continue;
        for (int i = 0; i < k; i++) { char* c = list[i]; if (!c || at<int>(c, 0x40) != 4) continue; bool landed = at<bool>(c, 0x212); // 4: an ability
            unsigned* who = at<unsigned*>(c, 0xF4); if (m < 16) s[m++] = {{who ? who[0] : 0, who ? who[1] : 0}, who && (who[0] || who[1]), landed}; if (landed) continue;
            char *e = at<char*>(c, 0x124); int j = 0; for (char* r = at<char*>(c, 0x120); r && r + 0x48 <= e && n < 48 && j < 256; r += 0x48, j++) { int kind = at<int>(r, 12); b[n++] = {{at<unsigned>(r, 0x40), at<unsigned>(r, 0x44)}, at<unsigned>(c, 0xE4), (kind == 0 || kind == 1 || kind == 8) && at<float>(r, 0) > 0}; } } } // these three kinds take health, as the client reads them (0xA13930)
    g_falls.you(b, n, s, m, t);
}
static bool hold(char* c, double t) {
    char* who = at<char*>(c, 0x18); if (!who) return false; if (at<bool>(who, 0x32B)) { you(who, t); return false; }
    char* rank = at<char*>(who, 0x2F4); int r = rank ? at<int>(rank, 0x18) : 0; falls::Body b = {{at<unsigned>(who, 4), at<unsigned>(who, 8)}, at<bool>(who, 0x1AC), !at<bool>(who, 0x24), r == 2 || r == 3, at<bool>(c, 0x4B8) || at<bool>(c, 0x4B9)};
    if (b.id.kind != 0xC350) return false; falls::Fall f; bool fell; bool h = g_falls.look(b, at<bool>(c, 0x46C), t, &f, &fell); if (fell) g_note[g_notes++ % 64] = {f, t}; return h;
}
typedef void(__thiscall* Round)(char*, float);
__attribute__((force_align_arg_pointer)) static void __fastcall ours(char* c, void*, float step) {
    patch::In in; bool h = false; if (g_on) { DWORD me = GetCurrentThreadId(); if (!g_thread) g_thread = me; if (g_thread == me) { EnterCriticalSection(&g_cs); h = hold(c, now()) && g_hold; LeaveCriticalSection(&g_cs); } }
    if (h) at<char>(c, 0x46C) = 0; ((Round)g_call.was)(c, step); if (h) at<char>(c, 0x46C) = 1; // the client is still inside its own call for this character, so it is there
}
static bool find(HMODULE m) {
    using namespace patch; U8* p = only(m, "8B 8B 20 04 00 00 85 C9 74 13 F3 0F 10 83 F4 04 00 00 51 F3 0F 11 04 24 E8"); U8* t = p ? target(p + 24) : 0; if (!t || !code(t, 0x400)) return false; // the round of a character: its animations
    bool ok = same(p + 29 + 0x57, "8A 83 2B 03 00 00 84 C0")                                                                                            // your own character
        && same(t + 0x23, "8B F1") && same(t + 0x2A, "8A 86 B8 04 00 00 84 C0 75 ?? 38 86 B9 04 00 00")                                                 // a finishing move
        && same(t + 0x2F5, "80 BE 6C 04 00 00 00 0F 84 ?? ?? ?? ?? 8B 46 18") && same(t + 0x36F, "C6 86 6C 04 00 00 00")                                // are there some to put on, and done
        && only(m, "55 8B EC 8A 45 08 88 81 AC 01 00 00 5D C2 04 00")                                                                                   // dead
        && only(m, "80 7B 24 00 0F 84 ?? ?? ?? ?? 8B 8B F4 02 00 00 8B 41 18 83 F8 03")                                                                 // no player; which rank of boss
        && only(m, "8B BB F4 00 00 00 B8 01 00 00 00 01 47 0C 83 3F 00 75 ?? 83 7F 04 00")                                                              // whom an ability is for
        && only(m, "8B 47 40 89 46 40 8B 4F 44 89 4E 44 8B C6");                                                                                         // whom a result is for
    U8* s = only(m, "80 BB 12 02 00 00 00 75 17 81 C3 20 01 00 00 53 8B C7 E8"); U8* add = s ? target(s + 18) : 0; ok = ok && add && same(add + 0x4B, "83 43 04 48"); // has it landed? if not, its results are put aside
    U8* q = only(m, "8B B0 C8 02 00 00 53 8D 46 58 50 56 E8 ?? ?? ?? ?? 85 C0 75 0F 53 8D 4E 68 51 56 E8 ?? ?? ?? ?? 85 C0 74 0F 83 78 40 04"); U8* look = q ? target(q + 12) : 0; // the two lists of commands
    ok = ok && look && same(look + 0x2B, "8B 45 0C 8B 70 04 8B 48 08 8D 14 8E") && same(look + 0x5B, "39 9F E4 00 00 00");
    if (ok) g_call = {p + 24, (void*)ours, t}; return ok;
}
static bool start(HMODULE m, bool holds, double most) { LARGE_INTEGER q; QueryPerformanceFrequency(&q); g_freq = q.QuadPart; if (!find(m)) return false; InitializeCriticalSection(&g_cs); g_falls.most = most; g_hold = holds; g_thread = 0; g_on = patch::lead(g_call); return g_on; }
static bool stop() { g_on = false; patch::undo(g_call); return patch::quiet(); } // false: our code must stay in memory. Somebody who was held back falls in the next frame: the client finds its byte as it left it
}
