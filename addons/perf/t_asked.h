// asked: in every frame the client copies the state of all models for its drawing thread, and asks each time "are all your textures there?". For that it goes through all meshes, their materials and the textures of those, waiting for the memory nearly every time. For a model that has been ready for minutes the answer is always yes.
// With this a yes holds for up to 8 frames. The client keeps the answer in the copy itself; ours only leaves it there.
//  - A no is asked again in every frame, as before. So nothing new is shown a moment later than without this, be it an enemy or a mark on the ground.
//  - Other meshes (clothes, weapons, a new look): asked at once. The copy still has the list of last time, and that is compared.
//  - A model that was not copied in the frame before: asked at once.
//  - The same mesh with another material or texture: noticed after 8 frames at the latest. Until then the answer may be yes where it would be no: something that waits for the model may start up to 7 frames early, never late.
// Which frame a model is asked in depends on its address, so that they spread over all 8.
// The frame a copy was last seen in stands in the two unused bytes behind the client's answer (+0xD8 is one byte, the next value begins at +0xDC); nothing in the client reads or writes them.
#pragma once
extern "C" { void* swlpad_askedWas; }
namespace tweak { namespace asked {
typedef unsigned U; enum { READY = 0xD8, SEEN = 0xDA, HAD = 0xE0, HAS = 0x254, MESH = 0x2C, EVERY = 8 }; // HAD, HAS: a list, and how many right behind it
static patch::Call g_call; static const volatile U* g_frame; static U g_asked[4], g_kept; // asked because: not ready, not seen last time, other meshes, its turn. Only the main thread counts
static inline U& at(char* p, int o) { return *(U*)(p + o); }
static inline U turn(const char* copy) { return (U)copy * 0x9E3779B1u >> 29; } // 0..7
static inline int why(char* copy, char* model, U frame) { // -1: the yes still holds
    unsigned short& seen = *(unsigned short*)(copy + SEEN); bool next = seen == (unsigned short)(frame - 1); seen = (unsigned short)frame; if (copy[READY] != 1) return 0; if (!next) return 1;
    U n = at(model, HAS + 4); if (n != at(copy, HAD + 4)) return 2; char **has = (char**)at(model, HAS), **had = (char**)at(copy, HAD); if (n && (!has || !had)) return 2;
    if ((frame & (EVERY - 1)) == turn(copy)) return 3; for (U i = 0; i < n; i++) if ((char*)at(has[i], MESH) != had[i]) return 2; return -1; // the client reads the same place of each mesh right after
}
extern "C" __attribute__((used, fastcall)) int swlpad_askedHolds(char* copy, char* model) { int w = why(copy, model, *g_frame); if (w < 0) { g_kept++; return 1; } g_asked[w]++; return 0; }
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "movl %edi,%ecx; movl 4(%esp),%edx; call @swlpad_askedHolds@8; testl %eax,%eax; jne 1f; pushl 4(%esp); call *_swlpad_askedWas; 1: " PATCH_OUT "ret $4"); } // edi: the copy. The client's own function changes eax, ecx, edx and the xmm registers too: it calls the materials
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "E8 ?? ?? ?? ?? 8B 47 08 50 89 44 24 10 E8 ?? ?? ?? ?? 88 87 D8 00 00 00 8B 87 E4 00 00 00 33 DB 89 44 24 10 85 C0 74"); // the copy of a model, its answer, its list
        U8* q = only(m, "FF 05 ?? ?? ?? ?? 5F 5E 59 C3 CC CC 51 A1"); // one frame more
        U8* f = p ? target(p + 13) : 0; ok = f && q && same(f, "55 8B EC 53 8B 5D 08 56 33 F6 57 39 B3 58 02 00 00 76 3F 8B 83 54 02 00 00 8D 3C B0") && same(f + 0x36, "8B 0F 8B 89 C4 07 00 00 8B 11 8B 42 14 FF D0 84 C0 74") && same(f + 0x52, "5F 5E B0 01 5B 5D C2 04 00") && inside(*(U8**)(q + 2));
        if (ok) { g_call = {p + 13, (void*)onAsk, f}; swlpad_askedWas = f; g_frame = *(U**)(q + 2); } }
    snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok;
}
static bool set(bool on) { using namespace patch; if (on) { memset(g_asked, 0, sizeof g_asked); g_kept = 0; return lead(g_call); } bool ok = undo(g_call); return quiet() && ok; }
static int tell(char* o, int size) { // since the last time
    static U f; U a[4], k = g_kept, now = *g_frame, all = k; for (int i = 0; i < 4; i++) all += a[i] = g_asked[i]; memset(g_asked, 0, sizeof g_asked); g_kept = 0; U n = f && now > f ? now - f : 0; f = now; double s = all ? 100. / all : 0;
    return snprintf(o, size, "%u models copied%s, %.1f%% not asked again; asked: %.1f%% not ready, %.1f%% new in the list, %.1f%% other meshes, %.1f%% their turn", n ? (all + n / 2) / n : all, n ? " a frame" : "", k * s, a[0] * s, a[1] * s, a[2] * s, a[3] * s);
}
} }
