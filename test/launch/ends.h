// How a launcher can end: for the guard (src/guard.h, test/guard.sh). Beside the faults that its stand-in in our part makes (FAKE_FAULT in src/launcher.cpp).
// FAKE_HANDLER: what it does about a crash, whoever's that is. report: ReportFault and then ExitProcess; quiet: ExitProcess without a word; kill: TerminateProcess; dialog: shows a window for three seconds, looks for messages meanwhile, then quiet; caught: a handler in its own code takes the crash, leaves everything and closes in good order
// FAKE_ENDS=<how>:<ms>, by itself: exit, exit1: ExitProcess(0) or (1); self: TerminateProcess(0); abort: ExitProcess(3); crash: a fault in its own code; thread: the same in a thread of its own; outside: another program ends it, as the Task Manager does; again: starts itself anew and closes, as after an update of it
#pragma once
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
namespace ends {
static char g_handler[16], g_how[24]; static DWORD g_at, g_from;
static LONG WINAPI handler(EXCEPTION_POINTERS* p) {
    printf("its handler: %s, %lx\n", g_handler, p->ExceptionRecord->ExceptionCode); fflush(stdout); if (!strcmp(g_handler, "report")) ReportFault(p, 0); if (!strcmp(g_handler, "kill")) TerminateProcess(GetCurrentProcess(), 1);
    if (!strcmp(g_handler, "dialog")) { HWND w = CreateWindowExA(0, "STATIC", "The launcher has crashed", WS_OVERLAPPED | WS_VISIBLE, 300, 300, 200, 80, 0, 0, 0, 0); for (DWORD t = GetTickCount(); GetTickCount() - t < 3000; Sleep(5)) { MSG m; while (PeekMessageA(&m, 0, 0, 0, PM_REMOVE)) DispatchMessageA(&m); } DestroyWindow(w); }
    ExitProcess(1); return EXCEPTION_EXECUTE_HANDLER; }
static void left() { puts("caught, and closed in order"); fflush(stdout); ExitProcess(1); }
static LONG CALLBACK caught(EXCEPTION_POINTERS* p) { if (p->ExceptionRecord->ExceptionCode != 0xC0000005) return EXCEPTION_CONTINUE_SEARCH; p->ContextRecord->Eip = (DWORD)(void*)left; p->ContextRecord->Esp = (p->ContextRecord->Esp & ~15u) - 4; return EXCEPTION_CONTINUE_EXECUTION; }
static DWORD WINAPI breaks(void*) { *(volatile int*)0 = 2; return 0; }
static void self(const char* more) { char e[MAX_PATH], c[MAX_PATH + 60]; GetModuleFileNameA(0, e, MAX_PATH); snprintf(c, sizeof c, "\"%s\" %s", e, more); STARTUPINFOA s = {}; s.cb = sizeof s; PROCESS_INFORMATION p; if (CreateProcessA(0, c, 0, 0, FALSE, 0, 0, 0, &s, &p)) { CloseHandle(p.hThread); CloseHandle(p.hProcess); } }
static void begin() {
    if (const char* k = strstr(GetCommandLineA(), " end=")) { if (HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, atoi(k + 5))) TerminateProcess(h, 1); TerminateProcess(GetCurrentProcess(), 0); }
    g_from = GetTickCount(); GetEnvironmentVariableA("FAKE_HANDLER", g_handler, sizeof g_handler); GetEnvironmentVariableA("FAKE_ENDS", g_how, sizeof g_how); if (char* c = strchr(g_how, ':')) { *c = 0; g_at = atoi(c + 1); } if (*g_handler && strcmp(g_handler, "caught")) SetUnhandledExceptionFilter(handler); }
static void look() { // on its own thread, for each picture
    const DWORD t = GetTickCount() - g_from; static bool set; if (!set && t > 1500 && !strcmp(g_handler, "caught")) { set = true; AddVectoredExceptionHandler(0, caught); } /* late, as a handler in the code comes after all of this kind */ static bool done; if (!*g_how || done || t < g_at) return; done = true; printf("ends: %s\n", g_how); fflush(stdout); auto is = [](const char* s) { return !strcmp(g_how, s); };
    if (is("exit")) ExitProcess(0); if (is("exit1")) ExitProcess(1); if (is("self")) TerminateProcess(GetCurrentProcess(), 0); if (is("abort")) ExitProcess(3); if (is("crash")) *(volatile int*)0 = 2; if (is("thread")) CreateThread(0, 0, breaks, 0, 0, 0); if (is("outside")) { char a[40]; snprintf(a, sizeof a, "end=%lu", GetCurrentProcessId()); self(a); } if (is("again")) { SetEnvironmentVariableA("FAKE_ENDS", 0); self(""); ExitProcess(0); } }
}
