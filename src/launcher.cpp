// The controller in Funcom's launcher (ClientPatcher.exe). A DLL of its own that the loader starts there and nowhere else; nothing of the core or the addons is in it.
// It presses only what the player presses (and once "Patch notes", to close that page: launch::Tidy; and Start, if the player has switched that on: launch::Starter): what and when is decided in launch.h. It reads places, numbers and yes/no of the launcher's Flash, never a text; no command line, no file but swlpad.ini and swlpad/update.txt, and it starts swlpad/swlpad_update.exe when the player wants the update, or has switched on "Update automatically" (AutoUpdate=1). At its start it asks GitHub for the versions of this mod (Updates=0: never) and sends nothing with that.
// With "Full client" it has the launcher fetch the clothes, weapons and figures that are missing, by the launcher's own functions, and holds Start back meanwhile (launcherextras.h; FetchExtras=0: never).
// Over the dead advertising field lies a panel of ours (launchdraw.h). What the mouse does on it never reaches the launcher.
// Two entries in the program's list of borrowed functions are ours while its window is there: UpdateLayeredWindow (a picture is ready) and GetCursorPos (only during a message of ours). Study: docs/client/launcher.md
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <windowsx.h>
#include <winhttp.h>
#include <shellapi.h>
#include <objbase.h>
#include <stdio.h>
#include <stdarg.h>
#include "launchdraw.h"
#include "launcherknown.h"
#include "hidpad.h"
#include "xpad.h"
#include "settings.h"
#include "updates.h"
#include "updater.h"
#include "firstminute.h"
#include "session.h"
#include "settingsfile.h"
#include "writer.h"
#include "due.h"
#include "guard.h"
#include "guests.h"
#include "launcherextras.h"

// The launcher's own thread, which draws its window, never waits for us: a line of the log (writer.h) and a piece of work (later, below) go into memory, and threads of ours do them
static DWORD g_main; static HANDLE g_wake;
static CRITICAL_SECTION g_logLock; static volatile LONG g_lines;
static void logf_(const char* f, ...) {
    const LONG n = InterlockedIncrement(&g_lines); if (n > 2000) return; if (n == 2000) f = "this was line 2000, and none come after it"; va_list a; va_start(a, f); writer::line(f, a); va_end(a); // into memory only: writer.h
}
static session::Box* g_box; // how far we came, for whoever looks afterwards (session.h); also for the next start of the launcher. Written by plain stores
static DWORD lived() { return session::whole(g_box) ? due::stamp(GetTickCount() - g_box->tick) : 0; }
static BYTE* g_base; static const LauncherKnown* g_known;
template <class T> static T& at(DWORD rva) { return *(T*)(g_base + rva); }

// ---------- is this the launcher we know ----------
static bool readable(const void* p, size_t n) { MEMORY_BASIC_INFORMATION m; if (!VirtualQuery(p, &m, sizeof m) || m.State != MEM_COMMIT || m.Protect & (PAGE_NOACCESS | PAGE_GUARD)) return false; return (BYTE*)p + n <= (BYTE*)m.BaseAddress + m.RegionSize; }
static bool inImage(const void* p) { return (BYTE*)p >= g_base && (BYTE*)p < g_base + g_known->size; }
static bool same(const BYTE* p, const char* hex) { auto d = [](char c) { return c <= '9' ? c - '0' : (c | 32) - 'a' + 10; }; size_t n = strlen(hex) / 2; if (!readable(p, n)) return false; for (size_t i = 0; i < n; i++) if (hex[i * 2] != '?' && p[i] != (d(hex[i * 2]) << 4 | d(hex[i * 2 + 1]))) return false; return true; }
static void** importSlot(const char* name) {
    auto nt = (IMAGE_NT_HEADERS*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew); auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT]; if (!dir.VirtualAddress) return 0;
    for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(g_base + dir.VirtualAddress); d->Name; d++) { if (_stricmp((char*)g_base + d->Name, "USER32.dll") || !d->OriginalFirstThunk) continue;
        auto n = (IMAGE_THUNK_DATA*)(g_base + d->OriginalFirstThunk), a = (IMAGE_THUNK_DATA*)(g_base + d->FirstThunk); for (; n->u1.AddressOfData; n++, a++) if (!IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal) && !strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(g_base + n->u1.AddressOfData))->Name, name)) return (void**)&a->u1.Function; }
    return 0;
}
static bool setSlot(void** s, void* v) { DWORD o; if (!VirtualProtect(s, sizeof v, PAGE_READWRITE, &o)) return false; InterlockedExchangePointer(s, v); VirtualProtect(s, sizeof v, o, &o); return true; }
static bool known() {
    auto nt = (IMAGE_NT_HEADERS*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew); if (nt->FileHeader.TimeDateStamp != g_known->stamp || nt->OptionalHeader.SizeOfImage != g_known->size) { logf_("another version of the launcher (%08lX): nothing is done here", nt->FileHeader.TimeDateStamp); return false; }
    for (auto& c : g_known->code) if (!same(g_base + c.at, c.bytes)) { logf_("this launcher is not as expected (%s): nothing is done here", c.what); return false; }
    if (importSlot("GetCursorPos") != &at<void*>(g_known->getCursorPos) || importSlot("UpdateLayeredWindow") != &at<void*>(g_known->updateLayered)) { logf_("this launcher is not as expected (its functions): nothing is done here"); return false; }
    return true;
}

// ---------- the controller, as its thread sees it ----------
static volatile LONG g_held, g_pressed, g_lx, g_ly, g_ry, g_pad /* 0 none, 1 with shapes, 2 with letters */, g_giveUp, g_off; static HWND volatile g_wnd;

// ---------- which controls are used in the game: Mode in swlpad.ini ----------
static char g_ini[MAX_PATH + 32]; static volatile LONG g_mode, g_installing /* by itself: 1 under way, 2 done, 3 did not work */; static bool g_unsaved; // unsaved: the file could not be changed
static int g_pictures; // ButtonPictures, as in the game; g_pad counts its kinds as pad::SHAPES and LETTERS do
static int iniNow(const char* key, int usual = 0) { // a number of [Settings], by the same rules as in the game: the last line with that name counts. Never on the launcher's own thread
    std::string t; plaintext::State s = plaintext::BUSY; for (int i = 0; i < 10 && (s = settingsfile::read(g_ini, &t, i > 5)) == plaintext::BUSY; i++) Sleep(20); if (s != plaintext::GOOD && settingsfile::read((std::string(g_ini) + ".bak").c_str(), &t, true) != plaintext::GOOD) return usual; /* what the game will put back */ return settingsfile::value(t.c_str(), "Settings", key, usual); }
static int modeNow() { int m = iniNow("Mode"); return m == 2 || m == 1 ? 2 : 0; /* 1: mouse and keyboard as well, with our hotbars */ }
template <class F> static bool edit(F lines) { // the game may run at the same time and change the same file: settingsfile.h. lines gets its text and a way to set one of [Settings]
    DWORD code; const char* why = settingsfile::change(g_ini, 2000, &code, [&](char* t, int cap) { bool ok = true; lines((const char*)t, [&](const char* key, const char* v) { ok = ok && pad::setIni(t, cap, "Settings", key, v); }); return ok; }); if (why) logf_("swlpad.ini was not changed: %s (%lu)", why, code); else if (code) logf_("swlpad.ini cannot be replaced (%lu), so it was written in its place", code); return !why; }
static bool setLine(const char* key, const char* v) { return edit([&](const char*, auto set) { set(key, v); }); }
static bool setMode(int m) { return edit([&](const char* t, auto set) { const bool setup = settingsfile::value(t, "Settings", "Setup", 0) == 1, before = settingsfile::value(t, "Settings", "Before", 0); set("Mode", m == 2 ? "2" : "0"); if (setup) set("Setup", "0"); if (before) set("Before", "0"); /* chosen by hand, so nothing goes back by itself when the controller is gone */ }) && modeNow() == m; } // whoever chooses here has answered "How do you want to play?", so the game does not ask it any more
static void ourButton() { const int to = g_mode == 2 ? 0 : 2; g_unsaved = !setMode(to); InterlockedExchange(&g_mode, modeNow()); logf_("our button: %s", g_unsaved ? "swlpad.ini could not be changed" : to == 2 ? "in the game its own controls" : "in the game the controller"); }
// "Update automatically": off until the player switches it on, here or in the game's settings. That click is what allows it; from the next start of the launcher on a new version is installed by itself (byItself, below)
static volatile LONG g_auto; static bool autoNow() { return iniNow("AutoUpdate") == 1; }
static void autoButton() { const bool to = !g_auto; g_unsaved = !edit([&](const char* t, auto set) { const bool none = to && !settingsfile::value(t, "Settings", "Updates", 1); set("AutoUpdate", to ? "1" : "0"); if (none) set("Updates", "1"); }) || autoNow() != to; InterlockedExchange(&g_auto, autoNow()); logf_("update automatically: %s", g_unsaved ? "swlpad.ini could not be changed" : to ? "on" : "off"); if (!to) if (HWND w = g_installing ? FindWindowW(L"swlpad-update", 0) : 0) PostMessageW(w, WM_CLOSE, 0, 0); } // what is under way stops, unless files are being changed already

// "Show news": Funcom's page at the start of the launcher. Off (LauncherNews=0) it is closed once; the launcher's own button opens it as ever
static launch::Tidy g_tidy; static volatile LONG g_tidyNow; static bool g_showNews; static bool newsNow() { return iniNow("LauncherNews") == 1; }
static void pageButton() { const bool to = !g_showNews; g_unsaved = !setLine("LauncherNews", to ? "1" : "0") || newsNow() != to; g_showNews = newsNow(); logf_("news at the start: %s", g_unsaved ? "swlpad.ini could not be changed" : g_showNews ? "on" : "off"); if (!g_unsaved) InterlockedExchange(&g_tidyNow, 1); }

