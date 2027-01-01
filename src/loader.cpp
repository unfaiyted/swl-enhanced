// swlpad loader: stands in for faultrep.dll (the client only imports ReportFault), owns every hook,
// and hot-swaps swlpad_core.dll whenever the file changes. Keep this small: changing it needs a game restart.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dxgi1_2.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include "driverask.h"
#include "chatfiles.h"
#include "updater.h"
#include "host.h"
#include "copies.h"
#include "crashnote.h"
#include "guard.h"
#include "writer.h"
#include "due.h"
#include "guests.h"
#include "still.h"

static char g_dir[MAX_PATH];
static void logf_(const char* f, ...) { va_list a; va_start(a, f); writer::line(f, a); va_end(a); } // into memory only: writer.h

static volatile DWORD g_lastRecentre; // the client re-centres the cursor while in reticle mode
static const Core* g_core; static SRWLOCK g_lock = SRWLOCK_INIT;
// Holds the core in place for one short call. Never call back into the game or Windows' message pump inside it.
struct Use { const Core* c; Use() { AcquireSRWLockShared(&g_lock); c = g_core; } ~Use() { ReleaseSRWLockShared(&g_lock); } };

// ---------- hooks ----------
static void* patchPtr(void** slot, void* repl) {
    DWORD o; void* old = *slot; if (old == repl) return 0;
    if (!VirtualProtect(slot, sizeof(void*), PAGE_EXECUTE_READWRITE, &o)) return 0;
    *slot = repl; VirtualProtect(slot, sizeof(void*), o, &o); return old;
}
typedef HRESULT (STDMETHODCALLTYPE *PresentFn)(IDXGISwapChain*, UINT, UINT);
typedef HRESULT (STDMETHODCALLTYPE *CreateSCFn)(IDXGIFactory*, IUnknown*, DXGI_SWAP_CHAIN_DESC*, IDXGISwapChain**);
typedef HRESULT (WINAPI *CreateFacFn)(REFIID, void**);
typedef BOOL (WINAPI *SetCurFn)(int, int);
static CreateFacFn oCreateFac; static SetCurFn oSetCur;

static session::Box* g_box; static bool g_game /* this game has the box */, g_plays /* it is a game, not the launcher */; static DWORD g_born; static first::Area* g_place; static HANDLE g_keeps; static void over(bool is = true) { if (auto* a = g_place) { const DWORD me = GetCurrentProcessId(); if (is) a->over = me; else if (a->over == me) a->over = 0; } } /* this game is at its end: the next one need not wait for it. One store, so also in the middle of a crash */ // the few numbers from which can be told later how this game ended: session.h
static bool g_nine; static volatile DWORD g_first; // ms since the start, at the first picture
static void give(int n, int part = parts::NOBODY) { session::give(g_box, logf_, n, part); }
static void found(int programs) { if (programs < 0) return; if (programs) { session::mark(g_box, steps::HOOKED, programs); give(601, parts::ALONE); } else session::fine(g_box, parts::ALONE); }
static void strange(const char* b, DWORD n) { // what goes into the log goes past here, on our lowest thread: each of our parts says it in these words when it finds another client than the one it knows, and then stays off
    if (writer::has(b, n, "this client is not as expected")) give(701, parts::CLIENT); }
static void stands() { // twice a second, on a thread of ours: still.h
    static still::Look l; static DWORD zone; static int told; if (!session::whole(g_box) || !g_box->picture || g_box->leaving) return; const bool was = l.from; const DWORD now = g_box->alive; const auto is = l.step(now, g_box->loop > g_box->picture ? g_box->loop : g_box->picture);
    if (is == still::Look::SLEPT && now > g_box->loop) g_box->loop = now; /* for session::judge: it begins anew */ if (is == still::Look::NO || is == still::Look::SLEPT) return; if (!was) zone = g_box->zone; if (l.ms > g_box->stood) { g_box->stood = l.ms; g_box->stoodAt = l.from; g_box->stoodZone = zone; }
    if (is != still::Look::OVER) return; session::mark(g_box, steps::STOOD, l.ms); if (told++ < 50) logf_("the client stood still for %lu ms, %lu s after the start, zone %lu", (DWORD)l.ms, (DWORD)l.from / 1000, zone); l.from = 0; }
