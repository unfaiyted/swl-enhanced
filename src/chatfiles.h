// What people write stands in files of ours, as our UI can read nothing else: chat.xml and chatall.xml (chat.h), typed.xml (typing.h). They are there only while the game runs with the controller.
// Taken away: when the game closes and when it starts (loader.cpp), when the launcher starts (loader.cpp, too; that is for a game that crashed or hangs), and the first two when the game's own controls are chosen (chat.h). What is in typed.xml goes as soon as a line is sent or given up. Not after a crash in the crashing process itself, where nothing can be relied on.
#pragma once
#include <windows.h>
#include <stdio.h>
#include "copies.h"
#include "first.h"
#include "settingsfile.h"
namespace chatfiles {
enum Has { NOBODY, OURS, THEIRS, SILENT }; // whose are they? Of two games from one folder one has the files (first.h, store.h). SILENT: that one hangs or is gone, so nobody reads them
inline Has whose(const char* dir) {
    char i[MAX_PATH + 16], n[64]; snprintf(i, sizeof i, "%sswlpad.ini", dir); snprintf(n, sizeof n, "Local\\swlpad-first-%08x", settingsfile::number(i)); const HANDLE m = OpenFileMappingA(FILE_MAP_WRITE, FALSE, n); if (!m) return NOBODY; auto* p = (first::Place*)MapViewOfFile(m, FILE_MAP_WRITE, 0, 0, sizeof(first::Place)); CloseHandle(m); if (!p) return NOBODY;
    const uint64_t is = first::read(p); UnmapViewOfFile(p); const uint32_t has = (uint32_t)(is >> 32); return !has ? NOBODY : has == GetCurrentProcessId() ? OURS : !copies::runs(has) || due::age(GetTickCount(), (uint32_t)is) >= first::GONE ? SILENT : THEIRS;
}
inline void gone(const char* dir) { static const char* const names[] = {"chat.xml", "chatall.xml", "typed.xml"}; for (const char* n : names) for (int i = 0; i < 2; i++) { char p[MAX_PATH + 72]; snprintf(p, sizeof p, "%sData\\Gui\\Custom\\Flash\\SwlPad\\%s%s", dir, n, i ? ".new" : ""); DeleteFileA(p); } } // dir: the game's folder, with the \ at its end
}
