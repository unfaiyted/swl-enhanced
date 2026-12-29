// math: a few sums of the client worked out faster, with the same result to the last bit (docs/client/math.md):
//  - the remainder of a division: how far a particle's model is in its looping movement. The client asks its C library, which spends 20 times as long on saving and sorting as on the sum. The sum itself stands right behind, so the two calls of the particles go there.
//  - the last step of a skeleton: each bone put behind its parent. The client keeps the box around all bones in memory, writes it in small pieces and reads it back in others, for which the processor waits. Here it stays in registers.
//  - the turn of a bone at a time: the search without jumps, and the two keys unpacked four numbers at a time. Only the turns; the places are the client's own.
//  - four rows times four rows: two rows at a time, where processor and system know AVX.
//  - a turn out of a matrix: its axes have length 1, so the cube root the client takes with "pow" is that of a number close to 1. A short series gives it.
// Only on the thread that draws, and only for calls of the client's drawing part: the main thread, which moves and aims with such numbers, always gets the client's own. So does whatever is not plain: numbers that are none, endless ones, a length of zero, keys far apart, bones before their parent, matrices that also stretch.
// Before the first use both are asked for made-up numbers, and all bits must be equal, or this switch stays off.
#pragma once
#include <float.h>
#include <math.h>
#include <cpuid.h>
#include <immintrin.h>
namespace tweak { namespace quick {
using patch::U8; enum { MOST = 200, ROWS = 148, SCALE_AT = 0xCC, OTHER = -0x7FFFFFFF - 1 }; static patch::Call g_call[MOST]; static int g_calls; static bool g_avx;
extern "C" { volatile LONG swlpad_mathIn; void *swlpad_modWas, *swlpad_modLoop, *swlpad_quatWas, *swlpad_poseWas, *swlpad_turnWas, *swlpad_mulWas; unsigned swlpad_mathSeen[5]; } static const float *g_scale, *g_radius; // of the client: what one step of a key is worth, and what the size of a box is multiplied by
#define SH(v, k) _mm_shuffle_ps(v, v, k)
static double root(float d) { // d to the power of (float)(1/3.), for d close to 1: 2 * artanh of (d-1)/(d+1) is its logarithm
    double s = (d - 1.0) / (d + 1.0), t = s * s, z = 0.3333333432674408 * 2 * s * (1 + t * (1 / 3. + t * (1 / 5. + t * (1 / 7. + t / 9)))); return 1 + z * (1 + z * (1 / 2. + z * (1 / 6. + z * (1 / 24. + z * (1 / 120. + z / 720))))); }
// q, at: the parent. p: place, r: turn of the child. In the client's order of additions
static inline __attribute__((always_inline)) void join(__m128 q, __m128 at, __m128 p, __m128 r, __m128& oq, __m128& op) {
    const __m128 A = _mm_castsi128_ps(_mm_set_epi32(0x80000000, 0, 0, 0x80000000)), B = _mm_castsi128_ps(_mm_set_epi32(0x80000000, 0x80000000, 0, 0)), C = _mm_castsi128_ps(_mm_set_epi32(0x80000000, 0, 0x80000000, 0));
    __m128 q1 = SH(q, 0xD2), q2 = SH(q, 0xC9), c = _mm_sub_ps(_mm_mul_ps(SH(p, 0xD2), q2), _mm_mul_ps(SH(p, 0xC9), q1)); c = _mm_add_ps(c, c);
    __m128 z = _mm_add_ps(_mm_mul_ps(_mm_xor_ps(SH(q, 0xAA), A), SH(r, 0xB1)), _mm_mul_ps(_mm_xor_ps(SH(q, 0x55), B), SH(r, 0x4E))), w = _mm_add_ps(_mm_mul_ps(_mm_xor_ps(SH(q, 0), C), SH(r, 0x1B)), _mm_mul_ps(SH(q, 0xFF), r));
    __m128 g = _mm_add_ps(_mm_mul_ps(SH(q, 0xFF), c), p); g = _mm_add_ps(g, _mm_mul_ps(SH(c, 0xD2), q2)); g = _mm_sub_ps(g, _mm_mul_ps(SH(c, 0xC9), q1)); oq = _mm_add_ps(z, w); op = _mm_add_ps(g, at); }
extern "C" {
__attribute__((used, force_align_arg_pointer)) bool swlpad_quat(const float* m, float* q) { // false: the client's own shall do it
    float e = m[0] * m[5] * m[10] - m[6] * m[0] * m[9] + m[1] * m[6] * m[8] - m[4] * m[1] * m[10] + m[2] * m[4] * m[9] - m[2] * m[5] * m[8]; if (!(e > .99f && e < 1.01f)) return false; swlpad_mathSeen[4]++;
    float r = (float)root(e), a = m[0], d = m[5], h = m[10], u = a + r, n = r - a; __m128 v = _mm_max_ps(_mm_set_ps(d + u + h, n - d + h, n + d - h, u - d - h), _mm_setzero_ps()); v = _mm_mul_ps(_mm_sqrt_ps(v), _mm_set1_ps(.5f)); // x y z w
    __m128 s = _mm_set_ps(0, m[1] - m[4], m[8] - m[2], m[6] - m[9]), sign = _mm_castsi128_ps(_mm_set_epi32(0, 0x80000000, 0x80000000, 0x80000000)); _mm_store_ps(q, _mm_or_ps(_mm_andnot_ps(sign, v), _mm_and_ps(sign, s))); return true;
}
__attribute__((used, force_align_arg_pointer)) bool swlpad_pose(U8* sk, U8* out) {
    U8 *pose = *(U8**)(sk + 0x58), *kind = *(U8**)(sk + 0x4C), *to = *(U8**)(out + 4); int n = *(int*)(sk + 0x5C); if (!pose || !kind || !to || n <= 0) return false; U8* bone = *(U8**)(kind + 0x14); if (!bone) return false;
    const __m128 first = _mm_load_ps((float*)(pose + 0x30)); __m128 lo = first, hi = first;
    for (int i = 0; i < n; i++) {
        float *s = (float*)(pose + i * 0x50), *d = (float*)(bone + i * 0xE0), *e = (float*)(to + i * 0x20); __m128 q = _mm_load_ps(s), p = _mm_load_ps(s + 4), oq, op; int parent = *(int*)(d + 0x20);
        if (parent >= 0) { if (parent >= i) { _mm_store_ps((float*)(pose + 0x30), first); return false; } float* a = (float*)(pose + parent * 0x50); join(_mm_load_ps(a + 8), _mm_load_ps(a + 12), p, q, q, p); }
        join(q, p, _mm_load_ps(d + 28), _mm_load_ps(d + 24), oq, op); if (_mm_movemask_ps(_mm_cmpunord_ps(oq, op))) { _mm_store_ps((float*)(pose + 0x30), first); return false; } // the client begins anew, and finds everything it reads as it was
        _mm_store_ps(s + 8, q); _mm_store_ps(s + 12, p); _mm_store_ps(e, oq); _mm_store_ps(e + 4, op); e[7] = s[16]; lo = _mm_min_ps(lo, p); hi = _mm_max_ps(hi, p); }
    auto put = [](U8* at, __m128 v) { _mm_store_ss((float*)at, v); _mm_storel_pi((__m64*)(at + 4), SH(v, 9)); }; put(sk + 0x84, lo); put(sk + 0x90, hi);
    __m128 x = _mm_sub_ps(hi, lo); x = _mm_mul_ps(x, x); x = _mm_add_ps(_mm_add_ps(SH(x, 0xEA), SH(x, 0xD5)), x); *(float*)(sk + 0x9C) = _mm_cvtss_f32(x) * *g_radius; swlpad_mathSeen[1]++; return true;
}
struct Track { int a; const float* time; int n; int c, d, e; const short* turn; int turns; }; static_assert(offsetof(Track, turn) == 0x18, "as the client has it");
__attribute__((used, force_align_arg_pointer)) int swlpad_turn(const Track* k, float* q, float t) { // which key, as the client says it. OTHER: its own shall do it
    const float* T = k->time; int n = k->n, i = 0; if (!T || n <= 0 || !k->turn || !(t >= -FLT_MAX && t <= FLT_MAX)) return OTHER; const float* p = T; for (int len = n; len > 0;) { int half = len / 2; bool less = p[half] < t; p = less ? p + half + 1 : p; len = less ? len - half - 1 : half; } i = (int)(p - T); // the first that is not before t
    const __m128 scale = _mm_set1_ps(*g_scale); auto key = [&](int j) { return _mm_mul_ps(_mm_cvtepi32_ps(_mm_srai_epi32(_mm_unpacklo_epi16(_mm_setzero_si128(), _mm_loadl_epi64((const __m128i*)(k->turn + j * 4))), 16)), scale); };
    if (i == 0 || i == n) { if (i && k->turns <= 0) return OTHER; swlpad_mathSeen[2]++; _mm_store_ps(q, key(i ? k->turns - 1 : 0)); return i ? k->turns : -1; }
    float gap = T[i] - T[i - 1], f = (t - T[i - 1]) / gap; if (!(.2f > gap && f > 0 && f <= 1)) return OTHER; swlpad_mathSeen[2]++; // far apart it goes in a curve
    __m128 z = _mm_add_ps(_mm_mul_ps(_mm_set1_ps(f), key(i)), _mm_mul_ps(_mm_set1_ps(1 - f), key(i - 1))), y = _mm_mul_ps(z, z), s = _mm_add_ss(_mm_add_ss(_mm_add_ss(SH(y, 0x55), y), SH(y, 0xAA)), SH(y, 0xFF)); _mm_store_ps(q, _mm_div_ps(z, _mm_max_ps(SH(_mm_sqrt_ss(s), 0), _mm_set1_ps(1e-6f)))); return i;
}
}
// What the client calls. The gate has counted us in already
__attribute__((naked)) static void onQuat() { __asm__("pushl %edi; pushl %esi; call _swlpad_quat; addl $8,%esp; decl _swlpad_mathIn; testb %al,%al; je 1f; movl %edi,%eax; ret; 1: jmp *_swlpad_quatWas"); } // the matrix in esi, the turn in edi
__attribute__((naked)) static void onPose() { __asm__("pushl 8(%esp); pushl 8(%esp); call _swlpad_pose; addl $8,%esp; decl _swlpad_mathIn; testb %al,%al; je 1f; ret $8; 1: jmp *_swlpad_poseWas"); }
__attribute__((naked)) static void onTurn() { __asm__("subl $36,%esp; movups %xmm6,(%esp); movups %xmm7,16(%esp); movl %eax,32(%esp); pushl 44(%esp); pushl 44(%esp); pushl %eax; call _swlpad_turn; addl $12,%esp; movups (%esp),%xmm6; movups 16(%esp),%xmm7; decl _swlpad_mathIn; cmpl $0x80000000,%eax; je 1f; addl $36,%esp; ret $8; 1: movl 32(%esp),%eax; addl $36,%esp; jmp *_swlpad_turnWas"); } // the track in eax; the client's own leaves the last two registers alone
__attribute__((naked)) static void onMod() { // both numbers on the x87 stack, the length on top. Only plain ones above zero: anything else is the C library's to judge
    __asm__("subl $4,%esp; fsts (%esp); movl (%esp),%eax; subl $0x00800000,%eax; cmpl $0x7F000000,%eax; jae 1f; fxch; fsts (%esp); fxch; movl (%esp),%eax; subl $0x00800000,%eax; cmpl $0x7F000000,%eax; jae 1f; addl $4,%esp; incl _swlpad_mathSeen; decl _swlpad_mathIn; jmp *_swlpad_modLoop; 1: addl $4,%esp; decl _swlpad_mathIn; jmp *_swlpad_modWas"); }
__attribute__((naked)) static void onMul() { // a in ecx, b in edx, both left as they are; where to on the stack, and in eax afterwards. Each row of a: ((z * b2 + w * b3) + y * b1) + x * b0. Read whole before anything is written, as the target may be one of the two
    __asm__("vbroadcastf128 (%edx),%ymm0; vbroadcastf128 16(%edx),%ymm1; vbroadcastf128 32(%edx),%ymm2; vbroadcastf128 48(%edx),%ymm3; movl 4(%esp),%eax;"
        "vmovaps (%ecx),%xmm4; vinsertf128 $1,16(%ecx),%ymm4,%ymm4; vpermilps $0xAA,%ymm4,%ymm5; vmulps %ymm2,%ymm5,%ymm5; vpermilps $0xFF,%ymm4,%ymm6; vmulps %ymm3,%ymm6,%ymm6; vaddps %ymm6,%ymm5,%ymm5; vpermilps $0x55,%ymm4,%ymm6; vmulps %ymm1,%ymm6,%ymm6; vaddps %ymm6,%ymm5,%ymm5; vpermilps $0,%ymm4,%ymm4; vmulps %ymm0,%ymm4,%ymm4; vaddps %ymm4,%ymm5,%ymm5;"
        "vmovaps 32(%ecx),%xmm4; vinsertf128 $1,48(%ecx),%ymm4,%ymm4; vpermilps $0xAA,%ymm4,%ymm6; vmulps %ymm2,%ymm6,%ymm6; vpermilps $0xFF,%ymm4,%ymm7; vmulps %ymm3,%ymm7,%ymm7; vaddps %ymm7,%ymm6,%ymm6; vpermilps $0x55,%ymm4,%ymm7; vmulps %ymm1,%ymm7,%ymm7; vaddps %ymm7,%ymm6,%ymm6; vpermilps $0,%ymm4,%ymm4; vmulps %ymm0,%ymm4,%ymm4; vaddps %ymm4,%ymm6,%ymm6;"
        "vcmpunordps %ymm6,%ymm5,%ymm7; vtestps %ymm7,%ymm7; jne 1f; vmovaps %xmm5,(%eax); vextractf128 $1,%ymm5,16(%eax); vmovaps %xmm6,32(%eax); vextractf128 $1,%ymm6,48(%eax); vzeroupper; incl _swlpad_mathSeen+12; decl _swlpad_mathIn; ret;"
        "1: vzeroupper; decl _swlpad_mathIn; jmp *_swlpad_mulWas"); } // which of two "no number" is passed on depends on the order, so these are the client's

// The gate: is this the thread that draws? Threads of all kinds pass it at any time, so it and what it reads lie outside the DLL and are never taken away.
struct Gates { U8 code[4096]; volatile DWORD owner; }; static Gates* g_gates;
static void* gate(int i, void* ours, void* was) {
    U8* p = g_gates->code + i * 64; static const U8 c[] = {0x50, 0x64, 0xA1, 0x24, 0, 0, 0, 0x3B, 0x05, 0, 0, 0, 0, 0x58, 0x0F, 0x85, 0, 0, 0, 0, 0xFF, 0x05, 0, 0, 0, 0, 0xE9, 0, 0, 0, 0}; memcpy(p, c, sizeof c); // push eax; mov eax,fs:[24h]; cmp eax,[owner]; pop eax; jne was; inc [in]; jmp ours
    *(volatile DWORD**)(p + 9) = &g_gates->owner; *(int*)(p + 16) = (int)((U8*)was - (p + 20)); *(volatile LONG**)(p + 22) = &swlpad_mathIn; *(int*)(p + 27) = (int)((U8*)ours - (p + 31)); return p;
}
static bool avx() { unsigned a, b, c, d; if (!__get_cpuid(1, &a, &b, &c, &d) || (c & (1u << 27 | 1u << 28)) != (1u << 27 | 1u << 28)) return false; unsigned lo, hi; __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0)); return (lo & 6) == 6; } // the processor, and does the system keep the wide registers