// "Start by itself" (AutoStart=1): the panel counts down, then Start is pressed once. Switched on here it counts from the next start of the launcher on, switched off at once. hold: Shift or L1, see launch::Hold; looking: "Update automatically" is on and it is not settled yet whether something goes in
static launch::Starter g_starter; static bool g_start, g_startNow, g_brief, g_next /* switched on in this run */, g_clicked /* the player has pressed the mouse button, perhaps between two looks */; static volatile LONG g_hold, g_looking; static bool startNow() { return iniNow("AutoStart") == 1; }
// "Report a problem" (docs/report.md): a mode of the program that updates makes it, in a window of its own. After a game that did not close properly the panel asks once
static bool g_overReport; static int g_ask /* 1 the question is there, 2 the program did not start */, g_overAsk; static DWORD g_askAt;
static void report(bool asked) { DWORD why = 0; wchar_t dir[MAX_PATH] = L""; const DWORD n = GetModuleFileNameW(0, dir, MAX_PATH); if (wchar_t* e = n && n < MAX_PATH ? wcsrchr(dir, L'\\') : 0) *e = 0; HANDLE p = updater::start(dir, &why, asked ? L"report asked" : L"report"); if (p) CloseHandle(p); logf_(p ? "a report: its window opens" : "a report: swlpad_update.exe did not start (%lu)", why); g_ask = p ? 0 : 2; g_askAt = GetTickCount(); }
static void neverAsk() { g_unsaved = !setLine("AskReport", "0"); }
static DWORD g_offAt; // switched off in this run, and when: said for ten seconds
static void startButton() { const bool to = !g_start; g_unsaved = !setLine("AutoStart", to ? "1" : "0") || startNow() != to; /* the tick shows what the file says now */ g_start = startNow(); g_startNow = false; g_next = g_start; g_offAt = g_start ? 0 : due::stamp(GetTickCount()); logf_("start by itself: %s", g_unsaved ? "swlpad.ini could not be changed" : g_start ? "on, from the next time" : "off"); }

// ---------- is there a newer version ----------
// On a thread of its own, so that neither the launcher nor its Start button waits for it; one question at each start, and without a network nothing is said. One button opens the page of that version, the other is for updating, see below. Installed by itself is something only after the player has switched that on.
#define PAGE "https://github.com/unfaiyted/swl-enhanced"
static char g_newer[updates::TEXT], g_dir[MAX_PATH + 2]; static volatile LONG g_newsId, g_page, g_busy; static bool g_pretended, g_unfinished; // unfinished: the program that updates was ended while it changed files, and old and new ones may be mixed. newer: under g_logLock; newsId: counts its changes, 0 none; page: 1 opened, 2 no browser; busy: an update is asked about or runs; pretended: PretendUpdate in swlpad.ini
static void publish(const updates::Note& n, const char* mine, bool tests) { if (!updates::worth(n, mine, tests)) return; EnterCriticalSection(&g_logLock); const bool same = !strcmp(g_newer, n.version); strcpy(g_newer, n.version); LeaveCriticalSection(&g_logLock); if (!same) { InterlockedIncrement(&g_newsId); logf_("version %s is there, this is %s", n.version, mine); } }
static bool askGitHub(bool tests, char* out, DWORD cap) { // GitHub's answer about the releases; the User-Agent is the name of the mod, which the address has as well
    HMODULE lib = LoadLibraryExA("winhttp.dll", 0, LOAD_LIBRARY_SEARCH_SYSTEM32); if (!lib) return false;
#define F(n) auto n##_ = (decltype(&n))GetProcAddress(lib, #n); if (!n##_) return false;
    F(WinHttpOpen) F(WinHttpSetTimeouts) F(WinHttpConnect) F(WinHttpOpenRequest) F(WinHttpSendRequest) F(WinHttpReceiveResponse) F(WinHttpQueryHeaders) F(WinHttpReadData) F(WinHttpCloseHandle)
#undef F
    const wchar_t* host = L"api.github.com"; INTERNET_PORT port = INTERNET_DEFAULT_HTTPS_PORT; DWORD flags = WINHTTP_FLAG_SECURE;
#ifdef STANDIN
    { static char v[16]; GetEnvironmentVariableA("FAKE_NEWS", v, sizeof v); host = L"127.0.0.1"; port = (INTERNET_PORT)atoi(v); flags = 0; } // never the real one in a test
#endif
    HINTERNET s = WinHttpOpen_(L"swl-enhanced", 4 /* the proxy Windows is set to */, 0, 0, 0); if (!s) s = WinHttpOpen_(L"swl-enhanced", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, 0, 0, 0); if (!s) return false; WinHttpSetTimeouts_(s, 5000, 5000, 5000, 5000);
    DWORD n = 0, got = 0, code = 0, size = sizeof code; const DWORD begun = GetTickCount(); HINTERNET c = WinHttpConnect_(s, host, port, 0), r = c ? WinHttpOpenRequest_(c, L"GET", tests ? L"/repos/unfaiyted/swl-enhanced/releases?per_page=30" : L"/repos/unfaiyted/swl-enhanced/releases/latest", 0, 0, 0, flags) : 0;
    bool ok = r && WinHttpSendRequest_(r, 0, 0, 0, 0, 0, 0) && WinHttpReceiveResponse_(r, 0) && WinHttpQueryHeaders_(r, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, 0, &code, &size, 0) && code == 200;
    while (ok && n < cap - 1 && GetTickCount() - begun < 15000) { if (!WinHttpReadData_(r, out + n, cap - 1 - n, &got)) ok = false; if (!got) break; n += got; } out[n] = 0;
    if (r) WinHttpCloseHandle_(r); if (c) WinHttpCloseHandle_(c); WinHttpCloseHandle_(s); if (!ok) logf_("no answer about newer versions (%lu)", code); return ok;
}
// Is an update under way in a window of its own, or stopped half way? The launcher can be opened by hand meanwhile, or by that program itself, which then stays for two more seconds. The game must not start while files change places. Looked at four times a second by a thread of ours (works), and only while a start by itself is still to come
static bool updateRuns() {
    static DWORD looked; static bool is, any; const DWORD now = GetTickCount(); if (any && now - looked < 250) return is; any = true; looked = now; if (updater::runs()) return is = true;
    char p[MAX_PATH + 40]; snprintf(p, sizeof p, "%sswlpad\\updating\\plan", g_dir); return is = GetFileAttributesA(p) != INVALID_FILE_ATTRIBUTES;
}
// "Update automatically". The same program as for the button, without a window and with the launcher left open: Start is never held up, and if it is pressed first, nothing is changed and it is tried the next time.
// Everything is prepared while the launcher does its own work; the files change only once its Start can be pressed. A version that did not go in is noted and left to the button. True: the note has changed
static volatile LONG g_startable;
static void installing(int state) { InterlockedExchange(&g_installing, state); InterlockedIncrement(&g_newsId); }
static bool byItself(updates::Note& n) {
    if (!g_auto || !strcmp(n.failed, n.version) || updater::gameRuns()) return false; wchar_t dir[MAX_PATH]; DWORD l = GetModuleFileNameW(0, dir, MAX_PATH), why = 0, code = updater::FAILED; if (!l || l >= MAX_PATH) return false; if (wchar_t* e = wcsrchr(dir, L'\\')) *e = 0; if (InterlockedExchange(&g_busy, 1)) return false;
    HANDLE ev[3]; const char* names[] = {"Local\\swlpad-update-began", "Local\\swlpad-update-ready", "Local\\swlpad-update-go"}; for (int i = 0; i < 3; i++) if ((ev[i] = CreateEventA(0, TRUE, FALSE, names[i]))) ResetEvent(ev[i]);
    if (HANDLE p = ev[0] && ev[1] && ev[2] ? updater::start(dir, &why, L"auto") : 0) { logf_("version %s is installed by itself, as the player has allowed", n.version); installing(1); HANDLE h[] = {ev[1], p};
        if (WaitForMultipleObjects(2, h, FALSE, INFINITE) == WAIT_OBJECT_0) { logf_("it is there and checked"); while (!g_startable && WaitForSingleObject(p, 100) == WAIT_TIMEOUT) {} if (g_auto) SetEvent(ev[2]); WaitForSingleObject(p, INFINITE); }
        GetExitCodeProcess(p, &code); CloseHandle(p); } else logf_("the program that updates could not be started (%lu)", why);
    for (HANDLE h : ev) if (h) CloseHandle(h); const bool failed = code != 0 && code != updater::LATER && code != updater::BUSY && code != updater::NEWEST; if (failed) strcpy(n.failed, n.version); logf_(!code ? "it is installed" : code == updater::BUTTON ? "this one needs the button" : failed ? "it did not work (%lu), the old version stays; swlpad/update.log says why" : "not now (%lu)", code);
    installing(!code ? 2 : failed && code != updater::BUTTON ? 3 : 0); InterlockedExchange(&g_busy, 0); return failed;
}
static void lookUp_();
static DWORD WINAPI lookUp(void*) { lookUp_(); InterlockedExchange(&g_looking, 0); return 0; }
static void lookUp_() {
    { static wchar_t o[4096]; char v[updates::TEXT] = ""; const DWORD l = GetModuleFileNameW(0, o, 4000); wchar_t* e = l && l < 4000 ? wcsrchr(o, L'\\') : 0; if (e) wcscpy(e, L"\\swlpad\\updating\\plan");
#ifdef STANDIN
      if (GetEnvironmentVariableA("FAKE_BUSY", 0, 0)) CreateMutexA(0, FALSE, "Local\\swlpad-update-busy");
#endif
      if (updater::runs()) logf_("an update is running"); // its window says how it went
      else if (e && GetFileAttributesW(o) != INVALID_FILE_ATTRIBUTES) { snprintf(v, sizeof v, "%s", SWLPAD_VERSION); EnterCriticalSection(&g_logLock); g_unfinished = true; strcpy(g_newer, updates::valid(v) ? v : ""); LeaveCriticalSection(&g_logLock); InterlockedIncrement(&g_newsId); logf_("an update was not finished"); return; } } // said also with Updates=0, and nobody is asked; which version is here nobody can say
    { char v[updates::TEXT]; GetPrivateProfileStringA("Settings", "PretendUpdate", "", v, sizeof v, g_ini); if (updates::valid(v)) { g_pretended = true; EnterCriticalSection(&g_logLock); strcpy(g_newer, v); LeaveCriticalSection(&g_logLock); InterlockedIncrement(&g_newsId); logf_("version %s is pretended (PretendUpdate in swlpad.ini), GitHub is not asked", v); return; } } // to see the notice where there is no newer version, docs/release.md
    static char mine[updates::TEXT]; snprintf(mine, sizeof mine, "%s", SWLPAD_VERSION);
#ifdef STANDIN
    if (!GetEnvironmentVariableA("FAKE_VERSION", mine, sizeof mine)) return;
#endif
    if (!updates::valid(mine) || !GetPrivateProfileIntA("Settings", "Updates", 1, g_ini)) return; const bool tests = GetPrivateProfileIntA("Settings", "TestVersions", 0, g_ini) == 1; // one built at home has no version
    char p[MAX_PATH + 40], t[200] = ""; snprintf(p, sizeof p, "%sswlpad\\update.txt", g_dir); if (FILE* f = fopen(p, "rb")) { t[fread(t, 1, sizeof t - 1, f)] = 0; fclose(f); } updates::Note n = updates::readNote(t); publish(n, mine, tests);
    auto note = [&] { char o[200]; int l = updates::writeNote(o, sizeof o, n); FILE* f = fopen(p, "wb"); if (!f) return false; bool ok = fwrite(o, 1, l, f) == (size_t)l; return !fclose(f) && ok; };
    FILETIME ft; GetSystemTimeAsFileTime(&ft); const long long now = (long long)((((ULONGLONG)ft.dwHighDateTime << 32) | ft.dwLowDateTime) / 10000000 - 11644473600ull); if (updates::due(n, now)) { n.at = now; if (!note()) return; // first the note: whatever happens then, the next question is a minute away at least
    enum { CAP = 1 << 20 }; char* a = (char*)malloc(CAP); if (a && askGitHub(tests, a, CAP)) { char v[updates::TEXT]; if (updates::newest(a, tests, v)) { strcpy(n.version, v); note(); publish(n, mine, tests); } } free(a); }
    if (updates::worth(n, mine, tests) && byItself(n)) note();
}
static DWORD WINAPI openPage(void*) {
    char u[200]; EnterCriticalSection(&g_logLock); g_pretended || g_unfinished ? snprintf(u, sizeof u, PAGE "/releases") : snprintf(u, sizeof u, PAGE "/releases/tag/v%s", g_newer); LeaveCriticalSection(&g_logLock); // g_newer has passed updates::valid
#ifdef STANDIN
    logf_("would open %s", u); InterlockedExchange(&g_page, 1);
#else
    CoInitializeEx(0, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE); const INT_PTR r = (INT_PTR)ShellExecuteA(0, "open", u, 0, 0, SW_SHOWNORMAL); CoUninitialize(); logf_(r > 32 ? "opened %s" : "%s could not be opened", u); InterlockedExchange(&g_page, r > 32 ? 1 : 2);
#endif
    return 0;
}
static void whatsButton() { if (HANDLE t = CreateThread(0, 0, openPage, 0, 0, 0)) CloseHandle(t); }