static const NT_TIB* g_main; static void depth() { // once, half a minute after the first picture, on a thread of ours: how much of its stack the client's main thread has ever used. What lies above its mark may be read; Wine's mark is always the lowest, so there the zeros below are left out
    static bool told; if (told || !g_main || !g_box || !g_box->picture || !g_first || GetTickCount() - g_born - g_first < 30000) return; told = true; const DWORD top = (DWORD)g_main->StackBase, low = *(const DWORD*)((const char*)g_main + crashnote::BOTTOM); DWORD at = (DWORD)g_main->StackLimit; if (at < low || at >= top || top - low > 64u << 20) return;
    static DWORD page[1024]; for (bool any = false; at < top && !any; any ? 0 : at += 4096) { if (!crashnote::get(at, page, sizeof page)) return; for (DWORD x : page) if (x) { any = true; break; } } logf_("the main thread has used %lu of the %lu KB of its stack at most", (top - at) >> 10, (top - low) >> 10); }
static bool carry() { const bool soon = session::saver(g_box); if (writer::g_to && g_box && g_box->picture) { const DWORD now = GetTickCount() - g_born; if (!g_first) g_first = due::stamp(now); found(guests::watch(g_dir, now - g_first, logf_)); depth(); } return soon; } static void finish(bool last = false) { last ? writer::drain(true) : writer::finish(); session::save(g_box); } // finish: the program ends, and our thread with it
static void came(session::Step s) { if (!g_box || g_box->steps >> s & 1) return; g_box->steps |= 1u << s; if (s == session::GRAPHICS) session::mark(g_box, steps::GRAPHICS); }
// Our entry in a table of functions that belongs to dxgi and not to one object. Overlays look into the same table: Steam's writes its jump over the beginning of whatever stands there whenever a swap chain is made, and keeps ONE way to the real function for all. If it finds ours there with the second swap chain, each picture goes round between it and us until the stack is full (docs/architecture.md). So ours is not in the table while one is being made: it finds dxgi's own again, which it has already.
struct Entry { void* ours; void** slot; void* volatile real;
    bool aside() { if (!slot || *slot != ours) return false; return patchPtr(slot, real) != 0; } // false: not there yet, or somebody stands over us, whose way down is ours: then nothing may move
    bool put(void** s, bool was) { if (!was && s == slot) return false; void* o = *s; if (o == ours) return false; real = o; if (!patchPtr(s, ours)) return false; slot = s; return true; } };
static void** table(void* object, int n) { return &(*(void***)object)[n]; }
static HRESULT STDMETHODCALLTYPE hPresent(IDXGISwapChain*, UINT, UINT); static HRESULT STDMETHODCALLTYPE hCreateSC(IDXGIFactory*, IUnknown*, DXGI_SWAP_CHAIN_DESC*, IDXGISwapChain**);
static Entry g_present = {(void*)hPresent}, g_create = {(void*)hCreateSC};
static struct { volatile DWORD thread; IDXGISwapChain* volatile sc; } g_in; // who is below us now. With two threads that draw one can take the other's place here; then a circle is seen one round later
static HRESULT circle(IDXGISwapChain* sc, UINT i, UINT fl) { // the same picture comes to us a second time, out of itself: there is no way down to dxgi's Present any more. Its younger sister is another function with another way, so the picture goes there
    static bool told; IDXGISwapChain1* s = 0; HRESULT h = sc->QueryInterface(__uuidof(IDXGISwapChain1), (void**)&s); const bool ok = SUCCEEDED(h) && s;
    if (!told) { told = true; logf_(ok ? "Present leads back to us: another program has hooked us as well. Pictures go another way" : "Present leads back to us, and there is no other way for the pictures: nothing can be seen. Switch overlays off"); }
    if (!ok) return S_OK; DXGI_PRESENT_PARAMETERS p = {}; h = s->Present1(i, fl, &p); s->Release(); return h; }
