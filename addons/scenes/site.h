// The places in the client for the addon "scenes", and what is read there. Addresses and findings: docs/cutscenes.md
// All of it runs on the client's own main thread, in its round, but for the orders of files, which any thread may make: those take g_cs.
#pragma once
#include "patch.h"
#include "rules.h"
namespace site {
using patch::U8; using scenes::U; using scenes::File;
template <class T> static T& at(void* p, int o) { return *(T*)((char*)p + o); }
static CRITICAL_SECTION g_cs; static LONGLONG g_freq; static DWORD g_main; static volatile LONG g_deep; // g_deep: in a hook that may take long
static double now() { LARGE_INTEGER q; QueryPerformanceCounter(&q); return q.QuadPart * 1000.0 / g_freq; }
struct Deep { Deep() { InterlockedIncrement(&g_deep); } ~Deep() { InterlockedDecrement(&g_deep); } }; struct Lock { Lock() { EnterCriticalSection(&g_cs); } ~Lock() { LeaveCriticalSection(&g_cs); } };
// ---- places ----
static char* g_cine; static void*** g_self; static U8* g_done; static patch::Call g_tick, g_order, g_dones[5]; static void **g_update, *g_updateWas;
// ---- your own character ----
struct Me { bool fight, group; };
static bool me(Me* m) {
    void** o = *g_self; if (!o) return false; char* w = ((char*(__thiscall*)(void*))(*(void***)o)[4])(o); if (!w || at<U>(w, 4) != 0xC350) return false; char* f = at<char*>(w, 0x314); int s = f ? at<int>(f, 0x24) : 0; m->fight = s == 2 || s == 3; char* g = at<char*>(w, 0x2DC); m->group = !g || at<U>(g, 0x34) || at<U>(g, 0x38) || at<U>(g, 0x3C) || at<U>(g, 0x40); return true;
}
static bool runs() { return at<bool>(g_cine, 0x40); } static U handle() { return at<U>(g_cine, 0x44); }
// ---- orders of files ----
static scenes::Orders g_orders; static volatile LONG g_files;
static int __stdcall ourOrder(void* a, char* key, void* c, void* d, void* e, void* f, void* g, void* h, void* i, void* j, void* k) {
    Deep in; File x = {at<U>(key, 0x14), at<U>(key, 0x10)}; int r = ((int(__stdcall*)(void*, void*, void*, void*, void*, void*, void*, void*, void*, void*, void*))g_order.was)(a, key, c, d, e, f, g, h, i, j, k); if (r == 1 && g_files) { Lock l; g_orders.ask(x, now()); } return r; }
static bool __stdcall ourDone(char* q) { Deep in; File x = {at<U>(q, 0x2C), at<U>(q, 0x28)}; char* o = at<char*>(q, 0x14); int s = o ? at<int>(o, 0x68) : 0; bool r = ((bool(__stdcall*)(char*))g_done)(q); if (r && g_files) { Lock l; g_orders.come(x, now(), s == 6 || s == 7); } return r; }
// ---- the scene itself ----
static std::vector<File> files(char* r, int set) { // one of its lists: a tree as the client's compiler makes it
    std::vector<File> v; char* head = at<char*>(r, set + 4); U n = at<U>(r, set + 8); if (!head || n > 4096) return v; char* stack[64]; int k = 0; char* x = at<char*>(head, 4); while ((x && !at<char>(x, 0x25)) || k) { while (x && !at<char>(x, 0x25)) { if (k == 64) return v; stack[k++] = x; x = at<char*>(x, 0); } if (!k) break; x = stack[--k]; v.push_back({at<U>(x, 0x20), at<U>(x, 0x1C)}); if (v.size() > n) break; x = at<char*>(x, 8); } return v; }
enum { NEED = 0xFC, HAVE = 0x10C };
struct Now { U handle, number; bool held, ended; double heldFrom, went; float waited; bool ranOut; scenes::Missing missing; U have; }; static Now g_now; // of the scene that runs. Main thread only
static scenes::Wait g_wait; static bool g_record, g_longer; static volatile bool g_may; static float g_more = 6;
static void before(char* r, double t) { U h = at<U>(r, 0x6C); bool held = at<bool>(r, 0x145); if (g_now.handle != h) { g_now = Now(); g_now.handle = h; g_now.number = at<U>(r, 0x170); }
    if (held && !g_now.held) g_now.heldFrom = t; g_now.held = held; if (!g_longer) return; if (held) { g_wait.held(h, t); float m = g_wait.more(h, g_may, g_more); if (m > 0) at<float>(r, 0x14C) += m; } else if (g_wait.hold(h, at<int>(r, 0x148), g_may, t)) at<int>(r, 0x148) = 2; }
static void after(char* r, double t) { if (!g_record) return; U have = at<U>(r, HAVE + 8);
    if (g_now.held && !at<bool>(r, 0x145)) { g_now.held = false; g_now.waited += (float)((t - g_now.heldFrom) / 1000); U n = g_now.missing.v.size(); g_now.missing.begin(files(r, NEED), files(r, HAVE)); if (g_now.missing.v.size() > n) g_now.ranOut = true; if (!g_now.ended) { g_now.ended = true; g_now.went = t; } g_now.have = have; }
    else if (!g_now.missing.v.empty() && have != g_now.have) { g_now.have = have; g_now.missing.look(files(r, HAVE), (float)((t - g_now.went) / 1000)); } }
static void __fastcall ourUpdate(char* r, void*, float step) {
    Deep in; bool mine = GetCurrentThreadId() == g_main && runs() && at<U>(r, 0x6C) == handle(); U h = at<U>(r, 0x6C); if (mine) before(r, now()); ((void(__thiscall*)(char*, float))g_updateWas)(r, step); if (mine && runs() && handle() == h) after(r, now()); }
// ---- once in each round of the client ----
static void (*g_round)(); extern "C" { void* swlpad_scenesWas; } extern "C" __attribute__((force_align_arg_pointer)) void swlpad_scenesRound() { Deep in; g_main = GetCurrentThreadId(); g_round(); }
__attribute__((naked)) static void ourTick() { __asm__(PATCH_IN PATCH_SAVE "cld; call _swlpad_scenesRound; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_scenesWas"); }
// ---- finding it all. One thing not as expected: nothing is touched ----
static bool find(HMODULE m) {
    using namespace patch; U8* p = only(m, "3B F3 74 05 E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 38 58 0C 74 06 FF 15"); if (!p || !target(p + 9)) return false; g_tick = {p + 9, (void*)ourTick, target(p + 9)}; swlpad_scenesWas = g_tick.was;
    p = only(m, "6A 00 56 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 8B 4C 24 3C 5E 33 CC 33 C0"); U8* q = only(m, "39 1D ?? ?? ?? ?? 0F 85 ?? ?? ?? ?? F6 05 ?? ?? ?? ?? 01 75 19"); if (!p || !q) return false; g_cine = *(char**)(p + 4); if (!inside(g_cine, 0x50) || !same(q + 46, "80 3D") || *(char**)(q + 48) != g_cine + 0x40 || !only(m, "83 7B 44 FF 0F 84 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 8B 01 8B 50 28 FF D2 81 38 50 C3 00 00 75 1D")) return false; // "a scene runs", as the client asks it in another place, and the scene's handle
    p = only(m, "8B 0D ?? ?? ?? ?? 8B 11 8B 42 10 FF D0 85 C0 0F 84 ?? ?? ?? ?? 80 7D 08 00 8B 80 AC 02 00 00"); if (!p || !inside(g_self = *(void****)(p + 2))) return false;
    if (!only(m, "8B 40 24 83 F8 02 74 0D 83 F8 03 74 08 33 C0") || !only(m, "8B 80 DC 02 00 00 85 C0 74 25 83 78 34 00 75 14 83 78 38 00 75 0E") || !only(m, "8B 80 DC 02 00 00 83 78 3C 00 75 14 83 78 40 00 75 0E")) return false; // a fight, a raid, a group, as the interface asks for them
    g_update = vtable(m, ".?AVRunningEffectPackage@@"); if (!g_update) return false; g_updateWas = *++g_update; U8 *u = (U8*)g_updateWas, *a = only(m, "80 BB 45 01 00 00 00 0F 84 ?? ?? ?? ?? F3 0F 10 83 4C 01 00 00 0F 57 D2"), *b = only(m, "C6 83 45 01 00 00 00 8B 83 48 01 00 00 85 C0 74 20 48 89 83 48 01 00 00"), *c = only(m, "8B 83 3C 01 00 00 2B 83 14 01 00 00 03 83 20 01 00 00 03 83 04 01 00 00"), *d = only(m, "8D 8B 0C 01 00 00 E8 ?? ?? ?? ?? 8B 00 3B 83 10 01 00 00 0F 85 ?? ?? ?? ?? 8B 4E 1C 8B 56 20 68");
    if (!code(u, 0xA00) || !same(u, "55 8B EC 83 E4 F8 81 EC 2C 01 00 00")) return false; for (U8* w : {a, b, c, d}) if (!w || w < u || w > u + 0xA00) return false; // the wait, the frames after it, and the two lists
    p = only(m, "51 8D 54 24 1C 52 8B 55 24 8D 44 24 1C 50 8B 45 20 8D 4C 24 18 51 52 50 8D 4D 1C 51 8D 55 18 52 8D 45 14 50 53 56 E8"); if (!p || !target(p + 38) || !same(p + 0x2F4, "8B 4B 10 8B 53 14")) return false; g_order = {p + 38, (void*)ourOrder, target(p + 38)};
    g_done = only(m, "55 8B EC 83 E4 F8 81 EC 1C 02 00 00 53 56 8B 75 08 8B 46 14 8B 40 68 33 DB 57"); if (!g_done || !only(m, "8B 4E 28 8B 56 2C 8D 44 24 44 50 89 4C 24 48")) return false; Text t[8]; int n = texts(m, t, 8), k = 0; for (int i = 0; i < n; i++) for (U8 *x = t[i].at, *e = x + t[i].len - 5; x < e && (x = (U8*)memchr(x, 0xE8, e - x)); x++) if (x + 5 + *(int*)(x + 1) == g_done) { if (k == 5) return false; g_dones[k++] = {x, (void*)ourDone, g_done}; } return k == 5;
}
static bool slot(void** at, void* to) { DWORD o; if (!VirtualProtect(at, 4, PAGE_READWRITE, &o)) return false; InterlockedExchangePointer(at, to); VirtualProtect(at, 4, o, &o); return true; }
static bool g_on;
static bool stop() { // false: our code must stay in memory
    if (!g_on) return true; bool ok = true; if (*g_update == (void*)ourUpdate) ok &= slot(g_update, g_updateWas); patch::undo(g_order); for (auto& c : g_dones) patch::undo(c); patch::undo(g_tick); if (!patch::quiet(g_deep) || !patch::quiet() || !ok) return false; g_on = false; DeleteCriticalSection(&g_cs); return true; }
static bool start(HMODULE m, void (*round)()) {
    LARGE_INTEGER q; QueryPerformanceFrequency(&q); g_freq = q.QuadPart; if (!find(m)) return false; InitializeCriticalSection(&g_cs); g_orders.clear(); g_round = round; g_on = true;
    bool ok = slot(g_update, (void*)ourUpdate); if (g_record) { ok = ok && patch::lead(g_order); for (auto& c : g_dones) ok = ok && patch::lead(c); } return ok && patch::lead(g_tick); }
}