// ---------- updating ----------
// With a click and a question. The button starts our program for it (update.cpp), on Windows and under Proton. It says "began" when it runs and "ready" when the new version is there and checked; only then is the launcher closed, in the way its own Quit does it (0x44B160: WM_CLOSE; Start sets a mark before that, which stays unset here).
// If the program cannot start, the line to paste is offered here; if it fails later, its own window does that.
static bool onWindows() { HMODULE n = GetModuleHandleA("ntdll.dll"); return !n || !GetProcAddress(n, "wine_get_version"); }
static int ask(const wchar_t* text, UINT kind) { logf_("asked or said: %.60ls", text); return MessageBoxW(g_wnd, text, L"SWL Enhanced", kind | MB_SETFOREGROUND); } // Windows' own box; the controller answers it like those of the launcher
static void sayLine(const wchar_t* why) {
    wchar_t t[1400]; const bool windows = onWindows(); const wchar_t* const line = windows ? updater::lineWindows : updater::lineLinux;
    _snwprintf(t, 1400, windows ? L"%ls Nothing was changed.\n\nYou can update by hand: close the launcher, open PowerShell from the Start menu, paste this line and press Enter. No administrator is needed.\n\n%ls\n\nCopy the line?"
        : L"%ls Nothing was changed.\n\nYou can update by hand: close the launcher, open a terminal (on a Steam Deck in the desktop mode), paste this line and press Enter.\n\n%ls\n\nCopy the line?", why, line); t[1399] = 0; if (ask(t, MB_OKCANCEL | MB_ICONINFORMATION) == IDOK) logf_(updater::copyText(line) ? "the line is copied" : "the line could not be copied");
}
static void update(const wchar_t* v) {
    wchar_t dir[MAX_PATH], t[1000]; DWORD n = GetModuleFileNameW(0, dir, MAX_PATH); if (!n || n >= MAX_PATH) { sayLine(L"The name of the game's folder is too long for this."); return; } if (wchar_t* e = wcsrchr(dir, L'\\')) *e = 0;
    if (updater::gameRuns()) { ask(L"The game is running. Close it first, then press this again. Nothing was changed.", MB_OK | MB_ICONINFORMATION); return; }
    _snwprintf(t, 1000, g_unfinished ? L"Finish the update?\n\nThe last one was stopped half way. The launcher closes, what you had is put back, and then the newest version is installed. A small window shows what is happening. Your settings are kept."
        : L"Update to %ls?\n\nThe launcher closes, the update is installed, then it opens again. A small window shows what is happening. Your settings are kept.%ls", v, g_pretended ? L"\n\nThis version is only pretended (PretendUpdate in swlpad.ini): nothing will be installed." : L""); t[999] = 0;
    if (ask(t, MB_OKCANCEL | MB_ICONQUESTION) != IDOK || g_pretended) return;
    HANDLE began = CreateEventA(0, TRUE, FALSE, "Local\\swlpad-update-began"), ready = CreateEventA(0, TRUE, FALSE, "Local\\swlpad-update-ready"); DWORD wait = 60000, why = 0;
#ifdef STANDIN
    wait = 3000;
#endif
    if (began && ready) { ResetEvent(began); ResetEvent(ready); HANDLE p = updater::start(dir, &why);
        if (!p) { logf_("update: the program could not be started (%lu)", why); sayLine(why == ERROR_FILE_NOT_FOUND || why == ERROR_PATH_NOT_FOUND ? L"The program that updates (swlpad\\swlpad_update.exe) is not there. A virus scanner may have taken it away." : why == 225 || why == 226 ? L"The virus scanner of this computer has stopped the program that updates. That is all right." : L"Windows did not start the program that updates."); }
        else { HANDLE h[] = {began, p}; bool runs = WaitForMultipleObjects(2, h, FALSE, wait) == WAIT_OBJECT_0; DWORD code = 0; if (runs) { logf_("update: its window is open"); h[0] = ready; if (WaitForMultipleObjects(2, h, FALSE, INFINITE) == WAIT_OBJECT_0) { logf_("update: all is there and checked, the launcher closes"); PostMessageW(g_wnd, WM_CLOSE, 0, 0); Sleep(30000); } else { runs = GetExitCodeProcess(p, &code) && !code; logf_("update: its window has ended (%lu), nothing to close for", code); } }
            if (!runs && GetExitCodeProcess(p, &code) && code == updater::BUSY) ask(L"An update is open already, in a window of its own. Nothing else was started.", MB_OK | MB_ICONINFORMATION);
            else if (!runs) { CloseHandle(began); CloseHandle(ready); began = ready = 0; sayLine(L"The program that updates did not run, or was stopped. If a virus scanner did that, it is all right."); } CloseHandle(p); } } // one that comes later finds no events and ends
    for (HANDLE h : {began, ready}) if (h) CloseHandle(h);
}
static DWORD WINAPI updating(void*) { wchar_t v[updates::TEXT]; EnterCriticalSection(&g_logLock); for (int i = 0; i < updates::TEXT; i++) v[i] = (unsigned char)g_newer[i]; LeaveCriticalSection(&g_logLock); update(v); InterlockedExchange(&g_busy, 0); return 0; }
static void newsButton() { if (InterlockedExchange(&g_busy, 1)) return; if (HANDLE t = CreateThread(0, 0, updating, 0, 0, 0)) CloseHandle(t); else g_busy = 0; }

// ---------- in the launcher's own thread, after each of its pictures ----------
typedef BOOL (WINAPI *LayeredFn)(HWND, HDC, POINT*, SIZE*, HDC, POINT*, COLORREF, BLENDFUNCTION*, DWORD); typedef BOOL (WINAPI *CursorFn)(POINT*); static LayeredFn oLayered; static CursorFn oCursor;
static bool g_fake; static POINT g_fakeAt; // the pointer's place for the one message being sent; the launcher asks once for each
// ---------- what touches files or starts programs, on a thread of ours ----------
enum Job { J_MODE, J_AUTO, J_PAGE, J_START, J_REPORT, J_ANSWER, J_NEVER, J_SHOWN, J_BEGIN, J_END, J_FETCH, J_DONT }; static volatile LONG g_jobIn, g_jobOut; static volatile BYTE g_jobs[16]; static volatile LONG g_looked, g_updating, g_gameUp; // looked: the two others are known
static void job(int j) { switch (j) { case J_MODE: ourButton(); break; case J_AUTO: autoButton(); break; case J_PAGE: pageButton(); break; case J_START: startButton(); break; case J_REPORT: report(false); break; case J_ANSWER: report(true); break; case J_NEVER: neverAsk(); break; case J_SHOWN: session::asked(g_dir); break; case J_BEGIN: firstminute::begin(g_dir); break; case J_END: firstminute::end(g_dir); break; case J_FETCH: case J_DONT: g_unsaved = !setLine("FetchExtras", j == J_FETCH ? "1" : "0"); } }
static void later(int j) { if (g_jobIn - g_jobOut >= 16) return; g_jobs[g_jobIn & 15] = (BYTE)j; InterlockedIncrement(&g_jobIn); SetEvent(g_wake); } // only from the launcher's thread, so they stay in their order
static DWORD WINAPI works(void*) {
    for (;;) { if (g_startNow) { InterlockedExchange(&g_updating, updateRuns()); InterlockedExchange(&g_gameUp, updater::gameRuns()); InterlockedExchange(&g_looked, 1); }
        while (g_jobOut != g_jobIn) { job(g_jobs[g_jobOut & 15]); InterlockedIncrement(&g_jobOut); } if (g_off) return 0; WaitForSingleObject(g_wake, g_startNow ? 250 : INFINITE); } }
