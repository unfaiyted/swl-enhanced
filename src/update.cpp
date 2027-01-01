// swlpad\swlpad_update.exe: gets the newest version from GitHub and puts it into the game's folder. "Update now" in our panel of the launcher starts it, the same file on Windows and under Proton; it can also be started by itself.
// Started with "report" it is another program: "Report a problem", report.h.
// Nothing happens without a click: from the launcher the question was asked there, by itself it has a button. No administrator, no setting of Windows, and what a virus scanner stops stays stopped.
// The order: ask, download, compare the checksum, unpack in memory, add the parts of the player's own game (gameparts.h), write all that is new into swlpad\updating and copy there what it replaces. Until here nothing of the mod has changed.
// Then the launcher closes in its own way, and each file changes places in one step, so that at no time one is missing or half written; swlpad.version is the last. If anything fails, what was there comes back. If the program itself is stopped in between, swlpad\updating\plan is left, and the next start puts everything back first.
// With "Update automatically" (AutoUpdate=1, off until the player switches it on) the launcher starts it with "auto": no window, below normal priority. It prepares everything, waits for the launcher's word that Start can be pressed, as then nothing of the game is being changed, and swaps the files while the launcher stays open. The launcher runs from a copy of our part; only the loader is in use, so a version with another loader is left to the button.
// When the launcher closes before that, or the game runs, nothing is changed and it is tried the next time. What comes out is its exit code (updater.h).
// What is written into swlpad\update.log is what the window said, without folders.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <winhttp.h>
#include <bcrypt.h>
#include <commctrl.h>
#include <tlhelp32.h>
#include <stdarg.h>
#include <atomic>
#include "gameparts.h"
#include "hidpad.h"
#include "plan.h"
#include "updater.h"
#include "updates.h"
#include "xpad.h"
#include "due.h"
namespace fs = std::filesystem; using gameparts::readAll; using gameparts::writeAll;
struct Fail { std::wstring text; bool line = true; int code = updater::FAILED; }; // line: with the line to paste; code: for "auto"
static fs::path g_game, g_self, g_work; static HWND g_wnd, g_text, g_bar, g_copy, g_go; static HFONT g_font; static FILE* g_log; static std::atomic<bool> g_stop, g_fixed; static bool g_now, g_auto, g_changed, g_undone = true, g_waits, g_renamed, g_lost, g_mixed, g_restored; static HANDLE g_ready, g_go_, g_launcher; static int g_code; static std::wstring g_line;
// now: started by the launcher after a click; auto: by itself; go_: the launcher's word for "auto"; fixed: files are being changed, the window cannot be closed; changed, undone: did it touch anything, and is it as before again; renamed: this running program has its other name; lost: a file and its copy are both gone; mixed: files of two versions, and no way back, so all of the newest is installed
enum { SAY = WM_APP + 1, STEP, DONE, LEAVE }; // to the window: text; 0..100 or -1; the end, with (1) or without the line; close
static bool wine() { HMODULE n = GetModuleHandleA("ntdll.dll"); return n && GetProcAddress(n, "wine_get_version"); }
static std::wstring wide(const std::string& s) { std::wstring r(s.size() + 1, 0); r.resize(MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &r[0], (int)r.size())); return r; }
static void logf_(const char* f, ...) { if (!g_log) return; va_list a; va_start(a, f); vfprintf(g_log, f, a); va_end(a); fputc('\n', g_log); fflush(g_log); }
static void say(const std::wstring& t) { logf_("%ls", t.c_str()); SendMessageW(g_wnd, SAY, 0, (LPARAM)t.c_str()); }
static DWORD g_begunAt; static void over() { logf_("code %d, after %lu s", g_code, (GetTickCount() - g_begunAt) / 1000); logf_("end"); }
static void keepLogs() { const fs::path d = g_game / "swlpad" / "logs"; CreateDirectoryW(d.c_str(), 0); for (int i = 3; i > 0; i--) MoveFileExW((i > 1 ? d / ("update-" + std::to_string(i - 1) + ".log") : g_game / "swlpad" / "update.log").c_str(), (d / ("update-" + std::to_string(i) + ".log")).c_str(), MOVEFILE_REPLACE_EXISTING); } // those of the last three times: one that did not work is looked at only after the next
static void step(int percent) { PostMessageW(g_wnd, STEP, percent, 0); }
static void check() { if (g_fixed) return; if (g_stop) throw Fail{L"Stopped.", false, updater::LATER}; if (g_auto && WaitForSingleObject(g_launcher, 0) != WAIT_TIMEOUT) throw Fail{L"The launcher was closed before the update was ready. It is tried again the next time.", false, updater::LATER}; }

