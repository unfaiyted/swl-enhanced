// hang: the game stands still and does not come back. All tables are written once a frame is over, so of such a frame there is nothing. This looks while it lasts.
// Once no picture has been shown for 5 s, a thread of ours writes into hang.txt where the main and the drawing thread stand and which calls led there: 8 looks, a second apart, each written at once. Whoever stands at the same place without using the processor waits; whoever uses it goes round and round. With it the locks a waiting thread stands before, and who has them. Then once the same for all other threads.
// Always there: until something stands still it only looks at the clock, once a second. As in watch.h a thread is stopped for a moment to look at it, never two at once, and meanwhile nothing is done that could wait for it.
// What stands may hold the lock of the heap or of the loader. So everything needed is fetched before (file, threads, modules), and here nothing takes memory, loads or opens anything. Only at the very end, when all of that is written, are threads looked for that began since.
// A game that closes ends its drawing thread early. If the process is still there 10 s, one and three minutes later, the same is written once more each time: who keeps it from ending. The client itself may wait two minutes for a download.
// Only addresses, names of files and of the functions of Windows, and numbers of threads are written: nothing of what is in memory.
#pragma once
#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include <initializer_list>
#include "stand.h"
#include "depth.h"
namespace hang {
enum { ALWAYS = 1000, WAYS = 56, COPY = 64 << 10, THREADS = 160, MODULES = 200, RECORDS = 6, CLOSE = 400, BIG = 1 << 20 }; static DWORD AFTER = 5000, GAP = 1000; static int LOOKS = 8; static DWORD STAYS = 10000;
struct Module { DWORD base, end, from, to; char name[28]; }; static Module g_m[MODULES]; static int g_modules;
struct Thread { DWORD id, teb, start; HANDLE h; ULONGLONG used; bool told; }; static Thread g_t[THREADS]; static int g_threads; static DWORD g_main, g_render, g_seen; // used: of the processor, in 100 ns, at the last look
static HANDLE g_file = INVALID_HANDLE_VALUE, g_end, g_thread; static const volatile DWORD* g_shown; static const volatile DWORD* g_lock; static bool (*g_hidden)(); static volatile LONG g_records; // shown: tick of the last picture, 0: none yet. lock: the owner of the client's lock of the drawing. hidden: is the window put away
static CONTEXT g_ctx; static DWORD g_copy[COPY / 4]; static char g_b[1 << 15]; static int g_n; static bool g_loader;
typedef LONG (WINAPI *Query)(HANDLE, int, void*, ULONG, ULONG*); static Query g_query;
static void add(const char* f, ...) { va_list a; va_start(a, f); int n = vsnprintf(g_b + g_n, sizeof g_b - g_n, f, a); va_end(a); if (n > 0) g_n = g_n + n < (int)sizeof g_b ? g_n + n : (int)sizeof g_b - 1; }
static void out() { DWORD w; if (g_n) WriteFile(g_file, g_b, g_n, &w, 0); g_n = 0; }
static bool get(DWORD at, void* to, DWORD n) { SIZE_T r = 0; return ReadProcessMemory(GetCurrentProcess(), (void*)at, to, n, &r) && r == n; } // also of what is not there

static void modules() {
    HANDLE h = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, 0); if (h == INVALID_HANDLE_VALUE) return; MODULEENTRY32 e = {}; e.dwSize = sizeof e; int n = 0;
    for (BOOL o = Module32First(h, &e); o && n < MODULES; o = Module32Next(h, &e)) { Module m = {}; m.base = (DWORD)e.modBaseAddr; m.end = m.base + e.modBaseSize; IMAGE_DOS_HEADER d; IMAGE_NT_HEADERS32 t; if (!get(m.base, &d, sizeof d) || !get(m.base + d.e_lfanew, &t, sizeof t)) continue; m.from = m.base + t.OptionalHeader.BaseOfCode; m.to = m.from + t.OptionalHeader.SizeOfCode; if (m.to > m.end || m.to < m.from) m.to = m.end;
        lstrcpynA(m.name, e.szModule, sizeof m.name); if (char* p = strrchr(m.name, '.')) *p = 0; if (m.base == (DWORD)GetModuleHandleA(0)) m.name[0] = 0; g_m[n++] = m; }
    CloseHandle(h); g_modules = n;
}
static void threads() { // all of this process, also those of the driver and ours
    int left = 0; for (int i = 0; i < g_threads; i++) { DWORD c = 0; if (GetExitCodeThread(g_t[i].h, &c) && c == STILL_ACTIVE) g_t[left++] = g_t[i]; else CloseHandle(g_t[i].h); } g_threads = left;
    HANDLE s = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0); if (s == INVALID_HANDLE_VALUE) return; THREADENTRY32 e = {}; e.dwSize = sizeof e;
    for (BOOL o = Thread32First(s, &e); o && g_threads < THREADS; o = Thread32Next(s, &e)) { if (e.th32OwnerProcessID != GetCurrentProcessId() || e.th32ThreadID == GetCurrentThreadId()) continue; bool known = false; for (int i = 0; i < g_threads; i++) known |= g_t[i].id == e.th32ThreadID; if (known) continue;
        Thread t = {}; t.id = e.th32ThreadID; t.h = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, FALSE, t.id); if (!t.h) continue; struct { LONG status; DWORD teb, id[2], mask; LONG a, b; } i = {};
        if (GetProcessIdOfThread(t.h) != GetCurrentProcessId() || g_query(t.h, 0, &i, sizeof i, 0) || !i.teb) { CloseHandle(t.h); continue; } t.teb = i.teb; g_query(t.h, 9, &t.start, 4, 0); g_t[g_threads++] = t; }
    CloseHandle(s); g_seen = GetTickCount();
}