static void answer(int a) { g_ask = 0; logf_("the question about the last game: %s", a == 1 ? "yes" : a == 2 ? "not now" : "never ask"); if (a == 1) later(J_ANSWER); if (a == 3) later(J_NEVER); }
static void startPressed() { if (g_start) g_startNow = false; later(J_START); } // off counts at once
static BOOL WINAPI hCursor(POINT* p) { if (p && GetCurrentThreadId() == g_main && g_fake) { g_fake = false; *p = g_fakeAt; return TRUE; } return oCursor(p); }
static bool g_told; static POINT g_toldAt; // the real pointer's place was the last the launcher was told, counted from the window's corner
static void say(UINT msg, WPARAM w, float x, float y) { g_told = false; HWND h = g_wnd; RECT r; if (g_off || !IsWindow(h) || !GetWindowRect(h, &r)) return; g_fakeAt = {r.left + (int)x, r.top + (int)y}; g_fake = true; SendMessageW(h, msg, w, msg == WM_MOUSEWHEEL ? MAKELPARAM(g_fakeAt.x, g_fakeAt.y) : MAKELPARAM((int)x, (int)y)); g_fake = false; }
struct GfxValue { struct Owner { void** table; }* owner; DWORD type; union { double number; bool yes; void* thing; } u; DWORD more[2]; };
static_assert(sizeof(GfxValue) == 0x18, "as the launcher has it");
typedef bool (__attribute__((thiscall)) *GetVarFn)(void*, GfxValue*, const char*);
// Where our part of the launcher's drawing is, for witness(): on some computers our panel stays away, and nothing said why
enum Stage { OUTSIDE, PLACE, FLASH, READING, PANEL, DRAWING /* Windows has it */, PRESSING /* the launcher has it */, MOUSE, OTHER /* not in the launcher's thread */, FILES }; static bool ours(LONG s) { return s != OUTSIDE && s != DRAWING && s != PRESSING; } static volatile LONG g_steps, g_slow /* our part is too slow here */, g_late /* when the computer last kept our own thread waiting */, g_most /* the most our part has needed for a picture, in microseconds */, g_stage, g_drawn /* pictures of the launcher so far */, g_drawnAt, g_flash /* 0 not looked for, 1 the launcher has none, 2 to 4 it does not look like one, 5 found */;
static volatile DWORD g_nobody, *g_place = &g_nobody; /* the loader looks there when the program ends */ static void stage(LONG s) { g_stage = s; g_steps = g_steps + 1; *g_place = ours(s) ? s : 0; } // plain stores, and only from the launcher's thread
static void* movie() { // the Flash, if it is there and looks like it
    void* m = at<void*>(g_known->movie); if (!m) { g_flash = 1; return 0; } static void* good; if (m == good) return m; if (!readable(m, 16)) { g_flash = 2; return 0; }
    void** inner = ((void***)m)[3]; if (!inner || !readable(inner, 4)) { g_flash = 3; return 0; } void** table = (void**)*inner; if (!inImage(table) || !readable(table, 0xA4) || !inImage(table[0xA0 / 4])) { g_flash = 4; return 0; } g_flash = 5; return good = m; }
static char ask(void* m, const char* name, double* out) {
    GfxValue v; ZeroMemory(&v, sizeof v); *out = 0; if (!((GetVarFn)(g_base + g_known->getVariable))(m, &v, name)) return 0;
    if (v.type & 0x40) { if (v.owner) { typedef void (__attribute__((thiscall)) *DropFn)(void*, GfxValue*, void*); ((DropFn)v.owner->table[2])(v.owner, &v, v.u.thing); } return 0; } // a text or a thing: given back unread
    switch (v.type & 0x8F) { case 2: *out = v.u.yes; return 'b'; case 5: *out = v.u.number; return 'n'; } return 0;
}
// ---------- the mouse ----------
// All of the launcher's messages pass here before it sees them. What the real pointer does on our panel is kept from it: a click there would open the advertisement's page. It is told the pointer is over a bare place instead.
static launch::Box g_ground; static launch::Screen g_screen; static LONG g_downs /* presses that have come to the launcher */; static DWORD g_changed; /* when the newer version or the question about the last game came or went */ static launch::Click g_click; static volatile bool g_shown; /* was our panel in the last whole picture? For the other thread: g_panel is false while one is being painted */ static bool g_asks, g_panel, g_over, g_overAuto, g_overPage, g_overStart, g_news, g_only; static int g_overNews; static launch::Map g_map; static extras::Work& g_extras = *new extras::Work; /* never taken apart: at the end its thread may still be in it */ static launch::Play g_play; static launch::Box g_coverAt; static bool g_cover /* our strip over Start was in the last picture */, g_keyed /* chosen on it with the keyboard */; static int g_more, g_overExtras /* 1 pause, 2 play now, 3 fetch, 4 do not */; static HHOOK g_hook; static uint32_t* g_layer; // ground: the panel in the window, while it is there
static bool within(const launch::Box& b, POINT p) { return p.x >= b.x0 && p.x < b.x1 && p.y >= b.y0 && p.y < b.y1; }
static LRESULT CALLBACK onMessage(int code, WPARAM taken, LPARAM l);
static char g_names[launch::VALUES][launch::NAME]; static launch::Brain g_brain;
static HDC g_dc; static HBITMAP g_bmp; static uint32_t* g_px; static BYTE* g_ink[launch::WORDS]; static launch::Mask g_mask[launch::WORDS];
static uint32_t* g_strip; static bool g_wordsThere; static uint32_t* g_paper; // g_px, while the words are written; afterwards the launcher's picture is copied over it each time
static bool ink(int i, const char* text, bool alone = false) {
    HFONT f = CreateFontA(-launch::sizeOf(i), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, FF_SWISS, "Segoe UI"); HGDIOBJ was = SelectObject(g_dc, f); SIZE s = {}; int n = lstrlenA(text); GetTextExtentPoint32A(g_dc, text, n, &s); if (s.cx < 1 || s.cx > launch::widest(i, alone) || s.cy < 1 || s.cy > 40) s = {1, 1}; RECT r = {0, 0, s.cx, s.cy}; ExtTextOutA(g_dc, 0, 0, ETO_OPAQUE, &r, text, n, 0); GdiFlush(); SelectObject(g_dc, was); DeleteObject(f);
    BYTE* m = (BYTE*)malloc(s.cx * s.cy); if (!m) return false; for (int y = 0; y < s.cy; y++) for (int x = 0; x < s.cx; x++) m[y * s.cx + x] = (BYTE)(g_paper[y * launch::W + x] >> 8); free(g_ink[i]); g_ink[i] = m; g_mask[i] = {m, (int)s.cx, (int)s.cy}; return true;
}
static bool canvas() {
    if (g_px) return true; static bool tried; if (tried) return false; tried = true; BITMAPINFO b = {}; b.bmiHeader = {sizeof(BITMAPINFOHEADER), launch::W, -launch::H, 1, 32, BI_RGB}; void* p = 0;
    HDC s = GetDC(0); g_dc = CreateCompatibleDC(s); ReleaseDC(0, s); /* of 0 it would belong to this thread and go with it */ if (!g_dc || !(g_bmp = CreateDIBSection(g_dc, &b, DIB_RGB_COLORS, &p, 0, 0))) return false; SelectObject(g_dc, g_bmp);
    SetTextColor(g_dc, RGB(255, 255, 255)); SetBkColor(g_dc, 0);
    if (!(g_layer = (uint32_t*)malloc(launch::W * launch::H * 4)) || !(g_strip = (uint32_t*)malloc(launch::W * launch::H * 4))) return false;
    g_paper = (uint32_t*)p; for (int i = 0; i < launch::WORDS; i++) if (!ink(i, launch::words[i])) return false;
    g_px = (uint32_t*)p; return g_wordsThere = true;
}
static bool g_scaled; static int g_fit, g_looks; // fit: 1, the Flash is the one we know. looks: how often it was read for that
static bool fits(void* m) {
    if (g_fit) return g_fit > 0; static DWORD next; const DWORD now = GetTickCount(); if (!due::at(now, next)) return false; next = now + 250; g_looks++;
    char kind[launch::PLACES]; double v[launch::PLACES]; char n[launch::NAME]; float want; int bad; for (int i = 0; i < launch::PLACES; i++) { launch::placeOf(i, n, sizeof n, &want); kind[i] = ask(m, n, &v[i]); }
    int r = launch::placesFit(kind, v, &bad); if (r == 1) { g_fit = 1; session::mark(g_box, steps::FLASH); logf_("the launcher is as expected"); return true; }
    static int odd; if (r < 0 && ++odd >= 20) { launch::placeOf(bad, n, sizeof n, &want); logf_("another launcher, nothing is done here: %s is at %.2f and not at %.2f", n, v[bad], want); g_fit = -1; session::give(g_box, logf_, 102); InterlockedExchange(&g_giveUp, 1); } // it may still be moving into place
    return false;
}
static LRESULT mouse(int code, WPARAM taken, LPARAM l);
// Is Start held back at this moment? Asked anew each time something is pressed, so a strip that is only left over in an old picture holds nothing
static bool holding() { return g_cover && !g_giveUp && !g_off && g_extras.holds(GetTickCount()); }
static bool g_paused; /* "Pause" was pressed: in this run the game does not start by itself any more. Whoever wants to play has "Play now anyway" */ static void extrasButton(int a) { static const char* const t[] = {"pause", "play now anyway", "fetch now", "do not fetch"}; logf_("clothes and figures, pressed: %s", t[a - 1]); if (a == 1) g_extras.pause(), g_paused = true; else if (a == 2) g_extras.play(), g_play.ask(GetTickCount()); else if (a == 3) g_extras.fetch(), later(J_FETCH); else g_extras.off(), later(J_DONT); }
// The launcher itself cannot be used with the keyboard, only Escape does something. While Start is held back the first of Tab, Enter or Space shows the frame on "Play now anyway", and Enter or Space then takes it
static bool keyboard(const MSG* m) { const bool enter = m->wParam == VK_RETURN || m->wParam == VK_SPACE; if (!(enter || m->wParam == VK_TAB) || !holding()) return false; if (m->message == WM_KEYDOWN && !(m->lParam & 1 << 30)) { if (!g_keyed) g_keyed = true; else if (enter) g_keyed = false, extrasButton(2); } return true; }
static void sound() { if (session::whole(g_box) && g_box->part == session::TRIED) g_box->part = session::GOOD; }
static LRESULT CALLBACK onMessage(int code, WPARAM taken, LPARAM l) {
    const MSG* m = (MSG*)l; if (code == HC_ACTION && taken == PM_REMOVE && !g_off && m->hwnd == g_wnd) { if (m->message == WM_CLOSE) sound(); /* somebody closes it, and it listens: nothing is wrong, however soon that is */ else if (m->message >= WM_MOUSEFIRST && m->message <= WM_MOUSELAST && g_fit > 0) { const LONG was = g_stage; stage(MOUSE); const LRESULT r = mouse(code, taken, l); stage(was); return r; } else if ((m->message == WM_KEYDOWN || m->message == WM_KEYUP) && keyboard(m)) ((MSG*)l)->message = WM_NULL; } return CallNextHookEx(0, code, taken, l); }
