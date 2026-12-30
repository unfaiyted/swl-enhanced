// Our DLLs run from copies, so that the originals can be replaced while the game runs. The copies lie in the game's folder, swlpad\run: programs loaded from the folder for temporary files are what virus scanners look for, and that folder
// carries the name of the user, which on Windows may have letters that the ANSI functions do not know. Only if the game's folder cannot be written, they go there after all.
// A game that ends does not clean up after itself (Windows keeps a DLL in use locked), so the next start does.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string.h>
namespace copies {
static bool plain(const wchar_t* w, char* o, int n) { // in the letters the ANSI functions use, or false if one would be lost
    if (GetACP() == CP_UTF8) return WideCharToMultiByte(CP_ACP, 0, w, -1, o, n, 0, 0) > 0;
    BOOL lost = FALSE; return WideCharToMultiByte(CP_ACP, WC_NO_BEST_FIT_CHARS, w, -1, o, n, 0, &lost) > 0 && !lost;
}
[[maybe_unused]] static void folder(HMODULE m, char* o) { // of a DLL, with the \ at its end, MAX_PATH letters at most. With foreign letters in it: its short name, if Windows keeps one
    wchar_t w[MAX_PATH] = L"", s[MAX_PATH] = L""; GetModuleFileNameW(m, w, MAX_PATH); w[MAX_PATH - 1] = 0; if (wchar_t* e = wcsrchr(w, L'\\')) e[1] = 0;
    if (plain(w, o, MAX_PATH)) return; DWORD n = GetShortPathNameW(w, s, MAX_PATH); if (n && n < MAX_PATH && plain(s, o, MAX_PATH)) return;
    GetModuleFileNameA(m, o, MAX_PATH); o[MAX_PATH - 1] = 0; if (char* e = strrchr(o, '\\')) e[1] = 0;
}
static unsigned long owner(const char* name) { // the game a copy was made for: swlpad_<process>_<n>.dll, or swlpad_<addon>_<process>_<time>_<n>.dll. 0: not one of ours
    unsigned long pid = 0; char c = 0; if (sscanf(name, "swlpad_%lu_%*u.dl%c", &pid, &c) == 2 && (c | 32) == 'l') return pid;
    pid = 0; return sscanf(name, "swlpad_%*24[a-z0-9]_%lu_%*x_%*u.dl%c", &pid, &c) == 2 && (c | 32) == 'l' ? pid : 0;
}
static bool runs(unsigned long pid) { if (HANDLE h = OpenProcess(SYNCHRONIZE, FALSE, pid)) { bool on = WaitForSingleObject(h, 0) == WAIT_TIMEOUT; CloseHandle(h); return on; } return GetLastError() == ERROR_ACCESS_DENIED; }
[[maybe_unused]] static void sweep(const char* dir) { // what earlier games have left, in both places. Call it before the first copy: one with our own number is then of an earlier game, too, for Wine gives the same numbers again
    char p[2][MAX_PATH + 32]; snprintf(p[0], sizeof p[0], "%sswlpad\\run\\", dir); if (!GetTempPathA(MAX_PATH, p[1])) p[1][0] = 0;
    for (auto& d : p) { if (!*d) continue; char f[MAX_PATH * 2 + 64]; snprintf(f, sizeof f, "%sswlpad_*.dll", d); WIN32_FIND_DATAA e; HANDLE h = FindFirstFileA(f, &e); if (h == INVALID_HANDLE_VALUE) continue;
        do if (unsigned long pid = owner(e.cFileName); pid && (pid == GetCurrentProcessId() || !runs(pid))) { snprintf(f, sizeof f, "%s%s", d, e.cFileName); DeleteFileA(f); } while (FindNextFileA(h, &e)); FindClose(h); }
}
static bool make(const char* dir, const char* from, const char* name, char* o, int n) { // o: where the copy is. False: GetLastError() says why
    char d[MAX_PATH + 32]; snprintf(d, sizeof d, "%sswlpad", dir); CreateDirectoryA(d, 0); snprintf(d, sizeof d, "%sswlpad\\run", dir); CreateDirectoryA(d, 0);
    if (snprintf(o, n, "%s\\%s", d, name) < n && CopyFileA(from, o, FALSE)) return true; if (!GetTempPathA(MAX_PATH, d)) return false; return snprintf(o, n, "%s%s", d, name) < n && CopyFileA(from, o, FALSE);
}
}
