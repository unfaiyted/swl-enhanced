// passes: how long each part of a frame takes on the drawing thread, and how much is worked out that nobody sees. Changes nothing, only for looking.
// The client has statistics with such names, but most of these it never fills in. So we take the time ourselves: the drawing thread does the parts one after the other, and the call that begins each of them goes through us. What passes until the next one belongs to it. No part is wrapped, so nothing is left behind if we go in the middle of one.
// The effects are counted between two frames on the drawing thread, to which their list belongs; the lamps by t_shade.h.
#pragma once
#include <intrin.h>
#include "t_frame.h"
#include "t_shade.h"
namespace tweak { namespace passes {
enum { SITES = 16, PARTS = 13, JOB = 4 }; static const char* const g_say[PARTS] = {"step", "fx", "begin", "water", "see", "collect", "lampmaps", "sunmaps", "light", "colour", "post", "flash", "rest"}; // short: a line of the log has room for 300 characters
struct Site { int part; const char* sig; }; static const Site g_at[SITES] = { // the call is the first thing of each. One goes by way of the table of imports (FF 15): the short lock after the effects; there only the address it reads is changed. The 00 in the third: a test maps the client anywhere, and an address in 0xC615EC can then look like a call
    {0, "E8 ?? ?? ?? ?? F6 05 ?? ?? ?? ?? 02 74 71 F3 0F 10 44 24 14"}, {1, "E8 ?? ?? ?? ?? 0F 31 83 C4 04 2B 05 ?? ?? ?? ?? 68 ?? ?? ?? ?? 1B 15 ?? ?? ?? ?? 89 44 24 2C"}, {0, "E8 ?? ?? ?? 00 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 74 3B"}, {2, "E8 ?? ?? ?? ?? 80 3D ?? ?? ?? ?? 00 F3 0F 10 05"},
    {4, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 75 20"}, {5, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 75 20 50 6A 08 6A 70 E8 ?? ?? ?? ?? 83 C4 0C 85 C0 74 08 50 E8 ?? ?? ?? ?? EB 02 33 C0 A3 ?? ?? ?? ?? 83 78 60 02"}, {6, "E8 ?? ?? ?? ?? 80 3D ?? ?? ?? ?? 00 74 0A E8"}, {7, "E8 ?? ?? ?? ?? E9 19 01 00 00 E8 ?? ?? ?? ?? 84 C0"}, {7, "E8 ?? ?? ?? ?? 84 C0 74 0F E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E9 01 01 00 00"},
    {8, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 8B 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? 6A 00"}, {9, "E8 ?? ?? ?? ?? 8B 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? 6A 0B"}, {10, "E8 ?? ?? ?? ?? 39 74 24 0C 74 24 0F 28 05"}, {11, "E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 83 E1 0C 80 F9 0C"}, {12, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 3D ?? ?? ?? ?? 00"}, {3, "E8 ?? ?? ?? ?? EB 06 88 1D ?? ?? ?? ?? A1"}, {0, "FF 15 ?? ?? ?? ?? D9 05 ?? ?? ?? ?? 68 ?? ?? ?? ?? D8 44 24 18"}};
enum { LOCK = SITES - 1 }; static patch::Call g_call[SITES]; static volatile LONG64 g_time[PARTS]; static unsigned long long g_since; static int g_part = -1; static unsigned long long g_tsc; static LONGLONG g_qpc; static LONG g_from;
extern "C" { __attribute__((used)) void* swlpad_passWas[SITES];
__attribute__((used, force_align_arg_pointer)) void swlpad_pass(int site) { unsigned long long t = __rdtsc(); if (g_part >= 0 && t > g_since) InterlockedExchangeAdd64(&g_time[g_part], (LONG64)(t - g_since)); g_since = t; g_part = g_at[site].part; } } // only ever on the drawing thread
#define SWLPAD_PASS(X) X(0) X(1) X(2) X(3) X(4) X(5) X(6) X(7) X(8) X(9) X(10) X(11) X(12) X(13) X(14) X(15)
#define X(n) __attribute__((naked)) static void on##n() { __asm__(PATCH_IN PATCH_SAVE "pushl $" #n "; call _swlpad_pass; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_passWas+4*" #n); }
SWLPAD_PASS(X)
#undef X
#define X(n) (void*)on##n,
static void* const g_to[SITES] = {SWLPAD_PASS(X)};
#undef X
static void* g_via; static void** g_import; // the lock: what its call reads now, and what it read before
static bool lock(bool on) { void *a = &g_via, *b = g_import, **at = (void**)(g_call[LOCK].at + 2); DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; bool ok = InterlockedCompareExchangePointer(at, on ? a : b, on ? b : a) == (on ? b : a); VirtualProtect(at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 4); return ok; }
struct Row { char* effect; float waited; }; static Row *volatile *g_rows, *volatile *g_end; static const volatile unsigned* g_frame;
static volatile unsigned g_looks, g_all, g_unseen, g_worked, g_meshes, g_unseenMeshes; // effects: there, not drawn lately, of these worked out all the same; and the models in them, as the client counted them when it last worked the effect out
static void count() { // on the drawing thread, between two frames
    Row *a = *g_rows, *e = *g_end; unsigned now = *g_frame, all = 0, unseen = 0, worked = 0, meshes = 0, lost = 0; if (a && e > a && e - a < 100000) for (; a < e; a++) { if (!a->effect) continue; unsigned m = *(unsigned*)(a->effect + 0x238); if (m > 10000) m = 0; all++; bool idle = a->waited > 0, seen = now - *(unsigned*)(a->effect + 0x134) <= 2; if (!idle) meshes += m; if (!seen) { unseen++; if (!idle) { worked++; lost += m; } } } // waited: 0 if it was its turn in this frame
    g_all = g_all + all; g_unseen = g_unseen + unseen; g_worked = g_worked + worked; g_meshes = g_meshes + meshes; g_unseenMeshes = g_unseenMeshes + lost; g_looks = g_looks + 1;
}
static bool find() {
    using namespace patch; static bool looked, found; if (looked) return found; looked = true; HMODULE m = client();
    U8* q = only(m, "56 57 68 ?? ?? ?? ?? B9 ?? ?? ?? ?? 8D B5 90 FE FF FF E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 2B 0D ?? ?? ?? ?? 33 C0 C1 F9 03"); if (!q || !same(q + 0x9C, "8B 15 ?? ?? ?? ?? 8B 45 F8 2B 90 34 01 00 00 83 FA 01")) return false; // where the client decides which effects have their turn
    g_end = *(Row* volatile**)(q + 25); g_rows = *(Row* volatile**)(q + 31); g_frame = *(const volatile unsigned**)(q + 0x9E); if (!inside((void*)g_end) || !inside((void*)g_rows) || !inside((void*)g_frame)) return false;
    for (int i = 0; i < SITES; i++) { U8 *p = only(m, g_at[i].sig), *f = !p ? 0 : i != LOCK ? target(p) : inside(*(void**)(p + 2)) ? p : 0; if (i == LOCK && f) { g_import = *(void***)(p + 2); g_via = g_to[i]; f = (U8*)*g_import; } if (!f) return false; g_call[i] = {p, g_to[i], f}; swlpad_passWas[i] = f; } return found = frame::find() && shades::find();
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, ok ? "only to look, costs a little" : NOT_FOUND); return ok; }
static LONGLONG clock() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static void fresh() { for (auto& t : g_time) InterlockedExchange64(&t, 0); g_looks = g_all = g_unseen = g_worked = g_meshes = g_unseenMeshes = 0; g_from = frame::g_count; g_tsc = __rdtsc(); g_qpc = clock(); }
static void tick() { frame::post(JOB, count); }
static bool g_locked; static shades::Sum g_then;
static bool set(bool on) {
    if (!on) { bool ok = !g_locked || lock(false); g_locked = false; for (int i = 0; i < LOCK; i++) patch::undo(g_call[i]); ok = shades::set<shades::LOOK_ON>(false) && ok; frame::done(JOB, 200); InterlockedExchange(&frame::g_due[JOB], 0); ok = frame::drop() && ok; return patch::quiet() && ok; }
    if (!frame::hold()) return false; if (!shades::set<shades::LOOK_ON>(true)) { frame::drop(); return false; } g_part = -1; shades::since(g_then); fresh(); bool ok = true; for (int i = 0; i < LOCK; i++) ok = patch::lead(g_call[i]) && ok; g_locked = lock(true); ok = g_locked && ok; if (!ok) set(false); return ok;
}
static int tell(char* o, int size) { // since the last time, milliseconds a frame
    LARGE_INTEGER f; QueryPerformanceFrequency(&f); LONG frames = frame::g_count - g_from; if (frames < 1) return snprintf(o, size, "no frame yet"); double ms = (clock() - g_qpc) * 1000. / f.QuadPart, per = ms / (double)(__rdtsc() - g_tsc) / frames; int n = 0; auto add = [&](const char* w, auto... v) { if (n < size) n += snprintf(o + n, size - n, w, v...); };
    for (int k = 0; k < PARTS; k++) add("%s %.2f ", g_say[k], InterlockedExchange64(&g_time[k], 0) * per); unsigned l = g_looks ? g_looks : 1; add("| effects %u, unseen %u, worked %u | models %u, unseen %u", g_all / l, g_unseen / l, g_worked / l, g_meshes / l, g_unseenMeshes / l);
    using namespace shades; Sum d = since(g_then); unsigned a = d.n[LAMPS], w = d.n[DRAWN]; add(" | lamps %.1f -%u%% | figures %.0f -%u%%", (double)a / frames, a ? (unsigned)(d.n[SPARED] * 100. / a) : 0, (double)w / frames, w ? (unsigned)(d.n[LEFT] * 100. / w) : 0); fresh(); return n;
}
} }