static const Module* in(DWORD a) { for (int i = 0; i < g_modules; i++) if (a >= g_m[i].base && a < g_m[i].end) return &g_m[i]; return 0; }
static void address(DWORD a, bool leaf = false) { // the client's as a plain number, as in the docs; others with the module; code that belongs to none (our ways in between, for one) with where its piece of memory begins
    const Module* m = in(a); if (m && !m->name[0]) { add("%lx", a - m->base + 0x400000); return; } if (!m) { MEMORY_BASIC_INFORMATION r; if (VirtualQuery((void*)a, &r, sizeof r) && r.State == MEM_COMMIT) add("?%lx+%lx", (DWORD)r.AllocationBase, a - (DWORD)r.AllocationBase); else add("?%lx", a); return; }
    add("%s+%lx", m->name, a - m->base); if (!leaf) return; IMAGE_DOS_HEADER d; IMAGE_NT_HEADERS32 t; IMAGE_EXPORT_DIRECTORY x; if (!get(m->base, &d, sizeof d) || !get(m->base + d.e_lfanew, &t, sizeof t) || !t.OptionalHeader.DataDirectory[0].VirtualAddress || !get(m->base + t.OptionalHeader.DataDirectory[0].VirtualAddress, &x, sizeof x)) return;
    DWORD best = 0, name = 0; for (DWORD i = 0; i < x.NumberOfNames && i < 6000; i++) { WORD o; DWORD f; if (!get(m->base + x.AddressOfNameOrdinals + i * 2, &o, 2) || !get(m->base + x.AddressOfFunctions + o * 4, &f, 4)) return; if (f <= a - m->base && f > best) { best = f; name = i; } }
    char s[48]; DWORD at; if (best && a - m->base - best < 0x400 && get(m->base + x.AddressOfNames + name * 4, &at, 4) && get(m->base + at, s, sizeof s)) { s[47] = 0; add("(%s)", s); } // the function of the module that begins before it
}
static bool called(DWORD a) { // is there a call right before it? Otherwise it is no return address
    const Module* k = in(a); if (!k || a < k->from + 7 || a >= k->to) return false; BYTE c[7]; if (!get(a - 7, c, 7)) return false; if (c[2] == 0xE8) { DWORD t = a + *(int*)(c + 3); if (t >= k->base && t < k->end) return true; const Module* o = in(t); if (o || c[5] != 0xFF) { MEMORY_BASIC_INFORMATION r; return o || (VirtualQuery((void*)t, &r, sizeof r) && r.State == MEM_COMMIT && (r.Protect & 0xF0)); } } // or to one of our ways
    return (c[5] == 0xFF && (c[6] & 0x38) == 0x10) || (c[4] == 0xFF && (c[5] & 0xF8) == 0x50) || (c[1] == 0xFF && (c[2] & 0x38) == 0x10) || (c[3] == 0xFF && c[4] == 0x54);
}
static const char* who(DWORD id) { return id == g_main ? "main " : id == g_render ? "drawing " : ""; }
static ULONGLONG used(HANDLE h) { FILETIME a, b, k, u; if (!GetThreadTimes(h, &a, &b, &k, &u)) return 0; return ((ULONGLONG)k.dwHighDateTime << 32 | k.dwLowDateTime) + ((ULONGLONG)u.dwHighDateTime << 32 | u.dwLowDateTime); }
static void look(Thread& t, bool first) {
    stand::Safe safe(g_loader ? 1 : 40); if (!safe.ok && !g_loader) { g_loader = true; add("  somebody has the loader's lock and keeps it\r\n"); } // if the game were ending, we would be gone within these 2 s. So somebody stands with it, and that is just what we want to see
    ULONGLONG now = used(t.h); DWORD n = 0, from = 0, id = GetCurrentThreadId(); if (t.id == id || SuspendThread(t.h) == (DWORD)-1) return;
    // ---- from here on it stands: nothing that could wait for it ----
    g_ctx.ContextFlags = CONTEXT_CONTROL | CONTEXT_INTEGER; bool ok = GetThreadContext(t.h, &g_ctx); if (ok) { DWORD top = *(volatile DWORD*)(t.teb + 4), low = *(volatile DWORD*)(t.teb + 8); from = (DWORD)g_ctx.Esp & ~3u; if (from >= low && from < top) { n = (top - from) / 4; if (n > COPY / 4) n = COPY / 4; auto s = (volatile const DWORD*)from; for (DWORD i = 0; i < n; i++) g_copy[i] = s[i]; } }
    ResumeThread(t.h); safe.over();
    // ---- and now it runs again ----
    add("  %sthread %lx", who(t.id), t.id); if (!first) add(", used the processor for %.0f ms since the last look", (now - t.used) / 1e4); t.used = now; if (!t.told) { t.told = true; add(", began at "); address(t.start); } if (!ok) { add(": not to be seen\r\n"); return; }
    add("\r\n    at "); address(g_ctx.Eip, true); add("\r\n    from"); int ways = 0; for (DWORD i = 0; i < n && ways < WAYS; i++) if (called(g_copy[i])) { add(" "); address(g_copy[i]); ways++; } add("\r\n");
    const Module* m = in(g_ctx.Eip); if (!m || (_stricmp(m->name, "ntdll") && _stricmp(m->name, "win32u"))) return; DWORD told[8]; int k = 0; // it is inside Windows: does something near on its stack look like a lock that somebody has?
    for (DWORD i = 0; i < n && i < CLOSE && k < 8; i++) { DWORD a = g_copy[i]; struct { DWORD debug; LONG count, turns; DWORD owner, wait, spin; } c; if (a < 0x10000 || (a & 3) || (a >= from && a < from + n * 4) || !get(a, &c, sizeof c) || c.turns < 1 || c.turns > 1000 || c.count < 0 || c.count > 1000 || (c.wait & 3)) continue; bool known = false; for (int j = 0; j < g_threads; j++) known |= g_t[j].id == c.owner; for (int j = 0; j < k; j++) if (told[j] == a) known = false; if (!known) continue; told[k++] = a; add("    a lock near on its stack: "); address(a); add(", held by %sthread %lx%s, %ld times, %ld want it\r\n", who(c.owner), c.owner, c.owner == t.id ? " (itself)" : "", c.turns, c.count); }
}
// ---------- the thread that draws ends though the game goes on ----------
// Then the main thread waits for it for good, and nothing says why: Wine ends a single thread without a word, and with 0 as its answer, if its stack has run over and dealing with that needs more of it (seen in test/findhang.cpp). So we wait for that thread itself. Wine leaves the stack of an ended thread where it is until the next one ends, so what lies on it can still be read right after.
// And its last exceptions, whoever deals with them afterwards: looked at only, always passed on.
struct Fault { DWORD code, at, first, second, esp, tick, n, stack[256]; }; enum { FAULTS = 8 }; static Fault g_faults[FAULTS]; static volatile LONG g_faultN, g_within; static void* g_ear; static HANDLE g_draws; static DWORD g_base, g_low, g_teb; static bool g_dead; static DWORD g_deadAt;
static LONG CALLBACK heard(EXCEPTION_POINTERS* p) { // on the thread it happens to, perhaps with next to no stack left: no lock, no memory taken, little stack used
    if (GetCurrentThreadId() != g_render || !g_base) return EXCEPTION_CONTINUE_SEARCH; DWORD c = p->ExceptionRecord->ExceptionCode; if (c == 0x406D1388 || c == 0x40010006 || c == 0x4001000A) return EXCEPTION_CONTINUE_SEARCH; // the name of a thread, a line for a debugger
    InterlockedIncrement(&g_within); Fault& f = g_faults[(DWORD)g_faultN % FAULTS]; f.code = c; f.at = (DWORD)p->ExceptionRecord->ExceptionAddress; f.first = p->ExceptionRecord->NumberParameters > 0 ? p->ExceptionRecord->ExceptionInformation[0] : 0; f.second = p->ExceptionRecord->NumberParameters > 1 ? p->ExceptionRecord->ExceptionInformation[1] : 0; f.esp = p->ContextRecord->Esp; f.tick = GetTickCount(); f.n = 0;
    if (!(f.esp & 3) && f.esp >= g_low && f.esp < g_base) for (auto s = (volatile const DWORD*)f.esp; f.n < 256 && (DWORD)(s + f.n) < g_base; f.n++) f.stack[f.n] = s[f.n]; InterlockedIncrement(&g_faultN); InterlockedDecrement(&g_within); return EXCEPTION_CONTINUE_SEARCH;
}
static void ended() { // right after the end of the drawing thread
    DWORD code = 0; GetExitCodeThread(g_draws, &code); CloseHandle(g_draws); g_draws = 0; DWORD owner = g_lock ? *g_lock : 0; g_dead = true; g_deadAt = GetTickCount(); bool calm = !code && owner != g_render; // its own way out, as when the game closes: then without the stack
    SYSTEMTIME s; GetLocalTime(&s); g_n = 0;
    add("\r\n==== %04d-%02d-%02d %02d:%02d:%02d: the drawing thread %lx has ENDED, code %lx, the lock of the drawing: %s\r\n", s.wYear, s.wMonth, s.wDay, s.wHour, s.wMinute, s.wSecond, g_render, code, owner == g_render ? "it still has it" : owner ? "somebody else has it" : "free"); if (calm) add("  as it does when the game closes\r\n");
    out();
    { char d[400]; depth::say(d, sizeof d); add("  %s\r\n", d); out(); }
    LONG n = g_faultN; add("  exceptions on it so far: %ld\r\n", n); for (LONG i = n > FAULTS ? n - FAULTS : 0; i < n; i++) { const Fault& f = g_faults[(DWORD)i % FAULTS]; add("  exception %lx, %.1f s ago, at ", f.code, (GetTickCount() - f.tick) / 1000.); address(f.at, true); add(" (%lx %lx), stack pointer %ld KB below its start%s\r\n    from", f.first, f.second, (long)(g_base - f.esp) / 1024, f.esp < g_low || f.esp >= g_base ? ", OUTSIDE its stack" : ""); for (DWORD k = 0; k < f.n; k++) if (called(f.stack[k])) { add(" "); address(f.stack[k]); } add("\r\n"); out(); }
    if (calm) return; add("  what still lies on its stack, from its start on, the KB before each piece; older calls may be among it:\r\n"); int ways = 0; DWORD had[2] = {}; for (DWORD to = g_base; to > g_low && ways < 3000;) { DWORD from = to - 4096; if (!get(from, g_copy, 4096)) { to = from; continue; } bool any = false; for (int i = 1023; i >= 0; i--) { DWORD a = g_copy[i]; if (!a || !called(a)) continue; if (a == had[1]) continue; had[1] = had[0]; had[0] = a; if (!any) { add("   %lu:", (g_base - from) >> 10); any = true; } add(" "); address(a); ways++; } if (any) { add("\r\n"); out(); } to = from; } // one that comes again right after another one is left out: of an endless descent the start is enough
    add("-- that is all of it\r\n"); out();
}
static bool listen() { // to the drawing thread
    g_faultN = 0; g_dead = false; g_base = 0; if (!g_render) return false; for (int i = 0; i < g_threads; i++) if (g_t[i].id == g_render) { DWORD base = 0; g_teb = g_t[i].teb; if (get(g_teb + 4, &base, 4) && get(g_teb + 0xE0C, &g_low, 4) && g_low < base && base - g_low <= 16 << 20) g_base = base; }
    if (!g_base) return false; depth::begin(g_low, g_base); g_draws = OpenThread(SYNCHRONIZE | THREAD_QUERY_INFORMATION, FALSE, g_render); g_ear = g_draws ? AddVectoredExceptionHandler(1, heard) : 0; return g_draws != 0;
}
static bool deaf() { if (g_ear) RemoveVectoredExceptionHandler(g_ear); g_ear = 0; if (g_draws) CloseHandle(g_draws); g_draws = 0; for (int i = 0; g_within && i < 100; i++) Sleep(10); return !g_within; }

