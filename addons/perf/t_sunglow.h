// sunglow: how strongly the sun glows depends on how much of it can be seen. The client draws a small hidden picture of the sun at the end of a frame, asks the graphics card how many of its points are in view, and at the beginning of the next frame stands and waits for the answer, for up to a quarter of a second (0xC78FC0, then it goes on without). Here nobody waits: the answer is taken if it is there, otherwise the glow stays as it was in the last answer.
//  - A question that is still open is not put a second time (that would throw its answer away). So the glow follows a few frames late: as many as the card is behind.
//  - The client's own note at the sky (+0xAF8, 1: a question is open) stays the truth. It is only taken away with the answer, by the client itself (a new sky, other pictures of the sky), or if no answer came for a quarter of a second and eight looks: then the glow is 0, as the client has it when it gives up.
//  - Where no question was put, or there is no answer yet from this sky and this question's object (the very first one, another zone, a device that was lost), the glow is 0. The client begins like that, too: its first answer is known one frame later. An error of the card counts as "none", as with the client.
// Two calls, both on the drawing thread. The first of them also stands while Perf writes its table, without the switch: the time waited here is in none of the client's own numbers, and belongs to `c_gpuwait_ms`.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_sgAsk, *swlpad_sgWait; }
namespace tweak { namespace sunglow {
using patch::U8; enum { QUERY = 0xAF4, OPEN = 0xAF8, LOOKS = 8, COUNTS = 1, LATE = 2 }; static const double PATIENCE = .25; enum Got { NOTYET, HERE, NONE };
static void*** g_context; static patch::Call g_want, g_ask; static volatile LONG g_users; static void *g_sky, *g_query; static unsigned g_last; static int g_looks; static LONGLONG g_since, g_freq; // the last answer, whose it is, and how often and since when we looked for the one that is open
static struct Did { unsigned n, late, lost, gaveUp, open; LONGLONG all, most; } g_did; // n: answers wanted. late: not there yet. lost: given up. gaveUp: the client's own waiting went on to its end. open: not asked again
static volatile LONGLONG g_waited; // ticks, only grows, for grow.h
static LONGLONG (*g_clock)(); static LONGLONG now() { if (g_clock) return g_clock(); LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; } // another clock for the test
static LONG& open(U8* s) { return *(LONG*)(s + OPEN); }
static Got card(U8* s, unsigned* n) { // asks once, as the client does, and never waits
    U8* q = *(U8**)(s + QUERY); void** c = *g_context; if (!q || !c) return NONE; unsigned long long v = 0; typedef HRESULT (__stdcall *Get)(void*, void*, void*, UINT, UINT); HRESULT r = (*(Get**)c)[0x74 / 4](c, *(void**)(q + 8), &v, 8, 1); if (r == S_FALSE) return NOTYET; if (r != S_OK) return NONE; *n = (unsigned)v; return HERE;
}
static void whose(U8* s) { void* q = *(void**)(s + QUERY); if (g_sky != s || g_query != q) { g_sky = s; g_query = q; g_last = 0; g_looks = 0; } }
static bool look(U8* s) { // is the question still open after this?
    unsigned n = 0; Got g = card(s, &n); if (g == NOTYET) { LONGLONG t = now(); if (!g_looks++) g_since = t; if (g_looks <= LOOKS || t - g_since < (LONGLONG)(g_freq * PATIENCE)) return true; g_did.lost++; } g_last = g == HERE ? n : 0; g_looks = 0; open(s) = 0; return false;
}
static unsigned wait(U8* s) { unsigned r; __asm__ volatile("call *_swlpad_sgWait" : "=a"(r), "+S"(s) :: "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return r; }
static void put(U8* s) { __asm__ volatile("call *_swlpad_sgAsk" : "+D"(s) :: "eax", "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
extern "C" { __attribute__((used, force_align_arg_pointer)) unsigned swlpad_sgWanted(U8* s) { // the sky wants to know how much of the sun is in view
    if (open(s) != 1) { whose(s); g_last = 0; g_looks = 0; return (g_users & LATE) ? 0 : wait(s); } LONGLONG a = now(); g_did.n++; unsigned r;
    if (g_users & LATE) { whose(s); if (look(s)) g_did.late++; r = g_last; } else { r = wait(s); if (now() - a >= (LONGLONG)(g_freq * PATIENCE)) g_did.gaveUp++; }
    LONGLONG t = now() - a; g_waited = g_waited + t; g_did.all += t; if (t > g_did.most) g_did.most = t; return r; }
__attribute__((used, force_align_arg_pointer)) void swlpad_sgPut(U8* s) { // and puts the next question
    if (open(s) == 1) { whose(s); if (look(s)) { g_did.open++; return; } } g_looks = 0; put(s); } }
__attribute__((naked)) static void onWant() { __asm__(PATCH_IN "pushl %esi; call _swlpad_sgWanted; addl $4,%esp; " PATCH_OUT "ret"); } // the sky in esi, the answer in eax
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "pushl %edi; call _swlpad_sgPut; addl $4,%esp; " PATCH_OUT "ret"); } // in edi
static bool find() {
    using namespace patch; static bool looked, found; if (looked) return found; looked = true; HMODULE m = client(); if (!m) return false; LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_freq = f.QuadPart;
    U8 *p = only(m, "0F 29 83 E0 0A 00 00 E8 ?? ?? ?? ?? 8B D0 A1"), *q = only(m, "85 FF 74 0E 80 3D ?? ?? ?? ?? 00 75 05 E8 ?? ?? ?? ?? E8"), *w = p ? target(p + 7) : 0, *a = q ? target(q + 13) : 0;
    if (!w || !a || !same(w, "55 8B EC 83 EC 18 83 BE F8 0A 00 00 01") || !same(w + 0x27, "8B 86 F4 0A 00 00 8B 0D ?? ?? ?? ?? 8B 40 08 8B 11 6A") || !same(w + 0x42, "8B 4A 74 FF D1 83 F8 01 75") || !same(w + 0xB4, "8B 45 F0 5F 5B 8B E5 5D C3") || !inside(*(void**)(w + 0x2F))) return false;
    if (!same(a, "55 8B EC 83 E4 F0 83 EC 28 53 33 DB 56 39 9F F8 0A 00 00") || !same(a + 0x2E, "8B 8F F4 0A 00 00 3B CB") || !same(a + 0xE8, "C7 87 F8 0A 00 00 01 00 00 00")) return false;
    g_want = {p + 7, (void*)onWant, w}; g_ask = {q + 13, (void*)onAsk, a}; swlpad_sgWait = w; swlpad_sgAsk = a; g_context = *(void****)(w + 0x2F); return found = true;
}
static bool use(LONG who, bool on) { // on the addon's own thread. The first call leads through here as long as one of the two wants it
    using namespace patch; if (on) { if (!find()) return false; if (g_users & who) return true; bool ok = g_users || lead(g_want); if (ok) { InterlockedOr(&g_users, who); if (who != LATE || lead(g_ask)) return true; } else undo(g_want); }
    bool ok = who != LATE || !g_ask.at || undo(g_ask); InterlockedAnd(&g_users, ~who); if (!g_users && g_want.at) ok = undo(g_want) && ok; return quiet() && ok && !on; // a question still open is one the client may wait for
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, ok ? "changes how it looks" : NOT_FOUND); return ok; }
static bool set(bool on) { return use(LATE, on); }
static int tell(char* o, int size) { // since the last time
    Did n = g_did; g_did = {}; double f = 1e3 / g_freq, each = n.n ? n.all * f / n.n : 0, most = n.most * f; if (!n.n) return snprintf(o, size, "the sun was not to be seen, so nothing was asked");
    if (g_users & LATE) return snprintf(o, size, "%u times wanted to know how much of the sun is in view; %u times the answer was not there yet and the last one stood, %u questions not put as one was open, %u given up without an answer; %.3f ms on average, the longest %.2f ms", n.n, n.late, n.open, n.lost, each, most);
    return snprintf(o, size, "waited %u times to know how much of the sun is in view, %.3f ms on average, the longest %.1f ms, %u times given up after a quarter of a second", n.n, each, most, n.gaveUp);
}
} }
