// src/inifile.h against a second process that holds addon.ini, writes it anew bit by bit, or takes it away for a moment. usage: findini.exe; findini.exe <what> <file> <ms> is the second process
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string>
#include "inifile.h"
static int g_bad; static void ck(const char* w, bool ok) { printf("%s findini: %s\n", ok ? "ok  " : "FAIL", w); g_bad |= !ok; }
static std::string body() { std::string s = "; mine\r\n[Addon]\r\nTitle=Perf\r\n\r\n[Settings]\r\nCores=0\r\n"; for (int i = 0; i < 40; i++) s += "; a line of the player\r\n"; return s + "LimitFps=77\r\n"; }
static HANDLE all(const char* f, DWORD how, DWORD share) { return CreateFileA(f, GENERIC_WRITE, share, 0, how, 0, 0); }
static void puts_(HANDLE h, const std::string& s) { DWORD w; WriteFile(h, s.data(), (DWORD)s.size(), &w, 0); }
static int other(const char* what, const char* f, int ms) { // says by an event that it has begun
    HANDLE go = OpenEventA(EVENT_MODIFY_STATE, FALSE, "swlpad_findini"); std::string s = body(); const DWORD every = FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE;
    if (!strcmp(what, "hold")) { HANDLE h = all(f, OPEN_EXISTING, 0); if (h == INVALID_HANDLE_VALUE) return 2; SetEvent(go); Sleep(ms); CloseHandle(h); }
    if (!strcmp(what, "rewrite")) { HANDLE h = all(f, CREATE_ALWAYS, every); if (h == INVALID_HANDLE_VALUE) return 2; puts_(h, s.substr(0, s.size() * 2 / 3)); SetEvent(go); Sleep(ms); puts_(h, s.substr(s.size() * 2 / 3)); CloseHandle(h); } // cut to nothing, then filled again, as fopen("w") does it: everybody may read and write meanwhile
    if (!strcmp(what, "away")) { std::string o = std::string(f) + ".old"; if (!MoveFileExA(f, o.c_str(), MOVEFILE_REPLACE_EXISTING)) return 2; SetEvent(go); Sleep(ms); HANDLE h = all(f, CREATE_ALWAYS, every); puts_(h, s); CloseHandle(h); }
    return 0;
}
static std::string text(const std::string& f) { std::string t; inifile::read(f.c_str(), &t); return t; }
static std::string lines(std::string s) { for (size_t i; (i = s.find("\r\n\r\n")) != s.npos;) s.erase(i, 2); return s; } // the system's own function, which a click uses, may leave out empty lines
static bool there(const std::string& f) { return GetFileAttributesA(f.c_str()) != INVALID_FILE_ATTRIBUTES; }
int main(int c, char** v) {
    if (c == 4) return other(v[1], v[2], atoi(v[3])); setvbuf(stdout, 0, _IONBF, 0);
    char tmp[MAX_PATH], me[MAX_PATH]; GetTempPathA(sizeof tmp, tmp); GetModuleFileNameA(0, me, sizeof me); std::string f = std::string(tmp) + "findini_" + std::to_string(GetCurrentProcessId()) + ".ini", bak = f + ".bak"; HANDLE go = CreateEventA(0, FALSE, FALSE, "swlpad_findini");
    const inifile::Keys k = {{"Cores", "1"}, {"Query", "1"}}; const std::string b = body(), good = inifile::withKeys(b, "Settings", k), clicked = inifile::withKeys(b, "Settings", {{"Cores", "1"}});
    auto fresh = [&](const std::string& s) { DeleteFileA(f.c_str()); inifile::write(f.c_str(), s, false); };
    auto with = [&](const char* what, int ms, auto run) { fresh(b); std::string l = std::string("\"") + me + "\" " + what + " \"" + f + "\" " + std::to_string(ms); STARTUPINFOA si = {sizeof si}; PROCESS_INFORMATION p; if (!CreateProcessA(0, &l[0], 0, 0, FALSE, 0, 0, 0, &si, &p)) { ck("the second process starts", false); return; }
        HANDLE w[2] = {go, p.hProcess}; if (WaitForMultipleObjects(2, w, FALSE, 60000) != WAIT_OBJECT_0) ck("the second process has the file", false); else run(); WaitForSingleObject(p.hProcess, 60000); CloseHandle(p.hThread); CloseHandle(p.hProcess); };
    fresh(b); ck("nobody else: all set at once, nothing else changed", !inifile::set(f.c_str(), k, b.size()) && text(f) == good && !there(f + ".new")); ck("the file as it was lies beside it", text(bak) == b);
    inifile::set(f.c_str(), {{"Cores", "0"}}, b.size()); ck("and stays that of the first change of the session", text(bak) == b);
    { HANDLE h = all(bak.c_str(), OPEN_EXISTING, 0); SYSTEMTIME y = {2020, 1, 0, 1}; FILETIME t; SystemTimeToFileTime(&y, &t); SetFileTime(h, 0, 0, &t); CloseHandle(h); std::string was = text(f); inifile::click(f.c_str(), "Cores", "1"); ck("one from an earlier session is replaced, by a click too", text(bak) == was); }
    { auto old = [&] { HANDLE h = all(bak.c_str(), OPEN_EXISTING, 0); SYSTEMTIME y = {2020, 1, 0, 1}; FILETIME t; SystemTimeToFileTime(&y, &t); SetFileTime(h, 0, 0, &t); CloseHandle(h); }; int kept = 0; // a good copy of an earlier session, and addon.ini has been spoilt since
      for (int c = 0; c < 4; c++) { DeleteFileA(bak.c_str()); fresh(b); inifile::click(f.c_str(), "Cores", "1"); old(); std::string cut = b.substr(0, b.size() / 3); fresh(c < 2 ? cut : c == 2 ? "garbage" : ""); if (c == 1) inifile::set(f.c_str(), k, cut.size(), 2, 5); else { inifile::click(f.c_str(), "Cores", "1"); inifile::click(f.c_str(), "Cores", "0"); } kept += text(bak) == b; }
      printf("     %d of 4 good copies kept\n", kept); ck("a good copy is not replaced by a file that is cut off, garbage or empty", kept == 4 && !there(bak + ".new")); DeleteFileA(bak.c_str()); }
    // More tries than the real ones, so that a busy computer does not decide: what counts is that they wait, and what they do then
    with("rewrite", 1000, [&] { std::string t; ck("a file that is half written is never read", inifile::read(f.c_str(), &t) == inifile::BUSY && t.empty()); }); // the swap is refused while it is open, so the half would only win if the other ended just between our reading and our swap
    with("rewrite", 300, [&] { const char* w = inifile::set(f.c_str(), k, 0, 400, 25); ck("another program writes the file anew: waited for, nothing of it lost", !w && text(f) == good); });
    with("away", 300, [&] { const char* w = inifile::set(f.c_str(), k, 0, 400, 25); ck("another program takes it away and puts it back: waited for, nothing lost", !w && text(f) == good); });
    with("hold", 300, [&] { const char* w = inifile::set(f.c_str(), k, b.size(), 400, 25); ck("another program holds it for a while: set afterwards", !w && text(f) == good); });
    with("hold", 6000, [&] { DWORD a = GetTickCount(); const char* w = inifile::set(f.c_str(), k, b.size()); DWORD t = GetTickCount() - a; ck("held all the time: gives up and says so", w && t >= 400 && t < 5000 && !there(f + ".new")); }); ck("and nothing was touched", text(f) == b);
    with("hold", 300, [&] { bool w = inifile::click(f.c_str(), "Cores", "1", 400, 25); ck("a click while another program holds it: tried again, set", w && lines(text(f)) == lines(clicked)); });
    with("rewrite", 300, [&] { bool w = inifile::click(f.c_str(), "Cores", "1", 400, 25); ck("a click while another program writes it anew: nothing lost", w && lines(text(f)) == lines(clicked)); });
    with("hold", 6000, [&] { ck("a click while it is held all the time: says no", !inifile::click(f.c_str(), "Cores", "1")); }); ck("and nothing was touched by the click", text(f) == b);
    fresh(b.substr(0, b.size() / 3)); ck("much shorter than it was: not written", inifile::set(f.c_str(), k, b.size(), 2, 5) && text(f) == b.substr(0, b.size() / 3)); fresh("[Addon]\r\nTitle=Perf\r\n"); ck("without [Settings]: not written", inifile::set(f.c_str(), k, 0, 2, 5) && text(f) == "[Addon]\r\nTitle=Perf\r\n");
    fresh("\xFF\xFE["); ck("UTF-16: not written", inifile::set(f.c_str(), k, 0, 2, 5) != 0); DeleteFileA(f.c_str()); ck("not there after all tries: not made up", inifile::set(f.c_str(), k, 0, 2, 5) && !there(f)); ck("but a click makes one for an addon that has none", inifile::click(f.c_str(), "Cores", "1") && there(f));
    for (auto e : {"", ".bak", ".old", ".new"}) DeleteFileA((f + e).c_str()); puts(g_bad ? "FAIL" : "PASS findini"); return g_bad;
}
