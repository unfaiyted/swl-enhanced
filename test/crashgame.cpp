// A program that ends in every bad way there is, for test/crash.sh and the workflow on Windows. It deals with a crash as the client does: a handler of its own that writes a file, calls ReportFault and ends with 0; failed checks and abort() end the process. crashgame.exe <how>
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/session.h"
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
static const char* g_how = ""; static int g_seen; static HANDLE g_heap;
static void say(const char* s) { DWORD w; WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), s, (DWORD)strlen(s), &w, 0); WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), "\r\n", 2, &w, 0); }
static LONG WINAPI theirs(EXCEPTION_POINTERS* p) { say(++g_seen == 1 ? "its own handler" : "its own handler AGAIN"); if (p && p->ExceptionRecord->ExceptionCode == 0xC0000005) say("with the right code"); if (ReportFault(p, 0) == 3) say("reported"); ExitProcess(0); }
__attribute__((noinline)) static void null_(int* p) { *p = 1; }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Winfinite-recursion"
__attribute__((noinline)) static int deep(int n) { volatile char b[4000]; b[n % 4000] = (char)n; return deep(n + 1) + b[n % 4000]; }
#pragma clang diagnostic pop
static DWORD WINAPI other(void*) { Sleep(50); null_(0); return 0; } static DWORD WINAPI idle(void*) { Sleep(20000); return 0; } static DWORD WINAPI also(void* e) { WaitForSingleObject((HANDLE)e, 5000); null_((int*)8); return 0; }
static bool is(const char* s) { return !strcmp(g_how, s); }
struct Early { Early() { if (strstr(GetCommandLineA(), " begin")) null_(0); } } g_early; // before main(), when the program has no handler yet
int main(int c, char** v) {
    if (c > 1) g_how = v[1]; const int ms = c > 2 ? atoi(v[2]) : 700; LPTOP_LEVEL_EXCEPTION_FILTER before = SetUnhandledExceptionFilter(theirs); if (SetUnhandledExceptionFilter(theirs) != theirs) say("the handler before is another one"); (void)before; for (int i = 0; i < 4; i++) CloseHandle(CreateThread(0, 0, idle, 0, 0, 0)); g_heap = GetProcessHeap(); say("runs"); Sleep(ms);
    if (is("null")) null_(0); if (is("call")) ((void (*)())0x10)(); if (is("stack")) return deep(1); if (is("thread")) { CreateThread(0, 0, other, 0, 0, 0); Sleep(9000); } if (is("abort")) TerminateProcess(GetCurrentProcess(), 3);
    if (is("heap")) { HeapLock(g_heap); null_(0); } // nobody else can take memory any more
    if (is("loader")) { ULONG_PTR key; auto lock = (LONG(NTAPI*)(ULONG, ULONG*, ULONG_PTR*))(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "LdrLockLoaderLock"); if (lock) lock(0, 0, &key); null_(0); } // nobody else can load a DLL or begin a thread any more
    if (is("two")) { HANDLE e = CreateEventA(0, TRUE, FALSE, 0); for (int i = 0; i < 6; i++) CreateThread(0, 0, also, e, 0, 0); Sleep(200); SetEvent(e); Sleep(9000); }
    if (is("custom")) RaiseException(0xE06D7363, EXCEPTION_NONCONTINUABLE, 0, 0);
    if (is("still")) { if (session::Box* b = session::find()) b->picture = 1; Sleep(12000); TerminateProcess(OpenProcess(PROCESS_ALL_ACCESS, FALSE, GetCurrentProcessId()), 1); }
    if (is("killed")) Sleep(20000); if (is("caught")) { SetUnhandledExceptionFilter(0); HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, 4); TerminateProcess(h, 1); } // ending something else is no end of the game
    say("ends"); return 0; }
