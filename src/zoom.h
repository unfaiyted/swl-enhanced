// Lets the camera go further away than the game allows. The client reads its limit, Camera_MaxZoom, from a table in memory; we find the place by that name,
// raise the number, and put it back when the core stops. Only on this computer, and no file is changed. See docs/findings.md.
#pragma once
#include <windows.h>
#include <string.h>
namespace zoom {
static const char NAME[] = "Camera_MaxZoom"; enum { CAM_ZOOM = -8, MAP = 0x58, KEY = 0x10, VALUE = 0x38, NIL = 0x41 }; // CAM_ZOOM: the camera's distance, relative to its limit
static void (*g_log)(const char*, ...); static char** g_table; static volatile float* g_max; // the client's pointer to its table, and the limit in the camera itself
static volatile double* g_entry; static double g_orig, g_set;
static bool readable(const void* p, size_t n) { return p && !IsBadReadPtr(p, n); }
static unsigned hash(const char* s) { unsigned h = 0; for (; *s; s++) { h = (h << 4) + (unsigned char)*s; unsigned g = h & 0xF0000000; if (g) h ^= g >> 24; h &= ~g; } return h; } // as the client does it

// The code that fills the camera: call table(); mov esi,[eax]; mov edx,NAME; ... movss [limit],xmm0
static bool find(HMODULE m) {
    g_table = 0; g_max = 0; char* b = (char*)m; auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); int n = nt->FileHeader.NumberOfSections; char* end = b + nt->OptionalHeader.SizeOfImage;
    auto len = [&](int i) { return (size_t)(s[i].Misc.VirtualSize < s[i].SizeOfRawData ? s[i].Misc.VirtualSize : s[i].SizeOfRawData); }; auto inside = [&](char* p) { return p >= b && p + 8 <= end; };
    char* name = 0; for (int i = 0; i < n && !name; i++) if (!(s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) && s[i].Characteristics & IMAGE_SCN_MEM_READ) { char* p = b + s[i].VirtualAddress; for (size_t k = 1; k + sizeof NAME <= len(i); k++) if (p[k] == 'C' && !p[k - 1] && !memcmp(p + k, NAME, sizeof NAME)) { name = p + k; break; } }
    if (!name) return false;
    for (int i = 0; i < n; i++) if (s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) { unsigned char* p = (unsigned char*)b + s[i].VirtualAddress; size_t l = len(i);
        for (size_t k = 8; k + 0x80 < l; k++) if (p[k] == 0xBA && *(char**)(p + k + 1) == name && p[k - 7] == 0xE8 && p[k - 2] == 0x8B && p[k - 1] == 0x30) {
            unsigned char* f = p + k - 2 + *(int*)(p + k - 6); if (!inside((char*)f) || f[6] != 0xA1) continue; // push ebp; mov ebp,esp; and esp,-8; mov eax,[table]
            for (int j = 5; j < 0x60; j++) if (!memcmp(p + k + j, "\xF3\x0F\x11\x05", 4)) { char *t = *(char**)(f + 7), *c = *(char**)(p + k + j + 4); if (inside(t) && inside(c)) { g_table = (char**)t; g_max = (float*)c; return true; } } } }
    return false;
}
static double* entry(const char* name = NAME) { // a red-black tree, as std::map keeps it; empty until the client has loaded it
    if (!readable(g_table, 4)) return 0; char* t = *g_table; if (!readable(t, MAP + 8)) return 0; char* head = *(char**)(t + MAP + 4); if (!readable(head, NIL + 1)) return 0;
    unsigned h = hash(name); char* n = *(char**)(head + 4); for (int i = 0; i < 64 && readable(n, NIL + 1) && !n[NIL]; i++) { unsigned k = *(unsigned*)(n + KEY); if (k == h) return (double*)(n + VALUE); n = *(char**)(n + (k < h ? 8 : 0)); } return 0;
}
static void put(double v) { // the camera has its own copy; one that differs is a scene that forces a view, so leave it alone
    float was = (float)*g_entry, *z = (float*)((char*)g_max + CAM_ZOOM); *g_entry = v; if (*g_max == was || *g_max == (float)g_orig) { *g_max = (float)v; if (*z > (float)v) *z = (float)v; }
}
static void update(int percent) { // about once a second
    if (!g_max) return; double* e = entry(); if (!e) return; double v = *e; if (!(v > .1 && v < 1000)) return; if (percent < 100) percent = 100; if (percent > 400) percent = 400;
    if (e != g_entry || v != g_set) { g_entry = e; g_orig = v; } // first time, or the client loaded it again
    double want = g_orig * percent / 100; if (want == v && *g_max == (float)v) { g_set = v; return; } bool news = want != v; put(want); g_set = want; static int lines; if (news && lines++ < 20) g_log("zoom: limit %.1f instead of %.1f", want, g_orig);
}
// The distance the player asked for; the client moves the camera there by itself, and a turn of the wheel does nothing but change this number. So we change it directly, which works
// wherever the pointer is. by: 1 is one step further away, about a seventh of the way at a middle distance. False: not possible now (a scene forces the view, or no camera), use the wheel.
static bool nudge(float by) {
    if (!g_max || !g_entry || entry() != g_entry) return false; float top = *g_max, *z = (float*)((char*)g_max + CAM_ZOOM), was = *z; if (top != (float)*g_entry || !(was >= 0 && was <= top + .01f)) return false;
    double* e = entry("Camera_MinZoom"); float low = e && *e >= 0 && *e < top ? (float)*e : 1, v = was + by * (.4f + was * .12f); *z = v < low ? low : v > top ? top : v; return true;
}
static float distance() { return g_max ? *(volatile float*)((char*)g_max + CAM_ZOOM) : -1; }
static float seen() { return g_max ? *(volatile float*)((char*)g_max + CAM_ZOOM + 4) : -1; } // where the camera is on its way there
static void start(void (*log)(const char*, ...)) { g_log = log; if (!find(GetModuleHandleA(0))) log("zoom: the camera's limit was not found, so it stays as it is"); }
static void stop() { if (g_entry && g_set != g_orig && entry() == g_entry && *g_entry == g_set) put(g_orig); g_entry = 0; }
}
