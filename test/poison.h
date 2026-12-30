// What has been given back is filled with nonsense and kept back for a while, so that code which still reads it goes wrong at once, and code which still writes to it is found. For C++ memory (new, delete, all containers) of the module this is in: test/findperf.cpp and test/shiptwin.cpp
#pragma once
#include <windows.h>
#include <malloc.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <new>
namespace poison {
enum { FILL = 0xDD, KEPT = 4096, BYTES = 16 << 20 }; static struct { void* p; size_t n; } g_old[KEPT]; static size_t g_at, g_sum; static volatile LONG g_lock, g_freed, g_written;
static void out(size_t i) { auto& o = g_old[i]; if (!o.p) return; for (size_t k = 0; k < o.n; k++) if (((unsigned char*)o.p)[k] != FILL) { InterlockedIncrement(&g_written); break; } g_sum -= o.n; free(o.p); o.p = 0; }
static void give(void* p) {
    if (!p) return; size_t n = _msize(p); memset(p, FILL, n); InterlockedIncrement(&g_freed); if (n > BYTES / 4) { free(p); return; }
    while (InterlockedCompareExchange(&g_lock, 1, 0)) Sleep(0); size_t i = g_at++ % KEPT; out(i); g_old[i] = {p, n}; g_sum += n; for (size_t k = 1; g_sum > BYTES && k < KEPT; k++) out((i + k) % KEPT); InterlockedExchange(&g_lock, 0);
}
static bool clean() { while (InterlockedCompareExchange(&g_lock, 1, 0)) Sleep(0); for (size_t i = 0; i < KEPT; i++) out(i); InterlockedExchange(&g_lock, 0); return !g_written; } // nobody has written to what was given back
static void* get(size_t n) { void* p = malloc(n ? n : 1); if (!p) abort(); return p; }
}
void* operator new(size_t n) { return poison::get(n); }
void* operator new[](size_t n) { return poison::get(n); }
void operator delete(void* p) noexcept { poison::give(p); }
void operator delete[](void* p) noexcept { poison::give(p); }
void operator delete(void* p, size_t) noexcept { poison::give(p); }
void operator delete[](void* p, size_t) noexcept { poison::give(p); }
