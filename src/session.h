// How did the last game end? swlpad\logs\0.box is a small file that the loader keeps mapped into the game's memory while it runs: a few numbers, written by plain stores, so they cost nothing and are on the disk also when the game crashes, is ended from outside or never gets as far as our core.
// At a normal end the mark "closed" is set. The launcher's part asks once if it is not there (launcher.cpp), and the problem report reads it (report.h). Kept with it: the logs of the last five starts, swlpad\logs\1.log and so on, each with its .box and .crash.txt (empty if it did not crash).
// Funcom's launcher has one of its own, launcher-0.box, with the logs of its last five starts beside it (launcher-1.log and so on). Since 0.1.0-pre.12 a box also holds the number of the start (run.h), what was seen to work, and the last steps (steps.h); docs/logging.md.
#pragma once
#include <windows.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include "steps.h"
#include "run.h"
namespace session {
enum { KEPT = 5, SMALL = 300 << 10 }; enum End { RUNNING, CLOSED, CRASHED, ITSELF }; // ITSELF: the client ended its own process after an error it found
enum Step { LOADED = 1, GRAPHICS, PICTURE, CORE, WORLD };  // how far it came; higher ones say nothing about lower ones
struct Box { char magic[8]; DWORD size, pid; ULONGLONG started, boot; /* 100 ns, UTC */ volatile DWORD alive, picture /* ms since the start, at the last sign of life and the last picture; 0: none yet */, steps /* bits of Step */, end, code, zone, cores /* how many were loaded */; volatile LONG asked; /* 2: not asked, as it broke in the same place as before */ char exe[32], version[24];
    DWORD windows; /* which login of Windows */ volatile DWORD loop, /* ms, when the client last looked for messages */ leaving, /* it was closing already */ module, offset; /* where it broke: a sum of the DLL's name, and how far into it */
    DWORD free_; /* up to here it is 144 bytes, as 0.1.0-pre.11 and before have it */ DWORD tick /* GetTickCount at the start */, who; /* Who */ char run[run::ID]; volatile DWORD stood, stoodAt, stoodZone /* the longest time without a picture, ms, when it began, where */, fine, wrong /* bits of what the check of ourselves found */; volatile WORD found[16]; /* codes.h, 0: none */ ULONGLONG partTime; DWORD partSize; /* of the launcher: which swlpad_launcher.dll it was */ volatile DWORD part /* Part */, bad; /* how many starts in a row with that one ended badly */ volatile DWORD stage; /* of the launcher: where in our part its window is just now, 0: not in it */ DWORD rest[7]; steps::Track track; }; // only ever longer, at the end
static_assert(offsetof(Box, tick) == 144 && offsetof(Box, track) == 276 && sizeof(Box) == 1048, "old files, and tools/swlbox.py"); enum Who { GAME, LAUNCHER }; enum Part { UNKNOWN, TRIED /* before it is loaded */, GOOD, LEFT /* left out this time */, BAD /* it stood or was slow, and has let go by itself */ }; // for the guard of the launcher, guard.h
enum { LEAST = 120 }; // as it was at first: what comes after may be missing in a file, and is 0 then
static const char MAGIC[8] = "SWLBOX1";
inline ULONGLONG clock() { FILETIME f; GetSystemTimeAsFileTime(&f); return (ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime; }
inline ULONGLONG booted() { static auto ticks = (ULONGLONG(WINAPI*)())(void*)GetProcAddress(GetModuleHandleA("kernel32.dll"), "GetTickCount64"); return clock() - (ticks ? ticks() : GetTickCount()) * 10000ull; }
inline DWORD login() { DWORD s = 0; return ProcessIdToSessionId(GetCurrentProcessId(), &s) ? s + 1 : 0; }
inline void file(char* o, size_t n, const char* dir, int which, const char* kind, Who who = GAME) { snprintf(o, n, "%sswlpad\\logs\\%s%d.%s", dir, who == LAUNCHER ? "launcher-" : "", which, kind); }
inline bool whole(const Box* b) { return b && b->size >= sizeof(Box); } // false: none, or one of an older loader, which ends after offset
inline void mark(Box* b, DWORD code, DWORD value = 0) { if (whole(b)) steps::add(b->track, code, value, GetTickCount() - b->tick); } // a step; from any thread
inline void code(Box* b, int n) { if (whole(b)) for (auto& c : b->found) { if (c == n) return; if (!c) { c = (WORD)n; return; } } } // one of codes.h, once; for the one who writes the log

// ---------- in the game: the loader ----------
inline bool turn(const char* dir, Who who = GAME) { // the files of the last start move up by one. False: another game holds them, then nothing is kept of this one
    char a[MAX_PATH + 48], b[MAX_PATH + 48]; snprintf(a, sizeof a, "%sswlpad", dir); CreateDirectoryA(a, 0); snprintf(a, sizeof a, "%sswlpad\\logs", dir); CreateDirectoryA(a, 0);
    snprintf(a, sizeof a, "%s%s", dir, who == LAUNCHER ? "swlpad_launcher.log" : "swlpad.log"); file(b, sizeof b, dir, 0, "log", who); if (!MoveFileExA(a, b, MOVEFILE_REPLACE_EXISTING) && (GetLastError() == ERROR_SHARING_VIOLATION || GetLastError() == ERROR_LOCK_VIOLATION)) return false; // first: if this one is in use, so are the others
    static const char* const kinds[] = {"log", "box", "crash.txt"}; for (int i = KEPT; i > 0; i--) for (const char* k : kinds) { file(a, sizeof a, dir, i - 1, k, who); file(b, sizeof b, dir, i, k, who); if (!MoveFileExA(a, b, MOVEFILE_REPLACE_EXISTING)) DeleteFileA(b); } return true;
}
inline void trim(const char* dir, Who who = GAME) { // a long log keeps its beginning and its end. On a thread of ours, after the start
    char p[MAX_PATH + 48]; file(p, sizeof p, dir, 1, "log", who); HANDLE h = CreateFileA(p, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return; const DWORD n = GetFileSize(h, 0); enum { HEAD = 60 << 10, TAIL = 200 << 10 }; if (n == INVALID_FILE_SIZE || n <= SMALL) { CloseHandle(h); return; }
    static char b[TAIL]; DWORD got = 0, w = 0; SetFilePointer(h, (LONG)(n - TAIL), 0, FILE_BEGIN); if (ReadFile(h, b, TAIL, &got, 0) && got) { DWORD from = 0; while (from < got && b[from] != '\n') from++; SetFilePointer(h, HEAD, 0, FILE_BEGIN); WriteFile(h, "\r\n...\r\n", 7, &w, 0); if (from + 1 < got) WriteFile(h, b + from + 1, got - from - 1, &w, 0); SetEndOfFile(h); } CloseHandle(h);
}
inline void name(char (&o)[48], DWORD pid) { snprintf(o, sizeof o, "Local\\swlpad-box-%lu", pid); }
inline Box* begin(const char* dir, const char* exe, const char* id, Who who = GAME) { // null: the folder cannot be written; the game does not care
    char p[MAX_PATH + 48], n[48]; file(p, sizeof p, dir, 0, "box", who); HANDLE f = CreateFileA(p, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, CREATE_ALWAYS, 0, 0); if (f == INVALID_HANDLE_VALUE) return 0; name(n, GetCurrentProcessId());
    { char zero[sizeof(Box)] = {}; DWORD w = 0; if (!WriteFile(f, zero, sizeof zero, &w, 0) || w != sizeof zero) { CloseHandle(f); DeleteFileA(p); return 0; } } // written once in full: on a full disk a mapped file would end the game at the first store
    HANDLE m = CreateFileMappingA(f, 0, PAGE_READWRITE, 0, sizeof(Box), n); CloseHandle(f); Box* b = m ? (Box*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(Box)) : 0; if (!b) return 0; // m stays open: the core finds it by its name
    b->size = sizeof(Box); b->pid = GetCurrentProcessId(); b->started = clock(); b->boot = booted(); b->windows = login(); lstrcpynA(b->exe, exe, sizeof b->exe); b->steps = 1 << LOADED; b->tick = GetTickCount(); b->who = who; lstrcpynA(b->run, id, sizeof b->run); mark(b, steps::LOADED); memcpy(b->magic, MAGIC, 8); return b;
}
// ---------- in the game: the core, the addons, and our part in the launcher ----------
inline Box* find() { static Box* b; static bool looked; if (looked) return b; looked = true; char n[48]; name(n, GetCurrentProcessId()); if (HANDLE m = OpenFileMappingA(FILE_MAP_ALL_ACCESS, FALSE, n)) { b = (Box*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, 0); CloseHandle(m); if (b && (memcmp(b->magic, MAGIC, 8) || b->size < offsetof(Box, tick))) { UnmapViewOfFile(b); b = 0; } } return b; } // all of it, however long: an older loader has a shorter one, so what comes after offset only if whole()

// ---------- afterwards ----------
inline bool read(const char* dir, int which, Box* b, Who who = GAME) { char p[MAX_PATH + 48]; file(p, sizeof p, dir, which, "box", who); HANDLE h = CreateFileA(p, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD n = 0; memset(b, 0, sizeof *b); const bool ok = ReadFile(h, b, sizeof *b, &n, 0) && n >= LEAST && !memcmp(b->magic, MAGIC, 8) && b->size >= LEAST; CloseHandle(h); if (ok) { b->exe[31] = b->version[23] = 0; if (!run::valid(b->run)) *b->run = 0; } return ok; }
inline bool put(const char* dir, Who who, size_t at, const void* d, DWORD n) { char p[MAX_PATH + 48]; file(p, sizeof p, dir, 0, "box", who); HANDLE h = CreateFileA(p, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD w = 0; SetFilePointer(h, (LONG)at, 0, FILE_BEGIN); const bool ok = WriteFile(h, d, n, &w, 0) && w == n; CloseHandle(h); return ok; } // into the last box, when its program is gone or is another one
inline void asked(const char* dir, LONG yes = 1, Who who = GAME) { put(dir, who, offsetof(Box, asked), &yes, 4); }
inline bool again(const char* dir) { Box b; const DWORD none[2] = {UNKNOWN, 0}; return read(dir, 0, &b, LAUNCHER) && b.size >= sizeof(Box) && put(dir, LAUNCHER, offsetof(Box, part), none, sizeof none); } // our part may go into the launcher again, guard.h
inline bool running(const Box& b) { HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, b.pid); if (!p) return false; DWORD c = 0; FILETIME a, z, k, u; const bool yes = GetExitCodeProcess(p, &c) && c == STILL_ACTIVE && GetProcessTimes(p, &a, &z, &k, &u) && ((ULONGLONG)a.dwHighDateTime << 32 | a.dwLowDateTime) <= b.started + 10000000; CloseHandle(p); return yes; } // that very process, not a later one with the same number
enum How { FINE, CRASH, ERROR_, STILL, EARLY, AWAY, OFF }; // STILL: no picture any more and the client did not look for messages (in a small window it draws nothing), then ended from outside; EARLY: gone while it was starting; AWAY: gone without a word; OFF: the computer was shut down or started anew
enum { STOOD = 8000, YOUNG = 30000 };
inline How judge(const Box& b, ULONGLONG boot, DWORD windows) { // of a game that does not run any more
    if (b.end == CLOSED) return FINE; if (b.end == CRASHED) return CRASH; if (b.end == ITSELF) return ERROR_; const LONGLONG d = (LONGLONG)(boot - b.boot); if (d > 600000000 || d < -36000000000ll || (b.windows && windows && b.windows != windows)) return OFF; // a minute: the clock is set now and then; backwards only by more than an hour. A Windows with fast start does not count as started anew, but it is another login
    const DWORD last = b.loop > b.picture ? b.loop : b.picture; if (b.picture && b.alive > last + STOOD) return STILL;
    return b.alive < YOUNG || (!b.picture && b.loop < YOUNG) ? EARLY : AWAY; } // the client for DirectX 9 never tells us of a picture
inline bool same(const Box& a, const Box& b) { return a.offset && a.offset == b.offset && a.module == b.module && !strcmp(a.version, b.version); }
inline bool worthAsking(const char* dir) { // the launcher's question: once for a game that ended badly, not days later; not for one that was closing anyway, not for one that was ended from outside while it ran well (Steam, the task manager), and with one version of ours only once for the same place
    Box b; if (!read(dir, 0, &b) || b.asked || running(b)) return false; const How h = judge(b, booted(), login()); if (h == FINE || h == OFF || h == AWAY || b.leaving || clock() - b.started >= 3 * 864000000000ull) return false;
    Box o; for (int i = 1; i <= KEPT; i++) if (read(dir, i, &o) && o.asked && same(o, b)) { asked(dir, 2); return false; } return true; }
inline const char* text(How h) { return h == FINE ? "closed normally" : h == CRASH ? "crashed" : h == ERROR_ ? "ended itself after an error" : h == STILL ? "stood still and was ended" : h == EARLY ? "ended while it was starting" : h == AWAY ? "was ended from outside, or went without a word" : "was open when the computer was shut down"; }
}
