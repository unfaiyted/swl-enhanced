// A program that ends in every bad way there is, for test/crash.sh and the workflow on Windows. It deals with a crash as the client does: a handler of its own that writes a file, calls ReportFault and ends with 0; failed checks and abort() end the process. crashgame.exe <how>
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../src/session.h"
#include "../src/guests.h"
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
static const char* g_how = ""; static int g_seen; static HANDLE g_heap;
static void say(const char* s) { DWORD w; WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), s, (DWORD)strlen(s), &w, 0); WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), "\r\n", 2, &w, 0); }
static int* g_page; static LONG WINAPI theirs(EXCEPTION_POINTERS* p) { DWORD o; if (g_page && VirtualProtect(g_page, 4096, PAGE_READWRITE, &o)) { g_page = 0; say("mended"); return EXCEPTION_CONTINUE_EXECUTION; } say(++g_seen == 1 ? "its own handler" : "its own handler AGAIN"); if (p && p->ExceptionRecord->ExceptionCode == 0xC0000005) say("with the right code"); if (ReportFault(p, 0) == 3) say("reported"); ExitProcess(0); }
__attribute__((noinline)) static void null_(int* p) { *p = 1; }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Winfinite-recursion"
__attribute__((noinline)) static int deep(int n) { volatile char b[4000]; b[n % 4000] = (char)n; return deep(n + 1) + b[n % 4000]; }
#pragma clang diagnostic pop
static DWORD WINAPI other(void*) { Sleep(50); null_(0); return 0; } static DWORD WINAPI idle(void*) { Sleep(20000); return 0; } static DWORD WINAPI also(void* e) { WaitForSingleObject((HANDLE)e, 5000); null_((int*)8); return 0; }
static bool is(const char* s) { return !strcmp(g_how, s); }
// what is asked and what is not (src/session.h): games that ended in every way, put into a folder as the loader leaves them
static bool put(int which, const session::Box& b, DWORD n = sizeof(session::Box)) { char p[MAX_PATH]; session::file(p, sizeof p, "j\\", which, "box"); HANDLE h = CreateFileA(p, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0); DWORD w = 0; WriteFile(h, &b, n, &w, 0); CloseHandle(h); return w == n; }
static int judged() {
    using namespace session; int bad = 0; auto ck = [&](const char* s, bool ok) { if (!ok) { bad++; say("WRONG:"); } say(s); }; CreateDirectoryA("j", 0); CreateDirectoryA("j\\swlpad", 0); CreateDirectoryA("j\\swlpad\\logs", 0); const char* d = "j\\";
    Box b = {}; memcpy(b.magic, MAGIC, 8); b.size = sizeof b; b.pid = 0x7FFFFFF1; b.started = clock() - 6000000000ull; b.boot = booted(); b.windows = login(); b.alive = 500000; b.picture = b.loop = 499900; b.steps = 62; strcpy(b.version, "1");
    auto with = [&](auto f) { Box x = b; f(x); return x; }; auto asks = [&](const Box& x) { put(0, x); return worthAsking(d); }; const ULONGLONG hour = 36000000000ull;
    ck("closed", !asks(with([](Box& x) { x.end = CLOSED; }))); ck("crashed: asked", asks(with([](Box& x) { x.end = CRASHED; }))); ck("ended itself: asked", asks(with([](Box& x) { x.end = ITSELF; }))); ck("ended from outside while it ran well", !asks(b)); ck("stood still: asked", asks(with([](Box& x) { x.picture = x.loop = 400000; })));
    ck("in a small window without pictures, ended from outside", !asks(with([](Box& x) { x.picture = 1000; }))); ck("gone while it was starting: asked", asks(with([](Box& x) { x.alive = 9000; x.picture = 0; x.loop = 0; }))); ck("the DirectX 9 program, which never tells of a picture", !asks(with([](Box& x) { x.picture = 0; })));
    ck("crashed while closing", !asks(with([](Box& x) { x.end = CRASHED; x.leaving = 1; }))); ck("the computer was started anew", !asks(with([&](Box& x) { x.boot -= 9 * hour; x.picture = x.loop = 400000; }))); ck("shut down with fast start: another login", !asks(with([](Box& x) { x.windows++; x.picture = x.loop = 400000; }))); ck("a crash, then shut down: asked", asks(with([&](Box& x) { x.end = CRASHED; x.boot -= 9 * hour; x.windows++; }))); ck("four days ago", !asks(with([&](Box& x) { x.end = CRASHED; x.started -= 96 * hour; }))); ck("still running", !asks(with([](Box& x) { x.end = CRASHED; x.pid = GetCurrentProcessId(); x.started = clock(); })));
    const Box here = with([](Box& x) { x.end = CRASHED; x.module = 5; x.offset = 77; }); put(1, with([&](Box& x) { x = here; x.asked = 1; })); ck("the same place again", !asks(here)); Box r; ck("and that is written down, so it stays so for the next one", read(d, 0, &r) && r.asked == 2); put(1, r); ck("a third time", !asks(here)); ck("another place: asked", asks(with([&](Box& x) { x = here; x.offset = 78; }))); ck("another version of ours: asked", asks(with([&](Box& x) { x = here; strcpy(x.version, "2"); }))); ck("no place known: asked", asks(with([&](Box& x) { x = here; x.offset = 0; })));
    put(0, here, 100); ck("a file that is cut off", !worthAsking(d)); put(0, here, LEAST); ck("one of the first kind, shorter: asked", worthAsking(d)); asked(d); ck("asked once", !worthAsking(d)); { const Box o = with([](Box& x) { x.size = 144; strcpy(x.run, "left over"); }); put(0, o, 144); Box r2; ck("one of 0.1.0-pre.11: read, and nothing is noted in it", read(d, 0, &r2) && !whole(&r2) && !*r2.run && !r2.track.count); mark(&r2, steps::WORLD, 1); ck("nor behind its end", !r2.track.count); }
    DeleteFileA("j\\swlpad\\logs\\0.box"); ck("none", !worthAsking(d)); say(bad ? "judged badly" : "all judged"); return bad;
}
struct Early { Early() { if (strstr(GetCommandLineA(), " begin")) null_(0); } } g_early; // before main(), when the program has no handler yet
int main(int c, char** v) {
    if (c > 1) g_how = v[1]; const int ms = c > 2 ? atoi(v[2]) : 700; LPTOP_LEVEL_EXCEPTION_FILTER before = SetUnhandledExceptionFilter(theirs); if (SetUnhandledExceptionFilter(theirs) != theirs) say("the handler before is another one"); (void)before; for (int i = 0; i < 4; i++) CloseHandle(CreateThread(0, 0, idle, 0, 0, 0)); g_heap = GetProcessHeap(); say("runs"); Sleep(ms);
    if (is("null")) null_(0); if (is("call")) ((void (*)())0x10)(); if (is("stack")) return deep(1); if (is("thread")) { CreateThread(0, 0, other, 0, 0, 0); Sleep(9000); } if (is("abort")) TerminateProcess(GetCurrentProcess(), 3);
    if (is("heap")) { HeapLock(g_heap); null_(0); } // nobody else can take memory any more
    if (is("loader")) { ULONG_PTR key; auto lock = (LONG(NTAPI*)(ULONG, ULONG*, ULONG_PTR*))(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "LdrLockLoaderLock"); if (lock) lock(0, 0, &key); null_(0); } // nobody else can load a DLL or begin a thread any more
    if (is("two")) { HANDLE e = CreateEventA(0, TRUE, FALSE, 0); for (int i = 0; i < 6; i++) CreateThread(0, 0, also, e, 0, 0); Sleep(200); SetEvent(e); Sleep(9000); }
    if (is("custom")) RaiseException(0xE06D7363, EXCEPTION_NONCONTINUABLE, 0, 0);
    if (is("still")) { if (session::Box* b = session::find()) b->picture = 1; Sleep(12000); TerminateProcess(OpenProcess(PROCESS_ALL_ACCESS, FALSE, GetCurrentProcessId()), 1); }
    if (const char* k = strstr(g_how, "-"); k && (!strncmp(g_how, "starts-", 7) || !strncmp(g_how, "plays-", 6))) { session::Box* b = session::find(); if (*g_how == 'p' && b) { b->picture = 1; Sleep(1500); session::mark(b, steps::LOADING | steps::BEGINS, 77); Sleep(300); } else if (strstr(g_how, "switch")) session::sure(b, steps::SWITCH | steps::BEGINS, steps::name("instance")); else session::sure(b, steps::UI | steps::BEGINS, 3);
        if (!strcmp(k, "-fast")) __asm__ volatile("int $0x29" :: "c"(7)); ((LONG(NTAPI*)(HANDLE, LONG))(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtTerminateProcess"))(GetCurrentProcess(), 1); } // past every handler, and past our own entry for TerminateProcess
    if (is("guest")) LoadLibraryA("RTSSHooks.dll"); if (is("well") || is("guest") || is("stood")) { session::Box* b = session::find(); if (b) { b->picture = b->loop = b->alive + 1; b->zone = 3030; session::mark(b, steps::PICTURE, 0); session::mark(b, steps::WORLD, 3030); if (is("stood")) { b->stood = 10200; b->stoodAt = 300; b->stoodZone = 3030; } } // for test/diagnose.sh: a game that is played and closed
        if (is("guest")) { Sleep(12000); LARGE_INTEGER f, x, y; QueryPerformanceFrequency(&f); double most = 0, sum = 0; for (int i = 0; i < 50; i++) { guests::Seen o; QueryPerformanceCounter(&x); guests::look("", o); QueryPerformanceCounter(&y); const double t = (y.QuadPart - x.QuadPart) * 1e3 / f.QuadPart; sum += t; if (t > most) most = t; } char l[80]; snprintf(l, sizeof l, "one look: %.2f ms, longest %.2f", sum / 50, most); say(l); }
        PostQuitMessage(0); MSG m; while (PeekMessageA(&m, 0, 0, 0, PM_REMOVE) && m.message != WM_QUIT) {} say("ends"); return 0; }
    if (is("judge")) return judged(); if (is("mended")) { g_page = (int*)VirtualAlloc(0, 4096, MEM_COMMIT, PAGE_NOACCESS); null_(g_page); }
    if (is("quit") || is("late")) { MSG m; PostQuitMessage(0); while (PeekMessageA(&m, 0, 0, 0, PM_REMOVE) && m.message != WM_QUIT) {} if (is("quit")) null_(0); } if (is("late") || is("later")) LoadLibraryA("latecrash.dll");
    if (is("killed")) Sleep(20000); if (is("caught")) { SetUnhandledExceptionFilter(0); HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, 4); TerminateProcess(h, 1); } // ending something else is no end of the game
    say("ends"); return 0; }