static LRESULT mouse(int code, WPARAM taken, LPARAM l) {
    MSG* m = (MSG*)l; RECT r; if (code != HC_ACTION || taken != PM_REMOVE || g_off || g_fit <= 0 /* not the Flash we know, or not yet: the launcher gets its mouse as if we were not there */ || m->hwnd != g_wnd || m->message < WM_MOUSEFIRST || m->message > WM_MOUSELAST || !GetWindowRect(m->hwnd, &r)) return CallNextHookEx(0, code, taken, l);
    static launch::Beside g_beside; const UINT what = m->message; const bool down = what == WM_LBUTTONDOWN || what == WM_LBUTTONDBLCLK, up = what == WM_LBUTTONUP; POINT p, now_; g_fake = false; if (!oCursor(&now_)) return CallNextHookEx(0, code, taken, l); now_.x -= r.left; now_.y -= r.top;
    p = now_; if (down || up) { p = {GET_X_LPARAM(m->lParam), GET_Y_LPARAM(m->lParam)}; ClientToScreen(m->hwnd, &p); p.x -= r.left; p.y -= r.top; } // where it was pressed, not where the pointer has got to meanwhile. The message counts from inside the window's frame, which is there though nobody sees it (3 and 29 in Proton), everything here from the window's corner. Windows gives both in the same measure to a program that knows nothing of scaling
    const DWORD now = GetTickCount(); const float x = (float)p.x, y = (float)p.y; const bool held = holding(), strip = held && within(g_coverAt, p), in = strip || (g_panel && within(g_ground, p)); const int button = in ? launch::hit(g_map, x, y, g_news, g_only, g_asks, (g_more & ~launch::M_COVER) | (held ? launch::M_COVER : 0)) : 0; bool keep = false, hide = false; launch::Click::End end;
    g_over = button == launch::N_BUTTON; g_overNews = button == launch::N_NEWS ? 1 : button == launch::N_WHATS ? 2 : 0; g_overAuto = button == launch::N_AUTO; g_overPage = button == launch::N_PAGE; g_overStart = button == launch::N_START; g_overReport = button == launch::N_REPORT; g_overAsk = button >= launch::N_YES && button <= launch::N_NEVER ? button - launch::N_YES + 1 : 0; g_overExtras = button >= launch::N_PAUSE ? button - launch::N_PAUSE + 1 : 0;
    if (what == WM_MOUSEMOVE) { if (!(m->wParam & MK_LBUTTON)) end = g_click.gone(); hide = g_click.ours() || (in && !g_click.theirs()); // the window may be pulled over it
        static bool hand; if (const bool to = hide && button; to || hand) { hand = to; static const HCURSOR shapes[2] = {LoadCursorA(0, (LPCSTR)IDC_ARROW), LoadCursorA(0, (LPCSTR)IDC_HAND)}; SetCursor(shapes[to]); } }
    else if (down) { g_clicked = true; g_downs++; const bool came = button && button != launch::N_BUTTON && (button < launch::N_AUTO || button >= launch::N_YES) && now - g_changed < launch::SETTLE; g_click.down(in, button, x, y, what == WM_LBUTTONDBLCLK, now, came ? "it had only just come" : 0); keep = in; }
    else if (up) { keep = g_click.ours(); end = g_click.up(button, x, y, now); }
    else keep = in;
    if (static int lost; end.lost >= 0 && lost < 20) { lost++; logf_("a click on %s did not count: %s (at %ld, %ld, the pointer at %ld, %ld)", launch::Brain::name(end.lost), end.why, p.x, p.y, now_.x, now_.y); }
    if (static int good; end.press && good < 20) { good++; logf_("a click on %s at %ld, %ld, the pointer at %ld, %ld; page %d, the launcher %s", launch::Brain::name(end.press), p.x, p.y, now_.x, now_.y, (int)g_screen, g_brain.placed() ? "agrees about the pointer" : "has not said where the pointer is"); } if (end.press && g_beside.look(p.x - now_.x, p.y - now_.y, g_scaled)) session::give(g_box, logf_, 104);
    if (const int b = end.press) { g_brain.did(now); b == launch::N_BUTTON ? later(J_MODE) : b == launch::N_NEWS ? newsButton() : b == launch::N_WHATS ? whatsButton() : b == launch::N_AUTO ? later(J_AUTO) : b == launch::N_PAGE ? later(J_PAGE) : b == launch::N_START ? startPressed() : b == launch::N_REPORT ? later(J_REPORT) : b >= launch::N_PAUSE ? extrasButton(b - launch::N_PAUSE + 1) : answer(b - launch::N_YES + 1); }
    if (!keep && (down || up) && g_screen != launch::MAIN) g_extras.pressed(now); if (keep) m->message = WM_NULL; else { if (hide) p = {(LONG)g_map.x(launch::nowhereX), (LONG)g_map.y(launch::nowhereY)}; g_fakeAt = {r.left + p.x, r.top + p.y}; g_fake = (what >= WM_MOUSEMOVE && what <= WM_LBUTTONDBLCLK) || what == WM_MOUSEWHEEL; /* with these it asks for the pointer. Kept for another message, the place would be a wrong answer later */ g_told = true; g_toldAt = p; } // the place looked at here is the one the launcher gets, also if the pointer has moved on since
    return CallNextHookEx(0, code, taken, l);
}
// The launcher stands in the middle of the screen, also under the taskbar: launch::lifted. Once, before its first picture of ours; afterwards it is where the player pulls it
static void lift(HWND h) {
    static bool done; RECT r; MONITORINFO m = {}; m.cbSize = sizeof m; if (done || IsIconic(h) || !GetWindowRect(h, &r) || !GetMonitorInfoA(MonitorFromWindow(h, MONITOR_DEFAULTTONEAREST), &m)) return; done = true;
    HDC dc = GetDC(0); const int lines = GetDeviceCaps(dc, VERTRES), real = GetDeviceCaps(dc, DESKTOPVERTRES); ReleaseDC(0, dc); const long to = launch::lifted(r.top, m.rcWork.top, m.rcWork.bottom);
    g_scaled = labs((long)lines - real) > 2; logf_("the window is at %ld, %ld; the screen is free from line %ld to %ld; it has %d lines for the launcher and %d in truth", r.left, r.top, m.rcWork.top, m.rcWork.bottom, lines, real);
    if (to < r.top) { const bool ok = SetWindowPos(h, 0, r.left, to, 0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE); logf_(ok ? "moved up by %ld, so that the taskbar does not lie over our panel" : "could not be moved up by %ld", r.top - to); }
}
// Pressed where our panel is seen, and no message of it came to the launcher: something else lies over it or takes the click. Only said, in the log
static void unheard(HWND h) {
    static bool was; static DWORD at; static LONG downs; static int on, told; static POINT where; const bool is = GetAsyncKeyState(VK_LBUTTON) < 0; const DWORD now = GetTickCount(); RECT r; POINT p;
    if (is && !was && g_panel && told < 5 && oCursor(&p) && GetWindowRect(h, &r)) { on = launch::hit(g_map, (float)(p.x - r.left), (float)(p.y - r.top), g_news, g_only, g_asks); at = on ? now : 0; where = p; } was = is;
    if (!at) { downs = g_downs; return; } if (g_downs != downs) { downs = g_downs; at = 0; return; } if (now - at < 400) return; at = 0; told++;
    char c[32] = ""; HWND o = WindowFromPoint(where); if (o) o = GetAncestor(o, GA_ROOT); if (o) GetClassNameA(o, c, sizeof c); logf_("pressed where %s is, but no click came to the launcher: %s is there", launch::Brain::name(on), o == h ? "its own window" : !strcmp(c, "Shell_TrayWnd") || !strcmp(c, "Shell_SecondaryTrayWnd") ? "the taskbar" : "another window");
}
#ifdef STANDIN
static DWORD WINAPI breaks(void*) { *(volatile int*)0 = 1; return 0; } static void deep(volatile char* p) { volatile char b[4096]; b[0] = *p; deep(b); b[1] = b[0]; }
static void fault() { static char f[24]; static const bool is = GetEnvironmentVariableA("FAKE_FAULT", f, sizeof f) > 0; static int n; static DWORD from, after; if (!is) return; if (!n++) { from = GetTickCount(); if (char* c = strchr(f, ':')) { *c = 0; after = atoi(c + 1); } } if (after ? GetTickCount() - from < after : n < 60) return; static bool once; const bool first = !once; once = true; // what the guard is for, test/guard.sh. "crash:25000": only after so many ms
    if (!strcmp(f, "crash")) *(volatile int*)0 = 1; if (!strcmp(f, "slow")) Sleep(70); if (!first) return; if (!strcmp(f, "hang")) Sleep(6000); if (!strcmp(f, "thread")) CreateThread(0, 0, breaks, 0, 0, 0); if (!strcmp(f, "abort")) abort(); if (!strcmp(f, "stack")) { char c = 0; deep(&c); } if (!strcmp(f, "fast")) __asm__("movl $7,%ecx; int $0x29"); }
