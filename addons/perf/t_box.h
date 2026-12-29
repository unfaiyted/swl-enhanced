// box: where a box lies on the screen, worked out faster, with the same result to the last bit.
// The client turns the eight corners of a box one after the other, and after each it writes the box so far to memory and reads it back in other pieces, for which the processor has to wait. Here it stays in registers; the arithmetic is the same, step by step and in the same order.
// Smallest and largest are chosen as the client does, also for equal numbers and for those that are none: `new > old ? old : new` is what minps(old, new) does.
#pragma once
#include <float.h>
#include <xmmintrin.h>
namespace tweak { namespace box {
static patch::Call g_call[8]; static int g_calls;
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_box(float* b, const float* m) { // b: smallest, largest, middle, half the size; three numbers each. m: four rows
    __m128 r0 = _mm_load_ps(m), r1 = _mm_load_ps(m + 4), r2 = _mm_load_ps(m + 8), r3 = _mm_load_ps(m + 12); auto x = [&](int i) { return _mm_mul_ps(_mm_load1_ps(b + i), r0); }; auto y = [&](int i) { return _mm_mul_ps(_mm_load1_ps(b + i), r1); }; auto z = [&](int i) { return _mm_add_ps(_mm_mul_ps(_mm_load1_ps(b + i), r2), r3); };
    __m128 X[2] = {x(0), x(3)}, Y[2] = {y(1), y(4)}, Z[2] = {z(2), z(5)}, lo = _mm_set1_ps(FLT_MAX), hi = _mm_set1_ps(-FLT_MAX);
    for (int i = 0; i < 8; i++) { __m128 v = _mm_add_ps(_mm_add_ps(Z[i & 1], Y[i >> 1 & 1]), X[i >> 2]); v = _mm_div_ps(v, _mm_shuffle_ps(v, v, 0xFF)); lo = _mm_min_ps(lo, v); hi = _mm_max_ps(hi, v); }
    __m128 half = _mm_mul_ps(_mm_sub_ps(hi, lo), _mm_set1_ps(.5f)), mid = _mm_add_ps(half, lo); auto put = [&](int i, __m128 v) { _mm_storel_pi((__m64*)(b + i), v); _mm_store_ss(b + i + 2, _mm_movehl_ps(v, v)); }; put(0, lo); put(3, hi); put(6, mid); put(9, half);
}
__attribute__((naked)) static void ours() { __asm__(PATCH_IN "subl $16,%esp; movups %xmm7,(%esp); pushl 20(%esp); pushl %edx; call _swlpad_box; addl $8,%esp; movups (%esp),%xmm7; addl $16,%esp; " PATCH_OUT "ret $4"); } // box in edx, rows on the stack. The client's own leaves the last register alone, so its callers may count on that
extern "C" { void* swlpad_boxF; } __attribute__((naked)) static void ask(float*, const float*) { __asm__("movl 4(%esp),%edx; pushl 8(%esp); call *_swlpad_boxF; ret"); }
static bool proven(void* f, int rounds) { // both on made-up boxes, with zeros, huge numbers, infinite ones and none among them: every bit must be equal
    alignas(16) float m[16], a[2][12]; unsigned seed = 1; auto r = [&] { return (seed = seed * 1664525 + 1013904223) >> 7; }; auto number = [&]() -> float { unsigned k = r() % 64; if (k < 5) { static const float odd[] = {0.f, -0.f, FLT_MAX, __builtin_inff(), __builtin_nanf("")}; return odd[k]; } float v = (int)(r() % 200001 - 100000) / 1000.f; return k < 10 ? v * 1e-38f : k < 15 ? v * 1e30f : v; };
    for (int i = 0; i < rounds; i++) { bool tame = i % 2; for (auto& v : m) v = tame ? (int)(r() % 2001 - 1000) / 100.f : number(); for (int k = 0; k < 12; k++) a[0][k] = a[1][k] = tame ? (int)(r() % 2001 - 1000) / 10.f : number(); swlpad_boxF = f; ask(a[0], m); swlpad_box(a[1], m); if (memcmp(a[0], a[1], sizeof a[0])) return false; } return true;
}
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); U8* f = only(m, "55 8B EC 83 E4 F0 83 EC 44 F3 0F 10 42 08 0F 16 02 0F C6 C0 4E 0F 28 C8 F3 0F 10 42 14 0F 16 42 0C F3 0F 10 15 ?? ?? ?? ?? 0F C6 C0 4E 0F 29 44 24 24 0F 28 05 ?? ?? ?? ?? F3 0F 11 42 18 0F C6 C0 09 0F 13 42 1C");
        if (f && inside(f, 0xA45) && same(f + 0xA3B, "0F 13 00 5B 8B E5 5D C2 04 00")) { Text t[8]; int n = texts(m, t, 8); for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = t[i].at + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f) { if (g_calls < 8) g_call[g_calls] = {p, (void*)ours, f}; g_calls++; } found = g_calls > 0 && g_calls <= 8 && proven(f, 2000); } }
    snprintf(why, size, found ? "the client's own and ours agree on 2000 boxes" : NOT_FOUND); return found;
}
static bool set(bool on) { if (!on) { for (int i = 0; i < g_calls; i++) patch::undo(g_call[i]); return patch::quiet(); } for (int i = 0; i < g_calls; i++) if (!patch::lead(g_call[i])) { for (int k = 0; k < g_calls; k++) patch::undo(g_call[k]); return false; } return true; }
} }
