// addon.ini, changed with care. Others write it too: an editor, the settings menu, a copy tool. Used by the core (a click in the menu) and by Perf (/perf config load). Test: test/findini.sh, with a second process that holds or rewrites the file.
#pragma once
#include <string>
#include <utility>
#include <vector>
namespace inifile {
// A settings file as text, with these keys of one section set. All else stays as it is: comments, other keys, other sections, the ends of lines. As Windows reads it: the first section of that name, the first key in it, large or small letters alike
typedef std::vector<std::pair<std::string, std::string>> Keys;
static inline std::string withKeys(const std::string& t, const std::string& section, const Keys& keys) {
    auto trim = [](std::string s) { size_t a = s.find_first_not_of(" \t\r"), b = s.find_last_not_of(" \t\r"); return a == s.npos ? std::string() : s.substr(a, b - a + 1); };
    auto low = [](std::string s) { for (auto& c : s) if (c >= 'A' && c <= 'Z') c += 32; return s; };
    const std::string end = t.find("\r\n") != t.npos || t.empty() ? "\r\n" : "\n"; std::vector<char> done(keys.size(), 0); std::string o; size_t last = 0; int in = 0; // in: 0 before the section, 1 in it, 2 after. last: behind its last line that is not empty
    auto rest = [&] { std::string r; for (size_t i = 0; i < keys.size(); i++) if (!done[i]) r += keys[i].first + "=" + keys[i].second + end; if (!r.empty() && last && o[last - 1] != '\n') r = end + r; o.insert(last, r); };
    for (size_t a = 0; a < t.size();) {
        size_t n = t.find('\n', a), z = n == t.npos ? t.size() : n + 1; std::string l = t.substr(a, z - a), w = trim(l.substr(0, l.find('\n'))); a = z;
        if (!w.empty() && w[0] == '[') { if (in == 1) { rest(); in = 2; } else if (!in && low(w.substr(1, w.find(']') - 1)) == low(section)) in = 1; }
        else if (in == 1 && !w.empty() && w[0] != ';') if (size_t e = w.find('='); e != w.npos) for (size_t i = 0; i < keys.size(); i++) if (!done[i] && low(trim(w.substr(0, e))) == low(keys[i].first)) { done[i] = 1; l = keys[i].first + "=" + keys[i].second + (l.back() != '\n' ? "" : l.size() > 1 && l[l.size() - 2] == '\r' ? "\r\n" : "\n"); break; }
        o += l; if (in == 1 && !w.empty()) last = o.size();
    }
    if (!in) { if (!o.empty() && o.back() != '\n') o += end; o += "[" + section + "]" + end; last = o.size(); in = 1; } if (in == 1) rest(); return o;
}
#ifdef _WIN32
enum Found { WHOLE, BUSY, NONE };
// Without FILE_SHARE_WRITE: while somebody has it open for writing it cannot be opened, so it is never read half written
static inline Found read(const char* path, std::string* t) {
    t->clear(); HANDLE h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) { DWORD e = GetLastError(); return e == ERROR_FILE_NOT_FOUND || e == ERROR_PATH_NOT_FOUND ? NONE : BUSY; }
    char b[4096]; DWORD r = 0; bool ok; while ((ok = ReadFile(h, b, sizeof b, &r, 0)) && r) t->append(b, r); CloseHandle(h); return ok ? WHOLE : BUSY;
}
static inline bool write(const char* path, const std::string& t, bool flush) { DWORD w = 0; HANDLE h = CreateFileA(path, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; bool ok = WriteFile(h, t.data(), (DWORD)t.size(), &w, 0) && w == t.size() && (!flush || FlushFileBuffers(h)); return CloseHandle(h) && ok; }
static inline bool ofThisGame(const char* path) { FILETIME born, x; WIN32_FILE_ATTRIBUTE_DATA a; return !GetProcessTimes(GetCurrentProcess(), &born, &x, &x, &x) || (GetFileAttributesExA(path, GetFileExInfoStandard, &a) && CompareFileTime(&a.ftLastWriteTime, &born) >= 0); } // written since it was started
static inline void keep(const char* path, const std::string& t) { // the file as it was before the first change since the game started, beside it as addon.ini.bak
    std::string b = std::string(path) + ".bak"; if (t.empty() || ofThisGame(b.c_str())) return;
    std::string was, n = b + ".new"; if (withKeys(t, "Settings", {}) != t || (read(b.c_str(), &was) != NONE && t.size() * 2 < was.size())) return; // a file that is cut off never replaces a good copy
    if (!write(n.c_str(), t, true) || !MoveFileExA(n.c_str(), b.c_str(), MOVEFILE_REPLACE_EXISTING)) DeleteFileA(n.c_str());
}
// Sets keys of [Settings], all in one swap of the file. least: how long it was when it was last seen whole. Null if done, else why not; then the file is as it was
static inline const char* set(const char* path, const Keys& k, size_t least, int tries = 20, int pause = 25) {
    std::string n = std::string(path) + ".new", t; const char* why = "another program holds it";
    for (int i = 0; i < tries; i++) { if (i) Sleep(pause); Found f = read(path, &t);
        if (f == BUSY) { why = "another program holds it"; continue; } if (f == NONE) { why = "it is not there"; continue; } // some editors take the file away for a moment and put a new one there
        if (!t.compare(0, 2, "\xFF\xFE")) { why = "it is saved as UTF-16"; break; }
        if (t.size() * 2 < least || withKeys(t, "Settings", {}) != t) { why = "it looks cut off"; continue; }
        keep(path, t); if (!write(n.c_str(), withKeys(t, "Settings", k), true)) { why = "there is no writing in its folder"; continue; } // flushed, or a power failure could leave the new name on an empty file
        if (MoveFileExA(n.c_str(), path, MOVEFILE_REPLACE_EXISTING)) return 0; why = "another program holds it"; }
    DeleteFileA(n.c_str()); return why;
}
// One key, by a click in the menu. An addon without addon.ini gets one
static inline bool click(const char* path, const char* key, const char* val, int tries = 5, int pause = 10) {
    std::string t; for (int i = 0; i < tries; i++) { if (i) Sleep(pause); Found f = read(path, &t); if (f == BUSY || (i + 1 < tries && (f == NONE || t.empty()))) continue; keep(path, t); if (WritePrivateProfileStringA("Settings", key, val, path)) return true; } return false;
}
#endif
}
