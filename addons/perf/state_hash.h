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
// s: the state, after the client has put its slots in order.
static __attribute__((noinline STATE_PLAIN)) U value(const unsigned char* s) {
    U first, last, at, other; memcpy(&at, s + 0x1F0, 4); memcpy(&other, s + 0x1F4, 4); memcpy(&first, s + 0x1F8, 4); memcpy(&last, s + 0x1FC, 4); const unsigned char* p = (const unsigned char*)(size_t)(other ? other : at + first * 16);
    U a = START, b = START, c = START, d = START, e = START, f = START; // blocks at 5C and B0 (54 bytes), 104 and 13C (38), 174 and 19C (28)
    three(a, b, e, s, 0x5C, 0xB0, 0x174, 0x28); three(a, b, c, s, 0x84, 0xD8, 0x104, 0x2C); three(c, d, f, s, 0x130, 0x13C, 0x19C, 0xC); { U x = d, y = f; for (int i = 0; i < 0x1C; i++) { x = x * TIMES ^ s[0x148 + i]; y = y * TIMES ^ s[0x1A8 + i]; } d = x; f = y; } d = run(d, s + 0x164, s + 0x174);
    U h = word(word(START, first), run(START, p, p + (last - first) * 16)); h = word(h, a); h = word(h, b); h = word(h, c); h = word(h, d); h = word(h, e); h = word(h, f); if (s[0x1C7]) { U v; memcpy(&v, s + 0x58, 4); h = word(h, v); } return h;
}
}