static void record(DWORD shown) {
    SYSTEMTIME s; GetLocalTime(&s); g_n = 0; g_loader = false; add("\r\n==== %04d-%02d-%02d %02d:%02d:%02d: no picture for %.1f s. %d threads, %d modules known. Main thread %lx, drawing thread %lx\r\n", s.wYear, s.wMonth, s.wDay, s.wHour, s.wMinute, s.wSecond, (GetTickCount() - shown) / 1000., g_threads, g_modules, g_main, g_render); if (g_dead) add("  the drawing thread has ended, see above\r\n"); { char d[400]; depth::say(d, sizeof d); add("  %s\r\n", d); } out();
    for (int i = 0; i < g_threads; i++) g_t[i].told = false;
    for (int l = 0; l < LOOKS; l++) { if (l && WaitForSingleObject(g_end, GAP) != WAIT_TIMEOUT) return; if (*g_shown != shown) { add("-- a picture came\r\n"); out(); return; } add("-- look %d, after %.1f s\r\n", l + 1, (GetTickCount() - shown) / 1000.); DWORD o = g_lock ? *g_lock : 0; if (g_lock) { if (o) add("  the lock of the drawing: %sthread %lx has it\r\n", who(o), o); else add("  the lock of the drawing: free\r\n"); }
        for (DWORD id : {g_main, g_render}) for (int i = 0; i < g_threads; i++) if (g_t[i].id == id) { look(g_t[i], !l); out(); } if (o && o != g_main && o != g_render) for (int i = 0; i < g_threads; i++) if (g_t[i].id == o) { look(g_t[i], true); out(); } }
    auto rest = [](int from) { for (int i = from; i < g_threads; i++) if (g_t[i].id != g_main && g_t[i].id != g_render) { look(g_t[i], true); out(); } }; add("-- all other threads, once\r\n"); rest(0); int had = g_threads; add("-- those that began since the list was made\r\n"); out(); threads(); if (g_threads < had) had = 0; rest(had); add("-- that is all\r\n"); out();
}
static DWORD WINAPI run(void*) {
    DWORD told = 0; bool over = true; int late = 0; static const int when[3] = {1, 6, 18}; // times STAYS
    for (;;) {
        HANDLE both[2] = {g_end, g_draws}; DWORD got = WaitForMultipleObjects(g_draws ? 2 : 1, both, FALSE, AFTER < ALWAYS ? AFTER : ALWAYS); if (got == WAIT_OBJECT_0 + 1) { ended(); continue; } if (got != WAIT_TIMEOUT) return 0; if (g_dead && late < 3 && GetTickCount() - g_deadAt >= STAYS * when[late]) { late++; g_n = 0; add("\r\n-- the drawing thread has ended %.0f s ago, and the game is still here. Who keeps it:\r\n", (GetTickCount() - g_deadAt) / 1000.); out(); threads(); record(*g_shown); continue; } DWORD s = *g_shown, now = GetTickCount(); if (!s) continue;
        if (!over && s != told) { over = true; g_n = 0; add("-- the game goes on, it stood for less than %.0f s\r\n", (now - told) / 1000.); out(); } DWORD gone = now - s; if ((LONG)gone < 0) continue; // a picture just now
        if (gone < 1000) { if (now - g_seen > 60000) { modules(); threads(); } continue; } if (gone < AFTER || s == told || g_records >= RECORDS || g_hidden()) continue;
        told = s; over = false; InterlockedIncrement(&g_records); record(s);
    }
}
static bool start(const char* path, const volatile DWORD* shown, DWORD main, DWORD render, const volatile DWORD* lock, bool (*hidden)()) { // from a thread of ours
    g_query = (Query)(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQueryInformationThread"); if (!g_query) return false; g_shown = shown; g_main = main; g_render = render; g_lock = lock; g_hidden = hidden; g_records = 0; modules(); threads();
    g_file = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, 0, 0); if (g_file == INVALID_HANDLE_VALUE) return false; if (GetFileSize(g_file, 0) > BIG) { CloseHandle(g_file); g_file = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, CREATE_ALWAYS, 0, 0); if (g_file == INVALID_HANDLE_VALUE) return false; }
    listen(); g_end = CreateEventA(0, TRUE, FALSE, 0); g_thread = g_end ? CreateThread(0, 128 << 10, run, 0, STACK_SIZE_PARAM_IS_A_RESERVATION, 0) : 0; if (g_thread) SetThreadPriority(g_thread, THREAD_PRIORITY_HIGHEST); return g_thread != 0;
}
static bool stop() { if (!g_thread) return true; SetEvent(g_end); if (WaitForSingleObject(g_thread, 5000) != WAIT_OBJECT_0) return false; bool quiet = deaf(); CloseHandle(g_thread); CloseHandle(g_end); CloseHandle(g_file); for (int i = 0; i < g_threads; i++) CloseHandle(g_t[i].h); g_threads = 0; g_thread = g_end = 0; g_file = INVALID_HANDLE_VALUE; return quiet; }
}
