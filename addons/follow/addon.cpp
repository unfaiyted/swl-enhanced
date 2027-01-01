// Follow a member of your group with the game's own /follow, and end it whenever anything else is going on. The rules are in follow.h, the place in the client in site.h; choosing whom, the menu entry and the sign are in ui/SwlPadFollow.as.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include "addon.h"
#include "site.h"
static const AddonHost* host; static HANDLE g_thread, g_quit; static int g_minutes; static volatile bool g_told; // g_told: /padfollow stop
static int data(const char* k, int otherwise) { char v[24]; return host->data(host, k, v, sizeof v) > 0 ? atoi(v) : otherwise; }
static unsigned hands() { // every key and mouse button that goes down. Ctrl and Alt only help to look around (auto-aim, pointer); they come in three each
    static bool was[256]; static unsigned n; for (int i = 1; i < 256; i++) { bool d = GetAsyncKeyState(i) < 0; if (d && !was[i] && i != VK_CONTROL && i != VK_LCONTROL && i != VK_RCONTROL && i != VK_MENU && i != VK_LMENU && i != VK_RMENU) n++; was[i] = d; } return n;
}
static follow::Seen see() {
    unsigned keys = hands(), pad = (unsigned)data("input", 0); trail::Now n = trail::now(); DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); // the presses first: the one that started it must not end it
    return {GetTickCount(), n.steps, keys + pad, n.going, p == GetCurrentProcessId(), data("world", 1) != 0, data("screen", 0) != 0, data("pointer", 0) != 0, follow::known(data("combat", -1), data("fightage", 0)), data("fallen", 0), n.x, n.y, n.z, n.dist};
}
static DWORD WINAPI run(void*) {
    follow::Watch w; bool on = false; while (WaitForSingleObject(g_quit, 15) == WAIT_TIMEOUT) {
        if (!on && (!trail::now().going || trail::g_stop)) { g_told = false; continue; } // nearly always: nothing to do
        follow::Seen s = see(); char t[96];
        if (!on) { if (!s.going) continue; on = true; w.begin(s, g_minutes); trail::Now n = trail::now(); snprintf(t, sizeof t, "[follow] 1 %u %u", n.who.kind, n.who.number); host->print(host, t); host->log(host, "begins, %.1f m", n.dist); continue; }
        follow::Why y = g_told ? follow::INPUT : w.look(s); g_told = false; if (y == follow::GOES) continue;
        on = false; trail::end(); snprintf(t, sizeof t, "[follow] 0 %s", follow::WORDS[y]); host->print(host, t); host->log(host, "ends after %u s: %s", (s.now - w.first.now) / 1000, y == follow::INPUT ? "you did something" : y == follow::GAME ? "the game ended it" : follow::WORDS[y]);
    }
    if (on) host->print(host, "[follow] 0 "); return 0;
}
static void typed(const char* words) { // the line itself was typed, so whatever went on has already ended
    if (!strcmp(words, "stop")) g_told = true; else if (!*words) host->print(host, "[follow] start"); else host->print(host, "/padfollow follows your target, /padfollow stop ends it");
}
static void chosen(const char* person) { char t[64]; snprintf(t, sizeof t, "[follow] start %.40s", person); host->print(host, t); } // "Follow" in the menu for a player: SwlPadFollow makes them the target and sends the game's command
static bool stop() { // first let go of them, while the client still asks us
    trail::end(); for (int i = 0; i < 100 && trail::now().going; i++) Sleep(20); bool left = trail::now().going; if (left) host->log(host, "the client asks no more, so it could not be told to stop");
    SetEvent(g_quit); WaitForSingleObject(g_thread, INFINITE); CloseHandle(g_thread); CloseHandle(g_quit); return trail::stop();
}
static const Addon g_addon = {ADDON_ABI, "Follow", 0, stop};
SWLPAD_ADDON {
    if (host->abi != ADDON_ABI) return 0; ::host = host; char v[24]; host->setting(host, "Distance", "3", v, sizeof v); trail::g_want = follow::wanted((float)atof(v)); host->setting(host, "Minutes", "5", v, sizeof v); g_minutes = atoi(v);
    g_quit = CreateEventA(0, TRUE, FALSE, 0); if (!trail::start()) { host->log(host, "this client is not as expected, nothing changed"); CloseHandle(g_quit); return 0; }
    g_thread = CreateThread(0, 0, run, 0, 0, 0); if (!g_thread) { bool ok = trail::stop(); CloseHandle(g_quit); if (ok) return 0; }
    host->command(host, "padfollow", "follow your target, a member of your group; stop: end it", typed); host->person(host, "Follow", FOR_GROUP, "The game lets you follow only members of your group", chosen); host->log(host, "ready"); return &g_addon;
}
