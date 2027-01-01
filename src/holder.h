// The Windows side of first.h: the place in memory that two games from one folder share, and what becomes of the one that has it. For the core (store.h) and the loader (chatfiles.h).
#pragma once
#include <windows.h>
#include <stdio.h>
#include "first.h"
#include "settingsfile.h"
namespace holder {
inline first::Area* area(const char* dir, HANDLE* keeps) { // dir: the game's folder, with the \ at its end. keeps: the handle, for who plays here, and then it is made if it is not there. The name goes with the last handle, whoever still looks into it. 0: only a look
    char i[MAX_PATH + 16], n[64]; snprintf(i, sizeof i, "%sswlpad.ini", dir); snprintf(n, sizeof n, "Local\\swlpad-first-%08x", settingsfile::number(i));
    const HANDLE m = keeps ? CreateFileMappingA(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof(first::Area), n) : OpenFileMappingA(FILE_MAP_WRITE, FALSE, n); if (!m) return 0;
    auto* a = (first::Area*)MapViewOfFile(m, FILE_MAP_WRITE, 0, 0, sizeof(first::Area)); if (a && keeps) *keeps = m; else CloseHandle(m); return a;
}
inline first::How how(uint32_t pid, uint32_t window, uint32_t quiet) { // quiet: ms since it has said that it lives
    const HANDLE h = OpenProcess(SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid); if (!h) { if (GetLastError() != ERROR_ACCESS_DENIED) return first::ENDED; }
    else { DWORD code = STILL_ACTIVE; FILETIME born, x, y, z, now; bool over = WaitForSingleObject(h, 0) == WAIT_OBJECT_0 || (GetExitCodeProcess(h, &code) && code != STILL_ACTIVE); // it can be told to end long before it is gone, if a driver or the disk holds it
        if (!over && quiet >= first::CLOSES && GetProcessTimes(h, &born, &x, &y, &z)) { GetSystemTimeAsFileTime(&now); const LONGLONG age = ((LONGLONG)now.dwHighDateTime << 32 | now.dwLowDateTime) - ((LONGLONG)born.dwHighDateTime << 32 | born.dwLowDateTime); over = age >= 0 && age / 10000 < quiet; } // younger than the last word of the game: another program got its number
        CloseHandle(h); if (over) return first::ENDED; }
    const HWND w = (HWND)(ULONG_PTR)window; DWORD its = 0; return !w || (IsWindow(w) && GetWindowThreadProcessId(w, &its) && its == pid) ? first::LIVES : first::CLOSING; // a game that closes has no window long before its process is gone, and then its threads say nothing either
}
}