#endif
static BOOL WINAPI hLayered(HWND h, HDC to, POINT* pos, SIZE* size, HDC from, POINT* src, COLORREF key, BLENDFUNCTION* blend, DWORD flags) {
    static bool inside; if (inside || g_off || g_giveUp || !size || size->cx != launch::W || size->cy != launch::H || (src && (src->x || src->y))) return oLayered(h, to, pos, size, from, src, key, blend, flags);
    BYTE* gui = at<BYTE*>(g_known->gui); if (!gui || *(HWND*)(gui + 0x110) != h) return oLayered(h, to, pos, size, from, src, key, blend, flags);
    if (!g_wnd) { g_main = GetCurrentThreadId(); g_wnd = h; if (session::whole(g_box)) g_box->main = g_main, g_place = &g_box->place; session::mark(g_box, steps::WINDOW); logf_("the launcher's window is there"); g_hook = SetWindowsHookExA(WH_GETMESSAGE, onMessage, 0, g_main); if (!g_hook) logf_("no panel: the mouse cannot be kept off the field below it (%lu)", GetLastError()); }
    inside = true; LARGE_INTEGER t0, t1, per; QueryPerformanceCounter(&t0); if (InterlockedIncrement(&g_drawn) == 1) session::mark(g_box, steps::PICTURE); g_drawnAt = (LONG)GetTickCount(); if (const DWORD t = lived()) g_box->picture = t; stage(PLACE); lift(h); unheard(h); launch::Out o; LONG pad = g_pad;
#ifdef STANDIN
    if (pad && GetEnvironmentVariableA("FAKE_SHAPES", 0, 0)) pad = 1;
#endif
    static LONG was; if (pad != was) { was = pad; logf_(pad ? "controller: %s" : "no controller", pad == 1 ? "DualSense" : "XInput"); }
    LONG pressed = InterlockedExchange(&g_pressed, 0); static bool dx9, asleep; static DWORD looked; static launch::Out kept; const DWORD now = GetTickCount(); bool byItself = false; /* the acts are not the player's */ stage(FLASH); void* m = movie(); stage(READING);
#ifdef STANDIN
    fault();
#endif
    if (m && fits(m)) {
        if (!pad && now - looked < 100) { o = kept; o.n = 0; o.ours = o.news = o.whats = o.autos = o.page = o.starts = o.report = false; o.answer = o.fetch = 0; *o.note = 0; } // without a controller ten times a second are enough
        else { looked = now; launch::Values v; for (int i = 0; i < launch::VALUES; i++) v.kind[i] = ask(m, g_names[i], &v.v[i]); launch::View w = launch::look(v); g_screen = w.screen; dx9 = w.dx9; if (w.on[launch::C_START] && w.screen == launch::MAIN) InterlockedExchange(&g_startable, 1); if (holding()) launch::withhold(w); // as if there were no Start yet, for the controller and for "Start by itself"
        launch::In in; in.now = now; in.front = GetForegroundWindow() == h && !IsIconic(h) && IsWindowEnabled(h); in.pad = pad != 0; in.held = (uint16_t)g_held; in.pressed = (uint16_t)pressed; in.lx = g_lx / 32767.f; in.ly = g_ly / 32767.f; in.ry = g_ry / 32767.f;
        static POINT last; static bool first = true, before; POINT p = last; oCursor(&p); in.mouse = in.front && before && ((!first && (abs(p.x - last.x) > 3 || abs(p.y - last.y) > 3)) || GetAsyncKeyState(VK_LBUTTON) < 0); if (first || in.mouse || !in.front || !before) last = p; before = in.front; /* what it does in a message box, and as that closes, is not meant for here */ first = false; in.panel = g_panel; in.news = g_news; in.only = g_only; in.asks = g_asks; in.more = g_more; in.given = g_told; in.gx = (float)g_toldAt.x; in.gy = (float)g_toldAt.y;
        if (InterlockedExchange(&g_tidyNow, 0)) g_tidy.ask(g_showNews, now, false); static bool begun; if (!begun) { begun = true; if (!g_showNews) g_tidy.ask(false, now, true); }
        launch::Ready r; r.want = g_startNow && !g_unfinished; r.brief = g_brief; r.seen = g_panel && !g_unsaved; /* then it says so, and there is no place for the countdown */ r.hold = g_paused ? launch::Hold::ENOUGH : (launch::Hold::Is)g_hold; const bool lmb = GetAsyncKeyState(VK_LBUTTON) < 0; r.touched = lmb || g_clicked || in.held || in.pressed || fabsf(in.lx) > .6f || fabsf(in.ly) > .6f || fabsf(in.ry) > .6f; g_clicked = false;
        if (g_ask == 2 && now - g_askAt > 10000) g_ask = 0; r.clear = !(g_ask == 1 && now - g_askAt < 10000) /* ten seconds to answer, then the start goes on beside the question */ && !IsIconic(h) && IsWindowEnabled(h) && !g_looking && !g_busy && g_installing != 1 && !g_extras.holds(now) && !g_extras.soon() && !(g_startNow && (!g_looked || g_updating)); { static int at = -1; const int left = g_startNow && g_starter.is == launch::Starter::COUNTS ? g_starter.left : -1; if (left != at) { at = left; if (left >= 0 && g_gameUp) { g_startNow = r.want = false; logf_("start by itself: not now, the game is running"); } } } // looked at with each number, the last time just before the press
        if (launch::Out t; g_tidy.step(w, now, lmb, t) || (!*t.note && g_play.step(w, now, t)) || (!*t.note && g_starter.step(w, now, r, t))) { byItself = true; o = kept; o.show = o.ours = o.news = o.whats = o.autos = o.page = o.starts = o.report = false; o.answer = o.fetch = 0; o.n = t.n; memcpy(o.acts, t.acts, sizeof o.acts); strcpy(o.note, t.note); } else { strcpy(o.note, t.note); if (*o.note) logf_("%s", o.note); *o.note = 0; g_brain.step(w, in, o); } if (*o.note) { logf_("%s", o.note); if (!strncmp(o.note, "where things", 12)) logf_("the launcher's own numbers for it: at %.2f, %.2f, scale %.2f, %.2f%s", v.v[launch::V_X], v.v[launch::V_Y], v.v[launch::V_SX], v.v[launch::V_SY], w.laid ? "" : " (not to be used)"); }
        if (strstr(o.note, "play now: Start is pressed")) session::mark(g_box, steps::START); static DWORD pressed_; if (g_startNow && strstr(o.note, "Start is pressed")) { g_startNow = false; pressed_ = now; later(J_BEGIN); session::mark(g_box, steps::START, 1); } else if (pressed_ && now - pressed_ > 2000) { pressed_ = 0; later(J_END); } // still here after two seconds: the licence, or it did not work, so no game was started
        if (o.ours) later(J_MODE); if (o.news) newsButton(); if (o.whats) whatsButton(); if (o.autos) later(J_AUTO); if (o.page) later(J_PAGE); if (o.starts) startPressed(); if (o.report) later(J_REPORT); if (o.answer) answer(o.answer); if (o.fetch) extrasButton(o.fetch); if (o.refused) InterlockedExchange(&g_giveUp, 1); asleep = o.asleep; kept = o; }
    }
    stage(FILES); if (g_fit > 0) g_extras.picture(now, IsWindowEnabled(h)); const bool cover = g_fit > 0 && g_extras.covers(now) && (g_screen == launch::MAIN || g_screen == launch::PANEL || g_screen == launch::LIST || g_screen == launch::QUESTION); static unsigned coverId, rowId; // over a list or a question the strip is never: they end above it
    if (g_wordsThere) { static std::string &a = *new std::string, &b = *new std::string; if (cover) if (const char* t = g_extras.line(now); a != t && ink(launch::T_HOLDING, t)) a = t, coverId++; if (const char* t = g_extras.words(); b != t && ink(launch::T_EXTRAS, t, !g_extras.canFetch())) b = t, rowId++; } // before the launcher's picture is copied there
    stage(PANEL); BOOL r; bool drawn = false; static launch::Panel painted; static bool any; g_panel = g_news = g_asks = g_cover = false; g_more = 0;
    if (o.laid && !g_off && g_hook && !o.refused && canvas() && BitBlt(g_dc, 0, 0, launch::W, launch::H, from, 0, 0, SRCCOPY)) { GdiFlush();
        launch::Panel p; p.map = o.map; p.hints = o.hints; p.shapes = pad::pictures(g_pictures, pad) == pad::SHAPES; p.able = o.able; p.over = g_over || (o.show && g_brain.chosen() == launch::OURS); p.asleep = pad && asleep; p.button = g_mode == 2 ? launch::T_GAME : launch::T_PAD; p.state = g_unsaved ? launch::T_NOFILE : dx9 ? launch::T_DX9 : g_mode == 2 ? launch::T_NATIVE : pad == 1 ? launch::T_DUALSENSE : pad ? launch::T_XINPUT : launch::T_NOPAD;
        p.overNews = o.show && g_brain.chosen() == launch::NEWS ? 1 : o.show && g_brain.chosen() == launch::WHATS ? 2 : g_overNews; p.update = launch::T_UPDATE; static LONG inked; if (LONG id = g_newsId; id != inked) { char v[updates::TEXT], w[updates::TEXT + 48]; EnterCriticalSection(&g_logLock); strcpy(v, g_newer); LeaveCriticalSection(&g_logLock); const LONG by = g_installing; snprintf(w, sizeof w, g_unfinished ? "An update was not finished" : by == 1 ? "Version %s is being installed, start any time" : by == 2 ? "Updated to %s" : by == 3 ? "The update to %s did not work by itself" : "Update to %s is there", v); if (ink(launch::T_NEWS, w) && BitBlt(g_dc, 0, 0, launch::W, launch::H, from, 0, 0, SRCCOPY)) GdiFlush(), inked = id; } // the word was written over the picture
        p.newsId = inked; p.tick = g_auto; p.overAuto = g_overAuto || (o.show && g_brain.chosen() == launch::AUTO); p.page = g_showNews; p.overPage = g_overPage || (o.show && g_brain.chosen() == launch::OLDNEWS); p.start = g_start; p.overStart = g_overStart || (o.show && g_brain.chosen() == launch::STARTS);
        p.overReport = g_overReport || (o.show && g_brain.chosen() == launch::REPORT); p.asks = g_ask; p.overAsk = o.show && g_brain.chosen() >= launch::ASKYES && g_brain.chosen() <= launch::ASKNEVER ? g_brain.chosen() - launch::ASKYES + 1 : g_overAsk;
        if (g_offAt && due::age(now, g_offAt) > 10000) g_offAt = 0; if ((g_next || g_offAt) && !g_unsaved && !dx9) p.state = g_next ? launch::T_NEXT : launch::T_NOTNEXT;
        if (typedef launch::Starter S; g_starter.is != S::OFF && !g_unsaved && !dx9) { const S::Is is = g_starter.is; p.state = is == S::COUNTS ? launch::T_IN0 - g_starter.left : is == S::KEEP ? launch::T_KEEP : is == S::STAYS ? launch::T_STAYS : is == S::BRIEF ? launch::T_BRIEF : launch::T_WAITS; if (is == S::COUNTS || is == S::WAITS) p.hold = pad ? 2 : 1; } p.only = g_only = g_installing == 1 || g_installing == 2; p.news = !inked ? 0 : g_busy && !g_installing ? launch::T_BUSY : g_page == 1 ? launch::T_OPENED : g_page == 2 ? launch::T_NOWEB : launch::T_NEWS;
        if (!p.news && !p.asks && !g_extras.nothing()) { p.extras = 8 | (g_extras.canFetch() ? launch::M_FETCH : 0) | (g_extras.canStop() ? launch::M_DONT : 0); p.extrasId = rowId; p.overExtras = o.show && g_brain.chosen() == launch::FETCH ? 1 : o.show && g_brain.chosen() == launch::DONT ? 2 : g_overExtras > 2 ? g_overExtras - 2 : 0; }
        static DWORD solid; if (!launch::advert(g_px, p.map)) solid = now; p.slim = now - solid > 1000; static bool told; if (p.slim && !told) { told = true; logf_("there is an advertisement in the field below: our panel leaves it free"); }
        if (!any || !(p == painted)) { painted = p; any = true; launch::paint(g_layer, p, g_mask); }
        launch::lay(g_px, g_layer, p); if (!cover) g_keyed = false;
        if (cover && !p.slim) { static launch::Cover last; static bool once; launch::Cover c; c.map = p.map; c.id = coverId; c.percent = g_extras.share(); c.over = g_keyed || (o.show && g_brain.chosen() == launch::PLAYNOW) || g_overExtras == 2 ? 2 : (o.show && g_brain.chosen() == launch::PAUSE) || g_overExtras == 1 ? 1 : 0; if (!once || !(c == last)) { once = true; last = c; launch::paintCover(g_strip, c, g_mask); } launch::layCover(g_px, g_strip, p.map); g_coverAt = p.map.box(launch::cover); g_cover = true; if (g_keyed) launch::frame(g_px, p.map.box(launch::playButton)); } if (o.show && !(p.slim && g_brain.chosen() >= launch::OURS && g_brain.chosen() <= launch::LASTOURS)) launch::frame(g_px, o.frame); g_map = p.map; g_ground = launch::groundOf(p); g_panel = !p.slim; g_news = g_panel && p.news && !p.asks; g_asks = g_panel && p.asks == 1; if (g_panel) g_more = (p.extras & 7) | (g_cover ? launch::M_COVER : 0); if (static int had; had != (g_news | g_asks << 1 | g_only << 2 | g_more << 3)) { had = g_news | g_asks << 1 | g_only << 2 | g_more << 3; g_changed = now; } { static bool first; if (g_panel && !first) { first = true; session::mark(g_box, steps::PANEL); } } if (static bool shown; g_asks && !shown) { shown = true; g_askAt = now; later(J_SHOWN); logf_("the last game did not close properly: asked, once"); } drawn = true; }
    g_shown = g_panel; QueryPerformanceCounter(&t1); QueryPerformanceFrequency(&per); { const LONG us = (LONG)((t1.QuadPart - t0.QuadPart) * 1000000 / per.QuadPart); if (us > g_most) g_most = us; static guard::Slow slow; const DWORD t = GetTickCount(); if (slow.took(t, us / 1000, due::since(t, g_late) < 1000)) g_slow = 1; }
    stage(DRAWING); r = oLayered(h, to, pos, size, drawn ? g_dc : from, src, key, blend, flags); stage(PRESSING); // the launcher's own picture is never written to
    for (int i = 0; i < o.n; i++) { auto& a = o.acts[i]; switch (a.t) { case launch::Act::MOVE: say(WM_MOUSEMOVE, 0, a.x, a.y); break; case launch::Act::PRESS: say(WM_LBUTTONDOWN, MK_LBUTTON, a.x, a.y); break; case launch::Act::RELEASE: if (!byItself && g_brain.chosen() == launch::C_START) session::mark(g_box, steps::START); if (g_screen != launch::MAIN) g_extras.pressed(now); say(WM_LBUTTONUP, 0, a.x, a.y); break; case launch::Act::WHEEL: say(WM_MOUSEWHEEL, MAKEWPARAM(0, a.wheel), a.x, a.y); break; } }
    stage(OUTSIDE); inside = false; return r;
}