// ---------- GitHub ----------
struct Web { HINTERNET h = 0; ~Web() { if (h) WinHttpCloseHandle(h); } operator HINTERNET() const { return h; } };
static Bytes get(std::string host, std::string path, size_t most, DWORD* status, bool bar) {
    INTERNET_PORT port = INTERNET_DEFAULT_HTTPS_PORT; DWORD flags = WINHTTP_FLAG_SECURE, n; const std::wstring off = L"GitHub could not be reached. Is the computer online?";
#ifdef STANDIN
    char fake[16] = "0"; GetEnvironmentVariableA("FAKE_NEWS", fake, sizeof fake); port = (INTERNET_PORT)atoi(fake); flags = 0; // never the real one in a test: every address leads to this computer
#endif
    Web s; s.h = WinHttpOpen(L"swl-enhanced", 4 /* the proxy Windows is set to */, 0, 0, 0); if (!s.h) s.h = WinHttpOpen(L"swl-enhanced", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, 0, 0, 0); if (!s.h) throw Fail{off}; WinHttpSetTimeouts(s, 15000, 15000, 15000, 20000);
    for (int hop = 0; hop < 5; hop++) { check(); if (!updates::mayAsk(host.c_str(), path.c_str(), hop > 0)) throw Fail{L"GitHub sent this program to an address it does not know, so it stopped."};
#ifdef STANDIN
        const std::wstring at = L"127.0.0.1";
#else
        const std::wstring at = wide(host);
#endif
        Web c, r; c.h = WinHttpConnect(s, at.c_str(), port, 0); if (c.h) r.h = WinHttpOpenRequest(c, L"GET", wide(path).c_str(), 0, 0, 0, flags); n = WINHTTP_DISABLE_REDIRECTS; if (!r.h || !WinHttpSetOption(r, WINHTTP_OPTION_DISABLE_FEATURE, &n, sizeof n)) throw Fail{off};
        if (!WinHttpSendRequest(r, 0, 0, 0, 0, 0, 0) || !WinHttpReceiveResponse(r, 0)) { const DWORD e = GetLastError(); logf_("network error %lu", e); if (e == ERROR_WINHTTP_SECURE_FAILURE) throw Fail{L"The connection to GitHub is not safe: its certificate was not accepted. The computer's clock may be wrong, or something stands in between."}; throw Fail{off, true, updater::LATER}; }
        DWORD code = 0, size = sizeof code; WinHttpQueryHeaders(r, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, 0, &code, &size, 0); *status = code;
        if (code == 301 || code == 302 || code == 303 || code == 307 || code == 308) { wchar_t to[4096]; size = sizeof to; if (!WinHttpQueryHeaders(r, WINHTTP_QUERY_LOCATION, 0, to, &size, 0)) throw Fail{off}; std::string u; for (wchar_t* p = to; *p; p++) u += *p < 128 ? (char)*p : '\\'; const size_t e = u.find('/', 8); if (u.compare(0, 8, "https://") || e == std::string::npos) throw Fail{L"GitHub sent this program to an address it does not know, so it stopped."}; host = u.substr(8, e - 8); path = u.substr(e); continue; }
        if (code != 200) return {}; DWORD whole = 0; size = sizeof whole; if (!WinHttpQueryHeaders(r, WINHTTP_QUERY_CONTENT_LENGTH | WINHTTP_QUERY_FLAG_NUMBER, 0, &whole, &size, 0)) whole = 0;
        Bytes d; uint8_t b[32768]; for (;;) { check(); if (!WinHttpReadData(r, b, sizeof b, &n)) throw Fail{L"The download broke off.", true, updater::LATER}; if (!n) break; if (d.size() + n > most) throw Fail{L"What GitHub sent is larger than it can be."}; d.insert(d.end(), b, b + n); if (bar && whole) step((int)(d.size() * 60ull / whole)); }
        if (whole && d.size() != whole) throw Fail{L"The download broke off.", true, updater::LATER}; return d; }
    throw Fail{off};
}
static std::string sum(const Bytes& d) { uint8_t o[32]; BCRYPT_ALG_HANDLE a = 0; BCRYPT_HASH_HANDLE h = 0; bool ok = !BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, 0, 0) && !BCryptCreateHash(a, &h, 0, 0, 0, 0, 0) && !BCryptHashData(h, (PUCHAR)d.data(), (ULONG)d.size(), 0) && !BCryptFinishHash(h, o, 32, 0); if (h) BCryptDestroyHash(h); if (a) BCryptCloseAlgorithmProvider(a, 0); if (!ok) throw Fail{L"Windows could not work out a checksum."}; std::string r; char t[3]; for (int x : o) { snprintf(t, 3, "%02x", x); r += t; } return r; }

// ---------- what runs ----------
static bool launcherRuns() { // one from this folder, or one whose folder cannot be read; other games of Funcom have a ClientPatcher, too. The same folder can have two names (S: and Z: under Proton, a link), so the file itself is compared as well
    static wchar_t p[4096]; auto file = [](const wchar_t* n, BY_HANDLE_FILE_INFORMATION* i) { HANDLE h = CreateFileW(n, 0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; const bool ok = GetFileInformationByHandle(h, i); CloseHandle(h); return ok; };
    auto same = [&](const wchar_t* a, const wchar_t* b) { BY_HANDLE_FILE_INFORMATION x, y; return !_wcsicmp(a, b) || (file(a, &x) && file(b, &y) && x.nFileIndexLow == y.nFileIndexLow && x.nFileIndexHigh == y.nFileIndexHigh && x.nFileSizeLow == y.nFileSizeLow && !CompareFileTime(&x.ftLastWriteTime, &y.ftLastWriteTime)); };
    if (g_launcher && WaitForSingleObject(g_launcher, 0) == WAIT_TIMEOUT) return true; HANDLE s = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0); if (s == INVALID_HANDLE_VALUE) return false; PROCESSENTRY32W e; e.dwSize = sizeof e; bool found = false; const std::wstring mine = (g_game / "ClientPatcher.exe").wstring();
    for (BOOL ok = Process32FirstW(s, &e); ok && !found; ok = Process32NextW(s, &e)) if (!_wcsicmp(e.szExeFile, L"ClientPatcher.exe")) { DWORD n = 4096; HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, e.th32ProcessID); found = !h || !QueryFullProcessImageNameW(h, 0, p, &n) || same(p, mine.c_str()); if (h) CloseHandle(h); }
    CloseHandle(s); return found;
}
static void game() { if (updater::gameRuns()) throw Fail{L"The game is running. Close it, then press \"Update now\" in the launcher again.", false, updater::LATER}; }
static void closeLauncher() { // the launcher closes itself, as with its own Quit, when it is told that all is ready. Nobody is ended from here
    if (g_ready) SetEvent(g_ready); const DWORD begun = GetTickCount(); bool told = false; while (launcherRuns()) { check(); if (!told && GetTickCount() - begun > (g_ready ? 10000u : 0u)) { told = true; say(L"Everything is ready. Please close the launcher, then this goes on by itself."); } Sleep(100); } g_waits = true;
    for (int i = 0; i < 10; i++) { check(); game(); Sleep(100); } // "Start" in the launcher closes it, too
}

