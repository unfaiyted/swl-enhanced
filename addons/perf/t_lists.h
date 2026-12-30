// lists: two things the client does with its lists as if they were short, or as if they were long (docs/client/lists.md, 1 and 2, and docs/client/second-reading.md, A1 and A2).
// Putting the things to draw in order: a key of 64 bits for each, then a sort that goes through its 256 counters eight times, whether there are 3 things or 3,000. Most lists are short.
//  - up to 32 things are put in order by hand here, a longer list by the client. Equal keys stay in the order they had, as with the client's sort: that decides what is drawn over what.
//  - the table for the result is made longer byte by byte, with four questions at each. Here in one go if there is room; if not, the client does it.
// Finding a model that goes: each is entered in three lists of all models, and when it goes each is searched for it from the front, one entry at a time. It mostly stands behind some ten thousand others.
//  - here the search looks at eight at a time, also from the front. That finds the same place whatever is in the list, also if something should be in it twice.
//  - the gap in the first two lists is closed in one go. What is in the lists afterwards, and in which order, is as with the client to the last entry.
// The log says how often, and what the worst frame would have cost the client: the steps it would have made times what one takes, which is measured now and then with the client's own search. A change of zone, when thousands go at once, is where it should show.
// Nothing of ours is needed to find or to sort anything: the counters are only for the log.
#pragma once
#include <emmintrin.h>
#include <x86intrin.h>
extern "C" { void *swlpad_listsSort, *swlpad_listsMore; __attribute__((used)) void *swlpad_searchEnter[2], *swlpad_searchNone, *swlpad_searchPairsDone, *swlpad_searchWas; } // enter: what the client calls to take the lock leads through these two
namespace tweak { namespace order { // the first half
using patch::U8; struct List { char** at; int first, n, from, to; }; // the things lie one behind the other in **at, from `first` on, and each begins with its own length
struct Entry { unsigned lo, hi; void* what; }; static_assert(sizeof(Entry) == 12, "as the client has it"); static inline unsigned long long key(const Entry& e) { return (unsigned long long)e.hi << 32 | e.lo; }
enum { SHORT = 32 }; static patch::Call g_call[2]; static U8 *g_take, *g_give; static U8 **g_data; static volatile unsigned *g_len, *g_room; static volatile LONG g_n[4], g_then[4]; // lists and things sorted here, longer lists, bytes. g_take, where the working area is taken: for t_cold.h; g_give, where it is given back and the table is finished: for t_groups.h
static void sort(Entry* a, int n) { for (int i = 1; i < n; i++) { Entry x = a[i]; auto k = key(x); int j = i; for (; j && key(a[j - 1]) > k; j--) a[j] = a[j - 1]; if (j != i) a[j] = x; } }
extern "C" {
__attribute__((used, force_align_arg_pointer)) bool swlpad_listsSorting(Entry* a, int n) { if (n < 0 || n > SHORT) { g_n[2] = g_n[2] + 1; return false; } sort(a, n); g_n[0] = g_n[0] + 1; g_n[1] = g_n[1] + n; return true; }
__attribute__((used, force_align_arg_pointer)) bool swlpad_listsGrowing(unsigned len, const U8* with) { unsigned had = *g_len; if (len <= had || len > *g_room || !*g_data) return false; memset(*g_data + had, *with, len - had); *g_len = len; g_n[3] = g_n[3] + (len - had); return true; }
}
__attribute__((naked)) static void onSort() { __asm__(PATCH_IN "pushl %ecx; pushl %eax; pushl %eax; pushl 16(%esp); call _swlpad_listsSorting; addl $8,%esp; testb %al,%al; popl %eax; popl %ecx; je 1f; " PATCH_OUT "ret; 1: " PATCH_OUT "jmp *_swlpad_listsSort"); } // how many in eax, room for as many in ecx, the list on the stack, which the client takes off
__attribute__((naked)) static void onMore() { __asm__(PATCH_IN "pushl %eax; pushl 8(%esp); pushl %eax; call _swlpad_listsGrowing; addl $8,%esp; testb %al,%al; popl %eax; je 1f; movb $1,%al; " PATCH_OUT "ret $4; 1: " PATCH_OUT "jmp *_swlpad_listsMore"); } // the new length in eax, on the stack where the byte is
static bool find() {
    using namespace patch; static bool looked, ok; if (looked) return ok; looked = true; HMODULE m = client();
    U8* p = only(m, "8B 43 08 8D 04 C0 03 C0 03 C0 3D F0 FF 1F 00 7F 0C E8 ?? ?? ?? ?? 8B F0 89 75 F4 EB 25"); // 36 bytes for each thing
    if (!p || !inside(p - 0x50, 0x309) || !same(p - 0x50, "55 8B EC A1") || !same(p + 0x52, "8B 03 8B 7B 04 03 38 83 7B 08 00") || !same(p + 0x72, "8B 17 8B 45 F0 8D 77 04 89 70 08 8B 4E 64") || !same(p + 0x8B, "8B 11 8B 42 18 56 FF D0") || !same(p + 0x12F, "8B 43 08 8D 14 40 8D 0C 96 56 E8 ?? ?? ?? ?? 8B 43 08 83 C4 04") || !same(p + 0x159, "8B 45 F4 E8") || !same(p + 0x204, "8D 4D FB 51 89 43 10 C6 45 FB 00 E8 ?? ?? ?? ?? 8B 5B 0C 03 1D") || !same(p + 0x2A8, "8B 45 F4 E8")) return false;
    U8 *take = target(p + 0x11), *sort_ = target(p + 0x139), *more = target(p + 0x20F), *give = target(p + 0x15C); if (!take || !sort_ || !more || !give || target(p + 0x2AB) != give) return false;
    if (!same(take, "55 8B EC 51 80 3D") || !same(give, "55 8B EC 83 EC 0C 56 8B F0 87 45 FC 85 F6") || !same(sort_, "55 8B EC 81 EC 08 04 00 00 53 56 8D 04 40 57 03 C0 33 FF 03 C0 8B F1") || !inside(sort_, 0x100) || !same(sort_ + 0x7F, "3D 00 01 00 00 72 EA") || !same(sort_ + 0x20, "68 00 04 00 00")) return false;
    if (!same(more, "55 8B EC 83 EC 08 53 56 57 8B F8 A1 ?? ?? ?? ?? 3B F8 0F 86 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 8D 34 01 8B D9 89 75 FC 3B 3D") || !same(more + 0x1CC, "B0 01 5F 5E 5B 8B E5 5D C2 04 00")) return false;
    g_len = *(unsigned**)(more + 12); g_data = *(U8***)(more + 26); g_room = *(unsigned**)(more + 40); if (!inside((void*)g_len) || !inside(g_data) || !inside((void*)g_room) || *(void**)(p + 0x219) != (void*)g_data) return false;
    swlpad_listsSort = sort_; swlpad_listsMore = more; g_take = p + 0x11; g_give = p + 0x2AB; g_call[0] = {p + 0x139, (void*)onSort, sort_}; g_call[1] = {p + 0x20F, (void*)onMore, more}; return ok = true;
}
} // order
namespace lists { // the second half, and the switch
using patch::U8; struct Pair { void* what; float at; }; struct Pairs { Pair *from, *to; }; enum { ALL, PAIRS, AWAY, KINDS, SAMPLE = 64 };
static patch::Call g_call[2]; static void*** g_enter[2]; static void** g_was[2]; // where the two calls of EnterCriticalSection keep the address of the pointer they go through
typedef void (WINAPI *Enter)(CRITICAL_SECTION*); static Enter* g_real; static CRITICAL_SECTION* g_lock; static volatile LONG* g_deep; static volatile DWORD* g_who; static void ***g_all; static unsigned* g_n; static Pairs* g_pairs[2];
// Counts, from any thread
static volatile LONG g_count[KINDS], g_longest[KINDS], g_models; static volatile LONG g_frame, g_steps[KINDS], g_ours, g_went; // of this frame: steps the client would make, ticks we took, how many went
static struct Worst { LONG steps[KINDS], ours, went; double ticks; } g_worst, g_ever; static volatile LONG g_busy; static volatile unsigned long long g_sumTicks, g_sumSteps; static unsigned long long g_tsc; static LONGLONG g_clock;
static double each() { unsigned long long s = g_sumSteps; return s ? (double)g_sumTicks / s : .75; } // ticks for a step of the client in the third list. In the others a step is a little cheaper: SHARE, from the tests
static const double SHARE[KINDS] = {.93, .6, 1};
static void close() { // the frame is over: is it the worst so far? Whoever comes first in the next one does this
    LONG f = frame::g_count; if (f == g_frame || InterlockedExchange(&g_busy, 1)) return; if (f != g_frame) { Worst w; double t = 0; for (int i = 0; i < KINDS; i++) t += SHARE[i] * (w.steps[i] = InterlockedExchange(&g_steps[i], 0)); w.ours = InterlockedExchange(&g_ours, 0); w.went = InterlockedExchange(&g_went, 0); w.ticks = t * each(); if (w.ticks > g_worst.ticks) g_worst = w; g_frame = f; } InterlockedExchange(&g_busy, 0);
}
static void count(int kind, unsigned steps, unsigned n, unsigned long long from) { InterlockedIncrement(&g_count[kind]); if ((LONG)n > g_longest[kind]) g_longest[kind] = n; InterlockedExchangeAdd(&g_steps[kind], steps); InterlockedExchangeAdd(&g_ours, (LONG)(__rdtsc() - from)); }
static void** clients(void** a, void** z, void* what) { void* out = 0; __asm__ volatile("pushl %1; pushl %0; call *%4; addl $8,%%esp" : "+a"(a), "+c"(z) : "D"(&what), "S"(&out), "d"(swlpad_searchWas) : "memory", "cc"); return (void**)out; } // the client's own search
static void sample(void** a, void** z, void* what) { static volatile LONG turn; if (z - a < 500 || InterlockedIncrement(&turn) % SAMPLE) return; auto t = __rdtsc(); void** p = clients(a, z, what); t = __rdtsc() - t; if (t > 10000000 || p - a < 500) return; g_sumTicks = g_sumTicks + t; g_sumSteps = g_sumSteps + (p - a); }
static void** front(void** p, void** z, void* what) { // the first with this value, or z
    const __m128i w = _mm_set1_epi32((int)what); for (; z - p >= 8; p += 8) { __m128i a = _mm_cmpeq_epi32(_mm_loadu_si128((__m128i*)p), w), b = _mm_cmpeq_epi32(_mm_loadu_si128((__m128i*)(p + 4)), w); if (int m = _mm_movemask_ps(_mm_castsi128_ps(a)) | _mm_movemask_ps(_mm_castsi128_ps(b)) << 4) return p + __builtin_ctz(m); }
    while (p < z && *p != what) p++; return p;
}
static Pair* front(Pair* p, Pair* z, void* what) {
    const __m128i w = _mm_set1_epi32((int)what); auto four = [&](Pair* q) { return _mm_movemask_ps(_mm_castsi128_ps(_mm_cmpeq_epi32(_mm_castps_si128(_mm_shuffle_ps(_mm_loadu_ps((float*)q), _mm_loadu_ps((float*)(q + 2)), 0x88)), w))); };
    for (; z - p >= 8; p += 8) if (int m = four(p) | four(p + 4) << 4) return p + __builtin_ctz(m); while (p < z && p->what != what) p++; return p;
}
static void lock() { (*g_real)(g_lock); if ((*g_deep = *g_deep + 1) == 1) *g_who = GetCurrentThreadId(); } // as the client does it
extern "C" {
__attribute__((used, force_align_arg_pointer)) bool swlpad_searchAll(void* what) { // true: found and taken out
    lock(); auto t = __rdtsc(); close(); void** a = *g_all; unsigned n = *g_n; void **z = a + n, **p = front(a, z, what); bool there = p != z; /* a step of closing the gap costs the client no less than one of searching */ if (there) { memmove(p, p + 1, (char*)z - (char*)(p + 1)); *g_n = n - 1; } InterlockedIncrement(&g_went); InterlockedIncrement(&g_models); count(ALL, n, n, t); return there;
}
__attribute__((used, force_align_arg_pointer)) void swlpad_searchPairs(void* what) {
    lock(); auto t = __rdtsc(); close(); unsigned n = 0; for (Pairs* l : g_pairs) { int k = (int)(l->to - l->from); if (k <= 0) continue; Pair* p = front(l->from, l->to, what); n += k; if (p == l->to) continue; memmove(p, p + 1, (char*)l->to - (char*)(p + 1)); l->to--; } count(PAIRS, n, n, t);
}
__attribute__((used, force_align_arg_pointer)) void swlpad_searchAway(void** a, void** z, void** what, void*** out) { close(); if (a != z) sample(a, z, *what); auto t = __rdtsc(); void** p = a == z ? z : front(a, z, *what); *out = p; count(AWAY, (unsigned)(p - a), (unsigned)(z - a), t); }
}
// Both stand in for the call that takes the lock and go on behind the search, so its return address goes too. What the client has in the registers there it reads anew
__attribute__((naked)) static void onAll() { __asm__(PATCH_IN "addl $8,%esp; pushl 8(%ebp); call _swlpad_searchAll; addl $4,%esp; " PATCH_OUT "jmp *_swlpad_searchNone"); } // the gap is closed already
__attribute__((naked)) static void onPairs() { __asm__(PATCH_IN "addl $8,%esp; pushl %ebx; call _swlpad_searchPairs; addl $4,%esp; " PATCH_OUT "jmp *_swlpad_searchPairsDone"); }
__attribute__((naked)) static void onAway() { __asm__(PATCH_IN PATCH_SAVE "pushl %esi; pushl %edi; pushl 176(%esp); pushl 176(%esp); call _swlpad_searchAway; addl $16,%esp; " PATCH_LOAD PATCH_OUT "movl %esi,%eax; ret"); } // 160 bytes were saved, then the way back, the first and the end
static bool point(void*** at, void** to) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((volatile LONG*)at, (LONG)to); VirtualProtect(at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 4); return *at == to; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "8B 1D ?? ?? ?? ?? 33 F6 85 DB 74 4C A1 ?? ?? ?? ?? 8D 3C B0 85 FF 75 16 6A 01 6A 18"); if (p) p -= 0x32; // the first list
        U8* q = only(m, "33 F6 C7 45 F4 ?? ?? ?? ?? C7 45 F8 ?? ?? ?? ?? 89 75 FC 8B 44 B5 F4 8B 50 04 8B 38 8B C2 2B C7 C1 F8 03 33 C9 85 C0 7E 44"); if (q) q -= 0x32; // the pairs
        U8* r = only(m, "8B 4E 18 8B 46 14 8D 5E 10 8D 04 88 8B 4E 14 51 8B D4 89 02 51 8B C4 8D 7D 08 8D 75 FC 89 08 E8"); U8* s = r ? target(r + 0x1F) : 0; // the look at distances
        ok = p && q && s && inside(p, 0xD8) && inside(q, 0x18B) && inside(r, 0xE9) && target(r + 0x93) == s && same(r + 0x71, "8B 55 F8 8B 4A 28 8B 42 24 8D 5A 20") && same(r + 0x24, "8B 43 04 8B 4B 08 8B 75 FC")
            && same(s, "55 8B EC 8B 45 08 3B 45 0C 74 33 EB 03 8D 49 00 85 C0 75 19") && same(s + 0x2D, "8B 08 3B 0F 74 0B 83 C0 04 89 45 08 3B 45 0C 75 D2 89 06 8B C6 5D C3");
        const char* begin = "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 40 A3 ?? ?? ?? ?? 83 F8 01 75 0B FF 15 ?? ?? ?? ?? A3";
        ok = ok && same(p, "55 8B EC 83 E4 F8 83 EC 0C 53 56 57 68") && same(p + 0xC, begin) && same(p + 0x60, "8B 4D 08 39 0F 74 07 46 3B F3 72 D2 EB 1C 8B 15") && same(p + 0x8A, "8B 75 08 85 F6 74 23 8B 0E E8") && same(q, "55 8B EC 83 EC 10 53 8B 5D 08 56 57 68") && same(q + 0xC, begin)
            && same(q + 0x5B, "8B F7 8D 49 00 3B 1E 74 0D 41 83 C6 08 3B C8 7C F4 8B 75 FC EB 2E 8D 44 CF 08 3B C2 74 1B") && same(q + 0x94, "8B 75 FC 8B 44 B5 F4 83 40 04 F8 46 89 75 FC 83 FE 02 7C 9D A1 ?? ?? ?? ?? 33 FF 85 C0");
        if (ok) { U8* shut = target(p + 0x85); auto w = [](U8* at) { return *(U8**)at; }; ok = shut && same(shut, "55 8B EC 51 8B 0D ?? ?? ?? ?? A1 ?? ?? ?? ?? 53 56 8B 75 0C 8D 1C 81") && inside(shut, 0x127) && same(shut + 0x10F, "FF 0D ?? ?? ?? ?? 8B 75 0C") && w(shut + 6) == w(p + 0x3F) && w(shut + 11) == w(p + 0x34) && w(shut + 0x111) == w(p + 0x34);
            for (int o : {0xD, 0x13, 0x18, 0x1E, 0x2E}) ok = ok && w(p + o) == w(q + o) && inside(w(p + o)); ok = ok && w(p + 0x18) == w(p + 0x1E) && inside(w(p + 0x34)) && inside(w(p + 0x3F)) && inside(w(q + 0x37)) && inside(w(q + 0x3E));
            if (ok) { g_lock = (CRITICAL_SECTION*)w(p + 0xD); g_enter[0] = (void***)(p + 0x13); g_enter[1] = (void***)(q + 0x13); g_was[0] = *g_enter[0]; g_was[1] = *g_enter[1]; g_real = (Enter*)g_was[0]; g_deep = (volatile LONG*)w(p + 0x18); g_who = (volatile DWORD*)w(p + 0x2E); g_n = (unsigned*)w(p + 0x34); g_all = (void***)w(p + 0x3F); g_pairs[0] = (Pairs*)w(q + 0x37); g_pairs[1] = (Pairs*)w(q + 0x3E);
                swlpad_searchEnter[0] = (void*)onAll; swlpad_searchEnter[1] = (void*)onPairs; swlpad_searchNone = p + 0x8A; swlpad_searchPairsDone = q + 0xA8; swlpad_searchWas = s; g_call[0] = {r + 0x1F, (void*)onAway, s}; g_call[1] = {r + 0x93, (void*)onAway, s}; } } ok = ok && order::find() && frame::find(); }
    snprintf(why, size, "%s", ok ? "the sort and the three searches were found" : NOT_FOUND); return ok;
}
static bool set(bool on) {
    bool ok = true; if (on) { for (auto& v : g_count) v = 0; for (auto& v : g_longest) v = 0; for (auto& v : g_steps) v = 0; for (int i = 0; i < 4; i++) order::g_n[i] = order::g_then[i] = 0; g_models = g_ours = g_went = 0; g_sumTicks = g_sumSteps = 0; g_worst = g_ever = {}; g_frame = frame::g_count; LARGE_INTEGER c; QueryPerformanceCounter(&c); g_clock = c.QuadPart; g_tsc = __rdtsc(); if (!frame::hold()) return false;
        for (int i = 0; i < 2; i++) ok = ok && point(g_enter[i], &swlpad_searchEnter[i]); for (auto& c : g_call) ok = ok && patch::lead(c); for (auto& c : order::g_call) ok = ok && patch::lead(c); if (ok) return true; }
    for (int i = 0; i < 2; i++) if (*g_enter[i] != g_was[i] && !point(g_enter[i], g_was[i])) { ok = false; patch::g_led = true; } for (auto& c : g_call) ok = patch::undo(c) && ok; for (auto& c : order::g_call) ok = patch::undo(c) && ok; ok = patch::quiet() && ok; return frame::drop() && ok && !on;
}
static int tell(char* o, int size) { // since the last time, and the worst frame since it was switched on
    close(); static LONG then; LONG m = g_models, went = m < then ? m : m - then; then = m; LARGE_INTEGER c, f; QueryPerformanceCounter(&c); QueryPerformanceFrequency(&f); double ms = (double)(c.QuadPart - g_clock) * 1e3 / f.QuadPart, per = ms > 10 ? (double)(__rdtsc() - g_tsc) / ms : 2e6; Worst w = g_worst; g_worst = {}; if (w.ticks > g_ever.ticks) g_ever = w; Worst& e = g_ever;
    static LONG frames; LONG now = frame::g_count, k = now - frames; frames = now; if (k < 1) k = 1; double v[4]; for (int i = 0; i < 4; i++) { LONG x = order::g_n[i]; v[i] = (double)(unsigned)(x - order::g_then[i]) / k; order::g_then[i] = x; }
    return snprintf(o, size, "a frame: %.0f short lists with %.0f things put in order, %.1f longer ones by the client, tables %.0f bytes longer in one go. %ld models went, %u in the list now, the longest lists %ld, %ld and %ld; worst frame: %ld went, %.2f ms if the client searched, %.2f ms as it is; worst since switched on: %ld, %.2f and %.2f ms",
        v[0], v[1], v[2], v[3], went, *g_n, g_longest[ALL], g_longest[PAIRS], g_longest[AWAY], w.went, w.ticks / per, w.ours / per, e.went, e.ticks / per, e.ours / per);
}
} }
