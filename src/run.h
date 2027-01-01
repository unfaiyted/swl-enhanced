// The number of a start, and the first line of each of our logs. The launcher's part makes the number and leaves it in the program's environment, so the game and our updating program, which it starts, have the same one. Nothing of the computer or the player is in it: the time in UTC and two digits.
// The version comes from swlpad.version and not from the compiler: the loader has to stay the same file as long as its code does (update.cpp compares it).
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string.h>
namespace run {
enum { ID = 20 }; static const char NAME[] = "SWLPAD_RUN"; // the only thing that is ever read from the environment for a log
inline bool valid(const char* s) { static const char m[] = "000000-000000-00"; for (int i = 0; i < 16; i++) if (m[i] == '0' ? s[i] < '0' || s[i] > '9' : s[i] != m[i]) return false; return !s[16]; }
inline void make(char (&o)[ID]) { SYSTEMTIME t; GetSystemTime(&t); LARGE_INTEGER c; QueryPerformanceCounter(&c); snprintf(o, sizeof o, "%02d%02d%02d-%02d%02d%02d-%02d", t.wYear % 100, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, (int)((c.LowPart >> 4) % 100)); }
inline void fresh(char (&o)[ID]) { make(o); SetEnvironmentVariableA(NAME, o); } // the launcher: always a new one, also when our updating program has opened it again
inline void take(char (&o)[ID]) { char b[40] = ""; const DWORD n = GetEnvironmentVariableA(NAME, b, sizeof b); if (n && n < sizeof b && valid(b)) memcpy(o, b, 17); else make(o); } // the game and the updating program
inline HANDLE open(const char* dir) { char p[MAX_PATH + 32]; snprintf(p, sizeof p, "%sswlpad.version", dir); return CreateFileA(p, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); } // dir with its \ at the end
inline HANDLE open(const wchar_t* file) { return CreateFileW(file, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); }
inline void version(char (&o)[24], HANDLE h) { // and closes it
    char b[24] = ""; DWORD n = 0; if (h != INVALID_HANDLE_VALUE) { if (!ReadFile(h, b, sizeof b - 1, &n, 0)) n = 0; CloseHandle(h); } b[n] = 0; b[strcspn(b, "\r\n \t")] = 0;
    bool ok = *b >= '0' && *b <= '9'; for (const char* c = b; *c; c++) ok = ok && ((*c >= '0' && *c <= '9') || (*c >= 'a' && *c <= 'z') || *c == '.' || *c == '-'); strcpy(o, ok ? b : "own build"); }
inline void head(char* o, size_t n, const char* id, const char* part, const char* version) { // part: launcher, game, update or report. As sieve.h and install.ps1 know it
    SYSTEMTIME t; GetLocalTime(&t); TIME_ZONE_INFORMATION z = {}; const DWORD k = GetTimeZoneInformation(&z); const long off = -(z.Bias + (k == TIME_ZONE_ID_DAYLIGHT ? z.DaylightBias : k == TIME_ZONE_ID_STANDARD ? z.StandardBias : 0)), a = off < 0 ? -off : off; OSVERSIONINFOW v = {}; v.dwOSVersionInfoSize = sizeof v; const HMODULE nt = GetModuleHandleA("ntdll.dll"); if (auto f = (LONG(WINAPI*)(OSVERSIONINFOW*))(void*)GetProcAddress(nt, "RtlGetVersion")) f(&v); auto ticks = (ULONGLONG(WINAPI*)())(void*)GetProcAddress(GetModuleHandleA("kernel32.dll"), "GetTickCount64"); const DWORD up = (DWORD)((ticks ? ticks() : GetTickCount()) / 8640000); // tenths of a day: after 24.9 days a count in ms is negative for who is careless with it
    snprintf(o, n, "== run %s, %s, version %s, %04d-%02d-%02d %02d:%02d:%02d, UTC%s%02ld:%02ld, %s %lu.%lu.%lu, up %lu.%lu days", id, part, version, t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, off < 0 ? "-" : "+", a / 60, a % 60, GetProcAddress(nt, "wine_get_version") ? "Wine as Windows" : "Windows", v.dwMajorVersion, v.dwMinorVersion, v.dwBuildNumber, up / 10, up % 10); }
inline void head(HANDLE f, const char* dir, const char* id, const char* part) { if (!f) return; char v[24], l[300]; version(v, open(dir)); head(l, sizeof l - 2, id, part, v); strcat(l, "\r\n"); DWORD w; WriteFile(f, l, (DWORD)strlen(l), &w, 0); }
inline void head(FILE* f, const wchar_t* file, const char* id, const char* part) { if (!f) return; char v[24], l[300]; version(v, open(file)); head(l, sizeof l, id, part, v); fprintf(f, "%s\n", l); fflush(f); }
}