// For "auto": what of the game is read here must be the same at the end, for its launcher may be bringing the game up to date
static std::string gameStamp() { std::string r; for (const char* n : {"RDB\\le.idx", "Data\\Gui\\Default\\Hotkeys.xml", "Data\\Gui\\Default\\Flash\\gfxfontlib.swf", "Data\\Gui\\Default\\Flash\\MainMenuWindow.swf"}) { WIN32_FILE_ATTRIBUTE_DATA a = {}; GetFileAttributesExW((g_game / n).c_str(), GetFileExInfoStandard, &a); char t[80]; snprintf(t, sizeof t, "%lx.%lx.%lx;", a.nFileSizeLow, a.ftLastWriteTime.dwHighDateTime, a.ftLastWriteTime.dwLowDateTime); r += t; } return r; }
static void waitGo(const std::string& was) { SetEvent(g_ready); while (WaitForSingleObject(g_go_, 100) == WAIT_TIMEOUT) check(); check(); game(); if (gameStamp() != was) throw Fail{L"The game was brought up to date meanwhile. It is tried again the next time.", false, updater::LATER}; }

// ---------- changing the files ----------
static std::vector<plan::Item> g_items; static bool g_maps, g_hadMaps;
static const char MAPS[] = "Data/Gui/Custom/Flash/SwlPad/maps";
static fs::path at(const std::string& to) { fs::path p = g_game; size_t from = 0; for (;;) { const size_t e = to.find('/', from); p /= to.substr(from, e == std::string::npos ? e : e - from); if (e == std::string::npos) return p; from = e + 1; } }
static bool there(const fs::path& p) { return GetFileAttributesW(p.c_str()) != INVALID_FILE_ATTRIBUTES; }
static bool again(const std::function<bool()>& f) { for (int i = 0;; i++) { if (f()) return true; const DWORD e = GetLastError(); if (i == 15 || (e != ERROR_ACCESS_DENIED && e != ERROR_SHARING_VIOLATION && e != ERROR_LOCK_VIOLATION)) { SetLastError(e); return false; } Sleep(100); } } // a scanner may be reading a file that has just been written
static bool once(const fs::path& a, const fs::path& b) { return MoveFileExW(a.c_str(), b.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH); }
static bool move(const fs::path& a, const fs::path& b) { return again([&] { return once(a, b); }); }
static bool place(const fs::path& a, const fs::path& b) { if (b != g_self || g_renamed) return move(a, b); if (once(a, b)) return true; fs::path old = b; old.replace_extension(".old"); if (!move(b, old)) return false; g_renamed = true; return move(a, b); } // a program that runs cannot be written over, but it can be given another name
static fs::path part(const char* kind, size_t i) { return g_work / kind / std::to_string(i); }
static void toDisk(const fs::path& p) { HANDLE h = CreateFileW(p.c_str(), GENERIC_WRITE, FILE_SHARE_READ, 0, OPEN_EXISTING, 0, 0); if (h != INVALID_HANDLE_VALUE) { FlushFileBuffers(h); CloseHandle(h); } } // else a power failure can leave a name with nothing in it
static void wipe() { std::error_code e; DeleteFileW((g_work / "plan").c_str()); /* first: without it the rest means nothing */ fs::remove_all(g_work, e); }
static bool back() { // from what lies in swlpad\updating; may be done twice
    bool all = true; g_lost = false; for (size_t i = g_items.size(); i-- > 0;) { const fs::path to = at(g_items[i].to), kept = part("old", i); if (there(part("new", i)) && there(to) == g_items[i].had) continue; /* its turn had not come */ if (g_items[i].had) { if (there(kept)) all = place(kept, to) && all; else if (!there(to)) g_lost = true; } else if (there(to)) { if (!again([&] { return DeleteFileW(to.c_str()); })) all = false; else RemoveDirectoryW(to.parent_path().c_str()); } }
    if (g_maps) { const fs::path maps = at(MAPS), old = g_work / "old" / "maps", fresh = g_work / "new" / "maps"; std::error_code e; if (there(old)) { fs::remove_all(maps, e); all = move(old, maps) && all; } else if (!g_hadMaps && !there(fresh)) fs::remove_all(maps, e); }
    logf_(all && !g_lost ? "put back as it was" : "NOT everything could be put back"); if (!all || g_lost) return all; wipe();
    if (g_mixed) try { fs::create_directories(g_work); writeAll(g_work / "plan", (const uint8_t*)"mixed\n", 6); } catch (const std::exception&) {} /* what is back is no whole version: the next start and the launcher have to know */ return true;
}
static bool interrupted() { return there(g_work / "plan"); }
static void recover() { // the plan is only there after all copies were whole
    const Bytes b = readAll(g_work / "plan"); plan::Plan p; const bool whole = plan::read(std::string(b.begin(), b.end()), p); g_lost = false; if (whole) { g_items = p.items; g_maps = p.maps; g_hadMaps = p.hadMaps; if (!back()) { g_undone = false; throw Fail{L"An update was stopped half way before, and not everything could be put back. Is the game or its launcher still running?"}; } } g_items.clear(); g_maps = g_hadMaps = false;
    if (whole && !g_lost) { g_restored = true; say(L"An update was stopped half way before. What you had is back; now it is done again."); return; }
    g_mixed = true; std::error_code e; for (const char* k : {"old", "new"}) fs::remove_all(g_work / k, e); say(L"An update was stopped half way before, and what you had cannot be put back whole. Now all of the newest version is installed."); // the plan stays until that is done
}
static void stage(const std::string& to, const Bytes& d) { // only what is new
    if (!unzip::safe(to)) throw Fail{L"The download has a file name in it that is not allowed."}; const fs::path p = at(to); bool had = there(p); if (had && readAll(p) == d) return; const size_t i = g_items.size(); if (had) { writeAll(part("old", i), readAll(p)); toDisk(part("old", i)); } writeAll(part("new", i), d); toDisk(part("new", i)); const std::string s = sum(d);
    if (!there(part("new", i)) || sum(readAll(part("new", i))) != s) throw Fail{L"A file was taken away or changed as soon as it was written. If a virus scanner did that, it is all right to stop here."}; g_items.push_back({to, had, s});
}
static void change() {
    for (auto& i : g_items) { const fs::path p = at(i.to); if (!i.had || p == g_self) continue; HANDLE h = INVALID_HANDLE_VALUE; if (!again([&] { h = CreateFileW(p.c_str(), GENERIC_READ | GENERIC_WRITE, 0, 0, OPEN_EXISTING, 0, 0); return h != INVALID_HANDLE_VALUE; })) throw Fail{L"This file is in use or protected: " + p.filename().wstring() + L". Close everything of the game."}; CloseHandle(h); }
    const std::string notes = plan::write({g_maps, g_hadMaps, g_items}); writeAll(g_work / "plan.new", (const uint8_t*)notes.data(), notes.size()); toDisk(g_work / "plan.new");
    check(); g_fixed = true; if (!move(g_work / "plan.new", g_work / "plan")) throw Fail{L"Windows did not let this program write in the game's folder."}; g_changed = true; g_undone = false;
#ifdef STANDIN
    char how[16] = "-1"; GetEnvironmentVariableA("FAKE_STOP_AT", how, sizeof how); int left = atoi(how); auto count = [&] { if (left == 0) TerminateProcess(GetCurrentProcess(), 9); left--; };
#else
    auto count = [] {};
#endif
    count(); if (g_maps) { const fs::path maps = at(MAPS); if ((g_hadMaps && !move(maps, g_work / "old" / "maps"))) throw Fail{L"The maps could not be replaced."}; count(); if (!move(g_work / "new" / "maps", maps)) throw Fail{L"The maps could not be replaced."}; count(); }
    for (size_t i = 0; i < g_items.size(); i++) { const fs::path to = at(g_items[i].to); std::error_code e; fs::create_directories(to.parent_path(), e); if (!place(part("new", i), to)) throw Fail{to.filename().wstring() + L" could not be written (Windows says " + std::to_wstring(GetLastError()) + L")."}; count(); step(80 + (int)(20 * i / g_items.size())); }
    for (auto& i : g_items) { const fs::path p = at(i.to); if (!there(p) || sum(readAll(p)) != i.sum) throw Fail{p.filename().wstring() + L" is gone again, or was changed. A virus scanner has probably taken it away: Windows Security > Protection history says so if it was Defender. This program does not go around that."}; }
    if (!again([] { return DeleteFileW((g_work / "plan").c_str()); })) throw Fail{L"The update could not be finished."}; g_changed = false; g_undone = true; wipe();
}

