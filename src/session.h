// How did the last game end? swlpad\logs\0.box is a small file that the loader keeps up to date while it runs: a few numbers, written by plain stores into memory, so they cost nothing, and they are in the file also when the game crashes, is ended from outside or never gets as far as our core.
// At a normal end the mark "closed" is set. The launcher's part asks once if it is not there (launcher.cpp), and the problem report reads it (report.h). Kept with it: the logs of the last five starts, swlpad\logs\1.log and so on, each with its .box and .crash.txt (empty if it did not crash).
// Until 0.1.0-pre.11 the file itself was mapped, and each store went into it. Such a store can wait, while the system writes that page to the disk. Now the box is memory, and a thread of ours with low priority carries it into the file (save): every 10 ms until the first picture, then every 100 ms if there is a new step and once a second if not (the DirectX 9 program, which never tells of a picture: so after two minutes). What begins outside of play goes there at once (sure), so it is known also after an end without any warning.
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
    DWORD free_; /* up to here it is 144 bytes, as 0.1.0-pre.11 and before have it */ DWORD tick /* GetTickCount at the start */, who; /* Who */ char run[run::ID]; volatile DWORD stood, stoodAt, stoodZone /* the longest time without a picture, ms, when it began, where */, fine, wrong /* bits of what the check of ourselves found */; volatile WORD found[16]; /* codes.h, 0: none */ ULONGLONG partTime; DWORD partSize; /* of the launcher: which swlpad_launcher.dll it was */ volatile DWORD part /* Part */, bad; /* how many starts in a row with that one ended badly */ DWORD file; /* only in the program itself: the handle for sure() */ DWORD rest[7]; steps::Track track; steps::Sure now; }; // only ever longer, at the end
