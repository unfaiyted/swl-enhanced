// swlpad loader: stands in for faultrep.dll (the client only imports ReportFault), owns every hook,
// and hot-swaps swlpad_core.dll whenever the file changes. Keep this small: changing it needs a game restart.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dxgi.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include "host.h"
#include "copies.h"

static char g_dir[MAX_PATH];
static FILE* g_log;
static void logf_(const char* f, ...) {
    if (!g_log) return;
    SYSTEMTIME t; GetLocalTime(&t);
    fprintf(g_log, "%02d:%02d:%02d.%03d ", t.wHour, t.wMinute, t.wSecond, t.wMilliseconds);
    va_list a; va_start(a, f); vfprintf(g_log, f, a); va_end(a);
    fputc('\n', g_log); fflush(g_log);
}

static volatile DWORD g_lastRecentre; // the client re-centres the cursor while in reticle mode
static const Core* g_core; static SRWLOCK g_lock = SRWLOCK_INIT;
// Holds the core in place for one short call. Never call back into the game or Windows' message pump inside it.
struct Use { const Core* c; Use() { AcquireSRWLockShared(&g_lock); c = g_core; } ~Use() { ReleaseSRWLockShared(&g_lock); } };

// ---------- hooks ----------
static void* patchPtr(void** slot, void* repl) {
    DWORD o; void* old = *slot; if (old == repl) return 0;
    if (!VirtualProtect(slot, sizeof(void*), PAGE_READWRITE, &o)) return 0;
    *slot = repl; VirtualProtect(slot, sizeof(void*), o, &o); return old;
}
typedef HRESULT (STDMETHODCALLTYPE *PresentFn)(IDXGISwapChain*, UINT, UINT);
typedef HRESULT (STDMETHODCALLTYPE *CreateSCFn)(IDXGIFactory*, IUnknown*, DXGI_SWAP_CHAIN_DESC*, IDXGISwapChain**);
typedef HRESULT (WINAPI *CreateFacFn)(REFIID, void**);
typedef BOOL (WINAPI *SetCurFn)(int, int);
static PresentFn oPresent; static CreateSCFn oCreateSC; static CreateFacFn oCreateFac; static SetCurFn oSetCur;

