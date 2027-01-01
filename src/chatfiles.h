// What people write stands in files of ours, as our UI can read nothing else: chat.xml and chatall.xml (chat.h), typed.xml (typing.h). They are there only while the game runs with the controller.
// Taken away: when the game closes and when it starts (loader.cpp), when the launcher starts (loader.cpp, too; that is for a game that crashed), and the first two when the game's own controls are chosen (chat.h). What is in typed.xml goes as soon as a line is sent or given up. Not after a crash in the crashing process itself, where nothing can be relied on.
#pragma once
#include <windows.h>
#include <stdio.h>
namespace chatfiles {
inline void gone(const char* dir) { static const char* const names[] = {"chat.xml", "chatall.xml", "typed.xml"}; for (const char* n : names) for (int i = 0; i < 2; i++) { char p[MAX_PATH + 72]; snprintf(p, sizeof p, "%sData\\Gui\\Custom\\Flash\\SwlPad\\%s%s", dir, n, i ? ".new" : ""); DeleteFileA(p); } } // dir: the game's folder, with the \ at its end
}