// ---------- the whole way ----------
static std::string textOf(const fs::path& p) { try { const Bytes b = readAll(p); return std::string(b.begin(), b.end()); } catch (const std::exception&) { return ""; } }
static std::string trim(std::string s) { while (!s.empty() && (unsigned char)s.back() <= 32) s.pop_back(); return s; }
struct Look { DWORD id; bool seen; };
static BOOL CALLBACK look(HWND w, LPARAM a) { Look& k = *(Look*)a; DWORD id = 0; GetWindowThreadProcessId(w, &id); if (id == k.id && IsWindowVisible(w)) k.seen = true; return !k.seen; }
static bool reopen() { // once, and whether it stays: the launcher itself, as it closed, in the place Steam gave us
    STARTUPINFOW s = {}; s.cb = sizeof s; PROCESS_INFORMATION p = {}; const std::wstring exe = (g_game / "ClientPatcher.exe").wstring(); if (!CreateProcessW(exe.c_str(), 0, 0, 0, FALSE, 0, 0, g_game.c_str(), &s, &p)) { logf_("the launcher could not be started (%lu)", GetLastError()); return false; } CloseHandle(p.hThread);
    Look l = {p.dwProcessId, false}; for (int i = 0; i < 100 && WaitForSingleObject(p.hProcess, 200) == WAIT_TIMEOUT; i++) { EnumWindows(look, (LPARAM)&l); if (l.seen) break; }
    const bool stays = l.seen && WaitForSingleObject(p.hProcess, 2000) == WAIT_TIMEOUT; CloseHandle(p.hProcess); logf_(stays ? "the launcher is open again" : "the launcher did not stay open"); return stays;
}
static std::wstring work() { // returns the last words; empty: nothing more to say, close
    game(); if (!there(g_game / "RDB" / "le.idx") || !there(g_game / "Data" / "Gui" / "Default" / "Flash" / "gfxfontlib.swf")) throw Fail{L"This program has to be in the folder \"swlpad\" of Secret World Legends, and the game has to be downloaded completely.", false};
    { const Bytes l = there(g_game / "faultrep.dll") ? readAll(g_game / "faultrep.dll") : Bytes(); static const char ours[] = "swlpad_core.dll"; if (!l.empty() && std::search(l.begin(), l.end(), ours, ours + sizeof ours - 1) == l.end()) throw Fail{L"In the game's folder is a faultrep.dll of another mod, and only one can be there.", false}; }
    if (interrupted()) { if (g_auto) throw Fail{L"An update was stopped half way before. That needs a click.", false, updater::LATER}; closeLauncher(); recover(); } else wipe();
    say(L"Asking GitHub for the newest version ..."); step(-1); const std::string ini = textOf(g_game / "swlpad.ini"), have = trim(textOf(g_game / "swlpad.version")); const bool tests = ("\n" + ini).find("\nTestVersions=1") != std::string::npos; DWORD code = 0;
    auto busy = [&] { if (code == 403 || code == 429) throw Fail{L"GitHub answers no more questions from this connection for now. Try again in an hour.", false, updater::LATER}; }; const Bytes a = get("api.github.com", std::string("/repos/unfaiyted/swl-enhanced/releases") + (tests ? "?per_page=30" : "/latest"), 4 << 20, &code, false); busy();
    char v[updates::TEXT]; const std::string answer(a.begin(), a.end()); if (code == 404) throw Fail{L"There is no finished version yet.", false, updater::LATER}; if (code != 200 || !updates::newest(answer.c_str(), tests, v)) throw Fail{L"GitHub did not name a version (its answer: " + std::to_wstring(code) + L").", true, updater::LATER}; const std::wstring V = wide(v);
    if (!g_mixed && updates::valid(have.c_str()) && updates::compare(v, have.c_str()) <= 0) { g_code = updater::NEWEST; return L"You have the newest version, " + wide(have) + (g_waits ? L".\n\nStart the game from Steam as always." : L"."); }
    say(L"Downloading version " + V + L" ..."); const std::string top = std::string("swl-enhanced-") + v, from = std::string("/unfaiyted/swl-enhanced/releases/download/v") + v + "/"; const std::wstring none = L"Version " + V + L" has nothing to download yet. Try again in a few minutes."; auto came = [&] { if (code == 404) throw Fail{none, false, updater::LATER}; if (code != 200) throw Fail{L"GitHub could not send the new version (its answer: " + std::to_wstring(code) + L"). Try again later.", true, updater::LATER}; };
    const Bytes sums = get("github.com", from + "SHA256SUMS", 1 << 16, &code, false); busy(); came(); const Bytes zip = get("github.com", from + top + ".zip", 64 << 20, &code, true); busy(); came();
    { const std::string want = plan::sumOf(std::string(sums.begin(), sums.end()), top + ".zip"); if (want.empty() || sum(zip) != want) throw Fail{L"What came is not what was published: its checksum is wrong. It may have been damaged on the way."}; }
    say(L"Checked. Adding the fonts, icons and maps of your game ..."); step(62); auto f = unzip::files(zip, top); const std::string UI = "mod/ui/SwlPad/"; auto text = [&](const char* n) { return f.count(n) ? trim(std::string(f[n].begin(), f[n].end())) : std::string(); };
    for (const std::string& n : {std::string("mod/faultrep.dll"), std::string("mod/swlpad_core.dll"), std::string("mod/swlpad_launcher.dll"), std::string("mod/swlpad.ini"), UI + "SwlPadBar.swf", UI + "SwlPadLogin.swf", UI + "SwlPadSmall.swf", UI + "SwlPadDesk.swf"}) if (!f.count(n)) throw Fail{L"The download is not complete."}; if (text("VERSION") != v || text("mod/swlpad.version") != v) throw Fail{L"The download says it is another version."};
    if (g_auto && (!there(g_game / "faultrep.dll") || readAll(g_game / "faultrep.dll") != f["mod/faultrep.dll"])) throw Fail{L"This version brings a new loader, which is in use while the launcher is open. \"Update now\" installs it.", false, updater::BUTTON};
    const std::string stamp = gameStamp();
    { ULARGE_INTEGER left; if (GetDiskFreeSpaceExW(g_game.c_str(), &left, 0, 0) && left.QuadPart < 300ull << 20) throw Fail{L"There is too little room on the disk of the game. The update needs 300 MB for a moment.", false}; }
    gameparts::Said said; gameparts::all(g_game, f[UI + "SwlPadBar.swf"], f[UI + "SwlPadLogin.swf"], f[UI + "SwlPadSmall.swf"], f[UI + "SwlPadDesk.swf"], said); check(); step(68);
    { std::error_code e; fs::create_directories(g_work / "new", e); fs::create_directories(g_work / "old", e); fs::create_directories(at(MAPS).parent_path(), e); const fs::path t = at(MAPS).parent_path() / "swlpad-may-i-write.tmp"; try { writeAll(g_work / "try", (const uint8_t*)"", 0); writeAll(t, (const uint8_t*)"", 0); } catch (const std::exception&) { throw Fail{L"Windows does not let this program write in the game's folder. The mod needs that while you play, too, so an administrator would not help: move the game to another place in Steam (Properties > Installed Files)."}; } DeleteFileW(t.c_str()); }
    g_hadMaps = there(at(MAPS)); g_maps = gameparts::maps(g_game, g_work / "new" / "maps", textOf(at(MAPS) / "stamp"), said); for (auto& s : said) logf_("  %s", s.c_str()); check(); step(76);
    { const fs::path own = g_game / "Data" / "Gui" / "Custom" / "Hotkeys.xml"; if (!there(own) || textOf(own).find(gameparts::keysMark) != std::string::npos) { const std::string k = gameparts::keys(readAll(g_game / "Data" / "Gui" / "Default" / "Hotkeys.xml")); if (!k.empty()) stage("Data/Gui/Custom/Hotkeys.xml", Bytes(k.begin(), k.end())); } }
    for (auto& i : f) if (!i.first.compare(0, UI.size(), UI)) stage("Data/Gui/Custom/Flash/SwlPad/" + i.first.substr(UI.size()), i.second);
    for (auto& i : f) if (!i.first.compare(0, 11, "mod/addons/")) { const std::string to = "swlpad/addons/" + i.first.substr(11), name = to.substr(to.rfind('/') + 1); const bool had = there(at(to)); if (name == "addon.ini" ? had : name.size() > 4 && !name.compare(name.size() - 4, 4, ".exe") && !had) continue; stage(to, i.second); } // the player's settings stay; the maker of shaders only where it is already
    if (!there(g_game / "swlpad.ini")) stage("swlpad.ini", f["mod/swlpad.ini"]); if (f.count("mod/swlpad_update.exe")) stage("swlpad/swlpad_update.exe", f["mod/swlpad_update.exe"]);
    for (const char* n : {"swlpad_core.dll", "swlpad_launcher.dll", "faultrep.dll", "swlpad.version"}) stage(n, f[std::string("mod/") + n]); // the version last
    say(g_ready && !g_auto ? L"Everything is ready. The launcher closes now." : L"Everything is ready."); step(80); if (g_auto) waitGo(stamp); else if (!g_waits) closeLauncher(); game(); if (!g_auto && launcherRuns()) throw Fail{L"The launcher was opened again meanwhile. Close it and try once more.", false};
    say(L"Installing version " + V + L" ..."); change(); step(100); logf_("installed"); if (g_auto) return L"Updated to version " + V + L".";
    if (!g_now) return L"Version " + V + L" is installed. Your settings are kept.\n\nStart the game as always."; say(L"Version " + V + L" is installed. The launcher opens again ..."); return reopen() ? L"" : L"Updated to version " + V + L".\n\nStart the game from Steam as always.";
}
static DWORD WINAPI worker(void*) {
    std::wstring end; bool line = false; auto failed = [&](const std::wstring& why, bool l) { g_code = updater::FAILED; if (g_changed) g_undone = back() && !g_lost; else if (!interrupted()) wipe(); g_fixed = false; line = l; // a plan that is still there is needed the next time
        end = why + (!g_undone ? L"\n\nNot everything could be put back. Close the game and everything of it, then start this program again: it settles that first." : interrupted() ? L"\n\nAn update that was stopped half way before is still not finished, and the mod may not work until it is. Start this program again for that." : g_changed || g_restored ? L"\n\nThe version you had is back, and everything is as it was." : L"\n\nNothing was changed.") + (g_waits && g_undone ? L" Start the game from Steam as always." : L""); };
    try { end = work(); } catch (const Fail& f) { failed(f.text, f.line); g_code = f.code; } catch (const Broken& e) { failed(L"It did not work: " + wide(e.what()) + L".", true); } catch (const std::bad_alloc&) { failed(L"There is not enough memory.", true); } catch (const std::exception& e) { failed(L"It did not work: something in the files is not as expected.", true); }
    g_fixed = false; if (end.empty()) { over(); PostMessageW(g_wnd, LEAVE, 0, 0); } else { say(end); over(); PostMessageW(g_wnd, g_auto ? LEAVE : DONE, line, 0); } return 0;
}

