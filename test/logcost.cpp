// What a line in our log and a step in the box cost whoever calls, before (written and flushed by the caller, until 0.1.0-pre.11) and now (src/writer.h), with the disk as it is and with one that takes 30 ms now and then. For test/logcost.sh
#include "../src/session.h"
#include "../src/writer.h"
#include "../src/selfcheck.h"
#include <algorithm>
#include <string>
#include <vector>
static FILE* g_old; static bool g_slow; static int g_writes; static double g_us; static std::vector<double> g_t; static int bad;
static void tired() { if (g_slow && ++g_writes % 20 == 0) Sleep(30); }
static void before(const char* f, ...) { SYSTEMTIME t; GetLocalTime(&t); fprintf(g_old, "%02d:%02d:%02d.%03d ", t.wHour, t.wMinute, t.wSecond, t.wMilliseconds); va_list a; va_start(a, f); vfprintf(g_old, f, a); va_end(a); fputc('\n', g_old); fflush(g_old); tired(); }
static void now(const char* f, ...) { va_list a; va_start(a, f); writer::line(f, a); va_end(a); }
static double clock_() { LARGE_INTEGER c; QueryPerformanceCounter(&c); return c.QuadPart * g_us; }
static void ck(const char* s, bool ok) { printf("%s%s\n", ok ? "ok   " : "FAIL ", s); bad += !ok; }
template <class F> static int times(const char* what, int many, int pause, F f) { g_t.clear(); for (int i = 0; i < many; i++) { const double a = clock_(); f(i); g_t.push_back(clock_() - a); if (pause && i % pause == 0) Sleep(1); } std::sort(g_t.begin(), g_t.end()); int late = 0; for (double t : g_t) late += t > 20000; printf("     %-58s usual %7.2f us, 99 of 100 below %8.2f us, longest %9.2f us, above 20 ms: %d of %d\n", what, g_t[many / 2], g_t[many * 99 / 100], g_t.back(), late, many); return late; }
static session::Box* g_b; static volatile LONG g_flush;
static DWORD WINAPI flushing(void* v) { while (g_flush) FlushViewOfFile(v, 0); return 0; }
static DWORD WINAPI talks(void* v) { for (int i = 0; i < 3000; i++) { now("thread %d line %d", (int)(INT_PTR)v, i); if (i % 20 == 0) Sleep(1); } return 0; }
int main() {
    LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_us = 1e6 / f.QuadPart; writer::Line* unused = writer::g_ring; (void)unused;
    times("nothing at all (what this computer does by itself)", 3000, 1, [](int) {}); g_old = fopen("old.log", "w"); times("a line, before", 3000, 1, [](int i) { before("[perf] a line of the usual length, number %d of %s", i, "many"); }); g_slow = true; const int was = times("a line, before, slow disk", 1000, 1, [](int i) { before("[perf] a line of the usual length, number %d of %s", i, "many"); });
    writer::g_put = [](HANDLE h, const char* s, DWORD n) { tired(); DWORD w; return !!WriteFile(h, s, n, &w, 0); }; HANDLE h = CreateFileA("new.log", GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, 0, 0); g_slow = false; writer::start(h); times("a line, now", 3000, 1, [](int i) { now("[perf] a line of the usual length, number %d of %s", i, "many"); });
    g_slow = true; g_writes = 0; writer::g_put = [](HANDLE h, const char* s, DWORD n) { Sleep(30); DWORD w; return !!WriteFile(h, s, n, &w, 0); }; const int is = times("a line, now, every write takes 30 ms", 3000, 1, [](int i) { now("[perf] a line of the usual length, number %d of %s", i, "many"); });
    ck("with a slow disk the caller waited before", was >= 40); ck("and does not now", is <= 2); times("a line, now, all at once, more than there is room for", 2000, 0, [](int i) { now("burst %d", i); }); Sleep(600);
    HANDLE t[4]; for (int i = 0; i < 4; i++) t[i] = CreateThread(0, 0, talks, (void*)(INT_PTR)i, 0, 0); WaitForMultipleObjects(4, t, TRUE, 60000); Sleep(1500); now("%s", std::string(5000, 'x').c_str()); now("the last one"); writer::drain(true);
    CreateDirectoryA("box", 0); session::turn("box\\"); char id[run::ID]; run::make(id); g_b = session::begin("box\\", "x.exe", id); if (!g_b) { ck("a box", false); return 1; }
    HANDLE q = CreateFileA("mapped", GENERIC_READ | GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0), m = CreateFileMappingA(q, 0, PAGE_READWRITE, 0, 4096, 0); auto* page = (session::Box*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, 0); page->size = sizeof *page; g_flush = 1; HANDLE w = CreateThread(0, 0, flushing, page, 0, 0);
    times("a step, before (in the mapped file, which is being written)", 20000, 20, [&](int i) { session::mark(page, steps::WORLD, i); }); g_flush = 0; WaitForSingleObject(w, 5000); times("a step, now", 20000, 20, [](int i) { session::mark(g_b, steps::WORLD, i); });
    times("a step that is in the file at once (never in play)", 2000, 20, [](int i) { session::sure(g_b, steps::CORE, i); });
    const double a = clock_(); for (int i = 0; i < 1000000; i++) session::mark(g_b, steps::WORLD, i); printf("     a million steps: %.4f us each\n", (clock_() - a) / 1e6); session::save(g_b); session::Box r; ck("the file has them", session::read("box\\", 0, &r) && r.track.count == g_b->track.count);
    { auto each = [&](const char* what, int many, auto f) { const double a = clock_(); for (int i = 0; i < many; i++) f(i); printf("     %s: %.4f us each\n", what, (clock_() - a) / many); }; // what the check of ourselves costs, none of it in a thread of the client
      auto quiet = [](const char*, ...) {}; session::give(g_b, quiet, 701, parts::CLIENT); session::give(g_b, quiet, 301, parts::CONTROLLER); each("a code that is known already, a million times", 1000000, [&](int) { session::give(g_b, quiet, 301, parts::CONTROLLER); }); each("a part that is fine, a million times", 1000000, [](int i) { session::fine(g_b, i % 15); });
      selfcheck::Check c; volatile unsigned n = 0; const selfcheck::Facts f2 = {true, true, true, true, true, true, 1}; each("one look of the check, once a second in the controller's thread", 1000000, [&](int) { n = n + c.look(f2, 1, [](int, int) {}, [](int p) { session::fine(g_b, p); }); });
      std::string t; while (t.size() < 16000) t += "12:00:00.000 [perf] a line of the usual length, number 7 of many\r\n"; ck("the words are found", writer::has((t + "x: this client is not as expected").data(), (DWORD)t.size() + 33, "this client is not as expected") && !writer::has(t.data(), (DWORD)t.size(), "this client is not as expected") && !writer::has("this", 4, "this client is not as expected")); each("looking through 16 KB of our log, in the thread that writes it", 20000, [&](int) { n = n + writer::has(t.data(), (DWORD)t.size(), "this client is not as expected"); }); }
    printf(bad ? "FAIL\n" : "done\n"); return bad; }