static HRESULT STDMETHODCALLTYPE hPresent(IDXGISwapChain* sc, UINT i, UINT fl) {
    const DWORD me = __readfsdword(0x24); if (g_in.thread == me && g_in.sc == sc) return circle(sc, i, fl);
    if (g_box) { if (!g_box->picture) session::mark(g_box, steps::PICTURE); g_box->picture = (GetTickCount() - g_born) | 1; }
    if (!(fl & DXGI_PRESENT_TEST)) { Use u; if (u.c) u.c->present(sc); }
    g_in.sc = sc; g_in.thread = me; const HRESULT h = ((PresentFn)g_present.real)(sc, i, fl); g_in.thread = 0; return h;
}
static HRESULT STDMETHODCALLTYPE hCreateSC(IDXGIFactory* f, IUnknown* d, DXGI_SWAP_CHAIN_DESC* desc, IDXGISwapChain** out) {
    const bool had = g_present.slot, was = g_present.aside();
    HRESULT h = ((CreateSCFn)g_create.real)(f, d, desc, out); driverask::tell(logf_); const bool ok = SUCCEEDED(h) && out && *out;
    if (ok && g_present.put(table(*out, 8), was)) { if (had) logf_("Present hooked again, for another swap chain (%lx)", h); else logf_("Present hooked"); came(session::GRAPHICS); }
    else if (was) g_present.put(g_present.slot, true);
    return h;
}
static HRESULT WINAPI hCreateFac(REFIID r, void** out) {
    session::fine(g_box, parts::GRAPHICS); driverask::start(g_dir, logf_);
    const bool had = g_create.slot, was = g_create.aside(); HRESULT h = oCreateFac(r, out);
    if (SUCCEEDED(h) && out && *out && g_create.put(table(*out, 10), was)) { if (!had) logf_("DXGI factory hooked"); } else if (was) g_create.put(g_create.slot, true);
    return h;
}
typedef SHORT (WINAPI *KeyFn)(int); typedef BOOL (WINAPI *KbdFn)(PBYTE);
static KeyFn oAsync, oKey; static KbdFn oKbd;
static bool padHolds(int vk) { Use u; return u.c && u.c->holds(vk); }
static SHORT WINAPI hAsync(int vk) { SHORT v = oAsync(vk); return padHolds(vk) ? (SHORT)(v | 0x8000) : v; }
static SHORT WINAPI hKey(int vk) { SHORT v = oKey(vk); return padHolds(vk) ? (SHORT)(v | 0x8000) : v; }
static BOOL WINAPI hKbd(PBYTE k) { BOOL r = oKbd(k); if (r) for (int i = 0; i < 256; i++) if (padHolds(i)) k[i] |= 0x80; return r; }
// Wine re-syncs with the physical keyboard on focus/enter events and releases keys the pad is still holding.
// Drop those key-ups; ours carry TAG and always pass.
typedef BOOL (WINAPI *PeekFn)(LPMSG, HWND, UINT, UINT, UINT);
static PeekFn oPeek;
static BOOL WINAPI hPeek(LPMSG m, HWND h, UINT a, UINT b, UINT f) {
    BOOL r = oPeek(m, h, a, b, f); if (g_box) { g_box->loop = GetTickCount() - g_born; if (r && m->message == WM_QUIT) { if (!g_box->leaving) session::mark(g_box, steps::QUIT); g_box->leaving = 1; } } // it draws no pictures in a small window, but it looks for messages; and what breaks after this one broke while closing
    if (r && (f & PM_REMOVE) && (m->message == WM_KEYUP || m->message == WM_SYSKEYUP)) {
        Use u; if (u.c && u.c->holds((int)m->wParam) && (ULONG_PTR)GetMessageExtraInfo() != u.c->tag) m->message = WM_NULL;
    }
    return r;
}
static BOOL WINAPI hSetCur(int x, int y) { g_lastRecentre = GetTickCount(); return oSetCur(x, y); }

static void* hookImport(const char* dll, const char* fn, void* repl) {
    BYTE* b = (BYTE*)GetModuleHandleA(0); auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew);
    auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    if (!dir.VirtualAddress) return 0;
    for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(b + dir.VirtualAddress); d->Name; d++) {
        if (_stricmp((char*)b + d->Name, dll) || !d->OriginalFirstThunk) continue;
        auto n = (IMAGE_THUNK_DATA*)(b + d->OriginalFirstThunk), a = (IMAGE_THUNK_DATA*)(b + d->FirstThunk);
        for (; n->u1.AddressOfData; n++, a++) {
            if (IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal)) continue;
            if (!strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(b + n->u1.AddressOfData))->Name, fn)) {
                void* o = patchPtr((void**)&a->u1.Function, repl); logf_("import %s!%s %s", dll, fn, o ? "hooked" : "FAILED"); return o;
            }
        }
    }
    logf_("import %s!%s not found", dll, fn); return 0;
}

