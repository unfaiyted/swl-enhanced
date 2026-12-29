// The switch first of addons/perf: two busy threads that share a processor with a third each. Do they get it, and is everything as before afterwards?
#include <windows.h>
#include <stdio.h>
#include <string>
#include "../addons/perf/tweaks.h"
static int g_bad; static void ck(const char* w, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", w); fflush(stdout); if (!ok) g_bad = 1; }
using namespace tweak; static volatile LONG g_stop;
static DWORD WINAPI busy(void*) { volatile unsigned x = 1; while (!g_stop) x = x * 3 + 1; return 0; }
static void firstTest() {
    g_stop = 0; HANDLE t[4]; DWORD id[4]; for (int i = 0; i < 4; i++) { t[i] = CreateThread(0, 0, busy, 0, 0, &id[i]); SetThreadAffinityMask(t[i], i % 2 ? 2 : 4); Sleep(70 * i); } g_render = id[0]; g_main = id[1]; Sleep(300); char why[96]; bool can = first::can(why, sizeof why); printf("     %s; threads seen in Linux: %d\n", why, first::g_pid != 0); ck("first: allowed or a reason", can || *why); if (!can) { g_stop = 1; return; }
    ck("first: the threads were recognized", first::g_pid && first::g_tid[0] != first::g_tid[1]); int p0 = GetThreadPriority(t[0]), p1 = GetThreadPriority(t[1]); bool ok = true; for (int i = 0; i < 3; i++) { ok &= first::set(true); Sleep(700); ok &= first::stat(0).nice < 0 && first::stat(1).nice < 0; ok &= first::set(false); Sleep(700); ok &= first::stat(0).nice >= 0; }
    char s[400]; first::set(true); first::tell(s, sizeof s); first::set(false); printf("     %s\n", s); ck("first: on and off", ok && GetThreadPriority(t[0]) == p0 && GetThreadPriority(t[1]) == p1); double on = first::g_sum[1].waited[0] / first::g_sum[1].ms, off = first::g_sum[0].waited[0] / first::g_sum[0].ms; ck("first: it waits much less for a contested processor", on < off * .5); g_stop = 1; for (HANDLE h : t) { WaitForSingleObject(h, 2000); CloseHandle(h); }
}
int main() { firstTest(); puts(g_bad ? "FAIL findfirst" : "PASS findfirst"); return g_bad; }