// ---------- the launcher's message boxes ----------
// Windows' own small questions stand still in the launcher's thread, so the controller's thread serves them, with the keys Windows has for it. One with anything else in it than texts and buttons is left alone: the crash report has a field for an address.
static BOOL CALLBACK onlyButtons(HWND c, LPARAM ok) { char n[32] = ""; GetClassNameA(c, n, sizeof n); if (_stricmp(n, "Button") && _stricmp(n, "Static")) { *(bool*)ok = false; return FALSE; } return TRUE; }
static bool plainBox(HWND h) { DWORD p = 0; char n[16] = ""; if (!h || !GetWindowThreadProcessId(h, &p) || p != GetCurrentProcessId() || !GetClassNameA(h, n, sizeof n) || strcmp(n, "#32770")) return false; bool ok = true; EnumChildWindows(h, onlyButtons, (LPARAM)&ok); return ok; }
static void box(HWND fg, bool pad, WORD held, WORD pressed) {
    static HWND was; static DWORD since; static bool armed; if (!pad) { armed = false; return; } if (fg != was) { was = fg; since = GetTickCount(); armed = false; } if (!held) { armed = true; if (!pressed) return; } if (!pressed || !armed || !plainBox(fg)) return;
    armed = false; if (GetTickCount() - since < launch::SETTLE) return;
    WORD key = pressed & launch::A ? VK_RETURN : pressed & launch::B ? VK_ESCAPE : pressed & (launch::LEFT | launch::UP) ? VK_LEFT : pressed & (launch::RIGHT | launch::DOWN) ? VK_RIGHT : 0; if (!key) return;
    GUITHREADINFO g = {}; g.cbSize = sizeof g; HWND to = GetGUIThreadInfo(GetWindowThreadProcessId(fg, 0), &g) && g.hwndFocus && (g.hwndFocus == fg || IsChild(fg, g.hwndFocus)) ? g.hwndFocus : fg; PostMessageW(to, WM_KEYDOWN, key, 1); PostMessageW(to, WM_KEYUP, key, 0xC0000001); logf_("message box: %s", key == VK_RETURN ? "confirmed" : key == VK_ESCAPE ? "Escape" : "the other button");
}

// Said by the controller's thread 5, 20 and 60 s after the window has come, and once more when the launcher has drawn nothing for 10 s: does it still draw, where does it stand, has our part found its Flash, is our panel there?
static void witness(HWND w) {
    const DWORD now = GetTickCount(); static const DWORD came = now; static int said; static bool still; const DWORD age = now - came; static const DWORD when[] = {5000, 20000, 60000}; const LONG quiet = due::age(now, g_drawnAt); const bool stands = quiet > 10000;
    if (stands && !still) still = true; else if (said < 3 && age >= when[said]) while (said < 3 && age >= when[said]) said++; else { if (!stands) still = false; return; }
    static int lines; if (lines++ >= 12) return; DWORD_PTR r = 0; const bool hung = IsHungAppWindow(w) || (stands && !SendMessageTimeoutA(w, WM_NULL, 0, 0, SMTO_ABORTIFHUNG, 1000, &r)); /* this thread is ours, and a launcher that only lies in the taskbar answers */ static const char* const stages[] = {"between two pictures", "looking at the place of the window", "looking for the Flash", "reading the Flash", "painting our panel", "handing the picture to Windows", "moving the pointer", "taking the mouse", "", "asking it for clothes and figures"}; static const char* const flash[] = {"not looked for yet", "not there", "there, but cannot be read (1)", "there, but cannot be read (2)", "there, but another kind", "found"};
    logf_("after %lu s: %ld pictures, the last %ld ms ago, now %s; the Flash: %s, %s; our panel: %s; the launcher %s; our part needed %ld.%ld ms at most for a picture", age / 1000, g_drawn, quiet, stages[g_stage], flash[g_flash], g_fit > 0 ? "its buttons are known" : g_fit < 0 ? "its buttons are others" : "its buttons are not read", g_shown ? "there" : "not there", hung ? "does not answer Windows" : "answers Windows", g_most / 1000, g_most % 1000 / 100); if (stands && hung) session::give(g_box, logf_, 103); }

// Said once if our part still waits after 10 s, and what for. From the controller's thread, which does not depend on the launcher drawing. The launcher may take longer: then the other lines follow as always
static void waits(HWND w) {
    static const DWORD came = GetTickCount(); static bool told; const DWORD now = GetTickCount(); if (told || g_fit || now - came < 10000) return; told = true; const ULONGLONG up = (session::clock() - session::booted()) / 600000000;
    logf_("still waiting after 10 s: %s (the Flash was read %d times). Windows is on for %lu hours", !w ? "the launcher has drawn nothing" : g_flash == 0 ? "its Flash was not looked for" : g_flash == 1 ? "its Flash is not there" : g_flash != 5 ? "its Flash is another kind" : !g_looks ? "nothing has looked at the buttons in the Flash" : "the buttons in the Flash cannot be read", g_looks, (DWORD)(up / 60)); }
static bool others() { static DWORD first; const DWORD now = GetTickCount(); if (!first && g_drawn) first = due::stamp(now); if (first) if (const int n = guests::watch(g_dir, now - first, logf_); n > 0) session::mark(g_box, steps::HOOKED, n); return false; } // the writer's thread, every time round: programs of others in the launcher

