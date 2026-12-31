// Did the last game run for a minute? For "Start by itself" in the launcher (AutoStart=1): after one that ended sooner it does not start again by itself, so that a game that crashes at its start is not started over and over.
// swlpad/started.txt is there from the start of a game until it has run for a minute. The core makes it (or the launcher, when it presses Start itself) and takes it away.
#pragma once
#include <windows.h>
#include <stdio.h>
namespace firstminute {
inline void file(char (&p)[MAX_PATH + 40], const char* dir) { snprintf(p, sizeof p, "%sswlpad\\started.txt", dir); }
inline void begin(const char* dir) { char p[MAX_PATH + 40]; file(p, dir); HANDLE h = CreateFileA(p, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0); if (h != INVALID_HANDLE_VALUE) CloseHandle(h); }
inline bool endedEarly(const char* dir) { char p[MAX_PATH + 40]; file(p, dir); return GetFileAttributesA(p) != INVALID_FILE_ATTRIBUTES; }
inline ULONGLONG age() { FILETIME t[4], now; if (!GetProcessTimes(GetCurrentProcess(), t, t + 1, t + 2, t + 3)) return ~0ull; GetSystemTimeAsFileTime(&now); ULONGLONG a, b; memcpy(&a, t, 8); memcpy(&b, &now, 8); return b > a ? (b - a) / 10000 : 0; } // of this program, in ms. Not of the core, which can be replaced while the game runs
inline void end(const char* dir) { char p[MAX_PATH + 40]; file(p, dir); DeleteFileA(p); }
inline void update(const char* dir, const char* ini) { // in the game, once a second. Without AutoStart nothing is written
    static int state; if (state == 2) return; if (age() >= 60000 || (!state && GetPrivateProfileIntA("Settings", "AutoStart", 0, ini) != 1)) { end(dir); state = 2; } else if (!state) { begin(dir); state = 1; }
}
}
