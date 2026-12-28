// Abilities that are placed on the ground. The first press only brings up a circle; the client then waits for a click of the left mouse button (down and up within half a second, longer counts as dragging),
// and a second press of the ability's key gives it up instead of setting it down. Whether the circle is up stands in the client's own controller of input modes; that is only read. See docs/targeting.md.
#pragma once
#include "patch.h"
#include "circle.h"
#include "typing.h"
namespace place {
enum { OVER = 0x1C, GROUND = 4 }; // the mode laid over the usual one, and its number for the circle
static void (*g_log)(const char*, ...); static char** g_ctrl; static void (__cdecl* g_end)(); static bool g_tried; static int g_lines; static pad::Placing g_who; static DWORD g_since, g_done;
#define SAY(...) do { if (g_lines++ < 80) g_log(__VA_ARGS__); } while (0)
static bool find(HMODULE m) { // the client's own "give up the circle, if there is one": it takes nothing and looks for itself
    using namespace patch; U8* e = only(m, "55 8B EC 51 8D 45 FC 57 50 E8 ?? ?? ?? ?? 8B 7D FC 83 C4 04 83 7F 1C 04 75 07 8B CF E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 5F 8B E5 5D C3"); U8* c = e ? target(e + 9) : 0;
    if (!c || !same(c, "55 8B EC 83 E4 F8 83 EC 08 83 3D ?? ?? ?? ?? 00 56 57 75")) return false; char** p = *(char***)(c + 11); if (!inside(p)) return false; g_ctrl = p; g_end = (void (__cdecl*)())e; return true;
}
static bool read() { // from the controller thread, while the client may be taking the object away
    char* c = g_ctrl ? *(char* volatile*)g_ctrl : 0; int v = 0; SIZE_T n = 0; return c && ReadProcessMemory(GetCurrentProcess(), c + OVER, &v, 4, &n) && n == 4 && v == GROUND;
}
static void end() { if (read()) g_end(); } // on the client's own thread
// Returns true if a click has to go out now. btn: without the buttons that are ours.
static bool step(const pad::Config& c, uint32_t& btn, int page, bool world, HWND w, DWORD t) {
    if (world && !g_tried) { g_tried = true; if (!find(GetModuleHandleA(0))) g_log("place: this client is not as expected, so the circle of an ability is the mouse's"); }
    bool was = g_who.up, now = world && read(); int act = g_who.step(c, now, btn, page, t); if (!world) g_who.forget();
    if (now && !was) { g_since = t; g_done = 0; SAY("place: a circle is up, from %s", g_who.from < 0 ? "somewhere else" : g_who.from & 64 ? "R2" : "L2"); }
    if (!now && was) SAY("place: the circle is gone, after %lu ms", t - g_since);
    if (now && g_done && t - g_done > 500) { g_done = 0; SAY("place: it is still up"); }
    if (act == pad::Placing::CANCEL) { g_done = t; bool ok = typing::errand(end, w); SAY(ok ? "place: given up with Circle" : "place: Circle could not give it up"); }
    if (act == pad::Placing::PLACE) { g_done = t; SAY("place: set down"); } return act == pad::Placing::PLACE;
}
#undef SAY
static void start(void (*log)(const char*, ...)) { g_log = log; }
}