static volatile LONG g_brokeAt;
// The guard, guard.h: does the launcher stand in our part, or is our part slow? Then it lets go by itself, as at the end, and the next start goes without it. From the controller's thread, which does not depend on the launcher. A launcher that stands somewhere else is none of our doing, and letting go would not help it
static LONG CALLBACK broke(EXCEPTION_POINTERS* e) { // something broke in the launcher's thread while it was in our part: noted at once, as the program may end with it. If somebody deals with it, watch takes the note back
    const LONG at = g_stage; if (e->ExceptionRecord->ExceptionCode >= 0xC0000000 && GetCurrentThreadId() == g_main && ours(at) && session::whole(g_box)) g_brokeAt = g_steps, session::hold(g_box, g_box->stage, at); return EXCEPTION_CONTINUE_SEARCH; }
static void watch(HWND w) {
    if (session::whole(g_box) && g_box->end != session::RUNNING) return; // it has crashed, and its handler shows a window or takes its time: that is no standing still, and where it broke stays noted
    if (session::whole(g_box) && g_box->stage && g_steps != g_brokeAt && g_stage == OUTSIDE) g_box->stage = 0; /* only once it is out of our part: the window of a crash handler looks for messages inside of it */
    static guard::Stuck stuck; static DWORD last = GetTickCount(), came = last; static bool good; const DWORD now = GetTickCount(), passed = now - last; last = now; if (passed > 150) g_late = (LONG)due::stamp(now); // it sleeps 58 ms at most
    const LONG at = g_stage; const bool stands = stuck.look(ours(at), (DWORD)g_steps, passed); if (stands || g_slow) { if (session::whole(g_box)) session::hold(g_box, g_box->stage, ours(at) ? at : 0), session::hold(g_box, g_box->part, session::BAD); session::give(g_box, logf_, 103); logf_(stands ? "the launcher stands in our part, place %ld: it lets go by itself" : "our part is too slow here, place %ld: it lets go by itself", at); InterlockedExchange(&g_giveUp, 1); return; }
    if (!good && g_drawn && now - came >= guard::SOUND && !IsHungAppWindow(w)) { good = true; sound(); } }

extern "C" __declspec(dllexport) void swlpad_launcher(const char* dir) { // on a thread the loader made for it; comes back when the launcher's window is gone
    InitializeCriticalSection(&g_logLock); char p[MAX_PATH + 32], s[32]; snprintf(p, sizeof p, "%sswlpad_launcher.log", dir); g_box = session::find(); { char id[run::ID]; bool alone = true; if (session::whole(g_box)) lstrcpynA(id, g_box->run, sizeof id); else { alone = session::turnOnce(dir, session::LAUNCHER); run::fresh(id); } /* a loader from before 0.1.0-pre.12 does not do it */ const HANDLE log = writer::open(p, alone); run::head(log, dir, id, "launcher"); writer::start(log, others); session::trim(dir, session::LAUNCHER); } logf_("swlpad in the launcher (built " __DATE__ " " __TIME__ ")");
    snprintf(p, sizeof p, "%sswlpad.ini", dir); strcpy(g_ini, p); snprintf(g_dir, sizeof g_dir, "%s", dir); g_mode = modeNow(); g_auto = autoNow(); g_showNews = newsNow(); g_start = g_startNow = startNow(); g_brief = g_start && firstminute::endedEarly(dir); g_ask = GetPrivateProfileIntA("Settings", "AskReport", 1, g_ini) && session::worthAsking(dir); g_pictures = GetPrivateProfileIntA("Settings", "ButtonPictures", 0, g_ini); const bool native = g_mode == 2; if (native) logf_("the game's own controls are set: no controller is read"); GetPrivateProfileStringA("Settings", "Source", "auto", s, sizeof s, p);
    g_base = (BYTE*)GetModuleHandleA(0);
#ifdef STANDIN
    g_known = (const LauncherKnown*)GetProcAddress((HMODULE)g_base, "standin_known"); if (!g_known) { logf_("no stand-in"); return; } while (!*(volatile DWORD*)&g_known->size) Sleep(1); // it is still filling it in
#else
    g_known = &launcherKnown;
#endif
    session::sure(g_box, steps::KNOWN | steps::BEGINS); for (int i = 0; i < launch::VALUES; i++) launch::nameOf(i, g_names[i], sizeof g_names[i]);
    void **layered = 0, **cursor = 0; g_wake = CreateEventA(0, FALSE, FALSE, 0); HANDLE worker = 0; if (known() && g_wake && (worker = CreateThread(0, 0, works, 0, 0, 0))) { layered = &at<void*>(g_known->updateLayered); cursor = &at<void*>(g_known->getCursorPos); oLayered = (LayeredFn)*layered; oCursor = (CursorFn)*cursor; }
    void* veh = layered ? AddVectoredExceptionHandler(0, broke) : 0; if (layered) canvas(); // all its words are drawn here, before the launcher's thread is with us: that takes longer than a picture may
    { const LauncherOrders* files = &launcherOrders;
#ifdef STANDIN
      files = (const LauncherOrders*)GetProcAddress((HMODULE)g_base, "standin_orders");
#endif
      const char* odd = layered && files ? 0 : "not asked"; if (!odd) for (auto& c : files->code) if (!odd && !same(g_base + c.at, c.bytes)) odd = c.what; if (layered && odd) logf_("clothes and figures: this launcher is not as expected (%s), nothing is fetched", odd); else if (!odd && !g_extras.begin(g_base, files, readable, g_dir, iniNow("FetchExtras", 1) != 0, logf_)) logf_("clothes and figures: no thread for it, nothing is fetched"); }
    if (!layered || !setSlot(cursor, (void*)hCursor) || !setSlot(layered, (void*)hLayered)) { if (cursor && *cursor == (void*)hCursor) setSlot(cursor, (void*)oCursor); session::sure(g_box, steps::KNOWN | steps::FAILED); session::give(g_box, logf_, 102); sound(); g_extras.end(); logf_("end"); return; }
    { char o[MAX_PATH + 40]; char e[MAX_PATH + 40]; snprintf(o, sizeof o, "%sswlpad\\swlpad_update.old", g_dir); snprintf(e, sizeof e, "%sswlpad\\swlpad_update.exe", g_dir); if (!updater::runs() && (GetFileAttributesA(e) != INVALID_FILE_ATTRIBUTES || !MoveFileExA(o, e, 0))) DeleteFileA(o); } // the program that updated could not take itself away while it ran. If it was stopped before the new one was there, the old one goes back
    session::sure(g_box, steps::KNOWN); logf_("ready"); g_looking = g_auto; if (HANDLE t = CreateThread(0, 0, lookUp, 0, 0, 0)) CloseHandle(t); else g_looking = 0;
    static HidPad hid; XPad x; bool haveX = false; int slot = -1; DWORD scan = 0, front = 0; WORD last = 0; launch::Hold hold; bool l1 = false;
    for (;; Sleep(8)) { if (const DWORD t = lived()) g_box->alive = t; // the controller is read only while the launcher or a message box of its is in front, and let go of two seconds after
        HWND w = g_wnd; if (g_giveUp || (w && !IsWindow(w))) break; if (g_startNow) InterlockedExchange(&g_hold, hold.step(GetTickCount(), l1 || GetAsyncKeyState(VK_SHIFT) < 0)); l1 = false; waits(w); if (!w) { Sleep(50); continue; } witness(w); watch(w); if (g_giveUp) break;
        HWND fg = GetForegroundWindow(); DWORD now = GetTickCount(), who = 0; if (fg) GetWindowThreadProcessId(fg, &who); if (who == GetCurrentProcessId()) front = now; if (native && g_mode == 2) front = 0; // switched over in here it goes on until the launcher is closed, so that it can be switched back
        if (!front || now - front > 2000) { if (hid.isOpen()) hid.close(); slot = -1; g_pad = g_held = g_pressed = 0; last = 0; Sleep(50); continue; }
        ds::State st = {}; bool ok = false;
        if (hid.isOpen()) ok = hid.poll(&st) && hid.live(); else if (slot >= 0) { XINPUT_STATE xs = {}; if (x.get(slot, &xs) == ERROR_SUCCESS) { auto& g = xs.Gamepad; st = {g.wButtons, g.bLeftTrigger, g.bRightTrigger, g.sThumbLX, g.sThumbLY, g.sThumbRX, g.sThumbRY}; ok = true; } else slot = -1; }
        if (!hid.isOpen() && slot < 0 && due::at(now, scan)) { scan = now + 1000; if (_stricmp(s, "xinput")) hid.open(logf_); if (!hid.isOpen() && _stricmp(s, "dualsense")) { if (!haveX) { haveX = true; x.load(logf_); } for (int i = 0; x.get && i < 4 && slot < 0; i++) { XINPUT_STATE xs; if (x.get(i, &xs) == ERROR_SUCCESS) slot = i; } } }
        if (!ok) { InterlockedExchange(&g_pad, 0); g_held = 0; InterlockedExchange(&g_pressed, 0); last = 0xFFFF; box(fg, false, 0, 0); continue; } // 0xFFFF: what is held when it comes back counts as held, not as pressed
        WORD all = launch::PRESSES | 15, held = st.buttons & all, pressed = held & ~last; last = held; l1 = (st.buttons & 0x100) != 0; g_lx = st.lx; g_ly = st.ly; g_ry = st.ry; g_held = held; InterlockedExchange(&g_pad, hid.isOpen() ? 1 : 2);
        if (fg == w) InterlockedOr(&g_pressed, pressed); else box(fg, true, held, pressed);
    }
    InterlockedExchange(&g_off, 1); g_extras.end(); hid.close(); sound(); for (int i = 0; i < 20 && ours(g_stage); i++) Sleep(10); /* out of our part, if it comes out */ if (veh) RemoveVectoredExceptionHandler(veh); if (g_hook) UnhookWindowsHookEx(g_hook); if (*layered == (void*)hLayered) setSlot(layered, (void*)oLayered); if (*cursor == (void*)hCursor) setSlot(cursor, (void*)oCursor);
    session::mark(g_box, steps::LETGO); SetEvent(g_wake); if (worker) { WaitForSingleObject(worker, 3000); CloseHandle(worker); } logf_("our part needed %ld.%ld ms at most for a picture, of %ld", g_most / 1000, g_most % 1000 / 100, g_drawn); logf_("the controller is let go, everything is as it was"); writer::drain();
}
BOOL WINAPI DllMain(HINSTANCE h, DWORD why, void* ends) { if (why == DLL_PROCESS_DETACH && ends) writer::drain(true); if (why == DLL_PROCESS_ATTACH) DisableThreadLibraryCalls(h); return TRUE; }
