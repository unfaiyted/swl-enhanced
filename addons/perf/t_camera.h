// camera: for every character and in every frame the client works out where the head is, and how far the camera is from the line between head and feet, to fade out whom the camera stands in (0x4E2980). For somebody 40 m away the answer is always 1: not faded. See docs/client/mainthread.md, 6.
//  - A character whose feet are more than 15 m from the camera, and who was not faded when last asked about, is asked about in one turn of 16 only. Nearer ones always, and the one we play too: that is another call.
//  - What can come out differently: somebody more than 15 m tall or wide, whom the camera gets into without coming near the feet, fades up to 15 turns later. He is seen a moment longer, never a moment less.
//  - The question changes nothing else: in 170 s of samples it never had to work out a skeleton, that had been done before.
#pragma once
extern "C" { void* swlpad_camAsk; }
namespace tweak { namespace camera {
typedef unsigned U; enum { EVERY = 16, PLACES = 512, FAR2 = 15 * 15, ONE = 0x3F800000 }; static patch::Call g_call;
static struct Seen { const char* who; U turn; } g_seen[PLACES]; // who was not faded, and in which turn that was. Only the main thread
static struct { U left, asked, near_, other, turns, last; long long ticks; } g_sum; // asked: far ones whose turn it was, `other` of them faded; near_: too near, or not known yet
static U ask(char* who, const float* eye) { U r; __asm__ volatile("pushl %2; call *_swlpad_camAsk; addl $4,%%esp; movd %%xmm0,%0" : "=a"(r) : "S"(who), "d"(eye) : "ecx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return r; } // the client's own function takes the character in esi
static bool far_(const char* who, const float* eye) { const char* m = *(const char* const*)(who + 0x20); if (!m) return false; auto p = (const float*)(m + 0x38); float x = p[0] - eye[0], y = p[1] - eye[1], z = p[2] - eye[2]; return x * x + y * y + z * z > FAR2; } // where the client itself reads the place of a character (0x51B150)
extern "C" __attribute__((used, force_align_arg_pointer)) U swlpad_camIs(char* who, const float* eye) {
    if (!who || GetCurrentThreadId() != g_main) return ask(who, eye); U now = *pointer::g_turn; if (g_sum.last != now) { g_sum.last = now; g_sum.turns++; } if (!far_(who, eye)) { g_sum.near_++; return ask(who, eye); }
    U h = (U)who * 0x9E3779B1u; Seen& s = g_seen[h >> 23]; bool same = s.who == who; if (same && now - s.turn < EVERY) { g_sum.left++; return ONE; }
    unsigned long long t = __builtin_ia32_rdtsc(); U r = ask(who, eye); g_sum.ticks += __builtin_ia32_rdtsc() - t; g_sum.asked++; if (r != ONE) { g_sum.other++; if (same) s.who = 0; } else s = {who, same ? now : now - (h >> 19 & (EVERY - 1))}; return r; // the first time is counted from anywhere, so that not all have their turn at once
}
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "pushl 4(%esp); pushl %esi; call _swlpad_camIs; addl $8,%esp; movd %eax,%xmm0; " PATCH_OUT "ret"); }
static bool find() {
    using namespace patch; U8* p = only(client(), "8B 45 0C 50 E8 ?? ?? ?? ?? F3 0F 11 44 24 10 D9 44 24 10 83 C4 04 5F 5E 8B E5 5D C2 08 00"); U8* f = p ? target(p + 4) : 0;
    if (!f || !same(f, "55 8B EC 83 E4 F0 83 EC 2C 57 85 F6 75 19") || !same(f + 0x27, "6A 21 8B C6 8D 7C 24 14 E8") || !same(f + 0x37, "6A 23 8B C6 8D 7C 24 24 E8")) return false; U8* bone = target(f + 0x2F); if (!bone || !same(bone + 0x45, "E8")) return false; U8* place = target(bone + 0x45);
    if (!place || !same(place, "55 8B EC 83 E4 F8 81 EC BC 00 00 00") || !same(place + 0x1A, "83 7E 20 00 57 0F 85") || !same(place + 0x118, "8B 8C 24 BC 00 00 00 8B 46 20 5F 33 CC 83 C0 38")) return false; g_call = {p + 4, (void*)onAsk, f}; swlpad_camAsk = f; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; char w[8]; ok = pointer::can(w, sizeof w) && find(); } snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok; }
static bool set(bool on) { using namespace patch; if (on) { memset(&g_sum, 0, sizeof g_sum); memset(g_seen, 0, sizeof g_seen); if (lead(g_call)) return true; } bool ok = undo(g_call); return quiet() && ok && !on; }
static int tell(char* o, int size) { // since the last time
    auto s = g_sum; memset(&g_sum, 0, sizeof g_sum); g_sum.last = s.last; double each = s.asked ? s.ticks / asked::perMs() / s.asked : 0, n = s.turns ? s.turns : 1;
    return snprintf(o, size, "%.1f characters a turn not asked about, worth %.3f ms a turn (%.0f ns each); %.1f were near or not known; of %u far ones asked all the same %u were faded", s.left / n, s.left / n * each, each * 1e6, s.near_ / n, s.asked, s.other);
}
} }
