// swlpad.ini with two who change it at the same time: the core (src/store.h, its real thread) and our part of the launcher (settingsfile::change), which is a second process here as in life. usage: bothini.exe; bothini.exe <role> [n] is the second one
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include "store.h"
static const char* INI = "both.ini"; static int bad; static char g_path[MAX_PATH + 16]; static volatile LONG g_notSaved;
static void ck(const char* what, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", what); if (!ok) bad = 1; fflush(stdout); }
static std::string text() { std::string t; for (int i = 0; i < 400 && settingsfile::read(g_path, &t, false) == plaintext::BUSY; i++) Sleep(1); return t; }
static int at(const std::string& t, const char* key) { return settingsfile::value(t.c_str(), "Settings", key, -1); }
static void log(const char* f, ...) { char l[400]; va_list a; va_start(a, f); vsnprintf(l, sizeof l, f, a); va_end(a); if (strstr(l, "not saved after")) InterlockedIncrement(&g_notSaved); if (!strstr(l, "menu:") && !strstr(l, "saved with try")) printf("     %s\n", l); }
static std::string body(int l) { std::string t = "; mine\r\n[Settings]\r\nL=" + std::to_string(l) + "\r\nG=0\r\n"; for (int i = 0; i < 300; i++) t += "Key" + std::to_string(i) + "=" + std::to_string(i) + "\r\n"; return t + "[Last]\r\nEnd=1\r\n"; }
static bool whole(const std::string& t) { return t.size() > 3000 && settingsfile::value(t.c_str(), "Last", "End", 0) == 1 && !t.compare(0, 6, "; mine") && at(t, "Key299") == 299; }
static HANDLE other(const char* role, int n) { char exe[MAX_PATH], c[MAX_PATH + 60]; GetModuleFileNameA(0, exe, MAX_PATH); snprintf(c, sizeof c, "\"%s\" %s %d", exe, role, n); STARTUPINFOA s = {}; s.cb = sizeof s; PROCESS_INFORMATION p; if (!CreateProcessA(0, c, 0, 0, FALSE, 0, 0, 0, &s, &p)) { printf("FAIL no second process\n"); exit(1); } CloseHandle(p.hThread); return p.hProcess; }
static DWORD over(HANDLE h) { DWORD r = 99; WaitForSingleObject(h, 60000); GetExitCodeProcess(h, &r); CloseHandle(h); return r; }
static HANDLE flag(const char* n) { char b[60]; snprintf(b, sizeof b, "Local\\swlpad-both-%s", n); return CreateEventA(0, TRUE, FALSE, b); }
static bool until(bool (*is)(), DWORD ms) { const DWORD t = GetTickCount(); while (!is()) { if (GetTickCount() - t > ms) return false; Sleep(5); } return true; }
static void want(const char* key, int v) { pad::Change c = {}; strcpy(c.sec, "Settings"); strcpy(c.key, key); snprintf(c.val, sizeof c.val, "%d", v); store::want(&c, 1); }

static int second(const char* role, int n) { // what the launcher does; the number it returns is how much went wrong
    DWORD code; int wrong = 0, seen = -1; auto set = [&](int v) { return settingsfile::change(g_path, 2000, &code, [&](char* t, int cap) { if (at(t, "L") != v - 1) wrong++; if (at(t, "G") < seen) wrong++; seen = at(t, "G"); char b[16]; snprintf(b, sizeof b, "%d", v); return pad::setIni(t, cap, "Settings", "L", b); }); };
    if (!strcmp(role, "press")) for (int i = 1; i <= n; i++) { if (const char* why = set(i)) { printf("     press %d: %s (%lu)\n", i, why, code); wrong++; } Sleep(2 + i % 7); }
    if (!strcmp(role, "careless")) for (int i = 1; i <= n; i++) { std::string t = text(); static char b[65536]; if (at(t, "L") != i - 1 || at(t, "G") < seen) wrong++; seen = at(t, "G"); strcpy(b, t.c_str()); char v[16]; snprintf(v, sizeof v, "%d", i); pad::setIni(b, sizeof b, "Settings", "L", v); Sleep(4); DWORD e; settingsfile::put(g_path, b, &e); Sleep(3); } // as it was before: no turn
    if (!strcmp(role, "hold") || !strcmp(role, "die")) { settingsfile::Turn t(g_path, 1000); SetEvent(flag("has")); Sleep(n); if (*role == 'd') TerminateProcess(GetCurrentProcess(), 7); }
    if (!strcmp(role, "mend")) { settingsfile::Turn t(g_path, 1000); SetEvent(flag("has")); Sleep(n); DWORD e; settingsfile::put(g_path, body(77), &e); }
    return wrong;
}
static volatile LONG g_halt, g_odd, g_looks; static DWORD WINAPI watcher(void*) { int l = -1, g = -1; while (!g_halt) { const std::string t = text(); g_looks = g_looks + 1; if (!whole(t) || at(t, "L") < l || at(t, "G") < g) InterlockedIncrement(&g_odd); l = at(t, "L"); g = at(t, "G"); Sleep(1); } return 0; } // somebody who only reads: never empty, never half, and no number goes back
static int plays(const char* role, int n, DWORD* slowest) { // both at once. Returns what the second one found wrong
    HANDLE h = other(role, n); DWORD t = GetTickCount(); for (int i = 1; i <= n; i++) { LARGE_INTEGER a, b, f; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a); want("G", i); store::number("Settings", "G", 0); QueryPerformanceCounter(&b); const DWORD us = (DWORD)((b.QuadPart - a.QuadPart) * 1000000 / f.QuadPart); if (us > *slowest) *slowest = us; Sleep(3 + i % 5); }
    const int wrong = (int)over(h); until([] { AcquireSRWLockShared(&store::g_lock); const bool none = store::g_list.empty(); ReleaseSRWLockShared(&store::g_lock); return none; }, 3000); printf("     %s: %d changes each in %lu ms, slowest call of the game %lu us\n", role, n, GetTickCount() - t, *slowest); return wrong;
}
int main(int c, char** v) {
    setvbuf(stdout, 0, _IONBF, 0); GetFullPathNameA(INI, sizeof g_path, g_path, 0); if (c > 2) return second(v[1], atoi(v[2]));
    DWORD e, slow = 0; const int N = 300; settingsfile::put(g_path, body(0), &e); DeleteFileA((std::string(g_path) + ".bak").c_str()); if (!store::start(g_path, log)) { puts("FAIL no thread"); return 1; } until([] { return store::g_ready != 0; }, 3000);

    HANDLE w = CreateThread(0, 0, watcher, 0, 0, 0); const int wrong = plays("press", N, &slow); g_halt = 1; WaitForSingleObject(w, 5000); std::string t = text(); printf("     looked at %ld times, %ld odd, %d wrong, L=%d G=%d\n", g_looks, g_odd, wrong, at(t, "L"), at(t, "G"));
    ck("both at once: no change of either is lost or put back", !wrong && at(t, "L") == N && at(t, "G") == N && !g_notSaved); ck("and nobody ever finds the file empty, half written or older than before", !g_odd && g_looks > 50); ck("the thread that hands over a change waits for nobody", slow < 20000);
    ck("nothing is left beside it", GetFileAttributesA((std::string(g_path) + ".new").c_str()) == INVALID_FILE_ATTRIBUTES);

    HANDLE has = flag("has"); HANDLE h = other("hold", 700); WaitForSingleObject(has, 5000); DWORD t0 = GetTickCount(); want("G", 1001); until([] { return at(text(), "G") == 1001; }, 3000); DWORD ms = GetTickCount() - t0; over(h); ck("the launcher has the turn for 0.7 s: saved right after", at(text(), "G") == 1001 && ms >= 400 && ms < 1500 && !g_notSaved);
    ResetEvent(has); h = other("hold", 3500); WaitForSingleObject(has, 5000); t0 = GetTickCount(); want("G", 1002); until([] { return g_notSaved != 0; }, 3400); ms = GetTickCount() - t0; printf("     given up after %lu ms\n", ms); over(h); ck("for longer: given up after the same two seconds as for a file that is held, and it says so", g_notSaved == 1 && ms >= 1900 && ms < 2600 && at(text(), "G") == 1001);
    ResetEvent(has); h = other("die", 200); WaitForSingleObject(has, 5000); over(h); want("G", 1003); ck("the launcher ends while it has the turn: the next one gets it", until([] { return at(text(), "G") == 1003; }, 1500));
    { settingsfile::Turn mine(g_path, 1000); h = other("press", 1); Sleep(300); } over(h); ck("and the launcher waits for the game's", at(text(), "L") == 1);

    ResetEvent(has); h = other("mend", 1600); WaitForSingleObject(has, 5000); inifile::write(g_path, "", false); over(h); Sleep(900); ck("the launcher puts a good file there while the game wants to put its last one back: the newer one stays", at(text(), "L") == 77);
    store::stop(); const std::string nought(900, '\0'); inifile::write(g_path, nought, false); DWORD code; const char* why = settingsfile::change(g_path, 200, &code, [](char*, int) { return true; }); std::string raw; inifile::read(g_path, &raw); ck("a damaged file is not touched by the launcher", why && raw == nought);
    inifile::write(g_path, "", false); why = settingsfile::change(g_path, 200, &code, [](char*, int) { return true; }); inifile::read(g_path, &raw); ck("nor an empty one", why && raw.empty());
    DeleteFileA(g_path); why = settingsfile::change(g_path, 200, &code, [](char*, int) { return true; }); ck("nor is one made where there is none", why && GetFileAttributesA(g_path) == INVALID_FILE_ATTRIBUTES);

    settingsfile::put(g_path, body(0), &e); InterlockedExchange(&store::g_quit, 0); store::g_last.clear(); store::start(g_path, log); slow = 0; const int lost = plays("careless", 100, &slow); ck("without the turn changes are lost, so this test can see it", lost > 0 || at(text(), "G") != 100 || at(text(), "L") != 100); store::stop();
    for (const char* x : {"", ".bak", ".damaged", ".new"}) DeleteFileA((std::string(g_path) + x).c_str()); puts(bad ? "FAIL" : "PASS bothini"); return bad;
}
