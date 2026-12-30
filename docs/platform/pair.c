// What does it cost a thread when the other half of its core works? clang -O2 -fno-vectorize -fno-slp-vectorize -pthread -o pair pair.c; ./pair <processor> <the other half> <one of another core>
#define _GNU_SOURCE
#include <pthread.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <x86intrin.h>
enum { SMALL = 1 << 13, LARGE = 1 << 21 }; typedef struct { unsigned next; unsigned v[15]; } Line; static Line *g_a, *g_b; static volatile int g_kind, g_stop, g_on;
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static void pin(int c) { cpu_set_t s; CPU_ZERO(&s); CPU_SET(c, &s); if (sched_setaffinity(0, sizeof s, &s)) { perror("pin"); exit(1); } }
static Line* ring(int n) { Line* l = aligned_alloc(4096, sizeof(Line) * n); unsigned* p = malloc(4 * n); for (int i = 0; i < n; i++) p[i] = i; for (int i = n; i > 1; i--) { int k = rand() % i; unsigned t = p[i - 1]; p[i - 1] = p[k]; p[k] = t; } for (int i = 0; i < n; i++) l[p[i]].next = p[(i + 1) % n]; free(p); return l; }
static unsigned job(Line* l, unsigned* at, int n, int kind) { // 0: arithmetic. 1: small data, a little arithmetic. 2: like the client's drawing thread, waits for memory at nearly every step. 3: eight sums side by side, which fill a core: the worst case
    unsigned x = *at, s = 1; if (kind == 0) for (int i = 0; i < n; i++) { s = s * 1664525u + 1013904223u; s ^= s >> 7; } else if (kind == 3) { unsigned y[8] = {1, 2, 3, 4, 5, 6, 7, 8}; for (int i = 0; i < n; i++) { for (int k = 0; k < 8; k++) y[k] = (y[k] + i) ^ (y[k] >> 3); __asm__ volatile("" : "+m"(y)); } for (int k = 0; k < 8; k++) s += y[k]; } else { unsigned mask = kind == 1 ? SMALL - 1 : ~0u; for (int i = 0; i < n; i++) { x = l[x].next & mask; for (int k = 1; k < 8; k++) s = s * 31 + l[x].v[k]; } } *at = x; return s;
}
static void* other(void* c) { pin((int)(long)c); unsigned at = 0; static volatile unsigned sink; g_on = 1; while (!g_stop) if (g_kind < 0) { struct timespec t = {0, 1000000}; nanosleep(&t, 0); } else sink += job(g_b, &at, 2000, g_kind); return 0; }
int main(int c, char** v) {
    if (c < 4) return 1; int me = atoi(v[1]), where[2] = {atoi(v[2]), atoi(v[3])}; pin(me); g_a = ring(LARGE); g_b = ring(LARGE); static const char* name[] = {"arithmetic", "small data", "much memory", "wide"}; static volatile unsigned sink; int count[] = {400000, 200000, 20000, 200000};
    for (int kind = 0; kind < 4; kind++) for (int w = 0; w < 2; w++) { printf("%-12s, %s:", name[kind], w ? "another core " : "the other half"); double alone = 0; pthread_t t; g_stop = g_on = 0; g_kind = -1; pthread_create(&t, 0, other, (void*)(long)where[w]); while (!g_on) sched_yield();
        for (int k = -1; k < 4; k++) { g_kind = k; double m[41]; unsigned at = 1; for (int r = 0; r < 41; r++) { double a = now(); sink += job(g_a, &at, count[kind], kind); m[r] = now() - a; } for (int i = 1; i < 41; i++) for (int j = i; j && m[j] < m[j - 1]; j--) { double q = m[j]; m[j] = m[j - 1]; m[j - 1] = q; } double mid = m[10]; if (k < 0) alone = mid; else printf("  beside %s %+.0f%%", name[k], (mid / alone - 1) * 100); } g_stop = 1; pthread_join(t, 0); puts(""); } // the lower quarter: others run here, too
}