static_assert(offsetof(Box, tick) == 144 && offsetof(Box, track) == 276 && offsetof(Box, now) == 1048 && sizeof(Box) == 1248, "old files, and tools/swlbox.py"); enum Who { GAME, LAUNCHER }; enum Part { UNKNOWN, TRIED /* before it is loaded */, GOOD, OUT /* left out this time */ }; // for the guard in the launcher, docs/logging.md
enum { LEAST = 120 }; // as it was at first: what comes after may be missing in a file, and is 0 then
static const char MAGIC[8] = "SWLBOX1";
inline ULONGLONG clock() { FILETIME f; GetSystemTimeAsFileTime(&f); return (ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime; }
inline ULONGLONG booted() { static auto ticks = (ULONGLONG(WINAPI*)())(void*)GetProcAddress(GetModuleHandleA("kernel32.dll"), "GetTickCount64"); return clock() - (ticks ? ticks() : GetTickCount()) * 10000ull; }
inline DWORD login() { DWORD s = 0; return ProcessIdToSessionId(GetCurrentProcessId(), &s) ? s + 1 : 0; }
inline void file(char* o, size_t n, const char* dir, int which, const char* kind, Who who = GAME) { snprintf(o, n, "%sswlpad\\logs\\%s%d.%s", dir, who == LAUNCHER ? "launcher-" : "", which, kind); }
inline bool whole(const Box* b) { return b && b->size >= sizeof(Box); } // false: none, or one of an older loader, which ends after offset
inline void mark(Box* b, DWORD code, DWORD value = 0) { if (whole(b)) steps::add(b->track, code, value, GetTickCount() - b->tick); } // a step; from any thread, at any time: a few stores
inline bool put(HANDLE h, DWORD at, const void* p, DWORD n) { OVERLAPPED o = {}; o.Offset = at; DWORD w = 0; return WriteFile(h, p, n, &w, &o) && w == n; }
inline void sure(Box* b, DWORD code, DWORD value = 0) { // a step that the system has before the next thing happens, whatever becomes of this process then. It writes a few bytes (not waiting for the disk), so NEVER in play: at the start, in loading screens, when a switch or an addon goes on or off
    if (!whole(b)) return; const steps::Step s = steps::add(b->track, code, value, GetTickCount() - b->tick); const DWORD n = __atomic_fetch_add(&b->now.count, 1, __ATOMIC_RELAXED); steps::Step& o = b->now.last[n % steps::LAST]; o = s; if (!b->file) return; const DWORD at = offsetof(Box, now); put((HANDLE)(ULONG_PTR)b->file, at + offsetof(steps::Sure, last) + n % steps::LAST * sizeof s, &s, sizeof s); put((HANDLE)(ULONG_PTR)b->file, at, &b->now.count, 4); }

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
static HANDLE g_keep; // the loader's own handle for save(): sure() has another one, as two writes through one handle wait for each other
inline void save(const Box* b) { if (g_keep && b) { Box c; memcpy(&c, b, offsetof(Box, now)); put(g_keep, 0, &c, offsetof(Box, now)); } } // all but the part of sure(). Our thread, and whoever is there when the program ends
inline bool saver(Box* b) { static DWORD count = ~0u, last; if (!b) return false; const DWORD n = b->track.count, t = GetTickCount(); if (n != count || t - last >= 1000) { count = n; last = t; save(b); } return !b->picture && t - b->tick < 120000; } // for writer.h; true: look again soon
inline Box* begin(const char* dir, const char* exe, const char* id, Who who = GAME) { // null: the folder cannot be written; the game does not care
    char p[MAX_PATH + 48], n[48]; file(p, sizeof p, dir, 0, "box", who); auto open = [&](DWORD how) { return CreateFileA(p, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, how, 0, 0); }; HANDLE f = open(CREATE_ALWAYS); if (f == INVALID_HANDLE_VALUE) return 0; name(n, GetCurrentProcessId());
    { char zero[sizeof(Box)] = {}; if (!put(f, 0, zero, sizeof zero)) { CloseHandle(f); DeleteFileA(p); return 0; } } // in full at once: later there may be no room
    HANDLE m = CreateFileMappingA(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof(Box), n); Box* b = m ? (Box*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(Box)) : 0; if (!b) { CloseHandle(f); return 0; } // m stays open: the core finds it by its name
    g_keep = f; f = open(OPEN_EXISTING); b->file = f == INVALID_HANDLE_VALUE ? 0 : (DWORD)(ULONG_PTR)f;
    b->size = sizeof(Box); b->pid = GetCurrentProcessId(); b->started = clock(); b->boot = booted(); b->windows = login(); lstrcpynA(b->exe, exe, sizeof b->exe); b->steps = 1 << LOADED; b->tick = GetTickCount(); b->who = who; lstrcpynA(b->run, id, sizeof b->run); memcpy(b->magic, MAGIC, 8); sure(b, steps::LOADED); save(b); return b;
}
// ---------- in the game: the core, the addons, and our part in the launcher ----------
inline Box* find() { static Box* b; static bool looked; if (looked) return b; looked = true; char n[48]; name(n, GetCurrentProcessId()); if (HANDLE m = OpenFileMappingA(FILE_MAP_ALL_ACCESS, FALSE, n)) { b = (Box*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, 0); CloseHandle(m); if (b && (memcmp(b->magic, MAGIC, 8) || b->size < offsetof(Box, tick))) { UnmapViewOfFile(b); b = 0; } } return b; } // all of it, however long: an older loader has a shorter one, so what comes after offset only if whole()

// ---------- afterwards ----------
inline bool read(const char* dir, int which, Box* b, Who who = GAME) { char p[MAX_PATH + 48]; file(p, sizeof p, dir, which, "box", who); HANDLE h = CreateFileA(p, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD n = 0; memset(b, 0, sizeof *b); const bool ok = ReadFile(h, b, sizeof *b, &n, 0) && n >= LEAST && !memcmp(b->magic, MAGIC, 8) && b->size >= LEAST; CloseHandle(h); if (ok) { b->exe[31] = b->version[23] = 0; if (!run::valid(b->run)) *b->run = 0; } return ok; }
inline void asked(const char* dir, LONG yes = 1) { char p[MAX_PATH + 48]; file(p, sizeof p, dir, 0, "box"); HANDLE h = CreateFileA(p, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return; DWORD w; SetFilePointer(h, (LONG)offsetof(Box, asked), 0, FILE_BEGIN); WriteFile(h, &yes, 4, &w, 0); CloseHandle(h); }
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