// ---------- the window ----------
static int g_dpi = 96; static int px(int v) { return MulDiv(v, g_dpi, 96); }
static void layout(bool line) { // the line to paste needs more room
    RECT r = {0, 0, px(520), px(line ? 365 : 190)}, w; AdjustWindowRect(&r, GetWindowLongW(g_wnd, GWL_STYLE), FALSE); GetWindowRect(g_wnd, &w); SetWindowPos(g_wnd, 0, w.left, w.top, r.right - r.left, r.bottom - r.top, SWP_NOZORDER | SWP_NOACTIVATE); const int y = px(line ? 320 : 145);
    MoveWindow(g_text, px(20), px(18), px(480), px(line ? 290 : 88), TRUE); MoveWindow(g_bar, px(20), px(112), px(480), px(14), TRUE); MoveWindow(g_copy, px(262), y, px(114), px(30), TRUE); MoveWindow(g_go, px(386), y, px(114), px(30), TRUE);
}
static void go() { ShowWindow(g_bar, SW_SHOW); SetWindowTextW(g_go, L"Cancel"); if (HANDLE t = CreateThread(0, 0, worker, 0, 0, 0)) CloseHandle(t); }
static bool g_done, g_begun;
static LRESULT CALLBACK proc(HWND w, UINT m, WPARAM a, LPARAM l) {
    switch (m) {
    case SAY: SetWindowTextW(g_text, (const wchar_t*)l); return 0;
    case STEP: { LONG s = GetWindowLongW(g_bar, GWL_STYLE); const bool run = (int)a < 0; if (run != !!(s & PBS_MARQUEE)) { SetWindowLongW(g_bar, GWL_STYLE, run ? s | PBS_MARQUEE : s & ~PBS_MARQUEE); SendMessageW(g_bar, PBM_SETMARQUEE, run, 40); } if (!run) SendMessageW(g_bar, PBM_SETPOS, a, 0); return 0; }
    case DONE: g_done = true; ShowWindow(g_bar, SW_HIDE); SetWindowTextW(g_go, L"Close"); EnableWindow(g_go, TRUE);
        if (a) { layout(true); wchar_t t[1200]; GetWindowTextW(g_text, t, 1200); std::wstring s = t; s += wine() ? L"\n\nYou can also update by hand. Copy the line, close this window and the launcher, open a terminal (on a Steam Deck in the desktop mode), paste this line and press Enter:\n\n" : L"\n\nYou can also update by hand. Copy the line, close this window and the launcher, open PowerShell from the Start menu, paste this line and press Enter:\n\n"; SetWindowTextW(g_text, (s + g_line).c_str()); ShowWindow(g_copy, SW_SHOW); logf_("the line is offered"); }
        SetForegroundWindow(w); SetFocus(a ? g_copy : g_go); FlashWindow(w, TRUE);
#ifdef STANDIN
        if (!GetEnvironmentVariableA("FAKE_KEEP", 0, 0)) DestroyWindow(w);
#endif
        return 0;
    case LEAVE: DestroyWindow(w); return 0;
    case WM_COMMAND: if (LOWORD(a) == 1) SetWindowTextW(g_copy, updater::copyText(g_line.c_str()) ? L"Copied" : L"Not copied"); else if (LOWORD(a) == IDCANCEL || LOWORD(a) == 2) { if (!g_begun) { g_begun = true; go(); } else SendMessageW(w, WM_CLOSE, 0, 0); } return 0;
    case WM_CLOSE: if (g_done || !g_begun) DestroyWindow(w); else if (!g_fixed) { g_stop = true; EnableWindow(g_go, FALSE); } return 0; // what is being changed is finished or put back first
    case WM_QUERYENDSESSION: return !g_fixed;
    case WM_CTLCOLORSTATIC: SetBkColor((HDC)a, GetSysColor(COLOR_WINDOW)); return (LRESULT)GetSysColorBrush(COLOR_WINDOW);
    case WM_DESTROY: PostQuitMessage(0); return 0; }
    return DefWindowProcW(w, m, a, l);
}
#ifdef STANDIN // a test leaves the real controller alone: only the DLL beside it, which reads a file (test/clock.sh)
static bool usesPad() { return GetEnvironmentVariableA("FAKE_PAD", 0, 0) > 0; } static bool openPad(HidPad&) { return false; }
#else
static bool usesPad() { return true; } static bool openPad(HidPad& h) { return h.open(logf_); }
#endif
static DWORD WINAPI controller(void*) { // the buttons with a controller, only while this window is in front: left and right choose, Cross presses, Circle closes
    HidPad hid; XPad x; x.load(logf_); int slot = -1; WORD last = 0xFFFF; DWORD scan = 0; auto key = [](WORD k) { PostMessageW(GetFocus() ? GetFocus() : g_wnd, WM_NULL, 0, 0); INPUT i[2] = {}; i[0].type = i[1].type = INPUT_KEYBOARD; i[0].ki.wVk = i[1].ki.wVk = k; i[1].ki.dwFlags = KEYEVENTF_KEYUP; SendInput(2, i, sizeof *i); };
    for (;; Sleep(16)) { if (GetForegroundWindow() != g_wnd) { hid.close(); slot = -1; last = 0xFFFF; Sleep(100); continue; } const DWORD now = GetTickCount(); ds::State s = {}; bool ok = false; if (hid.isOpen()) ok = hid.poll(&s) && hid.live(); else if (slot >= 0) { XINPUT_STATE q = {}; ok = x.get(slot, &q) == ERROR_SUCCESS; s.buttons = q.Gamepad.wButtons; if (!ok) slot = -1; }
        if (!hid.isOpen() && slot < 0 && due::at(now, scan)) { scan = now + 1000; if (!openPad(hid)) for (int i = 0; x.get && i < 4 && slot < 0; i++) { XINPUT_STATE q; if (x.get(i, &q) == ERROR_SUCCESS) slot = i; } }
        if (!ok) { last = 0xFFFF; continue; } const WORD p = s.buttons & ~last; last = s.buttons; if (p & 0x1000) { wchar_t k[8] = L""; GUITHREADINFO f = {}; f.cbSize = sizeof f; if (GetGUIThreadInfo(GetWindowThreadProcessId(g_wnd, 0), &f) && f.hwndFocus) GetClassNameW(f.hwndFocus, k, 8); key(_wcsicmp(k, L"Edit") ? VK_SPACE : VK_TAB); } /* in a field for text it would write a space */ else if (p & 0x2000) PostMessageW(g_wnd, WM_CLOSE, 0, 0); else if (p & 15) key(VK_TAB); }
}
#include "report.h"
int WINAPI wWinMain(HINSTANCE me, HINSTANCE, LPWSTR args, int) {
    wchar_t p[2048]; const DWORD n = GetModuleFileNameW(0, p, 2048); if (!n || n >= 2048) return 1; { static wchar_t l[2048]; const DWORD k = GetLongPathNameW(p, l, 2048); if (k && k < 2048) wcscpy(p, l); } g_self = p; g_game = g_self.parent_path().parent_path(); g_work = g_game / "swlpad" / "updating"; g_line = wine() ? updater::lineLinux : updater::lineWindows; g_now = !wcsncmp(args, L"now ", 4); g_auto = !wcsncmp(args, L"auto ", 5);
    if (const fs::path real = at("swlpad/swlpad_update.exe"); !_wcsicmp(real.c_str(), g_self.c_str())) g_self = real; // started with other capitals it is still this file
    if (!wcsncmp(args, L"report", 6)) return report::run(me, args + (args[6] ? 7 : 6)); // "Report a problem": nothing below has to do with it
    HANDLE busy = CreateMutexA(0, FALSE, "Local\\swlpad-update-busy"); if ((!busy && GetLastError() == ERROR_ACCESS_DENIED) || WaitForSingleObject(busy, 0) == WAIT_TIMEOUT) { if (HWND w = g_auto ? 0 : FindWindowW(L"swlpad-update", 0)) { ShowWindow(w, SW_RESTORE); SetForegroundWindow(w); } return updater::BUSY; } // one is enough. Refused: one that runs as administrator has it
    { fs::path old = g_self; old.replace_extension(".old"); DeleteFileW(old.c_str()); }
    if (g_now || g_auto) { HANDLE began = OpenEventA(EVENT_MODIFY_STATE, FALSE, "Local\\swlpad-update-began"); g_ready = OpenEventA(EVENT_MODIFY_STATE, FALSE, "Local\\swlpad-update-ready"); g_go_ = g_auto ? OpenEventA(SYNCHRONIZE, FALSE, "Local\\swlpad-update-go") : 0; if (!began || !g_ready || (g_auto && !g_go_)) return 1; /* the launcher has given up waiting and said so */ g_launcher = OpenProcess(SYNCHRONIZE, FALSE, (DWORD)_wtoi(args + (g_auto ? 5 : 4))); if (g_auto && !g_launcher) return 1; SetEvent(began); CloseHandle(began); }
    if (g_auto) SetPriorityClass(GetCurrentProcess(), BELOW_NORMAL_PRIORITY_CLASS);
    g_begunAt = GetTickCount(); if (there(g_game / "swlpad")) keepLogs(), g_log = _wfopen((g_game / "swlpad" / "update.log").c_str(), L"w"); { char id[run::ID]; run::take(id); run::head(g_log, (g_game / "swlpad.version").c_str(), id, "update"); logf_(g_auto ? "started by the launcher, by itself" : g_now ? "started by the launcher, after a click" : "started by hand"); }
#ifdef STANDIN
    { char r[32]; if (GetEnvironmentVariableA("FAKE_ROOM", r, sizeof r)) gameparts::room = atoll(r); }
#endif
    HDC dc = GetDC(0); g_dpi = GetDeviceCaps(dc, LOGPIXELSY); ReleaseDC(0, dc); INITCOMMONCONTROLSEX cc = {sizeof cc, ICC_PROGRESS_CLASS}; InitCommonControlsEx(&cc); WNDCLASSW c = {}; c.lpfnWndProc = proc; c.hInstance = me; c.hCursor = LoadCursorW(0, (LPCWSTR)IDC_ARROW); c.hbrBackground = (HBRUSH)(COLOR_WINDOW + 1); c.lpszClassName = L"swlpad-update"; RegisterClassW(&c);
    g_wnd = CreateWindowExW(0, c.lpszClassName, L"SWL Enhanced: update", WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX | WS_CLIPCHILDREN, CW_USEDEFAULT, CW_USEDEFAULT, px(536), px(230), 0, 0, me, 0); if (!g_wnd) return 1;
    auto child = [&](const wchar_t* k, const wchar_t* t, DWORD s, int id) { HWND w = CreateWindowExW(0, k, t, WS_CHILD | s, 0, 0, 10, 10, g_wnd, (HMENU)(INT_PTR)id, me, 0); SendMessageW(w, WM_SETFONT, (WPARAM)g_font, 0); return w; }; g_font = CreateFontW(-MulDiv(10, g_dpi, 72), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, FF_SWISS, L"Segoe UI");
    g_text = child(L"STATIC", L"", WS_VISIBLE | SS_NOPREFIX | SS_LEFT, 10); g_bar = child(PROGRESS_CLASSW, L"", 0, 11); g_copy = child(L"BUTTON", L"Copy the line", WS_TABSTOP | BS_PUSHBUTTON, 1); g_go = child(L"BUTTON", L"Update", WS_VISIBLE | WS_TABSTOP | BS_PUSHBUTTON, 2); layout(false);
    RECT r, d; GetWindowRect(g_wnd, &r); SystemParametersInfoW(SPI_GETWORKAREA, 0, &d, 0); SetWindowPos(g_wnd, 0, (d.left + d.right - r.right + r.left) / 2, (d.top + d.bottom - r.bottom + r.top) / 2, 0, 0, SWP_NOSIZE | SWP_NOZORDER);
    if (!g_auto) { ShowWindow(g_wnd, SW_SHOWNORMAL); SetForegroundWindow(g_wnd); SetFocus(g_go); } bool auto_ = g_now || g_auto;
    if (HANDLE t = g_auto || !usesPad() ? 0 : CreateThread(0, 0, controller, 0, 0, 0)) CloseHandle(t);
#ifdef STANDIN
    auto_ = auto_ || GetEnvironmentVariableA("FAKE_GO", 0, 0);
#endif
    if (auto_) { g_begun = true; go(); } else { const std::string have = trim(textOf(g_game / "swlpad.version")); SetWindowTextW(g_text, ((!updates::valid(have.c_str()) ? L"SWL Enhanced" : L"SWL Enhanced, version " + wide(have)) + L"\n\n\"Update\" asks GitHub for a newer version and installs it. Your settings are kept.").c_str()); }
    MSG m; while (GetMessageW(&m, 0, 0, 0) > 0) if (!IsDialogMessageW(g_wnd, &m)) { TranslateMessage(&m); DispatchMessageW(&m); } ExitProcess(g_auto ? g_code : 0); // the launcher asks a click's update only whether it ran
}
