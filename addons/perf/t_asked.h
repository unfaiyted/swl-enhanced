// asked: in every frame the client copies the state of all models for its drawing thread, and asks each time "are all your textures there?". For that it goes through all meshes, their materials and the textures of those, waiting for the memory nearly every time. For a model that has been ready for minutes the answer is always yes.
// With this a yes holds for up to 8 frames. The client keeps the answer in the copy itself; ours only leaves it there.
//  - A no is asked again in every frame, as before. So nothing new is shown a moment later than without this, be it an enemy or a mark on the ground.
//  - Other meshes (clothes, weapons, a new look): asked at once. The copy still has the list of last time, and that is compared.
//  - A model that was not copied in the frame before: asked at once.
//  - The same mesh with another material or texture: noticed after 8 frames at the latest. Until then the answer may be yes where it would be no: something that waits for the model may start up to 7 frames early, never late.
// Which frame a model is asked in depends on its address, so that they spread over all 8.
// The frame a copy was last seen in stands in the two unused bytes behind the client's answer (+0xD8 is one byte, the next value begins at +0xDC); nothing in the client reads or writes them.
// held, a second switch at the same call: right after the answer the client lets go of every mesh the copy held and takes hold of every mesh the model has, nearly always the same ones, with a locked count in each mesh (0xCBC060 to 0xCBC263). If the two lists are the same, entry for entry, it goes on behind that. The copy goes on holding what it held, so none of these meshes can have gone meanwhile and another one be in its place.
#pragma once
extern "C" { void *swlpad_askedWas, *swlpad_askedOn; }
namespace tweak { namespace asked {
typedef unsigned U; enum { READY = 0xD8, SEEN = 0xDA, HAD = 0xE0, HAS = 0x254, MESH = 0x2C, EVERY = 8 }; // HAD, HAS: a list, and how many right behind it
static patch::Call g_call; static void* g_on; static const volatile U* g_frame; static U g_asked[4], g_kept; // asked because: not ready, not seen last time, other meshes, its turn. Only the main thread counts
static volatile bool g_ask, g_hold; static U g_same, g_anew; // which of the two switches is on; lists that were the same, and those taken anew
static inline U& at(char* p, int o) { return *(U*)(p + o); }
static inline U turn(const char* copy) { return (U)copy * 0x9E3779B1u >> 29; } // 0..7
static inline int why(char* copy, char* model, U frame) { // -1: the yes still holds
    unsigned short& seen = *(unsigned short*)(copy + SEEN); bool next = seen == (unsigned short)(frame - 1); seen = (unsigned short)frame; if (copy[READY] != 1) return 0; if (!next) return 1;
    U n = at(model, HAS + 4); if (n != at(copy, HAD + 4)) return 2; char **has = (char**)at(model, HAS), **had = (char**)at(copy, HAD); if (n && (!has || !had)) return 2;
    if ((frame & (EVERY - 1)) == turn(copy)) return 3; for (U i = 0; i < n; i++) if ((char*)at(has[i], MESH) != had[i]) return 2; return -1; // the client reads the same place of each mesh right after
}
static inline bool alike(char* copy, char* model) { U n = at(model, HAS + 4); if (!n || n != at(copy, HAD + 4)) return false; char **has = (char**)at(model, HAS), **had = (char**)at(copy, HAD); if (!has || !had) return false; for (U i = 0; i < n; i++) if (!has[i] || !had[i] || (char*)at(has[i], MESH) != had[i]) return false; return true; }
// What `held` is worth: in one frame of 16 the client does it its own way, and in another one it is timed too, from the first model to the last
enum { ROUND = 16 }; static struct { U frame, models; unsigned long long first, last; } g_run; static struct { double ticks; U frames, models; } g_time[2]; // the client's way, ours
static inline void timed(U frame) { unsigned long long t = __builtin_ia32_rdtsc(); if (g_run.frame != frame) { if (g_run.models > 1) { auto& s = g_time[g_run.frame % ROUND != 0]; s.ticks += (double)(g_run.last - g_run.first); s.models += g_run.models - 1; s.frames++; } g_run = {frame, 0, t, t}; } g_run.models++; g_run.last = t; }
extern "C" __attribute__((used, fastcall, force_align_arg_pointer)) int swlpad_askedHolds(char* copy, char* model) { // 1: the yes still holds. 2: the list of meshes is the same, go on behind it
    U frame = *g_frame; int r = 0; if (g_ask) { int w = why(copy, model, frame); if (w < 0) { g_kept++; r = 1; } else g_asked[w]++; }
    if (g_hold) { U k = frame % ROUND; if (k == 0 || k == ROUND / 2) timed(frame); if (k) { if (alike(copy, model)) { g_same++; r |= 2; } else g_anew++; } } return r;
}
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "movl %edi,%ecx; movl 4(%esp),%edx; pushl %ebx; call @swlpad_askedHolds@8; movl %eax,%ebx; testl $1,%ebx; movl $1,%eax; jne 1f; pushl 8(%esp); call *_swlpad_askedWas; 1: testl $2,%ebx; popl %ebx; jne 2f; " PATCH_OUT "ret $4; "
    "2: movb %al,0xD8(%edi); movl 4(%esp),%ecx; addl $8,%esp; " PATCH_OUT "jmp *_swlpad_askedOn"); } // edi: the copy. The client's own function changes eax, ecx, edx and the xmm registers too: it calls the materials. Behind the lists the client reads its places from the stack, and has the model in ecx
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "E8 ?? ?? ?? ?? 8B 47 08 50 89 44 24 10 E8 ?? ?? ?? ?? 88 87 D8 00 00 00 8B 87 E4 00 00 00 33 DB 89 44 24 10 85 C0 74"); // the copy of a model, its answer, its list
        U8* q = only(m, "FF 05 ?? ?? ?? ?? 5F 5E 59 C3 CC CC 51 A1"); // one frame more
        U8* f = p ? target(p + 13) : 0; ok = f && q && same(f, "55 8B EC 53 8B 5D 08 56 33 F6 57 39 B3 58 02 00 00 76 3F 8B 83 54 02 00 00 8D 3C B0") && same(f + 0x36, "8B 0F 8B 89 C4 07 00 00 8B 11 8B 42 14 FF D0 84 C0 74") && same(f + 0x52, "5F 5E B0 01 5B 5D C2 04 00") && inside(*(U8**)(q + 2));
        if (ok) { g_call = {p + 13, (void*)onAsk, f}; swlpad_askedWas = f; U8* on = p + 0x237; g_on = inside(on, 0x20) && same(p + 0x18, "8B 87 E4 00 00 00 33 DB 89 44 24 10 85 C0 74 79") && same(on - 11, "43 3B 5C 24 1C 0F 82 78 FF FF FF 8B 54 24 14") ? on : 0; swlpad_askedOn = g_on; g_frame = *(U**)(q + 2); } }
    snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok;
}
static bool turn(volatile bool& mine, bool on) { using namespace patch; if (on) { bool there = g_ask || g_hold; mine = true; if (there || lead(g_call)) return true; mine = false; return false; } mine = false; if (g_ask || g_hold) return true; bool ok = undo(g_call); return quiet() && ok; } // two switches, one call
static bool set(bool on) { if (on) { memset(g_asked, 0, sizeof g_asked); g_kept = 0; } return turn(g_ask, on); }
static int tell(char* o, int size) { // since the last time
    static U f; U a[4], k = g_kept, now = *g_frame, all = k; for (int i = 0; i < 4; i++) all += a[i] = g_asked[i]; memset(g_asked, 0, sizeof g_asked); g_kept = 0; U n = f && now > f ? now - f : 0; f = now; double s = all ? 100. / all : 0;
    return snprintf(o, size, "%u models copied%s, %.1f%% not asked again; asked: %.1f%% not ready, %.1f%% new in the list, %.1f%% other meshes, %.1f%% their turn", n ? (all + n / 2) / n : all, n ? " a frame" : "", k * s, a[0] * s, a[1] * s, a[2] * s, a[3] * s);
}
// ---------- held ----------
static bool canHold(char* why, int size) { bool ok = can(why, size) && g_on; if (!ok) snprintf(why, size, NOT_FOUND); return ok; }
static bool hold(bool on) { if (on) { g_same = g_anew = 0; memset(g_time, 0, sizeof g_time); g_run = {}; } return turn(g_hold, on); }
static double perMs() { static double v; if (!v) { LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a); unsigned long long t = __builtin_ia32_rdtsc(); Sleep(20); QueryPerformanceCounter(&b); v = (double)(__builtin_ia32_rdtsc() - t) / ((b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart); } return v; } // ticks of the processor
static int tellHeld(char* o, int size) { // since the last time
    U same = g_same, anew = g_anew; g_same = g_anew = 0; double each[2] = {}, n = 0; for (int i = 0; i < 2; i++) { auto s = g_time[i]; g_time[i] = {}; if (s.models) each[i] = s.ticks / s.models / perMs() * 1e6; if (s.frames) n = (s.models + s.frames) / (double)s.frames; }
    return snprintf(o, size, "%.1f%% of the lists of meshes stayed; about %.0f models a frame, copying one takes %.0f ns instead of %.0f, so it is worth %.3f ms a frame", same + anew ? 100. * same / (same + anew) : 0, n, each[1], each[0], (each[0] - each[1]) * n / 1e6);
}
} }
