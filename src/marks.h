// The markers of the client's own map that its Flash side is never told about: people with quests, shops, ways to other places, names of places, champions, your own markers (docs/map.md has the whole list).
// The client keeps one list for the place you are in and its map draws all of it, but on the way to ActionScript most kinds are left out, by a table. So we read that list, and take only the kinds that table leaves out, and of
// those only what the client's map would draw. Nothing is called and nothing is changed. Read on the thread of the game's window, about every two seconds and only while our map asks; the thread of the controller never waits for it.
#pragma once
#include <stdio.h>
#include <initializer_list>
#include "patch.h"
#include "due.h"
namespace marks {
enum { PLACE = 0x48, TREE = 0x50, NEXT = 0, UP = 4, RIGHT = 8, WHAT = 0x14, NIL = 0x19, // the list, and one of its nodes
       KIND = 0x10, NUMBER = 0x14, POS = 0x18, WIDE = 0x28, NAME = 0x34, TITLE = 0x50, PICTURE = 0xA4, ASK = 0x114, STATE = 0x1B0, LAYER = 0x1B8, ALL = 0x2710, HIDDEN = 2, TRACKED = 12, // a marker. ASK: a setting of the player's that has to be on
       MOST = 250, KNOWN = 0x3C, KEEP = 45000, EVERY = 2000 };
struct Mark { int kind; unsigned number; float x, z, wide; int state; char name[80], title[96], picture[40], ask[32]; };
static void (*g_log)(const char*, ...); static char g_file[MAX_PATH + 64]; static bool g_found, g_tried; static char** g_world; static const unsigned char* g_table;
static Mark g_list[MOST]; static int g_n, g_pf, g_result; static volatile LONG g_done; static volatile bool g_may; // filled by the game's thread, which sets g_done last; the pad thread looks at them only then
static int g_place; static DWORD g_until, g_next; static bool g_wanted, g_asked; // what the UI asked for last; g_asked: the game's thread has a request and g_pf is its place
static bool find(HMODULE m) {
    using namespace patch; U8 *l = only(m, "8B 41 50 8B 38 3B F8 0F 84 ?? ?? ?? ?? 8B 55 10 90 81 FA 10 27 00 00 75 0C 8B 44 24 14 8B 88 ?? ?? ?? ?? EB 02 8B CA 8B 47 14 8B 80 B8 01 00 00 3D 10 27 00 00 74"); // the loop of its map
    if (!l || !inside(l, 0xD0) || !same(l + 0x7A, "80 7F 19 00 75 3A 8B 47 08 80 78 19 00 75 16 8B F8 8B 07 80 78 19 00 75 27 8B F8 8B 07 80 78 19 00 74 F6 EB 1B 8B 47 04 80 78 19 00 75 10 3B 78 08 75 0B 8B F8 8B 40 04 80 78 19 00 74 F0 8B F8 8B 4C 24 20 3B 79 50 0F 85")) return false;
    U8* d = target(l + 0x72); if (!d || !inside(d, 0x2D0) || !same(d + 0x68, "8B 4D 08 8B 91 24 01 00 00 6A 00 81 C1 14 01 00 00 68") || !same(d + 0x8A, "8B 45 08 05 14 01 00 00 50 E8") || !same(d + 0xC8, "8B 45 08 83 C0 34 57 E8") // how it draws one: the setting, the name,
        || !same(d + 0xD4, "8B 45 08 8D 88 84 01 00 00 51 8D 90 88 00 00 00 8D 48 6C 52 51 83 C0 50 8B F7 E8") || !same(d + 0xF3, "8B 45 08 F3 0F 10 40 18 F3") || !same(d + 0x101, "F3 0F 10 40 20") || !same(d + 0x12F, "8B 55 08 F3 0F 10 42 28 51 F3")) return false; // the title, the place, the width
    U8* s = target(d + 0x2C6); if (!s || !inside(s, 0x70) || !same(s, "55 8B EC 8B 4D 08 8B 81 B0 01 00 00 83 EC 20 53 56 33 F6 2B C6 57 74 68 48 74 16 48")) return false; // whether it is seen
    U8* t = target(s + 0x63); if (!t || !same(t, "55 8B EC 83 E4 F8 51 56 8B F1 83 7E 14 10 72 0B 8B 06 50 E8")) return false; // what its texts look like in memory
    U8* p = only(m, "8D 84 24 F4 00 00 00 50 8D 8B A4 00 00 00 E8"); if (!p || !inside(p - 0x51, 8) || p[-0x51] != 0x68) return false; const char* w = *(const char**)(p - 0x50); if (!inside(w, 14) || strcmp(w, "normal_bitmap")) return false;
    U8* k = only(m, "8B 4D 08 8B 41 10 8D 71 10 83 C0 FE 89 7C 24 5C 83 F8 3C 0F 87 ?? ?? ?? ?? 0F B6 80 ?? ?? ?? ?? FF 24 85"); if (!k) return false; const U8* table = *(const U8**)(k + 28); if (!inside(table, KNOWN + 1) || table[0] || table[1] != 1 || table[KNOWN]) return false; // what ActionScript gets: its group is, shops are not, the last kind is
    U8* g = only(m, "A1 ?? ?? ?? ?? 85 C0 74 40 8B 48 48 8B 15 ?? ?? ?? ?? 51 6A 15 52 E8"); if (!g) return false; char** at = *(char***)(g + 1); if (!inside(at)) return false; g_world = at; g_table = table; return true;
}
static bool ours(int kind) { // only kinds our map has a sign for (BY_NUMBER in ui/SwlPadMapMarks.as), and of these only what is left out on the way to ActionScript. So never you, other players or your group, and not the anima wells, which wells.h has
    for (int k : {3, 4, 5, 8, 9, 12, 13, 20, 21, 22, 23, 24, 25, 30, 61, 63, 64, 65, 66, 67}) if (k == kind) return kind - 2 > KNOWN || g_table[kind - 2] != 0; return false;
}
static void text(char* to, int cap, const char* s) { // a text of the client: up to 15 letters inside, else somewhere else. A long one ends before a letter that does not fit, never within it
    unsigned n = *(const unsigned*)(s + 16), room = *(const unsigned*)(s + 20); to[0] = 0; if (n > room || n > 4096) return; const char* a = room < 16 ? s : *(const char* const*)s; if (!a) return; int k = (int)n < cap ? (int)n : cap - 1; if (k < (int)n) while (k > 0 && (a[k] & 0xC0) == 0x80) k--; memcpy(to, a, k); to[k] = 0;
}
static const char* base(const char* s) { const char* e = strrchr(s, '/'); return e ? e + 1 : s; }
static void read() { // on the game's thread
    patch::In in; g_n = 0; g_result = 0; char* h = g_may ? *g_world : 0; if (h && *(int*)(h + PLACE) == g_pf) { g_result = 1; char *head = *(char**)(h + TREE), *n = head ? *(char**)(head + NEXT) : 0;
        for (int i = 0; n && n != head && i < 2000 && g_n < MOST; i++) {
            const char* w = *(char**)(n + WHAT); if (w && ours(*(int*)(w + KIND)) && *(int*)(w + STATE) != HIDDEN && *(int*)(w + LAYER) == ALL) { Mark& o = g_list[g_n++]; char pic[128];
                o.kind = *(int*)(w + KIND); o.number = *(unsigned*)(w + NUMBER); o.x = *(float*)(w + POS); o.z = *(float*)(w + POS + 8); o.wide = *(float*)(w + WIDE); o.state = *(int*)(w + STATE); text(o.name, sizeof o.name, w + NAME); text(o.title, sizeof o.title, w + TITLE); text(pic, sizeof pic, w + PICTURE); snprintf(o.picture, sizeof o.picture, "%s", base(pic)); text(o.ask, sizeof o.ask, w + ASK);
                if (o.kind == TRACKED) o.name[0] = o.title[0] = 0; } // that one can be a player, and names of players are written nowhere
            char* r = *(char**)(n + RIGHT); if (!r[NIL]) { n = r; while (!(*(char**)(n + NEXT))[NIL]) n = *(char**)(n + NEXT); } else { char* u = *(char**)(n + UP); while (!u[NIL] && n == *(char**)(u + RIGHT)) { n = u; u = *(char**)(u + UP); } n = u; } // the next one, as the client goes on
        } }
    InterlockedExchange(&g_done, 1);
}
static int put(char* o, int cap, const char* s) { // for a value in XML; what does not fit is left out
    int n = 0; for (; *s; s++) { const char* e = *s == '&' ? "&amp;" : *s == '<' ? "&lt;" : *s == '>' ? "&gt;" : *s == '"' ? "&quot;" : (unsigned char)*s < 32 ? " " : 0; int l = e ? (int)strlen(e) : 1; if (n + l >= cap) break; if (e) memcpy(o + n, e, l); else o[n] = *s; n += l; } o[n] = 0; return n;
}
static void look() { g_found = find(GetModuleHandleA(0)); } // some 35 ms, so before the controller is used for the first time, not when the map opens: a press would wait for it
static bool ready() { if (!g_tried) { g_tried = true; g_log(g_found ? "marks: the client's list of map markers is known" : "marks: this client is not as expected, so our map shows only what the game tells its interface"); } return g_found; }
static unsigned g_told; // the number of the file that is there, 0 before the first. In state.xml too (mk), so the UI reads the file only when there is a new one
static void tell() { // marks.xml, only when something in it is new. v: its number, five digits
    static char xml[65536], was[65536]; static unsigned version = GetTickCount() % 90000; bool ok = g_found && g_result; int k = snprintf(xml, sizeof xml, " p=\"%d\" ok=\"%d\">", g_pf, g_found ? ok : -1);
    if (ok) for (int i = 0; i < g_n && k < (int)sizeof xml - 1800; i++) { const Mark& o = g_list[i]; char a[400], b[480], c[200], d[160]; put(a, sizeof a, o.name); put(b, sizeof b, o.title); put(c, sizeof c, o.picture); put(d, sizeof d, o.ask); k += snprintf(xml + k, sizeof xml - k, "<m k=\"%d\" i=\"%u\" x=\"%.1f\" z=\"%.1f\" r=\"%.0f\" s=\"%d\" l=\"%s\" t=\"%s\" b=\"%s\" d=\"%s\"/>", o.kind, o.number, o.x, o.z, o.wide, o.state, a, b, c, d); }
    snprintf(xml + k, sizeof xml - k, "</marks>"); if (!strcmp(xml, was)) return; char t[MAX_PATH + 72]; snprintf(t, sizeof t, "%s.new", g_file); FILE* f = fopen(t, "wb"); if (!f) return; bool good = fprintf(f, "<marks v=\"%05u\"%s", version = version % 99999 + 1, xml) > 0; good = !fclose(f) && good; if (good && MoveFileExA(t, g_file, MOVEFILE_REPLACE_EXISTING)) { strcpy(was, xml); g_told = version; }
    static int told = -9, lines; int now = ok ? g_n : -1; if (now != told && lines++ < 40) { if (ok) g_log("marks: %d on the client's map that its interface is not told about", g_n); else if (g_found) g_log("marks: the client has no map of place %d now", g_pf); } told = now;
}
static void ask(int pf) { if (!pf) { g_wanted = false; return; } g_place = pf; g_until = GetTickCount() + KEEP; g_wanted = true; g_next = GetTickCount(); if (!ready()) { g_wanted = false; g_pf = pf; tell(); } } // "marks <n> <place>" from the UI, as long as its map is open, and place 0 when it closes. An answer to a client that is not as expected: ok is -1, and the UI need not ask again
static void step(DWORD tick, bool may, bool (*later)(void (*)(), HWND), HWND w) { g_may = may; // every time round. may: the client is in the world and not loading a place
    if (g_asked) { if (!InterlockedExchange(&g_done, 0)) return; g_asked = false; if (g_pf == g_place) tell(); } if (!g_wanted || !may || !due::at(tick, g_next)) return; if (due::reached(tick, g_until)) { g_wanted = false; return; }
    g_next = tick + EVERY; g_pf = g_place; g_asked = later(read, w);
}
static void start(const char* file, void (*log)(const char*, ...)) { g_log = log; snprintf(g_file, sizeof g_file, "%s", file); DeleteFileA(g_file); } // what an earlier session wrote is not true any more
}
