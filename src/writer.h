// Our logs are written by a thread of our own. Who logs puts the finished line into a ring in memory: no file, no lock, no call into Windows that could wait, and if the ring is full the line is dropped and counted. So neither the client's main thread nor the one that draws ever waits for a disk, a virus scanner, or for us.
// The price: if the game is ended from outside (Steam, the task manager), the lines of the last tenth of a second are missing. After a crash or a normal end they are not: that thread writes them itself, and nobody plays any more then. Proof: test/logcost.sh.
#pragma once
#include <windows.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
namespace writer {
enum { MANY = 256, LONGEST = 1020 }; struct Line { volatile LONG ready; /* its number + 1 when it is whole */ int n; char t[LONGEST]; };
static Line g_ring[MANY]; static volatile LONG g_next, g_done, g_lost, g_busy; static volatile HANDLE g_to; static void (*g_see)(const char*, DWORD); static bool (*g_also)(); // see: is shown all that was written, on the same thread. also: what else that thread does each time, for the box; true while the program is starting: then it looks more often
static bool (*g_put)(HANDLE, const char*, DWORD) = [](HANDLE h, const char* s, DWORD n) { DWORD w; return !!WriteFile(h, s, n, &w, 0); }; // test/logcost.cpp has a slow one
inline int stamp(char* o, size_t n) { SYSTEMTIME t; GetLocalTime(&t); return snprintf(o, n, "%02d:%02d:%02d.%03d ", t.wHour, t.wMinute, t.wSecond, t.wMilliseconds); }
inline void line(const char* f, va_list a) { // only behind a logf_: test/formnames.py looks at what is given to those
    if (!g_to) return; LONG n = g_next; for (;;) { if (n - g_done >= MANY) { InterlockedIncrement(&g_lost); return; } const LONG was = InterlockedCompareExchange(&g_next, n + 1, n); if (was == n) break; n = was; }
    Line& l = g_ring[n % MANY]; int k = stamp(l.t, LONGEST); const int m = vsnprintf(l.t + k, LONGEST - 2 - k, f, a); k = m < 0 || m >= LONGEST - 2 - k ? LONGEST - 3 : k + m; l.t[k] = '\r'; l.t[k + 1] = '\n'; l.n = k + 2; InterlockedExchange(&l.ready, n + 1); }
inline bool has(const char* b, DWORD n, const char* s) { const DWORD k = (DWORD)strlen(s); for (const char *p = b, *e = b + n; (DWORD)(e - p) >= k && (p = (const char*)memchr(p, *s, e - p - k + 1)); p++) if (!memcmp(p, s, k)) return true; return false; } // for g_see
inline void drain(bool last = false) { // last: the process is ending, and whoever held g_busy or a half made line may be gone
    if (InterlockedExchange(&g_busy, 1) && !last) return; static char b[16384]; DWORD k = 0; HANDLE to = g_to; LONG n = g_done; auto out = [&] { if (k && to) g_put(to, b, k); if (k && g_see && !last) g_see(b, k); k = 0; InterlockedExchange(&g_done, n); };
    for (; n < g_next; n++) { Line& l = g_ring[n % MANY]; if (l.ready != n + 1) { if (last) continue; break; } if (k + LONGEST > sizeof b) out(); memcpy(b + k, l.t, l.n); k += l.n; } out();
    if (const LONG lost = InterlockedExchange(&g_lost, 0)) { k = stamp(b, 64); k += snprintf(b + k, 200, "%ld lines were dropped here: too many at once\r\n", lost); out(); } InterlockedExchange(&g_busy, 0); }
inline void finish() { for (int i = 0; i < 200 && g_done != g_next; i++) { drain(); if (g_done != g_next) Sleep(1); } } // after a crash: our thread may be at it just now
inline HANDLE open(const char* file, bool fresh) { auto with = [&](DWORD as, DWORD how) { return CreateFileA(file, as, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, how, 0, 0); }; const HANDLE empty = fresh ? with(GENERIC_WRITE, CREATE_ALWAYS) : INVALID_HANDLE_VALUE, h = with(FILE_APPEND_DATA, OPEN_ALWAYS); if (empty != INVALID_HANDLE_VALUE) CloseHandle(empty); /* also the first one writes at the end, or it would write over what a second game has said */ return h == INVALID_HANDLE_VALUE ? 0 : h; } // nobody may move it away while it is open: session::turn sees by that that another game runs
static DWORD WINAPI loop(void*) { SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_LOWEST); for (;;) { drain(); Sleep(g_also && g_also() ? 10 : 100); } return 0; }
inline void start(HANDLE to, bool (*also)() = 0) { g_to = to; g_also = also; if (HANDLE t = CreateThread(0, 256 << 10, loop, 0, STACK_SIZE_PARAM_IS_A_RESERVATION, 0)) CloseHandle(t); }
}
