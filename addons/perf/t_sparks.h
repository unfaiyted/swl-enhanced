// sparks: particle effects take about a quarter of the drawing thread, and about a third of that is waiting for the memory: every effect is a tree of small things, and each has to be there before the next one can be found.
// Here the processor is told beforehand which places the client will read next (sparks.h), for the next few effects at once. That changes nothing: the client does all its work itself, in its own order, with its own numbers. So nothing can be missing, late or different, and effects that warn of attacks are as they were.
// We stand at three calls, all on the drawing thread, to which the effects belong: before the models that moved, around the whole pass (for the clock) and before each effect. The parts of models and the textures have a lock each; we take them as the client does, in its order.
// One frame in 16 goes without, to compare: the log has both times.
#pragma once
#include <xmmintrin.h>
#include "sparks.h"
#include "t_texlod.h"
namespace tweak { namespace sparks {
static ::sparks::Places g_at; static void* g_lock; static patch::Call g_call[3]; // moved models, pass, effect
struct Memory { // as the client reads it
    typedef ::sparks::A A; static A word(A a) { return *(const volatile A*)a; } static int half(A a) { return *(const volatile unsigned short*)a; } static int byte(A a) { return *(const volatile unsigned char*)a; } static void ask(A a) { _mm_prefetch((const char*)a, _MM_HINT_T0); }
    static void lock() { EnterCriticalSection((CRITICAL_SECTION*)g_lock); } static void unlock() { LeaveCriticalSection((CRITICAL_SECTION*)g_lock); } static void lock(A m) { EnterCriticalSection((CRITICAL_SECTION*)(m + 0xAC)); } static void unlock(A m) { LeaveCriticalSection((CRITICAL_SECTION*)(m + 0xAC)); }
};
enum { WITHOUT = 16 }; static unsigned g_turn; static bool g_begun, g_with, g_inside; static int g_next; static LONGLONG g_from; // only the drawing thread
static volatile LONGLONG g_sum[2]; static volatile unsigned g_n[2]; static ::sparks::Count g_seen; // 0 without, 1 with, its own time included
static LONGLONG clock() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
extern "C" { __attribute__((used)) void *swlpad_sparksMoved, *swlpad_sparksPass, *swlpad_sparksEffect;
__attribute__((used, force_align_arg_pointer)) void swlpad_sparksOnMoved() { g_begun = true; g_with = ++g_turn % WITHOUT != 0; g_from = clock(); if (g_with) ::sparks::moved<Memory>(g_at); }
__attribute__((used, force_align_arg_pointer)) void swlpad_sparksOnEffect(::sparks::A row) { if (!g_inside || !g_with) return; int i = (int)(row - Memory::word(g_at.rows)) / 8; if (i >= g_next) g_next = ::sparks::effects<Memory>(g_at, i, g_seen); } }
__attribute__((force_align_arg_pointer)) static void __cdecl onPass(float time) { // the client's function comes back here, so we count as inside until then
    patch::In in; bool whole = g_begun; g_begun = false; g_next = 0; g_inside = whole; ((void(__cdecl*)(float))swlpad_sparksPass)(time); g_inside = false; if (whole) { g_sum[g_with] = g_sum[g_with] + (clock() - g_from); g_n[g_with] = g_n[g_with] + 1; }
}
__attribute__((naked)) static void onMoved() { __asm__(PATCH_IN PATCH_SAVE "cld; call _swlpad_sparksOnMoved; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_sparksMoved"); }
__attribute__((naked)) static void onEffect() { __asm__(PATCH_IN PATCH_SAVE "cld; pushl %esi; call _swlpad_sparksOnEffect; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_sparksEffect"); } // esi: the row of the effect
static bool find() {
    using namespace patch; static bool looked, found; if (looked) return found; looked = true; HMODULE m = client(); char why[96]; if (!texlod::can(why, sizeof why)) return false; // it has looked at the textures: 8 bytes in, how many there are, +4 their numbers; the manager's +0xAC, +0x44, and its places
    U8 *p = only(m, "E8 ?? ?? ?? ?? 0F 31 83 C4 04 2B 05 ?? ?? ?? ?? 68 ?? ?? ?? ?? 1B 15 ?? ?? ?? ?? 89 44 24 0C"), *q = only(m, "E8 ?? ?? ?? ?? 0F 31 2B 05 ?? ?? ?? ?? 8B 35 ?? ?? ?? ?? 1B 15"); if (!p || !q || p - q != 0x71) return false;
    U8* f[14] = {}; enum { PASS, MOVED, EFFECT, MODEL, SPRITES, SPRITE, LISTS, PARTICLE, FIGURE, BONES, BOX, UMBRA, INNER, PARTS }; f[PASS] = target(p); f[MOVED] = target(q); if (!f[PASS] || !f[MOVED]) return false;
    struct Way { int to, from, at; }; static const Way way[] = {{EFFECT, PASS, 0x1F9}, {MODEL, MOVED, 0x3F}, {SPRITES, EFFECT, 0x184}, {LISTS, EFFECT, 0x1A3}, {PARTICLE, EFFECT, 0x24B}, {SPRITE, SPRITES, 0x8D}, {FIGURE, PARTICLE, 0x577}, {BONES, FIGURE, 0x122}, {BOX, MODEL, 0x6A}, {UMBRA, BOX, 0x6D}, {INNER, UMBRA, 0x4B}}; // which function calls which
    for (auto& w : way) if (!(f[w.to] = target(f[w.from] + w.at))) return false; U8* s = only(m, "A1 ?? ?? ?? ?? 0F 28 C8 0F C6 C8 FF 0F 5E C1 50 0F 29 44 24 2C 8B 11 8B 52 08 8D 87 C8 07 00 00"); if (!s) return false; f[PARTS] = s - 0x20E; if (!inside(f[PARTS], 0x400)) return false;
    struct Look { int in, at; const char* is; }; static const Look look[] = { // the instructions that show where each thing lies
        {PASS, 0x33, "8B 0D ?? ?? ?? ?? 2B 0D ?? ?? ?? ??"}, {PASS, 0x55, "8B 0D"}, {PASS, 0x69, "8D 34 C1"}, {PASS, 0xC1, "2B 90 34 01 00 00"}, {PASS, 0x1EB, "F3 0F 10 46 04 8B 45 F8 51 F3 0F 11 04 24 E8"}, {MOVED, 0x4A, "8B 35 ?? ?? ?? ?? 8B 15 ?? ?? ?? ??"}, {MODEL, 0x4D, "80 B8 B0 01 00 00 00"}, {MODEL, 0x56, "8B 90 3C 01 00 00"}, {BOX, 0x6A, "8B 08"}, {UMBRA, 0x48, "8D 4E 10"}, {INNER, 0xB, "8B 43 08 8B 40 04"},
        {EFFECT, 0x114, "38 9E 60 02 00 00 74 1A 38 9E 61 02 00 00 75 12"}, {EFFECT, 0x13E, "8B 96 4C 02 00 00"}, {EFFECT, 0x1C1, "66 3B 48 49"}, {EFFECT, 0x1D0, "8B BE 9C 02 00 00"}, {EFFECT, 0x1F2, "80 7F 08 00 75 58 83 7F 04 00 74 52 FF 86 38 02 00 00"}, {SPRITES, 0x4D, "8B 93 4C 02 00 00 0F B7 42 19"}, {SPRITES, 0x70, "8B 83 78 02 00 00"}, {SPRITES, 0x98, "81 C7 20 02 00 00"},
        {LISTS, 0x56, "8B 96 4C 02 00 00"}, {LISTS, 0x66, "66 3B 42 21"}, {LISTS, 0x87, "69 DB 98 00 00 00 03 9E 80 02 00 00"}, {LISTS, 0xD41, "8B 43 44"}, {LISTS, 0xD55, "8B 43 40 8B 30 3B F0"}, {LISTS, 0xDF1, "8B 56 08 83 BA 94 00 00 00 03"}, {LISTS, 0x10C0, "8B 36"}, {SPRITE, 0x16B, "8B 4B 04 FF 81 30 02 00 00 83 BB CC 00 00 00 00"}, {SPRITE, 0xF9C, "8B 8B B0 01 00 00"}, {SPRITE, 0xFD0, "8B 83 B8 01 00 00 F3 0F 10 04 B8"},
        {PARTICLE, 6, "8B 87 80 00 00 00"}, {PARTICLE, 0x18, "8B 87 84 00 00 00"}, {PARTICLE, 0x2A9, "8B 87 88 00 00 00 83 78 04 00"}, {PARTICLE, 0x2ED, "8B 87 8C 00 00 00 83 78 04 00"}, {PARTICLE, 0x32E, "8B 87 90 00 00 00 83 78 04 00"}, {FIGURE, 0x51, "8B 86 94 02 00 00"}, {FIGURE, 0x11A, "8D 86 A8 02 00 00"}, {BONES, 0x16B, "8B 71 04 8B 41 08"},
        {PARTS, 0xE5, "8B 86 58 02 00 00"}, {PARTS, 0xF9, "8B 96 54 02 00 00 8D 3C 9A"}, {PARTS, 0x11C, "8B 3F 8B 47 2C F3 0F 10 88 AC 07 00 00"}, {PARTS, 0x13F, "05 A4 07 00 00"}, {PARTS, 0x36B, "68 ?? ?? ?? ?? FF 15"}};
    for (auto& l : look) if (!same(f[l.in] + l.at, l.is)) return false;
    auto at = [&](int i, int o) { return *(U8**)(f[i] + o); }; U8 *rows = at(PASS, 0x3B), *end = at(PASS, 0x35), *moved = at(MOVED, 0x4C), *count = at(MOVED, 0x52), *man = *(U8**)(s + 1), *lock = at(PARTS, 0x36C); if (at(PASS, 0x57) != rows || !inside(rows) || end != rows + 4 || !inside(end) || !inside(moved) || count != moved + 4 || !inside(count) || !inside(man) || !inside(lock, sizeof(CRITICAL_SECTION))) return false;
    typedef ::sparks::A A; g_at = {(A)rows, (A)end, (A)moved, (A)count, (A)man}; g_lock = lock; g_call[0] = {q, (void*)onMoved, f[MOVED]}; g_call[1] = {p, (void*)onPass, f[PASS]}; g_call[2] = {f[PASS] + 0x1F9, (void*)onEffect, f[EFFECT]}; swlpad_sparksMoved = f[MOVED]; swlpad_sparksPass = f[PASS]; swlpad_sparksEffect = f[EFFECT]; return found = true;
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok; }
static bool set(bool on) { bool ok = true; if (on) { g_sum[0] = g_sum[1] = 0; g_n[0] = g_n[1] = 0; g_seen = {}; for (auto& c : g_call) ok = patch::lead(c) && ok; if (ok) return true; } for (auto& c : g_call) ok = patch::undo(c) && ok; ok = patch::quiet() && ok; return ok && !on; }
static int tell(char* o, int size) { // since the last time
    static LONGLONG s[2]; static unsigned n[2]; static ::sparks::Count c; double ms[2]; LARGE_INTEGER f; QueryPerformanceFrequency(&f); unsigned with = g_n[1] - n[1]; if (g_n[1] < n[1] || g_n[0] < n[0]) { s[0] = s[1] = 0; n[0] = n[1] = 0; c = {}; with = g_n[1]; } // switched on anew
    for (int i = 0; i < 2; i++) { LONGLONG v = g_sum[i]; unsigned k = g_n[i]; ms[i] = k != n[i] ? (v - s[i]) * 1e3 / f.QuadPart / (k - n[i]) : 0; s[i] = v; n[i] = k; } ::sparks::Count d = g_seen; unsigned by = with ? with : 1; int r = snprintf(o, size, "the effects of a frame %.3f ms without the hint, %.3f ms with it; %u effects, %u particles, %u models, %u parts", ms[0], ms[1], (d.effects - c.effects) / by, (d.particles - c.particles) / by, (d.models - c.models) / by, (d.parts - c.parts) / by); c = d; return r;
}
} }
