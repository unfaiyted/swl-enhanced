// swlpad.ini, read and written on a thread of its own with low priority, and the files that the core writes for the UI. A virus scanner, an editor or a slow disk may make this thread wait; the game never waits for it, and neither does the controller's thread, which also turns the keys of the hotbars. That one only hands over what is to be written and looks at a few numbers.
// - A change that cannot be written at once is tried again for two seconds. What comes meanwhile for the same setting replaces it. After that the player is told, and the settings go back to what the file says.
// - swlpad.ini.bak is the file as it was when the game was started: written once in a game, never from a file that is damaged (inifile.h, as with addon.ini). If the file has become much shorter, what was in the copy goes to swlpad.ini.older.
// - A file that is empty or damaged for a second, or is not there at the start, gets its last good text back. What was in it is kept as swlpad.ini.damaged. Taken away while the game runs it stays away: somebody may just be removing the mod.
// - Our part of the launcher changes the same file: settingsfile.h. Its turn is never waited for, only tried again like a file that is held.
// - Of two games from one folder only the first writes: they would answer each other's presses, as the UI of both reads the same files. One that hangs or has lost its window is not the first any more: first.h.
// What is saved while playing is not flushed to the disk: a power failure can cost what was changed in that game, and the copy from its start is there.
// Test: test/settings.sh; the rules about the text: plaintext.h and mapper_test.cpp
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string>
#include <vector>
#include "settings.h"
#include "due.h"
#include "inifile.h"
#include "plaintext.h"
#include "settingsfile.h"
#include "holder.h"
#include "copies.h"
namespace store {
enum { LOOK = 500, TROUBLE = 50, TRIES_FOR = 2000, SETTLES = 1000 }; // ms: how often the file is looked at, and while something is wrong; how long a change is tried; how long a file has to be damaged to count as that
enum Word { SAVED_NOT = 1, HEALED = 2, NOTHING = 4, UNREADABLE = 8, SECOND = 16 }; // what the player has to hear, see words()
enum File { BAR, SAY, ADDON, FILES };
struct Out { std::string path, data; LONG asked = 0; DWORD failed = 0, next = 0; bool told = false; };
static void (*say)(const char*, ...); static char g_ini[MAX_PATH + 16], g_bak[MAX_PATH + 24], g_bad[MAX_PATH + 32], g_old[MAX_PATH + 32], g_why[160];
static SRWLOCK g_lock = SRWLOCK_INIT; static std::vector<pad::Change> g_list; static std::string g_last; static Out g_out[FILES]; // held for moments only, long texts change hands inside without being copied, so that nobody waits who must not. g_list: what waits to be written. g_last: the text that counts
static volatile LONG g_serial, g_ready, g_words, g_quit, g_landed[FILES], g_second; static HANDLE g_go, g_thread, g_turn; static FILETIME g_seen; static DWORD g_since; static plaintext::Spell g_spell; static bool g_soon; static volatile bool g_left; // left: nobody has waited for this thread to the end, as it hung in a file. The next core has the files: when this one wakes up it touches none of them any more
static first::Area* volatile g_place; static HWND (*g_window)(); // of the game, 0: not known yet
static bool second() { const first::Area* p = g_place; return g_second || (p && first::who(&p->place) != GetCurrentProcessId()); } // are the files another game's? Any thread. Also true at once in a game that has hung and wakes up, before turn() has looked
static bool shut() { return g_left || second(); }
struct Hold { Hold() { AcquireSRWLockExclusive(&g_lock); } ~Hold() { ReleaseSRWLockExclusive(&g_lock); } };

// ---- for the other threads ----
static bool news(char* o, int cap, LONG* seen) { // from the controller's thread in each round: is there a new text of the settings? Never waits: if the lock is taken it is asked again in the next round
    if (*seen == g_serial || !TryAcquireSRWLockShared(&g_lock)) return false; *seen = g_serial; snprintf(o, cap, "%s", g_last.c_str()); ReleaseSRWLockShared(&g_lock); return true;
}
static void want(const pad::Change* c, int n) { // these settings are to be saved
    { Hold h; for (int i = 0; i < n; i++) { size_t k = 0; while (k < g_list.size() && !(pad::ieq(g_list[k].sec, c[i].sec) && pad::ieq(g_list[k].key, c[i].key))) k++; if (k < g_list.size()) g_list[k] = c[i]; else g_list.push_back(c[i]); } } SetEvent(g_go);
}
static int number(const char* sec, const char* key, int usual) { // a setting as it is now, also while it waits to be written. Any thread, and no file is read
    AcquireSRWLockShared(&g_lock); int v = settingsfile::value(g_last.c_str(), sec, key, usual);
    for (auto& c : g_list) if (pad::ieq(c.sec, sec) && pad::ieq(c.key, key)) v = atoi(c.val); ReleaseSRWLockShared(&g_lock); return v;
}
static LONG file(File f, const char* path, const char* data, size_t len) { std::string p = path, d(data, len); LONG n; { Hold h; auto& o = g_out[f]; o.path.swap(p); o.data.swap(d); n = ++o.asked; o.next = 0; } SetEvent(g_go); return n; } // the number of this text; once landed() has reached it, it or a newer one is there
static bool landed(File f, LONG n) { return g_landed[f] - n >= 0; }
static int words(char* why, int cap) { const int w = (int)InterlockedExchange(&g_words, 0); if (w) { AcquireSRWLockShared(&g_lock); snprintf(why, cap, "%s", g_why); ReleaseSRWLockShared(&g_lock); } return w; }

// ---- on our thread ----
using settingsfile::read;
static bool stamp(FILETIME* t) { WIN32_FILE_ATTRIBUTE_DATA a; if (!GetFileAttributesExA(g_ini, GetFileExInfoStandard, &a)) return false; *t = a.ftLastWriteTime; return true; }
static void tell(int w, const char* why = 0) { if (why) { Hold h; snprintf(g_why, sizeof g_why, "%s", why); } InterlockedOr(&g_words, w); }
static void counts(std::string t) { { Hold h; g_last.swap(t); InterlockedIncrement(&g_serial); } InterlockedExchange(&g_ready, 1); }
static bool put(const std::string& t, DWORD* why) { if (shut()) { *why = ERROR_CANCELLED; return false; } return settingsfile::put(g_ini, t, why); }
static bool restore(plaintext::State s) { // the last good text, from this game or from the copy, goes back into the file
    std::string good; { Hold h; good = g_last; } DWORD why = 0; if (good.empty() && read(g_bak, &good, true) != plaintext::GOOD) return false; if (g_left) return true;
    if (!g_ready) counts(good); // whatever becomes of the file, they play with this
    if (shut() || (s != plaintext::MISSING && !CopyFileA(g_ini, g_bad, FALSE)) || !put(good, &why)) { say("settings: swlpad.ini: %s, and it cannot be put back (%lu). The last good settings, also in swlpad.ini.bak, count until the game ends", plaintext::said(s), why ? why : GetLastError()); tell(UNREADABLE, plaintext::said(s)); return true; }
    say("settings: swlpad.ini: %s. Its last good text was put back%s", plaintext::said(s), s == plaintext::MISSING ? "" : ", what was in it is in swlpad.ini.damaged"); tell(HEALED, plaintext::said(s)); g_soon = true; return true;
}
static void look(DWORD now) { // is there anything new in the file?
    FILETIME t = {}; std::string text; const bool there = stamp(&t); if (there && g_ready && g_spell.is == plaintext::GOOD && !g_soon && !CompareFileTime(&t, &g_seen)) return; g_soon = false; DWORD why = 0;
    const plaintext::State s = there ? read(g_ini, &text, now - g_spell.since >= SETTLES && g_spell.is == plaintext::BUSY, &why) : plaintext::MISSING; if (g_left) return; const bool was = g_spell.told; const unsigned ms = g_spell.lasts(s, now);
    if (s == plaintext::GOOD) { g_seen = t; if (was) say("settings: swlpad.ini can be read again"); if (text.size() > plaintext::MOST) say("settings: swlpad.ini is too long, only its first %d letters count", (int)plaintext::MOST); counts(text); return; }
    if (ms < SETTLES || (s == plaintext::BUSY && !g_ready && ms < TRIES_FOR) || g_spell.told) return;
    settingsfile::Turn turn(g_ini, 0); if (!turn.ours) return; if (s != plaintext::BUSY && read(g_ini, &text, false) != s) { g_soon = true; return; } g_spell.once(); // our part of the launcher may have put a good one there just now: looked at again at the next round
    if (s == plaintext::BUSY || (s == plaintext::MISSING && g_ready)) { say("settings: swlpad.ini: %s (%lu). %s", plaintext::said(s), why, g_ready ? "What was read before goes on" : "The copy of it, swlpad.ini.bak, counts"); if (!g_ready) { std::string b; if (read(g_bak, &b, true) == plaintext::GOOD) { counts(b); tell(UNREADABLE, plaintext::said(s)); } } }
    else if (restore(s)) return;
    if (!g_ready) { say("settings: swlpad.ini: %s, and there is no copy of it", plaintext::said(s)); counts(""); tell(NOTHING, plaintext::said(s)); }
}
static void save(DWORD now) { // one try for all that waits
    std::vector<pad::Change> todo; { Hold h; todo = g_list; } if (todo.empty()) { g_since = 0; return; } static int tries; if (!g_since) { g_since = due::stamp(now); tries = 0; } tries++;
    bool last = now - g_since >= (g_quit ? 300u : (DWORD)TRIES_FOR); DWORD why = 0; std::string t; settingsfile::Turn turn(g_ini, 0); const plaintext::State s = turn.ours ? read(g_ini, &t, now - g_since >= SETTLES, &why) : plaintext::BUSY; const char* said = turn.ours ? plaintext::said(s) : "the launcher is changing them"; if (g_left) return; // its turn is not waited for, but tried again
    if (second()) { last = true; said = "another game from this folder has the settings"; }
    else if (s == plaintext::GOOD) {
        static char text[plaintext::MOST + 1]; bool fits = t.size() <= plaintext::MOST; if (fits) { memcpy(text, t.c_str(), t.size() + 1); for (auto& c : todo) fits = fits && pad::setIni(text, sizeof text, c.sec, c.key, c.val); }
        if (!fits) { last = true; said = "swlpad.ini is too long"; }
        else if (put(text, &why) || (last && !shut() && why != ERROR_WRITE_PROTECT && settingsfile::inPlace(g_ini, text))) {
            std::string now_ = text; { Hold h; for (auto& c : todo) for (size_t k = 0; k < g_list.size(); k++) if (!strcmp(g_list[k].sec, c.sec) && !strcmp(g_list[k].key, c.key) && !strcmp(g_list[k].val, c.val)) { g_list.erase(g_list.begin() + k); break; } now_.swap(g_last); } // as it is now, so that number() is right between this and the next look
            for (auto& c : todo) say("menu: %s.%s=%s", c.sec, c.key, c.val); if (tries > 1) say("settings: saved with try %d, after %lu ms", tries, now - g_since); g_since = 0; g_soon = true; return;
        } else if (second()) { last = true; said = "another game from this folder has the settings"; } else { said = settingsfile::said(why); if (why == ERROR_WRITE_PROTECT) last = true; }
    }
    if (!last) return; { Hold h; g_list.clear(); InterlockedIncrement(&g_serial); } g_since = 0; // the serial: the UI hears the true values again
    for (auto& c : todo) say("settings: not saved: %s.%s", c.sec, c.key); say("settings: not saved after %d tries: %s (%lu)", tries, said, why); tell(SAVED_NOT, said);
}
static bool files(DWORD now) { // false: something has to be tried again
    bool all = true; for (int i = 0; i < FILES; i++) {
        std::string path, data; LONG n; { Hold h; auto& o = g_out[i]; if (o.asked == g_landed[i]) continue; if (o.next && !due::at(now, o.next)) { all = false; continue; } path = o.path; data.swap(o.data); n = o.asked; }
        if (second()) { InterlockedExchange(&g_landed[i], n); continue; } const std::string tmp = path + ".new"; const bool ok = inifile::write(tmp.c_str(), data, false) && !shut() && MoveFileExA(tmp.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING); const DWORD e = GetLastError(); if (g_left) return true; auto& o = g_out[i]; const char* name = strrchr(path.c_str(), '\\'); name = name ? name + 1 : path.c_str();
        if (ok) { if (o.told) say("%s: written at last", name); o.told = false; o.failed = 0; InterlockedExchange(&g_landed[i], n); continue; }
        all = false; { Hold h; if (o.asked == n) o.data.swap(data); } if (!o.failed) o.failed = due::stamp(now); o.next = due::in(now, now - o.failed > 5000 ? 1000 : TROUBLE); if (!o.told && now - o.failed > 300) { o.told = true; say("%s cannot be written (%lu), trying on", name, e); }
    } return all;
}
static void turn(DWORD now) { // is another game running from this folder, and does it live? See first.h. The name holds the number of the process, as a core that hangs may still have it when the next one comes
    static DWORD next; if (next && !due::at(now, next)) return; next = due::in(now, first::SAYS); if (!g_place) { char d[MAX_PATH + 16]; snprintf(d, sizeof d, "%s", g_ini); if (char* e = strrchr(d, '\\')) e[1] = 0; g_place = holder::area(d, &g_turn); if (!g_place) return; }
    static first::Turn t; static int said; const first::Is is = [&] { const HWND w = g_window ? g_window() : 0; return t.step(g_place, GetCurrentProcessId(), now, !w || IsWindow(w), (uint32_t)(ULONG_PTR)w, holder::how); }();
    if (is == first::MINE) { said = 0; if (InterlockedExchange(&g_second, 0)) { say("the other game has ended or does not answer: this one has the files now"); g_soon = true; InterlockedIncrement(&g_serial); } return; }
    InterlockedExchange(&g_second, 1); if (said == is + 1) return; said = is + 1;
    if (is == first::SILENT) say("another game has the files of this folder and says nothing any more"); else if (is == first::CLOSED) say("the game before this one is still closing"); else if (is == first::LEFT) say("this game is at its end, and the next one has the files now"); else { say("another game runs from this folder: this one saves nothing, and its interface hears nothing of us"); tell(SECOND); }
}
static void keepCopy() { // once in a game, as the file is when it starts
    static bool done; if (done || !g_ready || second() || g_spell.is != plaintext::GOOD) return; std::string t, b; if (read(g_ini, &t, false) != plaintext::GOOD) return; done = true; const bool had = read(g_bak, &b, true) == plaintext::GOOD; if ((had && b == t) || shut()) return;
    if (had && t.size() * 2 < b.size() && !inifile::ofThisGame(g_bak)) { // shortened by hand, or cut off: nobody can tell, so both are kept. Without this the copy stayed what it was years ago, and the player got those settings if the file was ever damaged
        const std::string n = std::string(g_bak) + ".new"; if (CopyFileA(g_bak, g_old, FALSE) && inifile::write(n.c_str(), t, true) && !shut() && MoveFileExA(n.c_str(), g_bak, MOVEFILE_REPLACE_EXISTING)) say("settings: swlpad.ini is much shorter than its copy. What was in the copy is in swlpad.ini.older now"); return; }
    inifile::keep(g_ini, t);
}
static DWORD WINAPI run(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); DWORD at = 0;
#ifdef CORE_HANGS // for test/reload.sh: a disk that stands, just when the core is to go
    while (!g_quit) { const DWORD now = GetTickCount(); turn(now); files(now); look(now); Sleep(50); } Sleep(CORE_HANGS); say("test: the disk answers again");
#endif
    for (;;) { DWORD now = GetTickCount(); if (g_left) return 0; turn(now); const bool all = files(now); if (g_left) return 0; if (!at || due::at(now, at) || g_soon || g_spell.is != plaintext::GOOD) { look(now); at = due::in(now, LOOK); } keepCopy(); save(now); if (g_soon) { look(now); } // what was just saved is read back at once
        const bool waits = !all || g_since || (g_spell.is != plaintext::GOOD && !g_spell.told) || !g_ready; static DWORD end; if (g_quit) { if (!end) end = due::stamp(now); if (!waits || now - end > 600) return 0; }
        WaitForSingleObject(g_go, waits ? TROUBLE : LOOK); }
}
static bool start(const char* ini, void (*log)(const char*, ...)) { // from the loader's thread. The file is read once here, so that as a rule everything that starts after this has the settings; if that fails our thread goes on trying, and nobody waits
    say = log; snprintf(g_ini, sizeof g_ini, "%s", ini); snprintf(g_bak, sizeof g_bak, "%s.bak", ini); snprintf(g_bad, sizeof g_bad, "%s.damaged", ini); snprintf(g_old, sizeof g_old, "%s.older", ini); std::string t; FILETIME f; g_soon = true; if (stamp(&f) && read(g_ini, &t, false) == plaintext::GOOD) { g_seen = f; g_soon = false; counts(t); } turn(GetTickCount());
    g_go = CreateEventA(0, FALSE, FALSE, 0); g_thread = g_go ? CreateThread(0, 0, run, 0, 0, 0) : 0; return g_thread != 0;
}
static bool stop() { // what still waits is written first. false: it hangs in the disk, so this DLL has to stay, and with it all that the thread uses: its handles, its texts and the loader's log
    if (!g_thread) return true; InterlockedExchange(&g_quit, 1); SetEvent(g_go); if (WaitForSingleObject(g_thread, 1500) != WAIT_OBJECT_0) { g_left = true; return false; } CloseHandle(g_thread); CloseHandle(g_go); if (void* p = (void*)g_place) { g_place = 0; UnmapViewOfFile(p); } if (g_turn) CloseHandle(g_turn); g_thread = g_go = g_turn = 0; return true;
}
}
