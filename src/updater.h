// What the launcher's part and the program that updates both need, and the line to paste if that program fails.
#pragma once
#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <string.h>
namespace updater {
#define SWL_RAW L"https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/"
static const wchar_t lineWindows[] = L"irm " SWL_RAW L"install.ps1 | iex", lineLinux[] = L"curl -fsSL " SWL_RAW L"get.sh | bash";

inline bool gameRuns() { // by the names of programs, nothing else of them is read
    HANDLE s = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0); if (s == INVALID_HANDLE_VALUE) return false; PROCESSENTRY32W e; e.dwSize = sizeof e; bool found = false;
    for (BOOL ok = Process32FirstW(s, &e); ok && !found; ok = Process32NextW(s, &e)) found = !_wcsicmp(e.szExeFile, L"SecretWorldLegendsDX11.exe") || !_wcsicmp(e.szExeFile, L"SecretWorldLegends.exe"); CloseHandle(s); return found;
}
inline bool runs() { if (HANDLE h = OpenMutexA(SYNCHRONIZE, FALSE, "Local\\swlpad-update-busy")) { CloseHandle(h); return true; } return GetLastError() == ERROR_ACCESS_DENIED; } // the program that updates. Refused: it is there, as administrator
inline bool copyText(const wchar_t* t) {
    const size_t n = (wcslen(t) + 1) * 2; HGLOBAL m = GlobalAlloc(GMEM_MOVEABLE, n); if (!m) return false; memcpy(GlobalLock(m), t, n); GlobalUnlock(m);
    bool open = false; for (int i = 0; i < 10 && !(open = OpenClipboard(0)); i++) Sleep(30); if (!open) { GlobalFree(m); return false; } EmptyClipboard(); const bool ok = SetClipboardData(CF_UNICODETEXT, m) != 0; CloseClipboard(); if (!ok) GlobalFree(m); return ok;
}

// What it returns: another one runs already. The others only when it was started by itself ("Update automatically"): not now but maybe next time; it failed; this version needs the button, for a part of it is in use while the launcher is open; there is nothing newer
enum { BUSY = 5, LATER, FAILED, BUTTON, NEWEST };
// Our own program for that, swlpad\\swlpad_update.exe (update.cpp), a child of the launcher as the game is. Returns its process, or 0 and why
// how: "now" after a click, "auto" for "Update automatically": no window, and the launcher stays open
inline HANDLE start(const wchar_t* dir, DWORD* why, const wchar_t* how = L"now") {
    wchar_t p[MAX_PATH + 40], c[MAX_PATH + 80]; _snwprintf(p, MAX_PATH + 40, L"%ls\\swlpad\\swlpad_update.exe", dir); _snwprintf(c, MAX_PATH + 80, L"\"%ls\" %ls %lu", p, how, GetCurrentProcessId()); STARTUPINFOW s = {}; s.cb = sizeof s; PROCESS_INFORMATION i = {};
    if (!CreateProcessW(p, c, 0, 0, FALSE, 0, 0, dir, &s, &i)) { *why = GetLastError(); return 0; } CloseHandle(i.hThread); return i.hProcess;
}
}
