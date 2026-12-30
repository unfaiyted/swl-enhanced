// A game that ends in the very moment in which a thread of ours has stopped its main thread: does it end? Each time in a process of its own. usage: findexit.exe [times]
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include "../addons/perf/stand.h"
static HANDLE g_main; static volatile LONG g_looks; static DWORD WINAPI looks(void* safe) { CONTEXT c; for (;;) { stand::Safe* s = safe ? new stand::Safe : 0; if (s && !s->ok) { delete s; continue; } if (SuspendThread(g_main) != (DWORD)-1) { c.ContextFlags = CONTEXT_CONTROL; GetThreadContext(g_main, &c); ResumeThread(g_main); g_looks++; } delete s; } }
int main(int c, char** v) { setvbuf(stdout, 0, _IONBF, 0);
    if (c > 1 && (*v[1] == 'a' || *v[1] == 'b')) { stand::Safe::take(); stand::Safe::give(); DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &g_main, 0, FALSE, DUPLICATE_SAME_ACCESS); CreateThread(0, 0, looks, *v[1] == 'b' ? (void*)1 : 0, 0, 0); DWORD t = GetTickCount(); while (GetTickCount() - t < 30 || !g_looks) {} ExitProcess(7); }
    int times = c > 1 ? atoi(v[1]) : 40, stuck[2] = {}, odd = 0; char me[MAX_PATH]; GetModuleFileNameA(0, me, sizeof me);
    for (int i = 0; i < times; i++) for (int k = 0; k < 2; k++) { char line[MAX_PATH + 8]; snprintf(line, sizeof line, "\"%s\" %c", me, k ? 'b' : 'a'); STARTUPINFOA s = {}; s.cb = sizeof s; PROCESS_INFORMATION p = {}; if (!CreateProcessA(0, line, 0, 0, FALSE, 0, 0, 0, &s, &p)) { odd++; continue; }
        if (WaitForSingleObject(p.hProcess, 5000) != WAIT_OBJECT_0) { stuck[k]++; TerminateProcess(p.hProcess, 1); WaitForSingleObject(p.hProcess, 5000); } else { DWORD e = 0; GetExitCodeProcess(p.hProcess, &e); odd += e != 7; } CloseHandle(p.hThread); CloseHandle(p.hProcess); }
    printf("%d times each. Did not end: %d as it was, %d with the lock; %d ended otherwise\n%s\n", times, stuck[0], stuck[1], odd, stuck[1] || odd ? "FAIL" : "PASS"); return stuck[1] || odd;
}