static HRESULT STDMETHODCALLTYPE hPresent(IDXGISwapChain* sc, UINT i, UINT fl) {
    if (!(fl & DXGI_PRESENT_TEST)) { Use u; if (u.c) u.c->present(sc); }
    return oPresent(sc, i, fl);
}
static HRESULT STDMETHODCALLTYPE hCreateSC(IDXGIFactory* f, IUnknown* d, DXGI_SWAP_CHAIN_DESC* desc, IDXGISwapChain** out) {
    HRESULT h = oCreateSC(f, d, desc, out);
    if (SUCCEEDED(h) && out && *out) if (void* o = patchPtr(&(*(void***)*out)[8], (void*)hPresent)) { oPresent = (PresentFn)o; logf_("Present hooked"); }
    return h;
}
static HRESULT WINAPI hCreateFac(REFIID r, void** out) {
    HRESULT h = oCreateFac(r, out);
    if (SUCCEEDED(h) && out && *out) if (void* o = patchPtr(&(*(void***)*out)[10], (void*)hCreateSC)) { oCreateSC = (CreateSCFn)o; logf_("DXGI factory hooked"); }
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
    BOOL r = oPeek(m, h, a, b, f);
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

extern "C" DWORD WINAPI ReportFault(void*, DWORD) { logf_("client reported a crash"); return 3; /* frrvErr */ }

// ---------- live reload ----------
static bool swapCore(int n) {
    char src[MAX_PATH + 32], name[48], live[MAX_PATH + 80];
    snprintf(src, sizeof src, "%sswlpad_core.dll", g_dir); snprintf(name, sizeof name, "swlpad_%lu_%d.dll", GetCurrentProcessId(), n);
    if (!copies::make(g_dir, src, name, live, sizeof live)) { logf_("core: copy failed (%lu)", GetLastError()); return false; } // a copy runs, so the original can be replaced
    HMODULE m = LoadLibraryA(live); StartFn start = m ? (StartFn)GetProcAddress(m, "swlpad_start") : 0;
    if (!start) { logf_("core: new build won't load (%lu), keeping the current one", GetLastError()); if (m) FreeLibrary(m); DeleteFileA(live); return false; }
    static HMODULE curMod; static char curFile[MAX_PATH + 80];
    AcquireSRWLockExclusive(&g_lock); const Core* old = g_core; g_core = 0; ReleaseSRWLockExclusive(&g_lock);
    if (old) { if (old->stop()) { FreeLibrary(curMod); DeleteFileA(curFile); } else logf_("core: old thread stuck, leaving it loaded"); }
    static Host host = {SWLPAD_ABI, g_dir, logf_, &g_lastRecentre};
    const Core* c = start(&host);
    if (!c || c->abi != SWLPAD_ABI) { logf_("core: version mismatch, restart the game to update the loader"); FreeLibrary(m); curMod = 0; return false; }
    curMod = m; lstrcpynA(curFile, live, sizeof curFile);
    AcquireSRWLockExclusive(&g_lock); g_core = c; ReleaseSRWLockExclusive(&g_lock);
    logf_("core: %s (built %s)", old ? "RELOADED" : "started", c->build); return true;
}
static DWORD WINAPI watchThread(void*) {
    copies::sweep(g_dir); char src[MAX_PATH + 32]; snprintf(src, sizeof src, "%sswlpad_core.dll", g_dir); FILETIME seen = {};
    if (GetFileAttributesA(src) == INVALID_FILE_ATTRIBUTES) logf_("core: swlpad_core.dll is not there (%lu). A virus scanner may have taken it", GetLastError());
    for (int n = 0;; Sleep(500)) {
        WIN32_FILE_ATTRIBUTE_DATA a;
        if (!GetFileAttributesExA(src, GetFileExInfoStandard, &a) || !CompareFileTime(&a.ftLastWriteTime, &seen)) continue;
        seen = a.ftLastWriteTime; swapCore(n++);
    }
}

static void about() { // for whoever reads the log
    HMODULE n = GetModuleHandleA("ntdll.dll"); if (auto wine = (const char*(__cdecl*)())GetProcAddress(n, "wine_get_version")) { logf_("Wine %s", wine()); return; }
    OSVERSIONINFOW v = {}; v.dwOSVersionInfoSize = sizeof v; if (auto f = (LONG(WINAPI*)(OSVERSIONINFOW*))GetProcAddress(n, "RtlGetVersion"); f && !f(&v)) logf_("Windows %lu.%lu.%lu", v.dwMajorVersion, v.dwMinorVersion, v.dwBuildNumber);
}
// Funcom's launcher: the controller there is a DLL of its own. Without it, with one that does not load, or with Launcher=0 nothing happens, and nobody is told.
static DWORD WINAPI launcherThread(void*) {
    char p[MAX_PATH + 32]; snprintf(p, sizeof p, "%sswlpad.ini", g_dir); if (!GetPrivateProfileIntA("Settings", "Launcher", 1, p)) return 0;
    copies::sweep(g_dir); snprintf(p, sizeof p, "%sswlpad_launcher.dll", g_dir); if (GetFileAttributesA(p) == INVALID_FILE_ATTRIBUTES) return 0;
    char name[64], live[MAX_PATH + 80]; snprintf(name, sizeof name, "swlpad_launcher_%lu_%lx_0.dll", GetCurrentProcessId(), GetTickCount()); if (!copies::make(g_dir, p, name, live, sizeof live)) return 0; // a copy here, too: an update can then be put in place while the launcher is open
    SetThreadErrorMode(SEM_FAILCRITICALERRORS | SEM_NOOPENFILEERRORBOX, 0); HMODULE m = LoadLibraryA(live); if (!m) { DeleteFileA(live); return 0; } // no box from Windows about a broken file
    if (auto run = (void (*)(const char*))GetProcAddress(m, "swlpad_launcher")) run(g_dir); return 0;
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD why, void*) {
    if (why != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(h);
    char exe[MAX_PATH] = ""; GetModuleFileNameA(0, exe, MAX_PATH); const char* own = strrchr(exe, '\\');
    copies::folder(h, g_dir);
    if (!lstrcmpiA(own ? own + 1 : exe, "ClientPatcher.exe")) { if (HANDLE t = CreateThread(0, 0, launcherThread, 0, 0, 0)) CloseHandle(t); return TRUE; } // Funcom's launcher asks for this DLL too. No core and no addons there: they would start, read the controller and end without a picture, which looked like a start that failed
    char p[MAX_PATH + 16]; snprintf(p, sizeof p, "%sswlpad.log", g_dir); g_log = fopen(p, "w");
    logf_("swlpad loaded in %s", exe); about();
    if (!lstrcmpiA(own ? own + 1 : exe, "SecretWorldLegends.exe")) logf_("this is the game's DirectX 9 program: nothing of ours can be drawn in it, and Perf has nothing to do. Choose DirectX 11 in the options of the launcher");
    oCreateFac = (CreateFacFn)hookImport("dxgi.dll", "CreateDXGIFactory", (void*)hCreateFac);
    oSetCur = (SetCurFn)hookImport("USER32.dll", "SetCursorPos", (void*)hSetCur);
    oAsync = (KeyFn)hookImport("USER32.dll", "GetAsyncKeyState", (void*)hAsync);
    oKey = (KeyFn)hookImport("USER32.dll", "GetKeyState", (void*)hKey);
    oKbd = (KbdFn)hookImport("USER32.dll", "GetKeyboardState", (void*)hKbd);
    oPeek = (PeekFn)hookImport("USER32.dll", "PeekMessageA", (void*)hPeek);
    CloseHandle(CreateThread(0, 0, watchThread, 0, 0, 0));
    return TRUE;
}
