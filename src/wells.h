// Anima wells for our map, and travelling to one. The client makes a marker for each well you have found, but its Flash side is never told: the kind is left out on the way there (docs/map.md). So we read the client's own list,
// and for travelling call what the client's map calls when you click a well. That one asks "really?" with the price; combat, money and membership are checked by the client and the server as ever.
// Both run on the thread of the game's window, where that click would come in, through typing::later: the thread of the controller hands them over and never waits. Nothing here goes on without the player: one press, one call.
#pragma once
#include <stdio.h>
#include "patch.h"
#include "due.h"
namespace wells {
enum { FROM = 0x390, TO = 0x394, TRAVEL = 0x448, CAN = 0x16C, STEP = 0x28, POS = 0x10, NUMBER = 0x1C, RED = 0x25, KIND = 7, MOST = 60, ANSWER = 2500, SOON = 1000 }; // RED: only for those who have killed players. ANSWER: how long the game's thread may take for the list, the UI waits 3 seconds; SOON: and for travelling, as nobody wants to be asked long after the press
struct Id { int kind; unsigned number; }; struct Well { unsigned id; float x, z; bool red; };
typedef void* (__fastcall *Me)(void*, void*); typedef void (__stdcall *Go)(void*, const Id*); typedef int (__cdecl *Price)(int);
static void (*g_log)(const char*, ...); static char g_file[MAX_PATH + 64]; static bool g_found, g_tried; static void*** g_world; static Go g_go; static Price g_price;
static Well g_list[MOST]; static int g_n, g_cost, g_pf, g_result; static bool g_can; static unsigned g_to; // handed over to the game's thread and back; the pad thread touches them only while g_state is NONE or DONE
enum { NONE, WAITS, RUNS, DONE }; static volatile LONG g_state; static bool g_travels; static unsigned g_num; static DWORD g_since; // the one thing handed over: a journey or the list, for which request, since when
static bool g_asks, g_wants; static unsigned g_askNum, g_wantId, g_lastId; static int g_askPf; static DWORD g_askAt, g_wantAt, g_lastAt; static bool g_gone; // what the UI asked for and is not handed over yet; the last journey the game got
static bool find(HMODULE m) {
    using namespace patch; U8 *a = only(m, "8B 0D ?? ?? ?? ?? 8B 11 8B 42 10 FF D0 8B F0 8B 8E 48 04 00 00 80 B9 6C 01 00 00 00 0F 84"), *l = only(m, "8B 9E 90 03 00 00 8B 4C 24 18 3B 99 94 03 00 00 0F 84 ?? ?? ?? ?? 83 7B 1C 00 0F 84 ?? ?? ?? ?? 80 7B 25 00 F3 0F 10 43 10"); if (!a || !l || !inside(a, 0x90) || !inside(l, 0x3A0)) return false;
    if (!same(a + 0x4B, "8B 87 00 04 00 00 8B 48 10 8B 50 14 89 54 24 18 83 F9 07 0F 85") || !same(a + 0x6C, "8B 8E 48 04 00 00 50 51 89 54 24 3C E8") || !same(l + 0x395, "83 C3 28 3B 99 94 03 00 00")) return false; // the click on a well, and the loop that makes the markers
    U8* go = target(a + 0x78); if (!go || !inside(go, 0x140) || !same(go, "55 8B EC 83 E4 F8 81 EC 8C 00 00 00 A1 ?? ?? ?? ?? 33 C4 89 84 24 88 00 00 00 53 8B 5D 08 56 8B B3 78 01 00 00")) return false;
    U8* price = same(go + 0x12F, "8B 40 0C 50 E8") ? target(go + 0x133) : 0; if (!price || !same(price, "55 8B EC 83 EC 58 A1 ?? ?? ?? ?? 33 C5 89 45 F8 53 8B 5D 08 56 57 53 8D 45 DC 68")) return false;
    void*** w = *(void****)(a + 2); if (!inside(w)) return false; g_world = w; g_go = (Go)go; g_price = (Price)price; return true;
}
static char* me() { void** w = *g_world; return w ? (char*)((Me)(*(void***)w)[4])(w, 0) : 0; }
static void read() { // on the game's thread
    g_n = 0; g_can = false; g_cost = -1; char* p = me(); if (!p) return; char *i = *(char**)(p + FROM), *e = *(char**)(p + TO), *t = *(char**)(p + TRAVEL); if (e < i || (e - i) % STEP) return;
    for (; i < e && g_n < MOST; i += STEP) if (unsigned n = *(unsigned*)(i + NUMBER)) g_list[g_n++] = {n, *(float*)(i + POS), *(float*)(i + POS + 8), i[RED] != 0};
    g_can = t && t[CAN]; if (g_pf > 0) g_cost = g_price(g_pf);
}
static void go() { // the same questions the client asks before this call, and the well must be one of yours
    g_result = 0; read(); bool known = false; for (int i = 0; i < g_n; i++) known = known || g_list[i].id == g_to; if (!known) return; g_result = 1; if (!g_can) return; char* p = me(); Id id = {KIND, g_to}; g_result = 2; g_go(*(void**)(p + TRAVEL), &id);
}
static void run() { if (InterlockedCompareExchange(&g_state, RUNS, WAITS) != WAITS) return; if (g_travels) go(); else read(); InterlockedExchange(&g_state, DONE); } // on the game's thread. Only what still waits, and that once: what was given up does nothing any more
static void look() { g_found = find(GetModuleHandleA(0)); } // when the DLL starts, see marks::look
static bool ready() { if (!g_tried) { g_tried = true; g_log(g_found ? "wells: the client's list and its way to travel are known" : "wells: this client is not as expected, so the map has none"); } return g_found; }
static void tell(unsigned n, int pf, bool ok) { // wells.xml with the number of the request, so that the UI knows its answer
    static char xml[8192]; if (!ok) { g_n = 0; g_can = false; g_cost = -1; } int k = snprintf(xml, sizeof xml, "<wells n=\"%u\" p=\"%d\" ok=\"%d\" can=\"%d\" cost=\"%d\">", n, pf, ok, g_can, g_cost);
    for (int i = 0; i < g_n; i++) k += snprintf(xml + k, sizeof xml - k, "<w i=\"%u\" x=\"%.1f\" z=\"%.1f\" r=\"%d\"/>", g_list[i].id, g_list[i].x, g_list[i].z, g_list[i].red); k += snprintf(xml + k, sizeof xml - k, "</wells>");
    char t[MAX_PATH + 72]; snprintf(t, sizeof t, "%s.new", g_file); if (FILE* f = fopen(t, "wb")) { fwrite(xml, 1, k, f); fclose(f); MoveFileExA(t, g_file, MOVEFILE_REPLACE_EXISTING); }
    static int was = -9, lines; int now = ok ? g_n * 2 + g_can : -1; if (now != was && lines++ < 40) g_log(ok ? "wells: %d found in this place, travelling %s, costs %d" : g_found ? "wells: the game's thread did not answer" : "wells: the map was told so", g_n, g_can ? "is possible" : "is not possible now", g_cost); was = now;
}
static void ask(unsigned n, int pf) { g_asks = true; g_askNum = n; g_askPf = pf; g_askAt = GetTickCount(); } // "wells <n> <place>" from the UI
static void travel(unsigned id) { // "travel <n> <well>". One at a time, and the same well not twice within a second: a double click is one journey
    DWORD now = GetTickCount(); if (g_wants || (g_state != NONE && g_travels) || (g_gone && g_lastId == id && now - g_lastAt < SOON)) return; g_wants = true; g_wantId = id; g_wantAt = now;
}
static void step(DWORD tick, bool may, bool (*later)(void (*)(), HWND), HWND w) { // every time round, and never waits. may: the client is in the world and not loading a place
    if (g_state == WAITS && (!may || due::age(tick, g_since) >= (g_travels ? SOON : ANSWER)) && InterlockedCompareExchange(&g_state, NONE, WAITS) == WAITS) { if (g_travels) g_log("wells: the game's thread did not answer, so no travelling"); else tell(g_num, g_pf, false); }
    if (g_state == DONE) { if (!g_travels) tell(g_num, g_pf, true); else { if (g_result == 2) { g_gone = true; g_lastId = g_to; g_lastAt = tick; } g_log(g_result == 2 ? "wells: handed to the game, which asks before it goes" : g_result ? "wells: the game does not allow travelling now" : "wells: that one is not in the client's list"); } InterlockedExchange(&g_state, NONE); }
    if (g_state != NONE || !(g_wants || g_asks)) return; if (!may) { g_wants = g_asks = false; return; } if (!ready()) { if (g_asks) tell(g_askNum, g_askPf, false); g_wants = g_asks = false; return; }
    if (g_wants) { g_wants = false; g_travels = true; g_to = g_wantId; g_result = 0; g_since = g_wantAt; } else { g_asks = false; g_travels = false; g_num = g_askNum; g_pf = g_askPf; g_since = g_askAt; }
    InterlockedExchange(&g_state, WAITS); if (!later(run, w) && InterlockedCompareExchange(&g_state, NONE, WAITS) == WAITS) { if (g_travels) g_log("wells: the game's thread cannot be reached, so no travelling"); else tell(g_num, g_pf, false); }
}
static void start(const char* file, void (*log)(const char*, ...)) { g_log = log; snprintf(g_file, sizeof g_file, "%s", file); }
}
