// keepblocks: the client says in every frame that the block of every ordinary part is out of date, without looking (0xDB9B60, 0xCE13BC), and builds it again when it puts a list in order. Nearly always the same comes out.
// Ours stands at that build, and at the two where the client draws. It asks nobody whether something was announced, but takes a check value of everything the build reads. Only if that is the same as before the build this block is from, the block stays, with a new running number, as if it had just been built.
// What the build reads was followed over every way through it (0xD0B540): the part at the places in g_reads, two flags of its parent, five numbers of the client's, the size of the picture that is drawn into, the surroundings for a mirror picture, the time. Built as before:
//  - kinds 1A, 1B and 16, and parts whose mesh is chosen by an object of their own;
//  - parts with a mirror picture, or that go by the time;
//  - parts with an impossible number of rows (the client sends what lies on its stack then), and the passes D, E, F, 29 and 2C, where the build asks for textures and more of the parent.
// If anybody else has built the block since, it has another number and is built again. With onceonly on, that one is asked first at the second build, as it is cheaper.
// blocks: builds everything as the client does and compares: would keepblocks have been right? It says also which fields change without a word, what check and build cost, and whether the second build of onceonly is really like the first.
#pragma once
#include <emmintrin.h>
#include <unordered_map>
#include "t_once.h"
extern "C" { void* swlpad_keepNoted[2]; }
namespace tweak { namespace keep {
using namespace once; struct Read { short at, bytes; }; static const Read g_reads[] = {{0x70, 0x50}, {0xE0, 0x10}, {0x100, 0x1C0}, {0x350, 0x10}, {0x64, 4}, {0xD4, 4}, {0xF0, 4}, {0x340, 4}, {0x408, 4}, {0x6A4, 12}, {0x7E0, 4}}; enum { WORDS = 160 }; // the first four in steps of 16
struct Key { unsigned long long a, b; bool operator==(const Key& o) const { return a == o.a && b == o.b; } };
struct Row { const U8* part; LONG number; int next[3]; Key key; }; enum { ROWS = 1 << 14 }; static Row g_rows[ROWS]; // which build the block is from, and what that read. Two parts in the same place take turns, that costs only builds
static bool g_keep, g_watch; static volatile LONG g_spared, g_built, g_exempt;
static Row& row(const U8* p) { return g_rows[((unsigned)(size_t)p >> 4) * 2654435761u >> 18]; }
static bool stray(const U8* p) { unsigned f = at<unsigned>(p, 0xE8), rows = f >> 7 & 7; return (f & 0x2000 && rows > 4) || ((f & 0x1800) == 0x1800 && !rows); } // a part has room for four rows that move its textures. With others the client sends what happens to lie on its stack, different each time (0xD0FACE, 0xD0FD73)
static bool plain(const U8* p) { // may this part be kept at all?
    int k = at<int>(p, 0xC8); LONG pass = *swlpad_oncePass; const U8* a = *g_known.around; if (k == 0x1A || k == 0x1B || k == 0x16 || at<void*>(p, 0x330) || !at<void*>(p, 0x730) || !a) return false;
    return !(pass >= 0xD && pass <= 0xF) && pass != 0x29 && pass != 0x2C && !(a[0x75] && at<int>(p, 0x340)) && !(at<int>(p, 0xE0) < 0 && *g_known.far_) && !stray(p); // bit 31 with that option: the build works out something from the time
}
static bool key(const U8* p, Key* o) { // false: cannot be told
    const U8* t = *g_known.target; const U8* s = t ? at<const U8*>(t, 8) : 0; const U8* pic = s ? at<const U8*>(s, 4) : *g_known.screen; if (!pic) return false; const U8* up = at<const U8*>(p, 0x10);
    __m128i a = _mm_set_epi32(0x9E3779B1, 0x85EBCA77, 0xC2B2AE3D, 0x27D4EB2F), b = _mm_set_epi32(0x165667B1, 0x3C6EF372, 0x78DDE6E4, 0x1F83D9AB), k = _mm_set_epi32(0x5BE0CD19, 0x510E527F, 0x9B05688C, 0x2545F491), step = _mm_set_epi32(0x61C88647, 0x4CF5AD43, 0x38B34AE5, 0x52DCE729);
    auto add = [&](__m128i d) { __m128i x = _mm_xor_si128(d, k); a = _mm_add_epi64(_mm_shuffle_epi32(a, 0x93), _mm_mul_epu32(x, _mm_shuffle_epi32(x, 0xB1))); b = _mm_add_epi32(_mm_xor_si128(_mm_slli_epi32(b, 5), _mm_srli_epi32(b, 27)), d); a = _mm_add_epi64(a, _mm_shuffle_epi32(d, 0x4E)); k = _mm_add_epi32(k, step); };
    for (int i = 0; i < 4; i++) for (int n = 0; n < g_reads[i].bytes; n += 16) add(_mm_loadu_si128((const __m128i*)(p + g_reads[i].at + n)));
    auto w = [&](int off) { return at<int>(p, off); }; auto& g = g_known; add(_mm_set_epi32(w(0x64), w(0xD4), w(0xF0), w(0x340))); add(_mm_set_epi32(p[0x408], w(0x6A4), w(0x6A8), w(0x6AC)));
    add(_mm_set_epi32(w(0x7E0), up ? (at<int>(up, 0x16C) & 0x2000110) != 0 : 2, at<int>(pic, 0x14), at<int>(pic, 0x18))); add(_mm_set_epi32(at<int>(g.bright, 0), g.tint[0] | g.tint[1] << 8 | (*g.far_ != 0) << 16 | (*g.around)[0x75] << 24, 0, 0));
    __m128i z = _mm_xor_si128(a, _mm_shuffle_epi32(b, 0x1B)); for (int i = 0; i < 2; i++) { z = _mm_add_epi64(_mm_shuffle_epi32(z, 0x39), _mm_mul_epu32(_mm_xor_si128(z, k), _mm_shuffle_epi32(z, 0xB1))); k = _mm_add_epi32(k, step); } _mm_storeu_si128((__m128i*)o, _mm_add_epi64(z, a)); return true;
}
static LONG number(const U8* p) { const U8* b = at<const U8*>(p, 0x730); return b ? at<LONG>(b, 0x58) : 0; }
static bool known(const U8* p, const Key& k) { const Row& r = row(p); return r.part == p && r.number == number(p) && r.key == k; }
// What the client works out from a finished block before it draws (0xDC24D0: places of the numbers, finished states of Direct3D) is worked out again, as after a build: the block is left just as the build would leave it, and no pointer of an earlier frame is trusted
static void fresh(U8* p) { U8* b = at<U8*>(p, 0x730); LONG n = *swlpad_onceNumber; at<LONG>(b, 0x58) = n; *swlpad_onceNumber = n + 1; for (int i = 0; i < 3; i++) at<int>(b, 0x30 + i * 4) = row(p).next[i]; at<int>(b, 0x3C) = at<int>(b, 0x40) = 0; p[0x734] = 1; }
static void remember(const U8* p, const Key& k) { const U8* b = at<const U8*>(p, 0x730); row(p) = {p, number(p), {at<int>(b, 0x30), at<int>(b, 0x34), at<int>(b, 0x38)}, k}; }
typedef void (__attribute__((fastcall)) *Build)(U8*); // the client's takes the part in ecx, and nothing else
static void watched(U8* p, bool can, const Key& k);
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_keepFirst(U8* p) {
    Key k; bool can = plain(p) && key(p, &k); if (g_watch) return watched(p, can, k); if (g_keep && can && known(p, k)) { fresh(p); g_spared = g_spared + 1; return; }
    ((Build)g_build)(p); g_built = g_built + 1; if (can) remember(p, k); else g_exempt = g_exempt + 1; // the check value is from before the build, as the build changes the part, too
}
__attribute__((naked)) static void onFirst() { __asm__(PATCH_IN PATCH_SAVE "pushl %ecx; call _swlpad_keepFirst; addl $4,%esp; " PATCH_LOAD PATCH_OUT "ret"); }
static void* g_look; // what blocks has at the second build
static bool aim() { patch::Call c = g_first; void* ours = (void*)onFirst; g_second = g_watch ? g_look : g_keep ? ours : 0; bool ok = put(c, g_keep || g_watch ? ours : c.was, &ours, 1); return once::aim() && ok; }
static Since g_since; static LONG g_told[3];
static bool set(bool on) {
    if (on) { if (!frame::hold()) return false; g_told[0] = g_spared; g_told[1] = g_built; g_told[2] = g_exempt; g_since.begin(); if (!g_watch) memset(g_rows, 0, sizeof g_rows); bool ok = lists(true); g_keep = true; if (ok && aim()) return true; set(false); return false; }
    g_keep = false; bool ok = aim(); if (!ok) patch::g_led = true; ok = lists(false) && ok; ok = patch::quiet() && ok; return frame::drop() && ok;
}
static int tell(char* o, int size) {
    LONG made, n = g_since.step(&made), d[3], now[3] = {g_spared, g_built, g_exempt}; for (int i = 0; i < 3; i++) { d[i] = now[i] - g_told[i]; g_told[i] = now[i]; } if (n < 1) return snprintf(o, size, "no frame yet"); if (g_watch) return snprintf(o, size, "nothing is kept while blocks is on");
    return snprintf(o, size, "kept %.0f blocks a frame, built %.0f (%.0f of them never kept); all builds %.0f", (double)d[0] / n, (double)d[1] / n, (double)d[2] / n, (double)made / n);
}
} // keep
namespace blocks {
using namespace keep;
struct Print { unsigned long long numbers, slots, states; bool operator==(const Print& o) const { return numbers == o.numbers && slots == o.slots && states == o.states; } };
struct Entry { Print print; Key noted; int words[WORDS]; bool fresh, told, unclear; }; static std::unordered_map<const U8*, Entry> g_parts; static unsigned g_quarter; // fresh: not listed since its last build
struct Counts { volatile LONG looked, exempt, kept, also, wrong, vain, untold, unclear, again, unlike, kinds[256], fields[WORDS]; volatile unsigned long long check, build, clocks; }; static Counts g_n;
static unsigned long long mix(unsigned long long h, const void* p, int bytes) { auto w = (const unsigned*)p; for (int i = 0; i + 4 <= bytes; i += 4) h = (h ^ w[i / 4]) * 1099511628211ull, h ^= h >> 32; return h; }
static Print print(const U8* part) { // everything the build puts into a block. Left out: its running number, and what is worked out from the rest later on
    Print r = {}; const U8* b = at<const U8*>(part, 0x730); if (!b) return r; b += 0x10; unsigned long long h = 14695981039346656037ull;
    r.numbers = mix(mix(mix(h, at<void*>(b, 0), at<int>(b, 4)), at<void*>(b, 0x10), at<int>(b, 0x14)), b + 0x44, 4); r.states = mix(mix(h, b + 0x58, 0x1C4 - 0x58), b + 0x3C, 8); r.states = (r.states ^ b[0x1C7]) * 1099511628211ull;
    h = mix(h, b + 0x204, 0x50); for (int i = 0; i < 16; i++) { h = mix(h, b + 0x254 + i * 16, 12); h = (h ^ b[0x254 + i * 16 + 12]) * 1099511628211ull; } r.slots = h; return r; // of the last word only one byte is set, the others are whatever lay there
}
static bool mine(const U8* p) { return ((unsigned)(size_t)p >> 4) * 2654435761u >> 30 == g_quarter; } // a quarter of all parts at a time: all of them would cost more than the client's own work on them
static int copy(const U8* p, int* w) { int n = 0; for (auto& r : g_reads) for (int i = 0; i < r.bytes; i += 4) w[n++] = at<int>(p, r.at + i); return n; }
static int place(int i) { for (auto& r : g_reads) { if (i < r.bytes / 4) return r.at + i * 4; i -= r.bytes / 4; } return 0; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_keepNote(const U8* p) { // the client is about to say, without looking, that the block is out of date
    if (!g_watch || !p || !mine(p)) return; unsigned long long t = __rdtsc(); auto i = g_parts.find(p); if (i != g_parts.end()) { auto& e = i->second; Key k; bool is = key(p, &k);
        if (e.fresh) { e.told = !p[0x734]; e.unclear = false; } else if (!is || !(k == e.noted)) e.unclear = true; /* listed again before it was built: the byte says nothing now, but if nothing has changed there was nothing to tell */ e.fresh = false; if (is) e.noted = k; } g_n.clocks = g_n.clocks + (__rdtsc() - t);
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_keepSecond(U8* p) {
    if (!mine(p)) return ((Build)g_build)(p); unsigned long long t = __rdtsc(); bool once = allowed(p) && !stray(p); Key k; bool can = plain(p) && key(p, &k), would = can && known(p, k); Print a = print(p); ((Build)g_build)(p); Print b = print(p); bool same = a == b;
    if (once) { g_n.again = g_n.again + 1; if (!same) g_n.unlike = g_n.unlike + 1; } if (would) { g_n.also = g_n.also + 1; if (!same) g_n.wrong = g_n.wrong + 1; } if (can) remember(p, k); auto e = g_parts.find(p); if (e != g_parts.end()) { e->second.print = b; copy(p, e->second.words); } g_n.clocks = g_n.clocks + (__rdtsc() - t);
}
} // blocks
static void keep::watched(U8* p, bool can, const Key&) { using namespace blocks;
    if (!mine(p)) { ((Build)g_build)(p); return; } unsigned long long t0 = __rdtsc(); g_n.looked = g_n.looked + 1; Key k = {}; unsigned long long c = __rdtsc(); can = plain(p) && key(p, &k); bool would = can && known(p, k); c = __rdtsc() - c;
    if (g_parts.size() > 4000) g_parts.clear(); auto f = g_parts.find(p); bool first = f == g_parts.end(); Entry& e = first ? g_parts[p] : f->second; if (first) e = {}; int w[WORDS] = {}, n = copy(p, w); Print was = print(p); bool same = !first && was == e.print;
    unsigned long long b = __rdtsc(); ((Build)g_build)(p); b = __rdtsc() - b; Print now = print(p); g_n.check = g_n.check + c; g_n.build = g_n.build + b;
    if (!can) g_n.exempt = g_n.exempt + 1; else if (would) { g_n.kept = g_n.kept + 1; if (!(was == now)) { g_n.wrong = g_n.wrong + 1; auto& x = g_n.kinds[at<unsigned>(p, 0xC8) & 255]; x = x + 1; } } else if (same && now == e.print) g_n.vain = g_n.vain + 1;
    if (can && !first && !(now == e.print) && !e.fresh && !e.told) { if (e.unclear) g_n.unclear = g_n.unclear + 1; else { g_n.untold = g_n.untold + 1; for (int i = 0; i < n; i++) if (w[i] != e.words[i]) g_n.fields[i] = g_n.fields[i] + 1; } } // changed, and nobody had said so
    memcpy(e.words, w, sizeof w); e.print = now; e.fresh = true; if (can) remember(p, k); g_n.clocks = g_n.clocks + (__rdtsc() - t0 - b);
}
namespace blocks {
__attribute__((naked)) static void onSecond() { __asm__(PATCH_IN PATCH_SAVE "pushl %ecx; call _swlpad_keepSecond; addl $4,%esp; " PATCH_LOAD PATCH_OUT "ret"); }
__attribute__((naked)) static void onPlain() { __asm__(PATCH_IN PATCH_SAVE "pushl %ebx; call _swlpad_keepNote; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_keepNoted"); } // the part in ebx
__attribute__((naked)) static void onBones() { __asm__(PATCH_IN PATCH_SAVE "pushl 208(%esp); call _swlpad_keepNote; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_keepNoted+4"); } // on the client's stack, 1C above the four words it has just pushed
static Since g_since;
static bool set(bool on) {
    static void* const ours[2] = {(void*)onPlain, (void*)onBones}; bool ok = true;
    if (on) { if (!frame::hold()) return false; for (int i = 0; i < 2; i++) swlpad_keepNoted[i] = g_noted[i].was; g_parts.clear(); memset(g_rows, 0, sizeof g_rows); memset((void*)&g_n, 0, sizeof g_n); g_quarter = (g_quarter + 1) & 3; g_since.begin(); ok = lists(true); g_watch = true; g_look = (void*)onSecond; ok = ok && keep::aim(); for (int i = 0; i < 2; i++) ok = ok && put(g_noted[i], ours[i], ours + i, 1); if (ok) return true; set(false); return false; }
    g_watch = false; ok = keep::aim(); for (int i = 0; i < 2; i++) ok = put(g_noted[i], g_noted[i].was, ours + i, 1) && ok; if (!ok) patch::g_led = true; ok = lists(false) && ok; ok = patch::quiet() && ok; return frame::drop() && ok;
}
static double perMs() { static LARGE_INTEGER f, a; static unsigned long long t; if (!f.QuadPart) { QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a); t = __rdtsc(); Sleep(20); } LARGE_INTEGER b; QueryPerformanceCounter(&b); return (double)(__rdtsc() - t) / ((b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart); }
static int tell(char* o, int size) { // since the last time. The reader has room for 300 letters: what matters comes first
    static Counts then; Counts n; memcpy((void*)&n, (const void*)&g_n, sizeof n); if (n.looked < then.looked) memset((void*)&then, 0, sizeof then); LONG made; int f = g_since.step(&made); if (f < 1) return snprintf(o, size, "no frame yet"); auto d = [&](volatile LONG Counts::*m) { return n.*m - then.*m; }; LONG looked = d(&Counts::looked); double us = perMs() / 1000 * (looked ? looked : 1);
    int at = snprintf(o, size, "of %ld: kept %ld and %ld, WRONG %ld, exempt %ld, in vain %ld; second %ld, unlike %ld; check %.2f us, build %.2f; all builds %.0f a frame, this costs %.2f ms; untold %ld, unclear %ld", looked, d(&Counts::kept), d(&Counts::also), d(&Counts::wrong), d(&Counts::exempt), d(&Counts::vain), d(&Counts::again), d(&Counts::unlike), (n.check - then.check) / us, (n.build - then.build) / us, (double)made / f, (n.clocks - then.clocks) / perMs() / f, d(&Counts::untold), d(&Counts::unclear));
    for (int i = 0; i < 256 && at < size; i++) if (LONG k = n.kinds[i] - then.kinds[i]) at += snprintf(o + at, size - at, ", kind %X %ld", i, k);
    bool used[WORDS] = {}; for (int r = 0; r < 6 && at < size; r++) { int best = -1; LONG most = 0; for (int i = 0; i < WORDS; i++) if (!used[i] && n.fields[i] - then.fields[i] > most) most = n.fields[i] - then.fields[i], best = i; if (best < 0) break; used[best] = true; at += snprintf(o + at, size - at, " +%X:%ld", place(best), most); } // the fields that changed most often
    memcpy((void*)&then, (const void*)&n, sizeof n); return at < size ? at : size - 1;
}
} }
