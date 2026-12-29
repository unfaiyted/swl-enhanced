// Anima wells for our map, and travelling to one. The client makes a marker for each well you have found, but its Flash side is never told: the kind is left out on the way there (docs/map.md). So we read the client's own list,
// and for travelling call what the client's map calls when you click a well. That one asks "really?" with the price; combat, money and membership are checked by the client and the server as ever.
// Both run on the thread of the game's window, where that click would come in, through typing::errand. Nothing here goes on without the player: one press, one call.
#pragma once
#include <stdio.h>
#include "patch.h"
namespace wells {
enum { FROM = 0x390, TO = 0x394, TRAVEL = 0x448, CAN = 0x16C, STEP = 0x28, POS = 0x10, NUMBER = 0x1C, RED = 0x25, KIND = 7, MOST = 60 }; // RED: only for those who have killed players
struct Id { int kind; unsigned number; }; struct Well { unsigned id; float x, z; bool red; };
typedef void* (__fastcall *Me)(void*, void*); typedef void (__stdcall *Go)(void*, const Id*); typedef int (__cdecl *Price)(int);
static void (*g_log)(const char*, ...); static char g_file[MAX_PATH + 64]; static bool g_found, g_tried; static void*** g_world; static Go g_go; static Price g_price;
static Well g_list[MOST]; static int g_n, g_cost, g_pf, g_result; static bool g_can; static unsigned g_to; // handed over to the game's thread and back; the pad thread waits meanwhile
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
static bool ready() { if (!g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); g_log(g_found ? "wells: the client's list and its way to travel are known" : "wells: this client is not as expected, so the map has none"); } return g_found; }
// "wells <n> <place>" from the UI: writes wells.xml with the same n, so that the UI knows its answer.
static void tell(unsigned n, int pf, bool (*errand)(void (*)(), HWND), HWND w) {
    g_n = 0; g_can = false; g_cost = -1; g_pf = pf; bool ok = ready() && errand(read, w); static char xml[8192]; int k = snprintf(xml, sizeof xml, "<wells n=\"%u\" p=\"%d\" ok=\"%d\" can=\"%d\" cost=\"%d\">", n, pf, ok, g_can, g_cost);
    if (ok) for (int i = 0; i < g_n; i++) k += snprintf(xml + k, sizeof xml - k, "<w i=\"%u\" x=\"%.1f\" z=\"%.1f\" r=\"%d\"/>", g_list[i].id, g_list[i].x, g_list[i].z, g_list[i].red); k += snprintf(xml + k, sizeof xml - k, "</wells>");
    char t[MAX_PATH + 72]; snprintf(t, sizeof t, "%s.new", g_file); if (FILE* f = fopen(t, "wb")) { fwrite(xml, 1, k, f); fclose(f); MoveFileExA(t, g_file, MOVEFILE_REPLACE_EXISTING); }
    static int was = -9, lines; int now = ok ? g_n * 2 + g_can : -1; if (now != was && lines++ < 40) g_log(ok ? "wells: %d found in this place, travelling %s, costs %d" : g_found ? "wells: the game's thread did not answer" : "wells: the map was told so", g_n, g_can ? "is possible" : "is not possible now", g_cost); was = now;
}
static void travel(unsigned id, bool (*errand)(void (*)(), HWND), HWND w) { // "travel <n> <well>"
    g_to = id; g_result = 0; if (!ready()) return; if (!errand(go, w)) { g_log("wells: the game's thread did not answer, so no travelling"); return; } g_log(g_result == 2 ? "wells: handed to the game, which asks before it goes" : g_result ? "wells: the game does not allow travelling now" : "wells: that one is not in the client's list");
}
static void start(const char* file, void (*log)(const char*, ...)) { g_log = log; snprintf(g_file, sizeof g_file, "%s", file); }
}
