// The check value of a render state, worked out faster. The client keeps it in the state and takes two draws for alike if it is equal, so it must be the very same value, bit for bit; test/perf_test.cpp and test/findperf.cpp compare.
// The method (FNV-1) goes byte by byte and each step waits for the one before. But the client works out each of its six blocks for itself and only then joins them, so three can run side by side.
#pragma once
#include <stddef.h>
#include <string.h>
namespace state {
typedef unsigned U;
#if defined(__i386__)
#define STATE_PLAIN , target("general-regs-only") // the client's own touches no other registers either, and its callers may count on that
#else
#define STATE_PLAIN
#endif
 enum : U { START = 0x811C9DC5, TIMES = 0x1000193 };
static inline __attribute__((always_inline STATE_PLAIN)) U word(U h, U v) { h = h * TIMES ^ (v & 255); h = h * TIMES ^ (v >> 8 & 255); h = h * TIMES ^ (v >> 16 & 255); return h * TIMES ^ v >> 24; }
static inline __attribute__((always_inline STATE_PLAIN)) U run(U h, const unsigned char* p, const unsigned char* e) { for (; p != e; p++) h = h * TIMES ^ *p; return h; }
static inline __attribute__((always_inline STATE_PLAIN)) void three(U& a, U& b, U& c, const unsigned char* s, int pa, int pb, int pc, int n) { U x = a, y = b, z = c; const unsigned char *p = s + pa, *e = p + n; pb -= pa; pc -= pa; do { x = x * TIMES ^ p[0]; y = y * TIMES ^ p[pb]; z = z * TIMES ^ p[pc]; } while (++p != e); a = x; b = y; c = z; }
static inline __attribute__((always_inline STATE_PLAIN)) U join(const unsigned char* s, U h) { // h: the value so far. All six blocks, side by side
    U a = START, b = START, c = START, d = START, e = START, f = START; // blocks at 5C and B0 (54 bytes), 104 and 13C (38), 174 and 19C (28)
    three(a, b, e, s, 0x5C, 0xB0, 0x174, 0x28); three(a, b, c, s, 0x84, 0xD8, 0x104, 0x2C); three(c, d, f, s, 0x130, 0x13C, 0x19C, 0xC); { U x = d, y = f; for (int i = 0; i < 0x1C; i++) { x = x * TIMES ^ s[0x148 + i]; y = y * TIMES ^ s[0x1A8 + i]; } d = x; f = y; } d = run(d, s + 0x164, s + 0x174);
    h = word(h, a); h = word(h, b); h = word(h, c); h = word(h, d); h = word(h, e); return word(h, f);
}
static inline __attribute__((always_inline STATE_PLAIN)) U end(const unsigned char* s, U h) { if (s[0x1C7]) { U v; memcpy(&v, s + 0x58, 4); h = word(h, v); } return h; }
struct Slots { U first, bytes; const unsigned char* p; __attribute__((always_inline STATE_PLAIN)) inline Slots(const unsigned char* s) { U last, at, other; memcpy(&at, s + 0x1F0, 4); memcpy(&other, s + 0x1F4, 4); memcpy(&first, s + 0x1F8, 4); memcpy(&last, s + 0x1FC, 4); p = (const unsigned char*)(size_t)(other ? other : at + first * 16); bytes = (last - first) * 16; } };
// s: the state, after the client has put its slots in order.
static __attribute__((noinline STATE_PLAIN)) U value(const unsigned char* s) { Slots l(s); return end(s, join(s, word(word(START, l.first), run(START, l.p, l.p + l.bytes)))); }
// ---------- the same bytes as a moment ago? ----------
// Most draws share most of their state with others. What was worked out for the same bytes is kept, and every byte is compared before it is used. One thread only.
// Looking costs time too, so below a certain share of finds, measured for each use, it rests and tries again later: 2048 times looking, then 65536 times not. The six blocks have to find the most, as the other way works on three of them at once.
struct Judge { int asked, all, hit, rest, share; // all, hit: words asked for and found; share: the last result in %
    __attribute__((always_inline STATE_PLAIN)) inline bool resting() { if (!rest) return false; rest--; return true; }
    __attribute__((always_inline STATE_PLAIN)) inline void judge(int least) { if (++asked < 2048) return; share = hit / (all / 100 + 1); if (share < least) rest = 65536; asked = all = hit = 0; } };
enum { BLOCKS_LEAST = 75, LISTS_LEAST = 40, TABLES_LEAST = 45 };
static inline __attribute__((always_inline STATE_PLAIN)) bool alike(const U* a, const U* b, int words) { for (int i = 0; i < words; i++) if (a[i] != b[i]) return false; return true; }
static inline __attribute__((always_inline STATE_PLAIN)) U mix(const U* w, int words) { U x = 0, k = 0x9E3779B1; for (int i = 0; i < words; i++, k += 0x3C6EF372) x += (w[i] ^ w[i] >> 15) * k; return x ^ x >> 15; }
template <int WORDS, int N> struct Kept { // blocks of one size
    U key[N][WORDS], val[N]; bool has[N]; U last;
    __attribute__((noinline STATE_PLAIN)) U ask(const unsigned char* p, Judge& j) { const U* w = (const U*)p; U i = last; j.all += WORDS; j.hit += WORDS; if (has[i] && alike(key[i], w, WORDS)) return val[i]; i = mix(w, WORDS) % N; last = i; if (has[i] && alike(key[i], w, WORDS)) return val[i]; j.hit -= WORDS; for (int k = 0; k < WORDS; k++) key[i][k] = w[k]; has[i] = true; return val[i] = run(START, p, p + WORDS * 4); }
};
struct Lists { // of any length up to 1024 bytes
    enum { N = 128, WORDS = 256 }; struct { U words, val, w[WORDS]; } at[N]; Judge j;
    __attribute__((noinline STATE_PLAIN)) U ask(const unsigned char* p, U bytes) {
        U words = bytes / 4; if (!words || words > WORDS || j.resting()) return run(START, p, p + bytes); j.judge(LISTS_LEAST); j.all += words;
        const U* w = (const U*)p; auto& e = at[mix(w, words) % N]; if (e.words == words && alike(e.w, w, words)) { j.hit += words; return e.val; } e.words = words; for (U k = 0; k < words; k++) e.w[k] = w[k]; return e.val = run(START, p, p + bytes); }
};
struct Plain { const int bytes; __attribute__((always_inline STATE_PLAIN)) inline U ask(const unsigned char* p) { return run(START, p, p + bytes); } };
template <int WORDS> struct Alone { Kept<WORDS, 64> kept; Judge j; __attribute__((always_inline STATE_PLAIN)) inline U ask(const unsigned char* p) { if (j.resting()) return run(START, p, p + WORDS * 4); j.judge(TABLES_LEAST); return kept.ask(p, j); } };
struct Memory { Kept<21, 64> large[2]; Kept<14, 64> middle[2]; Kept<10, 64> small[2]; Judge blocks; Lists lists; Alone<21> blend; Alone<14> depth; Alone<10> raster; }; // the blocks of a state, and what the tables below are asked for
static __attribute__((noinline STATE_PLAIN)) U value(const unsigned char* s, Memory& m) { // as value() above
    Slots l(s); U h = word(word(START, l.first), m.lists.ask(l.p, l.bytes)); Judge& j = m.blocks; if (j.resting()) return end(s, join(s, h)); j.judge(BLOCKS_LEAST);
    h = word(h, m.large[0].ask(s + 0x5C, j)); h = word(h, m.large[1].ask(s + 0xB0, j)); h = word(h, m.middle[0].ask(s + 0x104, j)); h = word(h, m.middle[1].ask(s + 0x13C, j)); h = word(h, m.small[0].ask(s + 0x174, j)); return end(s, word(h, m.small[1].ask(s + 0x19C, j)));
}
// The client's tables of finished states: a list in order, cut into pieces by the same check value of the wanted bytes. Gives the entry with these bytes, or the end of the list.
struct Node { Node *next, *prev; U key[1]; }; struct Table { char a[4]; Node* end; char b[8]; Node* (*piece)[2]; char c[12]; U mask, most; };
template <class K> static inline __attribute__((always_inline STATE_PLAIN)) Node* entry(const Table* t, const U* key, int words, K& kept) {
    U i = kept.ask((const unsigned char*)key) & t->mask; if (t->most <= i) i += ~0u - (t->mask >> 1); Node **b = t->piece[i], *n = b[0]; if (n == t->end) return t->end; for (Node* stop = b[1]->next; n != stop; n = n->next) if (alike(n->key, key, words)) return n; return t->end;
}
}
