// cold: only counts, and changes nothing. Before the client draws a list it goes from part to part, all over the memory, to work out a key for each. Asking for the parts beforehand would help if they come from the main memory by then, and would cost a little if they are still in the processor's own (docs/client/lists.md, 3; second-reading.md, B3). Nobody has seen which it is.
// One list in eight: one of its things is picked, and the first read at one of five places of its part is timed, then a second at the same place, to take off what the timing itself takes. The client reads there itself in a moment, so nothing is asked of a part that it would not ask. That one part is then in the processor's memory already, which is all that changes.
#pragma once
#include <x86intrin.h>
extern "C" { void* swlpad_coldWas; }
namespace tweak { namespace cold {
using patch::U8; using order::List; enum { EACH = 8, PLACES = 5, FAR_ = 60 }; static const int g_place[PLACES] = {0xC8, 0x180, 0x1C0, 0x2B4, 0x734}; // FAR_: ns above a second read. What comes from the processor's own memory takes less, even from the largest
static patch::Call g_call; static void* g_known; // the function that works out a key from the numbers of a part. Another kind of thing may have something else where the part is
static unsigned g_turn, g_things, g_from; static struct { unsigned n, far_; unsigned long long ticks; } g_at[PLACES]; static volatile unsigned g_farFrom = 120; static LONG g_frames; static unsigned long long g_tsc; static LONGLONG g_clock; // written by the client's drawing thread only
static unsigned long long timed(const volatile char* p) { _mm_lfence(); auto a = __rdtsc(); _mm_lfence(); (void)*p; _mm_lfence(); return __rdtsc() - a; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_coldLook(const List* l) {
    if (l->n <= 0 || !l->at) return; g_things += l->n; if (++g_turn % EACH) return; unsigned r = g_turn / EACH; char* e = *l->at + l->first; for (int k = r * 2654435761u % (unsigned)l->n; k--;) e += *(int*)e;
    void** what = *(void***)(e + 0x68); if (!what || (*(void***)what)[6] != g_known || e[0x64]) return; const char* p = *(char**)(e + 0x88); if (!p) return; int i = r % PLACES; // the same questions as the client's: then it reads the part itself
    auto t = timed(p + g_place[i]), again = timed(p + g_place[i]); if (t > 100000) return; /* the thread was put aside */ t = t > again ? t - again : 0; g_at[i].n++; g_at[i].ticks += t; g_at[i].far_ += t > g_farFrom;
}
__attribute__((naked)) static void onList() { __asm__(PATCH_IN "pushl %eax; pushl %ebx; call _swlpad_coldLook; addl $4,%esp; popl %eax; " PATCH_OUT "jmp *_swlpad_coldWas"); } // where the client takes a working area for the keys: its size in eax, the list in ebx
static bool can(char* why, int size) {
    static bool looked, ok; if (!looked) { looked = true; ok = order::find() && frame::find(); U8* k = ok ? patch::only(client(), "55 8B EC 83 E4 F8 8B 45 08 83 EC 0C 80 78 60 00 53 8B 98 84 00 00 00 56 57 74 2F 8D 8B E0 00 00 00 8D 51 14") : 0; ok = k && patch::inside(k, 0x70) && patch::same(k + 0x4A, "80 BB 34 07 00 00 00 75 07 8B CB E8"); if (ok) { g_known = k; swlpad_coldWas = patch::target(order::g_take); g_call = {order::g_take, (void*)onList, swlpad_coldWas}; } }
    snprintf(why, size, "%s", ok ? "the place where lists are put in order was found" : NOT_FOUND); return ok;
}
static bool set(bool on) {
    if (on) { memset(g_at, 0, sizeof g_at); g_from = g_things; LARGE_INTEGER c; QueryPerformanceCounter(&c); g_clock = c.QuadPart; g_tsc = __rdtsc(); if (!frame::hold()) return false; g_frames = frame::g_count; if (patch::lead(g_call)) return true; set(false); return false; }
    bool ok = patch::undo(g_call); ok = patch::quiet() && ok; return frame::drop() && ok;
}
static int tell(char* o, int size) { // since it was switched on
    LARGE_INTEGER c, f; QueryPerformanceCounter(&c); QueryPerformanceFrequency(&f); double ns = (double)(c.QuadPart - g_clock) * 1e9 / f.QuadPart, per = ns > 1e7 ? (double)(__rdtsc() - g_tsc) / ns : 2; g_farFrom = (unsigned)(FAR_ * per); LONG frames = frame::g_count - g_frames; double things = frames > 0 ? (double)(g_things - g_from) / frames : 0, all = 0; int k = 0;
    auto add = [&](const char* t, auto... v) { if (k < size) k += snprintf(o + k, size - k, t, v...); }; add("%s", "first read of a part, on average and from the main memory:"); for (int i = 0; i < PLACES; i++) { auto& p = g_at[i]; double w = p.n ? p.ticks / per / p.n : 0; all += w; add(" +%X %.0f ns, %.0f%% of %u;", g_place[i], w, p.n ? p.far_ * 100. / p.n : 0, p.n); }
    add(" %.0f things a frame, so at most %.3f ms a frame", things, things * all / 1e6); return k;
}
} }
