// Two settings behind the sliders that make the client draw parts of the world more than once: lamps with shadows, and mirrors in water. They have textures of their own, so they are changed by the client's own functions, on the render thread between two frames.
// Not saved by the client either, see t_looks.h.
#pragma once
#include "draw.h"
#include "t_frame.h"
namespace tweak { namespace scenes {
using patch::U8; static volatile LONG g_on[2]; static perf::Held<int> g_h[2];
namespace lamps { static int* g_n; static void* g_pool; static void (__thiscall *g_set)(void*, int, int); static int* at() { return g_n; } static void to(int n) { g_set(g_pool, n, 0); } }
namespace water { static char** g_o; static void (__cdecl *g_set)(int); static int* at() { return *g_o ? (int*)(*g_o + 0x60) : 0; } static void to(int n) { g_set(n); } }
template <int K> static void work() { int* p = K ? water::at() : lamps::at(); if (!p) return; int now = *p, want = perf::follow(g_h[K], now, K ? 1 : 5, false, g_on[K] != 0); if (want != now) { if (K) water::to(want); else lamps::to(want); } }
static bool findLamps() {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); U8 *p = only(m, "B8 0A 00 00 00 6A 00 50 B9 ?? ?? ?? ?? E8 ?? ?? ?? ?? 5F 8B E5 5D C3 B8 05 00 00 00 6A 00 50 B9 ?? ?? ?? ?? E8"), *q = only(m, "80 7D 0C 00 8B 45 08 75 0C 3B 05 ?? ?? ?? ?? 0F 84 ?? ?? 00 00 A3"), *f = p ? target(p + 13) : 0;
        if (f && q && q > f && q < f + 0x60 && target(p + 36) == f && same(f, "55 8B EC") && inside(*(void**)(q + 11)) && *(void**)(q + 11) == *(void**)(q + 22)) { lamps::g_n = *(int**)(q + 11); lamps::g_pool = *(void**)(p + 9); lamps::g_set = (void (__thiscall*)(void*, int, int))f; } } return lamps::g_n && frame::find();
}
static bool findWater() { // by the name of the setting: name -> what the options call for it -> the function that sets it
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); static const char name[] = "\0RenderSetting_WaterReflectionQuality"; auto nt = (IMAGE_NT_HEADERS*)((char*)m + ((IMAGE_DOS_HEADER*)m)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); char* hit = 0; int n = 0;
        for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) if (!(s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) && s[i].Characteristics & IMAGE_SCN_MEM_READ) { char *b = (char*)m + s[i].VirtualAddress, *e = b + std::min<DWORD>(s[i].Misc.VirtualSize, s[i].SizeOfRawData); for (char* p = b; p + sizeof name <= e && (p = (char*)memchr(p, 0, e - sizeof name - p + 1)); p++) if (!memcmp(p, name, sizeof name)) { hit = p + 1; n++; } }
        if (n == 1) { U8* a = (U8*)&hit; char sig[80]; snprintf(sig, sizeof sig, "B8 %02X %02X %02X %02X 8D B4 24 ?? ?? ?? ?? BB ?? ?? ?? ?? E8", a[0], a[1], a[2], a[3]); U8 *p = only(m, sig), *h = p ? *(U8**)(p + 13) : 0;
            if (h && inside(h, 0x60) && same(h, "55 8B EC 51 8B 45 08 56 57 E8") && same(h + 0x54, "56 E8")) { U8* f = target(h + 0x55); if (f && same(f + 0x45, "83 C4 10 8B 0D ?? ?? ?? ?? 8D 55 08 52 E8") && inside(*(void**)(f + 0x4A))) { water::g_o = *(char***)(f + 0x4A); water::g_set = (void (__cdecl*)(int))f; } } } } return water::g_o && frame::find();
}
template <int K> static bool can(char* why, int size) { bool ok = K ? findWater() : findLamps(); snprintf(why, size, ok ? "changes how it looks" : NOT_FOUND); return ok; }
template <int K> static void tick() { frame::post(1 + K, work<K>); }
template <int K> static bool set(bool on) {
    if (on) { if (!frame::hold()) return false; g_on[K] = 1; tick<K>(); return true; }
    g_on[K] = 0; frame::done(1 + K, 300); // one that is under way still has the old wish, and the client's function may take its time: so as often as it needs, until the player's own value is there
    for (int i = 0; i < 20 && (g_h[K].on || frame::g_due[1 + K]); i++) { tick<K>(); frame::done(1 + K, 250); }
    if (g_h[K].on) return false; InterlockedExchange(&frame::g_due[1 + K], 0); return frame::drop(); // still not: no frame comes, or it hangs. It is put back with the next one, and until then we stay where we are
}
} }
