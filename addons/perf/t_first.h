// first: where several threads want the same processor, the client's render thread and its main thread are not the ones that stand back.
// In both recordings of the render thread it stood still for 3 to 8 ms every few frames in the middle of plain arithmetic, where it waits for nothing: another thread had its processor. The rest of the frame waits with it.
// This is a priority as Windows has it for every thread. Wine hands it on to Linux ("nice") only if the system allows programs that, which we look up first. Nothing of the client's code or memory is touched.
// Put back is what Windows knows, the priority. If somebody else on Linux had given the threads another "nice" before (ananicy does, for games), Wine does not know of it, and it is gone until the game starts again. The log says so.
// How long the two threads stood ready without a processor is counted with and without, so a comparison shows whether that is what it helped.
#pragma once
#include "turns.h"
namespace tweak { namespace first {
static HANDLE g_t[2]; static int g_was[2]; static bool g_wine; static int g_pid, g_tid[2], g_nice[2], g_since[2]; static LONGLONG g_at; static turns::Sched g_from[2]; static bool g_on; // 0: render, 1: main. g_pid, g_tid: their numbers in Linux, 0 not known. g_nice: before anything was changed
static struct Sum { double ms = 0, waited[2] = {}; } g_sum[2]; // [with]. They start anew once it was off for over a minute: then no comparison runs any more
static bool read(const char* path, char* o, int size) { HANDLE h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD n = 0; bool ok = ReadFile(h, o, size - 1, &n, 0) && n; CloseHandle(h); o[ok ? n : 0] = 0; return ok; }
static bool file(int tid, const char* name, char* o, int size) { char p[80]; snprintf(p, sizeof p, "Z:\\proc\\%d\\task\\%d\\%s", g_pid, tid, name); return tid && read(p, o, size); }
static turns::Sched sched(int i) { char b[200]; return file(g_tid[i], "schedstat", b, sizeof b) ? turns::sched(b) : turns::Sched(); }
static turns::Stat stat(int i) { char b[600]; return file(g_tid[i], "stat", b, sizeof b) ? turns::stat(b) : turns::Stat(); }
static unsigned long long ticks(HANDLE t) { FILETIME a, b, k, u; return GetThreadTimes(t, &a, &b, &k, &u) ? ((((ULONGLONG)k.dwHighDateTime << 32) | k.dwLowDateTime) + (((ULONGLONG)u.dwHighDateTime << 32) | u.dwLowDateTime)) / 100000 : 0; }
static std::vector<int> numbers(const char* dir) { std::vector<int> r; WIN32_FIND_DATAA f; HANDLE h = FindFirstFileA(dir, &f); if (h == INVALID_HANDLE_VALUE) return r; do if (int n = atoi(f.cFileName)) r.push_back(n); while (FindNextFileA(h, &f)); FindClose(h); return r; }
// Wine does not tell a thread's number in Linux. But the processor time it reports is the one in the thread's file there, so the one with the same time, several times in a row, is it.
static void who(const HANDLE t[2]) {
    char exe[MAX_PATH], b[600]; GetModuleFileNameA(0, exe, sizeof exe); char* name = strrchr(exe, '\\'); name = name ? name + 1 : exe; name[strnlen(name, 15)] = 0; // Linux keeps 15 letters of a name
    for (int pid : numbers("Z:\\proc\\*")) { char p[80]; snprintf(p, sizeof p, "Z:\\proc\\%d\\comm", pid); if (!read(p, b, sizeof b)) continue; b[strcspn(b, "\r\n")] = 0; if (strcmp(b, name)) continue;
        snprintf(p, sizeof p, "Z:\\proc\\%d\\task\\*", pid); std::vector<int> all = numbers(p), left[2] = {all, all}; g_pid = pid;
        for (int r = 0; r < 4 && left[0].size() && left[1].size(); r++) { if (r) Sleep(60); for (int i = 0; i < 2; i++) { std::vector<int> still; for (int tid : left[i]) { unsigned long long a = ticks(t[i]); turns::Stat s; if (file(tid, "stat", b, sizeof b)) s = turns::stat(b); if (s.ok && s.ticks + 1 >= a && s.ticks <= ticks(t[i]) + 1) still.push_back(tid); } left[i] = still; } }
        if (left[0].size() == 1 && left[1].size() == 1 && left[0][0] != left[1][0]) { for (int i = 0; i < 2; i++) g_tid[i] = left[i][0]; return; } } g_pid = 0;
}
static bool seek() { if (g_pid) return true; HMODULE n = GetModuleHandleA("ntdll.dll"); if (!g_render || !g_main || g_render == g_main || !n || !GetProcAddress(n, "wine_get_version")) return false; HANDLE t[2]; DWORD id[2] = {g_render, g_main}; for (int i = 0; i < 2; i++) t[i] = OpenThread(THREAD_QUERY_INFORMATION, FALSE, id[i]); if (t[0] && t[1]) who(t); for (HANDLE h : t) if (h) CloseHandle(h); return g_pid != 0; } // for `watch`: only where in Linux the two are
static bool can(char* why, int size) {
    if (!g_render || !g_main || g_render == g_main) { snprintf(why, size, "the render thread was not found"); return false; } HMODULE n = GetModuleHandleA("ntdll.dll"); g_wine = n && GetProcAddress(n, "wine_get_version"); if (!g_wine) { snprintf(why, size, "ready"); return true; }
    HANDLE t[2]; DWORD id[2] = {g_render, g_main}; for (int i = 0; i < 2; i++) t[i] = OpenThread(THREAD_QUERY_INFORMATION, FALSE, id[i]); if (t[0] && t[1]) who(t); for (HANDLE h : t) if (h) CloseHandle(h);
    if (!g_pid) { snprintf(why, size, "ready, but Linux does not show whether it works"); return true; } for (int i = 0; i < 2; i++) g_nice[i] = stat(i).nice;
    char p[80]; static char b[4096]; snprintf(p, sizeof p, "Z:\\proc\\%d\\limits", g_pid); int up = read(p, b, sizeof b) ? turns::raise(b) : -1; if (up >= 0 && up <= 20) { snprintf(why, size, "this system does not let programs go first (its limit for nice)"); return false; } snprintf(why, size, "ready"); return true;
}
static void begin() { for (int i = 0; i < 2; i++) g_from[i] = sched(i); LARGE_INTEGER t; QueryPerformanceCounter(&t); g_at = t.QuadPart; }
static void close(bool with) { // what has passed since begin() counts for that side
    if (!g_at || !g_pid) return; LARGE_INTEGER t, f; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&f); turns::Sched s[2] = {sched(0), sched(1)}; if (!s[0].ok || !s[1].ok || !g_from[0].ok || !g_from[1].ok) return; g_sum[with].ms += (t.QuadPart - g_at) * 1000. / f.QuadPart; for (int i = 0; i < 2; i++) g_sum[with].waited[i] += (s[i].waited - g_from[i].waited) / 1e6;
}
static bool set(bool on) {
    bool ok = true; LARGE_INTEGER now, f; QueryPerformanceCounter(&now); QueryPerformanceFrequency(&f); if (on && now.QuadPart - g_at > 60 * f.QuadPart) { g_sum[0] = g_sum[1] = Sum(); g_at = 0; } close(!on); if (on) { DWORD id[2] = {g_render, g_main}; for (int i = 0; i < 2 && ok; i++) { g_t[i] = OpenThread(THREAD_SET_INFORMATION | THREAD_QUERY_INFORMATION, FALSE, id[i]); g_was[i] = g_t[i] ? GetThreadPriority(g_t[i]) : THREAD_PRIORITY_ERROR_RETURN; ok = g_was[i] != THREAD_PRIORITY_ERROR_RETURN && SetThreadPriority(g_t[i], g_wine ? THREAD_PRIORITY_TIME_CRITICAL : THREAD_PRIORITY_HIGHEST); if (!ok) g_was[i] = THREAD_PRIORITY_ERROR_RETURN; } g_on = ok; } // Windows itself keeps to the order strictly, so there one step less
    if (!on || !ok) { for (int i = 0; i < 2; i++) { if (g_t[i]) { if (g_was[i] != THREAD_PRIORITY_ERROR_RETURN) SetThreadPriority(g_t[i], g_was[i]); CloseHandle(g_t[i]); } g_t[i] = 0; } g_on = false; ok = !on; } // it fails only for a thread that has ended, and none is ever in our code
    if (!on) for (int i = 0; i < 2; i++) g_since[i] = stat(i).nice; begin(); return ok;
}
static int tell(char* o, int size) {
    if (!g_pid) return snprintf(o, size, "how long the threads wait for a processor cannot be seen here"); close(g_on); begin(); auto pct = [](const Sum& s, int i) { return s.ms > 0 ? 100 * s.waited[i] / s.ms : 0; }; int n = snprintf(o, size, "nice %d and %d, at the start %d and %d. Ready but without a processor, with: render %.1f%%, main %.1f%% of %.0f s", stat(0).nice, stat(1).nice, g_nice[0], g_nice[1], pct(g_sum[1], 0), pct(g_sum[1], 1), g_sum[1].ms / 1000);
    if (g_sum[0].ms > 0 && n < size) n += snprintf(o + n, size - n, "; without: %.1f%%, %.1f%% of %.0f s%s", pct(g_sum[0], 0), pct(g_sum[0], 1), g_sum[0].ms / 1000, g_since[0] != g_nice[0] || g_since[1] != g_nice[1] ? ", with another nice than at the start" : ""); return n;
}
} }
