// swlpad.ini as both who change it see it: the core in the game (store.h) and our part of the launcher (launcher.cpp). They can run at the same time, if the launcher is opened by hand beside a game. Each changes only its own lines, but to do that it reads the whole file and puts a new one in its place; without a turn one would put the other's lines back to what they were a moment before, and both write through the same swlpad.ini.new.
// So whoever changes the file holds a mutex from reading to putting, a few milliseconds. The core never waits for it: taken is the same to it as a file that somebody holds, and it tries again (store.h). The launcher waits for it on a thread that is not its window's. If a program ends while it holds the turn, Windows gives it to the next one.
// Test: test/bothini.sh
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string>
#include "settings.h"
#include "inifile.h"
#include "plaintext.h"
namespace settingsfile {
inline unsigned number(const char* path) { unsigned h = 2166136261u; for (const char* p = path; *p; p++) h = (h ^ (unsigned char)(*p >= 'A' && *p <= 'Z' ? *p + 32 : *p)) * 16777619u; return h; } // of a folder or file, for names that two programs have in common
struct Turn { // ours until it goes out of scope. If Windows has no mutex for us (the other program runs as administrator), we go on without, as all versions did before
    HANDLE m; bool ours = true; Turn(const char* ini, DWORD ms) { char n[64]; snprintf(n, sizeof n, "Local\\swlpad-settings-%08x", number(ini)); m = CreateMutexA(0, FALSE, n); if (m) { const DWORD r = WaitForSingleObject(m, ms); ours = r == WAIT_OBJECT_0 || r == WAIT_ABANDONED; } }
    ~Turn() { if (m) { if (ours) ReleaseMutex(m); CloseHandle(m); } } Turn(const Turn&) = delete;
};
inline plaintext::State read(const char* path, std::string* t, bool patient, DWORD* why = 0) { // not while somebody is writing it, so it is never read half written. patient: after all, as a program may keep it open for good
    t->clear(); HANDLE h = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE | (patient ? FILE_SHARE_WRITE : 0), 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) { const DWORD e = GetLastError(); if (why) *why = e; return e == ERROR_FILE_NOT_FOUND || e == ERROR_PATH_NOT_FOUND ? plaintext::MISSING : plaintext::BUSY; }
    char b[4096]; DWORD r = 0; bool ok; while ((ok = ReadFile(h, b, sizeof b, &r, 0)) && r && t->size() < 4 * plaintext::MOST) t->append(b, r); if (!ok && why) *why = GetLastError(); CloseHandle(h); return ok ? plaintext::clean(*t) : plaintext::BUSY;
}
inline bool put(const char* ini, const std::string& t, DWORD* why) { // in one step, so that nobody ever reads half of it
    const DWORD a = GetFileAttributesA(ini); if (a != INVALID_FILE_ATTRIBUTES && a & FILE_ATTRIBUTE_READONLY) { *why = ERROR_WRITE_PROTECT; return false; } // somebody wants it to stay as it is
    const std::string n = std::string(ini) + ".new"; if (inifile::write(n.c_str(), t, false) && MoveFileExA(n.c_str(), ini, MOVEFILE_REPLACE_EXISTING)) return true; *why = GetLastError(); DeleteFileA(n.c_str()); return false;
}
inline bool inPlace(const char* ini, const std::string& t) { // the folder may be closed to us and the file itself not
    HANDLE h = CreateFileA(ini, GENERIC_WRITE, FILE_SHARE_READ, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD n = 0; const bool ok = WriteFile(h, t.data(), (DWORD)t.size(), &n, 0) && n == t.size() && SetEndOfFile(h); CloseHandle(h); return ok;
}
inline int value(const char* text, const char* sec, const char* key, int usual) { // the last line with that name counts, as for the core and for setIni
    char a[48], b[48]; bool in = false; if (!strncmp(text, "\xEF\xBB\xBF", 3)) text += 3;
    for (const char* p = text; *p;) { const char* e = strchr(p, '\n'); const char* next = e ? e + 1 : p + strlen(p); if (!e) e = next; const int k = pad::iniLine(p, e, a, b, sizeof a); if (k == 1) in = pad::ieq(a, sec); else if (k == 2 && in && pad::ieq(a, key)) usual = atoi(b); p = next; } return usual;
}
inline const char* said(DWORD why) { return why == ERROR_WRITE_PROTECT ? "swlpad.ini is write protected" : why == ERROR_SHARING_VIOLATION || why == ERROR_LOCK_VIOLATION ? "another program has swlpad.ini open" : why == ERROR_DISK_FULL || why == ERROR_HANDLE_DISK_FULL ? "the disk is full" : "there is no writing in the game's folder"; }
// A change from the launcher: edit gets the text as it is now and changes its lines. Tried for ms, so only on a thread nobody waits for. Null if done, and code is not 0 if it could only be written in its place; else why not, and the file is as it was. A damaged file is left to the core, which has a good copy
template <class F> inline const char* change(const char* ini, DWORD ms, DWORD* code, F edit) {
    const DWORD began = GetTickCount(); const char* why = ""; *code = 0;
    for (;; Sleep(30)) { const DWORD gone = GetTickCount() - began; const bool last = gone >= ms; Turn turn(ini, last ? 0 : ms - gone); std::string t; static char text[plaintext::MOST + 1];
        if (!turn.ours) why = "the game is saving its settings";
        else if (const plaintext::State s = read(ini, &t, gone >= ms / 2, code); s != plaintext::GOOD) why = plaintext::said(s);
        else { if (t.size() > plaintext::MOST) return "swlpad.ini is too long"; memcpy(text, t.c_str(), t.size() + 1); if (!edit(text, (int)sizeof text)) return "swlpad.ini is too long";
            if (t == text || put(ini, text, code)) { *code = 0; return 0; } if (gone >= 300 && *code != ERROR_WRITE_PROTECT && inPlace(ini, text)) return 0; /* a virus scanner is through by then */ why = said(*code); if (*code == ERROR_WRITE_PROTECT) return why; }
        if (last) return why; }
}
}
