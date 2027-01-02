// The moments in which the main thread stands for a file that is still being downloaded: kind, number, how long, and who called. Only for a recording (/perf record); it notes and changes nothing. docs/client/loading.md, "Who waits".
// Led through us: the one call of the client's wait (0x956CB4 > 0x958E50), where edi is the order and esi the downloader, and the calls that make a figure (the two constructors of VisualCATMesh_c), to see how long before the wait somebody was made. The client makes it while it takes the message with the person's description, so its age is at most a little less than that of the description.
// Not seen: the second way to wait (0x94B3F6), rounds of 50 ms for a file that somebody else ordered already. It cannot be told from a slow disk there.
// The threads of the game only fill two rings in memory. The thread of the recording reads them and writes downloads.csv.
#pragma once
#include "halts.h"
extern "C" { void *swlpad_awWas, *swlpad_awFigA, *swlpad_awFigB; volatile LONG swlpad_awIn; }
namespace awaited {
struct Wait { LONGLONG from, to; unsigned kind, number; halts::Way way; }; struct Figure { void* volatile at; LONGLONG t; LONG no; }; enum { MANY = 64, FIGURES = 1024 };
static Wait g_ring[MANY]; static volatile LONG g_head, g_made; static Figure g_figures[FIGURES]; static patch::Call g_wait, g_figs[16]; static int g_figCount; static DWORD g_low, g_high; // the client's own E..E+0x4F0, the function that orders a file
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static LONGLONG each() { static LONGLONG f; if (!f) { LARGE_INTEGER q; QueryPerformanceFrequency(&q); f = q.QuadPart; } return f; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_awBegin(LONGLONG* from) { *from = GetCurrentThreadId() == tweak::g_main ? now() : 0; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_awEnd(const LONGLONG* from, DWORD frame) { // frame: of 0x956610
    if (!*from) return; LONGLONG to = now(); if ((to - *from) * 1000 < each()) return; DWORD high, low; __asm__("movl %%fs:4,%0; movl %%fs:8,%1" : "=r"(high), "=r"(low));
    Wait& w = g_ring[g_head & (MANY - 1)]; w.from = *from; w.to = to; w.kind = w.number = 0; halts::climb(frame, low, high, [](unsigned a) { return *(const unsigned*)a; }, [](unsigned a) { return patch::inside((void*)a); }, &w.way);
    if (w.way.n > 1 && w.way.from[0] > g_low && w.way.from[0] < g_high) if (auto id = (const DWORD*)w.way.given[1][0]) w.number = id[4], w.kind = id[5] & 0x1FFFFF; // who called it was given the file's id; it is still at work with it
    InterlockedExchange(&g_head, g_head + 1); // only the main thread gets here
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_awFigure(void* f) { LONG n = InterlockedIncrement(&g_made); Figure& g = g_figures[n & (FIGURES - 1)]; g.at = 0; g.t = now(); g.no = n; InterlockedExchangePointer((void* volatile*)&g.at, f); }
__attribute__((naked)) static void onWait() { __asm__("lock; incl _swlpad_awIn; subl $8,%esp; " PATCH_SAVE "leal 160(%esp),%eax; pushl %eax; call _swlpad_awBegin; addl $4,%esp; " PATCH_LOAD "call *_swlpad_awWas; " PATCH_SAVE "leal 160(%esp),%eax; pushl %ebp; pushl %eax; call _swlpad_awEnd; addl $8,%esp; " PATCH_LOAD "leal 8(%esp),%esp; lock; decl _swlpad_awIn; ret"); } // a count of its own: a download can take seconds
#define AW_FIGURE PATCH_IN PATCH_SAVE "pushl 164(%esp); call _swlpad_awFigure; addl $4,%esp; " PATCH_LOAD PATCH_OUT
__attribute__((naked)) static void onFigA() { __asm__(AW_FIGURE "jmp *_swlpad_awFigA"); }
__attribute__((naked)) static void onFigB() { __asm__(AW_FIGURE "jmp *_swlpad_awFigB"); }
#undef AW_FIGURE
static const char ORDER[] = "55 8B EC 83 E4 F8 81 EC A4 00 00 00 A1 ?? ?? ?? ?? 53 8B 5D 0C 56 57 89 44 24 14 B0 11 8D 7C 24 10";
static bool unhook() { if (!g_wait.at) return true; patch::undo(g_wait); for (int i = 0; i < g_figCount; i++) patch::undo(g_figs[i]); g_wait.at = 0; g_figCount = 0; return patch::quiet(swlpad_awIn) && patch::quiet(); }
static bool hook() {
    using namespace patch; if (g_wait.at) return true; HMODULE m = tweak::client(); U8* e = only(m, ORDER); if (!e || !same(e + 0xD7, "8B 7D 08 8B 57 14 8B 4D 10 81 E2 FF FF 1F 00 81 FA 54 69 0F 00")) return false; // the id it was given: number at +0x10, kind at +0x14
    U8 *o = target(e + 0x228), *o2 = target(e + 0x3DF); if (!o || o != o2 || !same(o, "55 8B EC 83 E4 F8 81 EC AC 04 00 00") || !same(o + 0x69D, "8B 7C 24 0C 8B 75 08 E8 ?? ?? ?? ?? 5F 5E B0 01 5B 8B E5 5D C2 1C 00")) return false;
    U8* f = target(o + 0x6A4); if (!f || !same(f, "53 85 FF 74 68 8B 1D ?? ?? ?? ?? EB")) return false; g_low = (DWORD)(DWORD_PTR)e; g_high = g_low + 0x4F0;
    U8 *a = only(m, "55 8B EC 83 E4 F8 83 EC 14 53 8B 5D 08 56 57 50 51 8B F3 E8 ?? ?? ?? ?? 8A 55 14"), *b = only(m, "55 8B EC 83 E4 F8 83 EC 14 53 8B 5D 08 56 57 33 FF 57 57 8B F3 E8 ?? ?? ?? ?? C7 83 60 01 00 00"); int n = 0;
    if (void** v = vtable(m, ".?AVVisualCATMesh_c@@"); v && a && b && same(a + 0x2D, "C7 03") && same(b + 0x2A, "C7 03") && *(void***)(a + 0x2F) == v && *(void***)(b + 0x2C) == v) { // without them the waits are still counted, only not how old the figure was
        Text t[8]; int k = texts(m, t, 8); for (int i = 0; i < k && n <= 16; i++) for (U8 *p = t[i].at, *q = p + t[i].len - 5; p < q && (p = (U8*)memchr(p, 0xE8, q - p)); p++) { U8* to = p + 5 + *(int*)(p + 1); if (to != a && to != b) continue; if (n == 16) { n = 17; break; } g_figs[n++] = {p, to == a ? (void*)onFigA : (void*)onFigB, to}; } if (n > 16) n = 0; }
    memset((void*)g_figures, 0, sizeof g_figures); g_made = 0; /* those of an earlier recording may be gone */ swlpad_awWas = f; swlpad_awFigA = a; swlpad_awFigB = b; g_wait = {o + 0x6A4, (void*)onWait, f}; if (!lead(g_wait)) { g_wait.at = 0; return false; } for (g_figCount = 0; g_figCount < n; g_figCount++) if (!lead(g_figs[g_figCount])) break; return true;
}
// ---------- on the thread of the recording ----------
static bool take(LONG* had, Wait* w) { LONG h = g_head; if (h - *had > MANY / 2) *had = h - MANY / 2; if (*had == h) return false; *w = g_ring[*had & (MANY - 1)]; ++*had; return true; }
struct Whose { LONG no = 0; double age = -1; }; // the figure one of the callers was working on
static Whose whose(const Wait& w) { // from the newest back, as a place in memory is used again; each caller from the wait outwards
    LONG h = g_made; for (int i = 0; i < w.way.n; i++) for (LONG k = h; k > h - FIGURES && k > 0; k--) { const Figure& g = g_figures[k & (FIGURES - 1)]; DWORD at = (DWORD)(DWORD_PTR)g.at; if (!at || g.no != k || g.t > w.from) continue; for (DWORD p : w.way.given[i]) if (p >= at && p - at < halts::FIGURE) return {k, (w.from - g.t) * 1000. / each()}; } return {};
}
static int line(const Wait& w, double t, char* o, int size) { // of downloads.csv
    unsigned from[halts::DEEP]; for (int i = 0; i < w.way.n; i++) from[i] = w.way.from[i] - (DWORD)(DWORD_PTR)patch::g_base + 0x400000; bool known = g_low - (DWORD)(DWORD_PTR)patch::g_base == 0x54E9D0; /* else another client, whose places are elsewhere */ Whose f = whose(w);
    int n = snprintf(o, size, "%.0f,%.1f,%u,%u,%ld,%.0f,%s,", t, (w.to - w.from) * 1000. / each(), w.kind, w.number, f.no, f.age, known ? [&] { static char c[80]; snprintf(c, sizeof c, "%s", halts::whom(from, w.way.n)); for (char* p = c; *p; p++) if (*p == ',') *p = ';'; return (const char*)c; }() : "");
    for (int i = 0; i < w.way.n && n < size - 12; i++) n += snprintf(o + n, size - n, i ? " %X" : "%X", from[i]); return n + snprintf(o + n, size - n, "\r\n");
}
static const char TOP[] = "t_ms,ms,kind,number,figure,figure_age_ms,who,way\r\n";
}
