// What people write stands in files of ours, as our UI can read nothing else: chat.xml and chatall.xml (chat.h), typed.xml (typing.h). They are there only while the game runs with the controller.
// Taken away: when the game closes and when it starts (loader.cpp), when the launcher starts (loader.cpp, too; that is for a game that crashed or hangs), and the first two when the game's own controls are chosen (chat.h). What is in typed.xml goes as soon as a line is sent or given up. Not after a crash in the crashing process itself, where nothing can be relied on.
#pragma once
#include <windows.h>
#include <stdio.h>
#include "holder.h"
namespace chatfiles {
enum Has { NOBODY, OURS, THEIRS, SILENT }; // whose are they? Of two games from one folder one has the files (first.h, store.h). SILENT: that one hangs or is gone, so nobody reads them
inline Has whose(const char* dir) {
    auto* a = holder::area(dir, false); if (!a) return NOBODY; const uint64_t is = first::read(&a->place); const uint32_t has = (uint32_t)(is >> 32), now = GetTickCount();
    const Has r = !has ? NOBODY : has == GetCurrentProcessId() ? OURS : first::how(a, is, now, holder::how) == first::ENDED || due::age(now, (uint32_t)is) >= first::GONE ? SILENT : THEIRS; UnmapViewOfFile(a); return r;
}
inline void gone(const char* dir) { static const char* const names[] = {"chat.xml", "chatall.xml", "typed.xml"}; for (const char* n : names) for (int i = 0; i < 2; i++) { char p[MAX_PATH + 72]; snprintf(p, sizeof p, "%sData\\Gui\\Custom\\Flash\\SwlPad\\%s%s", dir, n, i ? ".new" : ""); DeleteFileA(p); } } // dir: the game's folder, with the \ at its end
}