// ---------- when the game ends badly ----------
// The client sets a handler of its own for crashes, which writes its files, calls ReportFault and ends the process. Ours stands before it in the same place: a note for a problem report (crashnote.h), then the client's, or Windows', goes on exactly as before. It is there from the first moment on, also while the client has none yet.
typedef LPTOP_LEVEL_EXCEPTION_FILTER Filter; static Filter volatile g_theirs;
static LONG WINAPI hFilter(EXCEPTION_POINTERS* p) { crashnote::leave(); over(); crashnote::note(p); finish(); const Filter f = g_theirs; const LONG r = f ? f(p) : EXCEPTION_CONTINUE_SEARCH; if (r == EXCEPTION_CONTINUE_EXECUTION) over(false); if (r == EXCEPTION_CONTINUE_EXECUTION && g_box && g_box->end == session::CRASHED) { g_box->end = session::RUNNING; finish(); } return r; }
static Filter WINAPI hSetFilter(Filter f) { return (Filter)InterlockedExchangePointer((void* volatile*)&g_theirs, (void*)f); }
typedef BOOL (WINAPI *EndFn)(HANDLE, UINT); static EndFn oEnd;
static BOOL WINAPI hEnd(HANDLE h, UINT code) { if (h == GetCurrentProcess() || GetProcessId(h) == GetCurrentProcessId()) over(), crashnote::note(0, true, (DWORD)__builtin_return_address(0), code), finish(); return oEnd(h, code); } // a check of the client has failed, or abort()
// Funcom's launcher has its own ways to deal with a crash, too, and may end in good order after one. So that the guard (guard.h) still hears of it, the same places are watched there, from the moment on that our part goes in. Nothing is changed in what happens: only the box gets what it was, and whether it was in our part: the launcher's thread while it was there, a thread of ours, or code of ours.
static bool g_patcher; static HMODULE g_part; typedef void (WINAPI *ExitFn)(UINT); static ExitFn oExit;
static bool inOurs(DWORD a) { MEMORY_BASIC_INFORMATION r; HMODULE me = 0; GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCSTR)&inOurs, &me); return a && VirtualQuery((void*)a, &r, sizeof r) && r.Type == MEM_IMAGE && r.AllocationBase && (r.AllocationBase == me || r.AllocationBase == g_part); }
static DWORD inPart() { // where in our part is the thread that asks? 0: it is not in it. 8: it is one of ours
    if (GetCurrentThreadId() == g_box->main) return g_box->place; static const auto ask = (LONG(NTAPI*)(HANDLE, int, void*, ULONG, ULONG*))(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQueryInformationThread"); DWORD start = 0; return ask && ask(GetCurrentThread(), 9, &start, 4, 0) >= 0 && inOurs(start) ? 8 : 0; }
static void fell(DWORD end, EXCEPTION_POINTERS* p, DWORD code = 0) { if (!session::whole(g_box) || g_box->end != session::RUNNING) return; const EXCEPTION_RECORD* r = p ? p->ExceptionRecord : 0; g_box->code = r ? r->ExceptionCode : code; if (!g_box->stage) { const DWORD at = inPart(); g_box->stage = at ? at : r && inOurs((DWORD)r->ExceptionAddress) ? 8 : 0; } if (guard::fell(g_box->part, false, g_box->stage)) session::code(g_box, 106); g_box->end = end; finish(); }
static LONG WINAPI lFilter(EXCEPTION_POINTERS* p) { const bool first = g_box && g_box->end == session::RUNNING; fell(session::CRASHED, p); const Filter f = g_theirs; const LONG r = f ? f(p) : EXCEPTION_CONTINUE_SEARCH; if (r == EXCEPTION_CONTINUE_EXECUTION && first && g_box->end == session::CRASHED) { g_box->end = session::RUNNING; g_box->stage = g_box->code = 0; finish(); } return r; }
static bool error(UINT code) { return code == 3 || code >> 28 == 0xC || code == 0x40000015; } // what abort() and Windows end a program with. Any other number is the launcher's own affair
static BOOL WINAPI lEnd(HANDLE h, UINT code) { if (session::whole(g_box) && (h == GetCurrentProcess() || GetProcessId(h) == GetCurrentProcessId())) { if (error(code) || inPart()) fell(session::ITSELF, 0, code); else if (g_box->end == session::RUNNING) g_box->end = session::CLOSED, finish(); } return oEnd(h, code); }
static void WINAPI lExit(UINT code) { if (error(code)) fell(session::ITSELF, 0, code); oExit(code); }
static void guarded() { if (!session::whole(g_box)) return; g_patcher = true; oEnd = TerminateProcess; oExit = ExitProcess; hookImport("KERNEL32.dll", "SetUnhandledExceptionFilter", (void*)hSetFilter); if (Filter was = SetUnhandledExceptionFilter(lFilter); was != lFilter) InterlockedCompareExchangePointer((void* volatile*)&g_theirs, (void*)was, 0); hookImport("KERNEL32.dll", "TerminateProcess", (void*)lEnd); hookImport("KERNEL32.dll", "ExitProcess", (void*)lExit); }
static void closes() { // in the launcher: the process ends in good order, or so it says
    if (const DWORD at = session::whole(g_box) ? inPart() : 0) { if (!g_box->stage) g_box->stage = at; session::code(g_box, 106); g_box->end = session::ITSELF; } else { g_box->end = session::CLOSED; if (session::whole(g_box) && !g_box->place) g_box->stage = 0; /* somebody has dealt with it, and it went on */ } }
extern "C" DWORD WINAPI ReportFault(void* p, DWORD) { if (g_patcher) fell(session::CRASHED, (EXCEPTION_POINTERS*)p); else { crashnote::note((EXCEPTION_POINTERS*)p); logf_("client reported a crash"); finish(); } return 3; /* frrvErr */ }

// ---------- live reload ----------
enum Swap { DONE, AGAIN, REFUSED }; // AGAIN: the file could not be had, which a virus scanner or a copy that is still going on can do for a moment
static Swap swapCore(int n, bool tell) { // tell: the first try; those after it say nothing of their own
    char src[MAX_PATH + 32], name[48], live[MAX_PATH + 80];
    snprintf(src, sizeof src, "%sswlpad_core.dll", g_dir); snprintf(name, sizeof name, "swlpad_%lu_%d.dll", GetCurrentProcessId(), n);
    if (!copies::make(g_dir, src, name, live, sizeof live)) { if (tell) logf_("core: copy failed (%lu)", GetLastError()); return AGAIN; } // a copy runs, so the original can be replaced
    HMODULE m = LoadLibraryA(live); const DWORD why = GetLastError(); StartFn start = m ? (StartFn)GetProcAddress(m, "swlpad_start") : 0;
    if (!start) { if (tell) logf_("core: new build won't load (%lu), keeping the current one", why); if (m) FreeLibrary(m); DeleteFileA(live); return m ? REFUSED : AGAIN; }
    auto abi = (const int*)GetProcAddress(m, "swlpad_abi"); if (abi && *abi != SWLPAD_ABI) { logf_("core: version mismatch, restart the game to update the loader"); give(205, parts::CORE); FreeLibrary(m); DeleteFileA(live); return REFUSED; } // before the one that runs is stopped. Cores up to 0.1.0-pre.11 do not say it here; they are asked below
    static HMODULE curMod; static char curFile[MAX_PATH + 80];
    AcquireSRWLockExclusive(&g_lock); const Core* old = g_core; g_core = 0; ReleaseSRWLockExclusive(&g_lock);
    if (old) { if (old->stop()) { FreeLibrary(curMod); DeleteFileA(curFile); } else { logf_("core: old thread stuck, leaving it loaded"); give(207, parts::PUTBACK); } }
    static Host host = {SWLPAD_ABI, g_dir, logf_, &g_lastRecentre};
    const Core* c = start(&host);
    if (!c || c->abi != SWLPAD_ABI) { logf_("core: version mismatch, restart the game to update the loader"); give(205, parts::CORE); FreeLibrary(m); curMod = 0; return REFUSED; }
    curMod = m; lstrcpynA(curFile, live, sizeof curFile);
    AcquireSRWLockExclusive(&g_lock); g_core = c; ReleaseSRWLockExclusive(&g_lock);
    logf_("core: %s (built %s)", old ? "RELOADED" : "started", c->build); return DONE;
}
static DWORD WINAPI notHere(void*) { // no core ever came, so there is nobody of ours who could draw. A small window over the game for 15 s, which takes neither the keyboard nor the mouse; the game does not wait for it
    HWND g = 0; for (int i = 0; i < 600; i++, Sleep(1000)) { DWORD p = 0; g = GetForegroundWindow(); GetWindowThreadProcessId(g, &p); RECT c; if (p == GetCurrentProcessId() && GetClientRect(g, &c) && c.right > 400) break; if (g_core) return 0; g = 0; } if (!g) return 0;
    RECT r = {}; GetWindowRect(g, &r); const int w = 640, h = 48; HWND m = CreateWindowExA(WS_EX_TOPMOST | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT, "STATIC", "SWL Enhanced could not start. Close the game and run its installer again.", WS_POPUP | WS_BORDER | SS_CENTER | SS_CENTERIMAGE, (r.left + r.right - w) / 2, r.top + 60, w, h, 0, 0, 0, 0); if (!m) return 0;
    ShowWindow(m, SW_SHOWNOACTIVATE); logf_("core: none has started, the player was told"); for (DWORD t = GetTickCount(); GetTickCount() - t < 15000 && !g_core; Sleep(50)) { MSG q; while (PeekMessageA(&q, m, 0, 0, PM_REMOVE)) DispatchMessageA(&q); } DestroyWindow(m); return 0;
}
static DWORD WINAPI watchThread(void*) {
    copies::sweep(g_dir); session::trim(g_dir); char src[MAX_PATH + 32]; snprintf(src, sizeof src, "%sswlpad_core.dll", g_dir); FILETIME seen = {}, had = {}; int tries = 0, looks = 0; bool ever = false, told = false; auto missing = [&] { if (ever || told) return; told = true; if (HANDLE t = CreateThread(0, 0, notHere, 0, 0, 0)) CloseHandle(t); };
    if (GetFileAttributesA(src) == INVALID_FILE_ATTRIBUTES) { logf_("core: swlpad_core.dll is not there (%lu). A virus scanner may have taken it", GetLastError()); give(204, parts::CORE); }
    for (int n = 0;; Sleep(500)) {
        WIN32_FILE_ATTRIBUTE_DATA a; if (g_box) g_box->alive = GetTickCount() - g_born; stands();
        if (!GetFileAttributesExA(src, GetFileExInfoStandard, &a)) { if (++looks == 20) missing(); continue; } looks = 0; if (!CompareFileTime(&a.ftLastWriteTime, &seen)) continue;
        if (CompareFileTime(&a.ftLastWriteTime, &had)) { had = a.ftLastWriteTime; tries = 0; }
        const DWORD before = g_box ? g_box->cores : 0; if (!tries) session::sure(g_box, steps::CORE | steps::BEGINS, before); // once for all tries, or they would fill the ring of steps
        const Swap did = swapCore(n++, !tries); if (did == AGAIN && ++tries < 10) continue; // at the next looks, for 5 s
        session::sure(g_box, did == DONE ? steps::CORE : steps::CORE | steps::FAILED, before);
        seen = a.ftLastWriteTime; if (did == DONE) { if (tries) logf_("core: came with try %d", tries + 1); ever = true; came(session::CORE); session::fine(g_box, parts::CORE); if (g_box) g_box->cores++; } else { if (did == AGAIN) logf_("core: given up after %d tries. A virus scanner may hold it", tries); missing(); }
    }
}

static void about() { // for whoever reads the log
    HMODULE n = GetModuleHandleA("ntdll.dll"); if (auto wine = (const char*(__cdecl*)())GetProcAddress(n, "wine_get_version")) { logf_("Wine %s", wine()); return; }
    OSVERSIONINFOW v = {}; v.dwOSVersionInfoSize = sizeof v; if (auto f = (LONG(WINAPI*)(OSVERSIONINFOW*))GetProcAddress(n, "RtlGetVersion"); f && !f(&v)) logf_("Windows %lu.%lu.%lu", v.dwMajorVersion, v.dwMinorVersion, v.dwBuildNumber);
}
// Funcom's launcher: our part there is a DLL of its own. All on a thread of ours, nothing of the launcher waits for it. Is it left out, the launcher is as without us, and swlpad_launcher.log says why; whether it may go in, after a start that ended badly, is decided in guard.h.
static DWORD WINAPI launcherThread(void*) {
    char p[MAX_PATH + 32], id[run::ID]; copies::sweep(g_dir); if (!updater::gameRuns() || chatfiles::whose(g_dir) == chatfiles::SILENT) chatfiles::gone(g_dir); /* what a game that crashed, or hangs, has left of its chat; here, so that it goes also when our part stays out */ run::fresh(id); g_born = GetTickCount(); const bool alone = session::turnOnce(g_dir, session::LAUNCHER); if (alone) g_box = session::begin(g_dir, "ClientPatcher.exe", id, session::LAUNCHER); writer::start(0, carry); // before our part is touched: whatever becomes of it, the box says how far it came
    auto log = [&] { char l[MAX_PATH + 32]; snprintf(l, sizeof l, "%sswlpad_launcher.log", g_dir); const HANDLE h = writer::open(l, alone); run::head(h, g_dir, id, "launcher"); writer::g_to = h; }; auto end = [] { writer::drain(); return (DWORD)0; }; // our part has not run, so the log is the loader's
    snprintf(p, sizeof p, "%sswlpad.ini", g_dir); if (!GetPrivateProfileIntA("Settings", "Launcher", 1, p)) { log(); logf_("our part stays out, as Launcher=0 in swlpad.ini says"); return end(); }
    session::sure(g_box, steps::PANELDLL | steps::BEGINS); auto failed = [&](DWORD why) { session::sure(g_box, steps::PANELDLL | steps::FAILED, why); give(101); if (session::whole(g_box)) g_box->part = session::UNKNOWN; session::save(g_box); return end(); };
    snprintf(p, sizeof p, "%sswlpad_launcher.dll", g_dir); WIN32_FILE_ATTRIBUTE_DATA a = {}; const bool there = GetFileAttributesExA(p, GetFileExInfoStandard, &a); DWORD why = GetLastError();
    { const bool box = session::whole(g_box); session::Box w; const bool had = session::read(g_dir, box ? 1 : 0, &w, session::LAUNCHER) && w.size >= sizeof w; const ULONGLONG when = (ULONGLONG)a.ftLastWriteTime.dwHighDateTime << 32 | a.ftLastWriteTime.dwLowDateTime; DWORD host = 0; { char e[MAX_PATH] = ""; WIN32_FILE_ATTRIBUTE_DATA x; GetModuleFileNameA(0, e, MAX_PATH); if (GetFileAttributesExA(e, GetFileExInfoStandard, &x)) host = (x.ftLastWriteTime.dwLowDateTime ^ x.ftLastWriteTime.dwHighDateTime ^ x.nFileSizeLow) | 1; }
        const guard::Before before = {had, had && w.partTime == when && w.partSize == a.nFileSizeLow && w.host == host, had && session::running(w), w.end == session::CLOSED, w.part, w.bad, w.stage}; const guard::Now now = guard::next(before);
        if (!box) { if (there && !now.load) { log(); logf_("our part stays out, as at the start before. No note of this start could be made, as another program has our files open"); return end(); } } else { g_box->partTime = when; g_box->partSize = a.nFileSizeLow; g_box->host = host; g_box->bad = now.bad; g_box->part = now.load ? session::TRIED : session::LEFT; if (!now.load && !now.fell) g_box->asked = w.asked; session::save(g_box); // in the file before anything of ours can go wrong
        if (there && !now.load) { log(); if (now.fell) logf_("the last start of the launcher with our part did not end well (%s, where it was: %lu). That was number %lu in a row", w.part == session::BAD ? "it stood or was slow" : w.end == session::CRASHED ? "it crashed" : w.end == session::ITSELF ? "it ended itself after an error" : "it crashed or was ended from outside", w.stage, now.bad); if (now.fell) give(w.part == session::BAD ? 103 : 106); logf_(now.bad < guard::TIMES ? "so our part is left out this time, and tried again at the next start" : "so our part stays out until there is another version, or /padlauncher in the game"); session::sure(g_box, steps::PANELDLL | steps::FAILED); give(101); return end(); } } }
    if (!there) { log(); logf_("our part is not loaded: swlpad_launcher.dll is not there (%lu). A virus scanner may have taken it", why); return failed(why); }
    char name[64], live[MAX_PATH + 80]; snprintf(name, sizeof name, "swlpad_launcher_%lu_%lx_0.dll", GetCurrentProcessId(), g_born);
    if (!copies::make(g_dir, p, name, live, sizeof live)) { why = GetLastError(); log(); logf_("our part is not loaded: its copy in swlpad/run could not be made (%lu)", why); return failed(why); } // a copy here, too: an update can then be put in place while the launcher is open
    SetThreadErrorMode(SEM_FAILCRITICALERRORS | SEM_NOOPENFILEERRORBOX, 0); guarded(); const HMODULE m = g_part = LoadLibraryA(live); if (!m) { why = GetLastError(); DeleteFileA(live); log(); logf_("our part is not loaded: Windows refuses swlpad_launcher.dll (%lu)", why); return failed(why); } // no box from Windows about a broken file
    auto run_ = (void (*)(const char*))GetProcAddress(m, "swlpad_launcher"); if (!run_) { why = GetLastError(); log(); logf_("our part is not loaded: swlpad_launcher.dll is another file than ours (%lu)", why); return failed(why); }
    session::sure(g_box, steps::PANELDLL); run_(g_dir); return 0;
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD why, void* ends) {
    if (why == DLL_PROCESS_DETACH && ends && g_plays && (!g_box || g_box->end == session::RUNNING)) { const chatfiles::Has has = chatfiles::whose(g_dir); if (has == chatfiles::OURS || has == chatfiles::SILENT || (has == chatfiles::NOBODY && g_game)) chatfiles::gone(g_dir); } if (why == DLL_PROCESS_DETACH && ends) over(); // the game closes. Not by who came first: a game that took over from one that hung has no box, and one that woke up again has nothing to take away. Not when the launcher closes: a game may be running, and it is its chat
    if (why == DLL_PROCESS_DETACH && ends && g_box && g_box->end == session::RUNNING) { g_box->alive = GetTickCount() - g_born; if (!g_game) closes(); else g_box->end = session::CLOSED; } // the process ends in its own way. A crash is noted already and comes through here too
    if (why == DLL_PROCESS_DETACH && ends) finish(true); // last, so that the end is in the file; all other threads are gone already
    if (why == DLL_PROCESS_DETACH) crashnote::g_over = true; // what other DLLs do after us is not the game's end any more
    if (why != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(h);
    char exe[MAX_PATH] = ""; GetModuleFileNameA(0, exe, MAX_PATH); const char* own = strrchr(exe, '\\');
    copies::folder(h, g_dir);
    if (!lstrcmpiA(own ? own + 1 : exe, "ClientPatcher.exe")) { if (HANDLE t = CreateThread(0, 0, launcherThread, 0, 0, 0)) CloseHandle(t); return TRUE; } // Funcom's launcher asks for this DLL too. No core and no addons there: they would start, read the controller and end without a picture, which looked like a start that failed
    g_plays = true; g_born = GetTickCount(); g_place = holder::area(g_dir, &g_keeps); over(false); /* an earlier game may have had the same number */ g_main = (const NT_TIB*)NtCurrentTeb(); const bool alone = session::turn(g_dir); char p[MAX_PATH + 16]; snprintf(p, sizeof p, "%sswlpad.log", g_dir); const HANDLE log = writer::open(p, alone); char id[run::ID]; run::take(id); run::head(log, g_dir, id, "game"); writer::g_to = log; // "a": another game runs, and its log is not ours to empty
    logf_("swlpad loaded in %s", exe); about();
    if (!lstrcmpiA(own ? own + 1 : exe, "SecretWorldLegends.exe")) logf_("this is the game's DirectX 9 program: nothing of ours can be drawn in it, and Perf has nothing to do. Choose DirectX 11 in the options of the launcher"), g_nine = true;
    if (alone) { g_game = true; chatfiles::gone(g_dir); g_box = session::begin(g_dir, own ? own + 1 : exe, id); crashnote::prepare(g_dir, g_box); } else if (chatfiles::whose(g_dir) == chatfiles::SILENT) chatfiles::gone(g_dir); // two games at once: the first one keeps its files, as long as it lives
    if (hookImport("KERNEL32.dll", "SetUnhandledExceptionFilter", (void*)hSetFilter)) g_theirs = SetUnhandledExceptionFilter(hFilter); oEnd = (EndFn)hookImport("KERNEL32.dll", "TerminateProcess", (void*)hEnd);
    oCreateFac = (CreateFacFn)hookImport("dxgi.dll", "CreateDXGIFactory", (void*)hCreateFac);
    oSetCur = (SetCurFn)hookImport("USER32.dll", "SetCursorPos", (void*)hSetCur);
    oAsync = (KeyFn)hookImport("USER32.dll", "GetAsyncKeyState", (void*)hAsync);
    oKey = (KeyFn)hookImport("USER32.dll", "GetKeyState", (void*)hKey);
    oKbd = (KbdFn)hookImport("USER32.dll", "GetKeyboardState", (void*)hKbd);
    oPeek = (PeekFn)hookImport("USER32.dll", "PeekMessageA", (void*)hPeek); if (oPeek) session::fine(g_box, parts::MESSAGES); if (g_nine) give(206, parts::GRAPHICS);
    writer::g_see = strange; writer::start(log, carry); CloseHandle(CreateThread(0, 0, watchThread, 0, 0, 0));
    return TRUE;
}
