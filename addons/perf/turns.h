// What Linux says about a thread, read from the text of its files under /proc. Without Windows, so test/threads_test.cpp can check it.
#pragma once
#include <stdlib.h>
#include <string.h>
namespace turns {
// schedstat: "ran waited times", the first two in nanoseconds. waited: it had work and was ready, but another thread had the processor.
struct Sched { bool ok = false; double ran = 0, waited = 0; };
static inline Sched sched(const char* s) { Sched r; char *a, *b; r.ran = strtod(s, &a); r.waited = strtod(a, &b); r.ok = a != s && b != a; return r; }
// stat: "id (name) state ...". The name may hold anything, also brackets, so we count from the last one. ticks: processor time, in 1/100 s. state: R runs or is ready, S sleeps, D is held up inside Linux (disk, memory). minor, major: pages of memory it had to be given; for a major one Linux went to the disk
struct Stat { bool ok = false; unsigned long long ticks = 0, minor = 0, major = 0; int nice = 0; char state = 0; };
static inline Stat stat(const char* s) {
    Stat r; const char* p = strrchr(s, ')'); if (!p) return r; p++; unsigned long long u = 0, k = 0; int n = 2; // p stands before the third value
    while (*p) { while (*p == ' ') p++; if (!*p || *p == '\n') break; n++; if (n == 3) r.state = *p; if (n == 10) r.minor = strtoull(p, 0, 10); if (n == 12) r.major = strtoull(p, 0, 10); if (n == 14) u = strtoull(p, 0, 10); if (n == 15) k = strtoull(p, 0, 10); if (n == 19) { r.nice = atoi(p); r.ticks = u + k; r.ok = true; return r; } while (*p && *p != ' ' && *p != '\n') p++; } return r;
}
// limits: how far a program may raise itself, as Linux counts it: 20 and less is not at all, 40 is all the way. -1: not there. The hard limit counts, Wine helps itself to it.
static inline int raise(const char* s) { const char* p = strstr(s, "Max nice priority"); if (!p) return -1; p += 17; char* e; strtol(p, &e, 10); if (e == p) return strstr(p, "unlimited") ? 40 : -1; char* f; long h = strtol(e, &f, 10); return f != e ? (int)h : 40; }
}