// ---------- both on made-up numbers. f: the function to ask, called as the client calls it ----------
extern "C" { void* swlpad_mathF; }
__attribute__((noinline)) static double askMod(void* f, double x, float y) { double r; swlpad_mathF = f; __asm__ volatile("fldl %1; flds %2; call *_swlpad_mathF; fstpl %0" : "=m"(r) : "m"(x), "m"(y) : "eax", "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return r; }
#define ALL_XMM "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"
__attribute__((noinline)) static bool askQuat(void* f, const float* m, float* q) { float* r; swlpad_mathF = f; __asm__ volatile("call *_swlpad_mathF" : "=a"(r) : "S"(m), "D"(q) : "ecx", "edx", ALL_XMM); return r == q; }
__attribute__((noinline)) static bool askMul(void* f, const float* a, const float* b, float* o) { float* r; const float *x = a, *y = b; swlpad_mathF = f; __asm__ volatile("pushl %3; call *_swlpad_mathF; addl $4,%%esp" : "=a"(r), "+c"(x), "+d"(y) : "S"(o) : ALL_XMM); return r == o && x == a && y == b; }
__attribute__((noinline)) static void askPose(void* f, void* sk, void* out) { swlpad_mathF = f; __asm__ volatile("pushl %1; pushl %0; call *_swlpad_mathF" :: "S"(sk), "D"(out) : "eax", "ecx", "edx", ALL_XMM); }
__attribute__((noinline)) static int askTurn(void* f, const Track* k, float t, float* q) { int r; swlpad_mathF = f; __asm__ volatile("pushl %2; pushl %3; call *_swlpad_mathF" : "=a"(r) : "a"(k), "m"(t), "D"(q) : "ecx", "edx", ALL_XMM); return r; }
struct Dice { unsigned s = 12345; unsigned next() { s ^= s << 13; s ^= s >> 17; return s ^= s << 5; } float in(float a, float z) { return a + (z - a) * (next() / 4294967296.f); }
    float odd() { unsigned nan = next() & 0x807FFFFF; nan |= 0x7FC00000; float n; memcpy(&n, &nan, 4); const float v[] = {0.f, -0.f, FLT_MAX, -FLT_MAX, __builtin_inff(), -__builtin_inff(), n, 1e-40f, -1e-40f, 1.f, -1.f, 1e30f, 1e-30f}; return v[next() % 13]; } };
static void turnOf(Dice& d, float* m) { float a[4], l = 0; do { l = 0; for (float& f : a) f = d.in(-1, 1), l += f * f; } while (l < .01f); l = 1 / sqrtf(l); float x = a[0] * l, y = a[1] * l, z = a[2] * l, w = a[3] * l, r[16] = {1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0, 2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0, 2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0, 0, 0, 0, 1}; memcpy(m, r, sizeof r); }
struct Bones { enum { MOST_ = 80 }; alignas(16) U8 pose[0x50 * MOST_], bone[0xE0 * MOST_], out[0x20 * MOST_], sk[0x100]; U8 *kind[8], *to[2]; void link(int n) { memset(sk, 0, sizeof sk); kind[5] = bone; to[0] = 0; to[1] = out; *(U8***)(sk + 0x4C) = kind; *(U8**)(sk + 0x58) = pose; *(int*)(sk + 0x5C) = n; } };
static void people(Dice& d, Bones& b, int n, int odd) { b.link(n); for (int i = 0; i < n * 0x14; i++) ((float*)b.pose)[i] = d.in(-1, 1); for (int i = 0; i < n * 0x38; i++) ((float*)b.bone)[i] = d.in(-1, 1); for (int i = 0; i < n; i++) { *(int*)(b.bone + i * 0xE0 + 0x80) = i ? (int)(d.next() % i) : -1; if (odd && d.next() % 8 == 0) ((float*)b.pose)[i * 0x14 + d.next() % 16] = odd == 1 ? d.odd() : d.next() % 2 ? 0.f : -0.f; if (odd == 3 && d.next() % 16 == 0) *(int*)(b.bone + i * 0xE0 + 0x80) = (int)(d.next() % n); } }
static bool same(const Bones& a, const Bones& b, int n) { return !memcmp(a.pose, b.pose, n * 0x50) && !memcmp(a.out, b.out, n * 0x20) && !memcmp(a.sk + 0x60, b.sk + 0x60, 0xA0); }
static const char* unlike(void* const f[5], int rounds) { // f: ours for the remainder, the skeleton, the turn, the rows (or null), the matrix. Null if all bits are the same, else which was not
    Dice d; alignas(16) float a[16], b[16], x[16], y[16];
    for (int i = 0; i < rounds; i++) { double u; float v = d.next() % 7 ? d.in(.01f, 20) : (d.next() % 30 + 1) / 30.f; switch (d.next() % 8) { case 0: u = d.in(0, .99f) * v; break; case 1: u = (double)v * (d.next() % 100); break; case 2: u = -d.in(0, 100); break; case 3: u = d.next() % 2 ? 0. : -0.; break; case 4: u = 1e-42; break; case 5: v = -v; u = d.in(0, 9); break; default: u = (double)d.in(0, 5000) / v * d.in(.1f, 9); } double p = askMod(swlpad_modWas, u, v), q = askMod(f[0], u, v); if (memcmp(&p, &q, 8)) return "the remainder"; }
    static Bones s, t; for (int i = 0; i < rounds / 30; i++) { int n = i % 9 == 0 ? 1 : i % 9 == 1 ? 80 : (int)(d.next() % 40) + 1; people(d, s, n, i % 4); memcpy(&t, &s, sizeof t); t.link(n); memcpy(s.out, t.out, sizeof t.out); askPose(swlpad_poseWas, s.sk, s.to); askPose(f[1], t.sk, t.to); memcpy(s.sk + 0x4C, t.sk + 0x4C, 0x14); if (!same(s, t, n)) return "the skeleton"; }
    for (int i = 0; i < rounds; i++) { static float time[64]; static short keys[64 * 4 + 4]; int n = 1 + d.next() % 60; if (i % 16 == 0 || i < 2) { float at = d.in(-1, 1); for (int k = 0; k < 64; k++) { time[k] = at; at += (d.next() % 12 ? 1 + d.next() % 4 : d.next() % 12) / 30.f; } for (auto& k : keys) k = d.next() % 16 ? (short)d.next() : d.next() % 2 ? 0 : -32768; if (d.next() % 4 == 0) memset(keys, 0, 256); }
        Track k = {0, time, n, 0, 0, 0, keys, n}; float when = d.next() % 5 == 0 ? time[d.next() % n] : d.next() % 40 == 0 ? d.odd() : d.in(time[0] - .1f, time[n - 1] + .1f); if (when != when) when = __builtin_inff(); int p = askTurn(swlpad_turnWas, &k, when, x), q = askTurn(f[2], &k, when, y); if (p != q || memcmp(x, y, 16)) return "the turn at a time"; }
    if (f[3]) for (int i = 0; i < rounds; i++) { for (int k = 0; k < 16; k++) { a[k] = d.in(-100, 100); b[k] = d.in(-100, 100); if (i % 3 == 0 && d.next() % 16 == 0) (d.next() % 2 ? a : b)[k] = i % 2 ? d.odd() : d.next() % 2 ? 0.f : -0.f; } bool ok = askMul(swlpad_mulWas, a, b, x); ok = askMul(f[3], a, b, y) && ok; if (!ok || memcmp(x, y, 64)) return "rows times rows"; float* to = i % 2 ? a : b; if (!askMul(f[3], a, b, to) || memcmp(x, to, 64)) return "rows times rows in place"; }
    for (int i = 0; i < rounds; i++) { turnOf(d, a); if (i % 3 == 0) for (int k = 0; k < 11; k++) a[k] *= d.in(.998f, 1.002f); if (i % 5 == 0) { memset(a, 0, sizeof a); a[0] = a[5] = a[10] = a[15] = 1; for (int k = 0; k < 11; k++) if (k % 5 && d.next() % 2) a[k] = -0.f; if (i % 2) { int k = d.next() % 3 * 5; a[k] = -1; a[(k + 5) % 15] = -1; } } if (i % 7 == 0) a[d.next() % 11] = d.odd(); if (i % 11 == 0) for (int k = 0; k < 3; k++) a[k] *= -2; if (i % 13 == 0) for (int k = 0; k < 3; k++) a[k] *= 1e25f, a[4 + k] *= 1e-25f;
        bool ok = askQuat(swlpad_quatWas, a, x); ok = askQuat(f[4], a, y) && ok; if (!ok || memcmp(x, y, 16)) return "a turn out of a matrix"; }
    return 0;
}

static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; static const char* odd; if (!looked) { looked = true; HMODULE m = client(); static void* page; if (!page) page = VirtualAlloc(0, sizeof(Gates), MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE); g_gates = (Gates*)page;
        U8* mod = only(m, "80 78 30 00 8D 70 24 75 0D D9 44 24 18 D9 06 E8 ?? ?? ?? ?? EB 13 D9 06 D9 44 24 18 D8 F1 D8 4C 24 14 D9 C9 E8 ?? ?? ?? ?? 51 D9 5C 24 1C"); // how far a particle's model is
        U8* turn = only(m, "8B 45 0C 7E 1B F3 0F 10 45 08 51 F3 0F 11 04 24 50 8D 46 30 E8 ?? ?? ?? ?? 5E 8B E5 5D C2 08 00"); // the turn of a bone at a time
        U8* pose = only(m, "80 3D ?? ?? ?? ?? 00 75 0A 8B 55 10 52 57 E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C2 10 00"); // the end of a skeleton's movement
        U8* quat = only(m, "50 8D 4D 90 0F 29 45 C0 E8 ?? ?? ?? ?? 83 C4 04 8B F0 8D 7D F0 E8 ?? ?? ?? ?? 8B 4B 0C 0F 28 00 5F 0F 11 01 5E 8B E5 5D"); // a matrix taken apart
        U8 *f = mod ? target(mod + 15) : 0, *g = turn ? target(turn + 20) : 0, *h = pose ? target(pose + 14) : 0, *k = quat ? target(quat + 21) : 0, *l = quat ? target(quat + 8) : 0;
        bool ok = page && f && g && h && k && l && target(mod + 36) == f && patch::same(f, "BA ?? ?? ?? ?? E9 ?? ?? ?? ?? D9 C9 D9 F8 9B DF E0 9B 9E 7A F7 DD D9 C3") // the library's way, and behind it the sum
            && inside(g, 0x495) && patch::same(g, "55 8B EC 83 E4 F0 83 EC 24 53 56 8B F0 8B 46 08 85 C0 0F 95 C0 57 84 C0") && patch::same(g + 0x477, "E8 ?? ?? ?? ?? 0F 28 00 8B 55 08") && patch::same(g + 0x492, "C2 08 00")
            && inside(h, 0x3F8) && patch::same(h, "55 8B EC 83 E4 F0 83 EC 44 53 8B 5D 08 56 8B 73 58 57 33 FF 3B F7") && patch::same(h + 0x3DF, "F3 0F 59 05 ?? ?? ?? ?? 5F 5E F3 0F 11 83 9C 00 00 00 5B 8B E5 5D C2 08 00")
            && inside(k, 0x211) && patch::same(k, "55 8B EC 83 E4 F8 83 EC 18 F3 0F 10 0E F3 0F 10 76 18 F3 0F 10 46 08") && inside(l, 0x119) && patch::same(l, "53 8B DC 83 EC 08 83 E4 F0 83 C4 04 55 8B 6B 04 89 6C 24 04 8B EC 83 EC 10 0F 28 01 0F 28 4A 30 0F 28 52 20 0F 28 5A 10 0F 28 22");
        const float** scale = ok ? (const float**)(g + SCALE_AT) : 0; ok = ok && patch::same(g + SCALE_AT - 4, "F3 0F 10 05") && inside(*scale, 4) && inside(*(float**)(h + 0x3E3), 4);
        if (ok) { swlpad_modWas = f; swlpad_modLoop = f + 10; swlpad_turnWas = g; swlpad_poseWas = h; swlpad_quatWas = k; swlpad_mulWas = l; g_scale = *scale; g_radius = *(float**)(h + 0x3E3); g_avx = avx(); void *ours[5] = {(void*)onMod, (void*)onPose, (void*)onTurn, g_avx ? (void*)onMul : 0, (void*)onQuat}, *was[5] = {f, h, g, l, k}; void* to[5]; for (int i = 0; i < 5; i++) to[i] = ours[i] ? gate(i, ours[i], was[i]) : 0;
            g_call[0] = {mod + 15, to[0], f}; g_call[1] = {mod + 36, to[0], f}; g_call[2] = {turn + 20, to[2], g}; g_call[3] = {pose + 14, to[1], h}; g_call[4] = {quat + 21, to[4], k}; g_calls = 5; int rows = 0;
            if (g_avx) { g_call[g_calls++] = {quat + 8, to[3], l}; U8 *from = l + 0x680000, *end = l + 0x860000; Text t[8]; int n = texts(m, t, 8); for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == l) { rows++; if (p >= from && p < end && g_calls < MOST) g_call[g_calls++] = {p, to[3], l}; } } // the client's drawing part. The game's own calls lie before it
            ok = !g_avx || (rows == 192 && g_calls == 6 + ROWS);
            if (ok) { g_gates->owner = GetCurrentThreadId(); odd = unlike(to, 1500); g_gates->owner = 0; memset(swlpad_mathSeen, 0, sizeof swlpad_mathSeen); FlushInstructionCache(GetCurrentProcess(), page, 4096); } } found = ok && !odd; }
    if (odd) snprintf(why, size, "not as the client's own: %s", odd); else snprintf(why, size, found ? g_avx ? "the client's own and ours agree" : "the client's own and ours agree; no AVX here, so rows stay the client's" : NOT_FOUND); return found;
}
static bool set(bool on) {
    if (on) { memset(swlpad_mathSeen, 0, sizeof swlpad_mathSeen); g_gates->owner = g_render; for (int i = 0; i < g_calls; i++) if (!patch::lead(g_call[i])) { set(false); return false; } return true; }
    bool ok = true; for (int i = 0; i < g_calls; i++) ok = patch::undo(g_call[i]) && ok; g_gates->owner = 0; return patch::quiet(swlpad_mathIn) && ok;
}
static int tell(char* o, int size) { auto& s = swlpad_mathSeen; int n = snprintf(o, size, "%u remainders, %u skeletons, %u turns of bones, %u rows times rows, %u turns out of matrices", s[0], s[1], s[2], s[3], s[4]); memset(s, 0, sizeof s); return n; } // since the last time. The thread that draws may add one meanwhile, that does not matter
#undef SH
#undef ALL_XMM
} }
