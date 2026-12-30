// ahead: the client keeps everything it can draw in groups of equal things, thousands of them, in a sorted tree. In every frame the drawing thread goes through all of them, only to ask three questions: is the group empty, and is one of two marks set? The groups lie all over the memory, so it waits for the memory at nearly every step.
// In samples of 2026-12-29 this one function was 15% of the drawing thread, about 1 ms a frame, and nothing but waiting.
// Here the same is asked with the places fetched beforehand, many at once; they are remembered from the frame before. If every answer is no, the client's own way through would change nothing, and is left out. If one is yes, the client goes through all of it itself, as ever, and finds the memory warm. So nothing is decided here that it does not decide itself.
// On the drawing thread, under the same two locks in the same order as the client takes them. Whatever adds a group holds the second one, and groups go away only in the function we stand before.
// One frame in 64 is the client's alone and one is timed with ours, to compare: the log has both.
#pragma once
#include "ahead.h"
namespace tweak { namespace early {
static ahead::Memory g_memory; static patch::Call g_call; static void (*g_was)(); static CRITICAL_SECTION* g_lock[2]; static ahead::Node* g_tree; // where the tree hangs: also its end. Its `left` is the first of all
static volatile bool g_needless; /* told is on: the client's own way is left out in there, so nothing need be fetched for it */ static unsigned g_turn; static volatile LONGLONG g_sum[2]; static volatile unsigned g_n[2], g_frames, g_own; // 0 the client alone, 1 with us, the client's own way included where it was needed; how often that was
static_assert(sizeof(ahead::Node) == 0x1C && offsetof(ahead::Node, group) == 0x18, "laid out as in the client");
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static void ours() { EnterCriticalSection(g_lock[0]); EnterCriticalSection(g_lock[1]); bool work = ahead::look(g_tree->left, g_tree, g_memory); LeaveCriticalSection(g_lock[1]); LeaveCriticalSection(g_lock[0]); g_frames = g_frames + 1; if (work) { g_own = g_own + 1; g_was(); } }
__attribute__((force_align_arg_pointer)) static void onGroups() { // no arguments, no answer
    patch::In in; if (g_needless) return g_was(); unsigned k = g_turn++ % 64; if (k && k != 32) return ours(); int way = k == 32; LONGLONG a = now(); if (way) ours(); else g_was(); LONGLONG b = now(); g_sum[way] = g_sum[way] + (b - a); g_n[way] = g_n[way] + 1;
}
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); U8* f = only(m, // the whole function: only then do we know that it does nothing else
        "53 56 57 8B 3D ?? ?? ?? ?? FF D7 83 3D ?? ?? ?? ?? FF 74 08 39 05 ?? ?? ?? ?? 74 19 6A 01 68 91 02 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 8B 35 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D6 68 ?? ?? ?? ?? FF D6 8B 1D ?? ?? ?? ?? 81 FB ?? "
        "?? ?? ?? 0F 84 79 01 00 00 EB 03 8D 49 00 8B 73 18 FF D7 83 3D ?? ?? ?? ?? FF 74 08 39 05 ?? ?? ?? ?? 74 19 6A 01 68 92 00 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 83 7E 0C 00 75 73 56 E8 ?? ?? ?? ?? 8B 46 FC 50 B9 ?? ?? ?? ?? "
        "E8 ?? ?? ?? ?? FF 0D ?? ?? ?? ?? 8B 03 8B F3 85 C0 74 14 8B F0 8B 46 04 85 C0 74 21 8B F0 8B 46 04 85 C0 75 F7 EB 16 8B 43 08 3B 18 75 09 8B F0 8B 40 08 3B 30 74 F7 39 06 74 02 8B F0 BF ?? ?? ?? ?? 8B CB E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 8B 3D ?? "
        "?? ?? ?? 89 0B 89 1D ?? ?? ?? ?? 8B DE E9 C0 00 00 00 FF D7 83 3D ?? ?? ?? ?? FF 74 08 39 05 ?? ?? ?? ?? 74 19 6A 01 68 A7 00 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 80 7E 55 00 74 05 E8 ?? ?? ?? ?? FF D7 83 3D ?? ?? ?? ?? FF "
        "74 08 39 05 ?? ?? ?? ?? 74 19 6A 01 68 BC 00 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 80 7E 56 00 74 23 56 E8 ?? ?? ?? ?? 83 C4 04 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 68 ?? ?? ?? ?? C6 46 56 00 FF 15 ?? ?? ?? ?? 8B 0B 8B C3 85 C9 "
        "74 14 8B C1 8B 48 04 85 C9 74 21 8B C1 8B 48 04 85 C9 75 F7 EB 16 8B 4B 08 3B 19 75 09 8B C1 8B 49 08 3B 01 74 F7 39 08 74 02 8B C1 8B D8 81 FB ?? ?? ?? ?? 0F 85 8C FE FF FF 8B 35 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D6 68 ?? ?? ?? ?? FF D6 5F 5E 5B C3");
        auto word = [&](int at) { return *(U8**)(f + at); }; if (f && word(0x51) == word(0xE2) && word(0x51) == word(0x1CA) && word(0x4B) == word(0x51) + 4 && word(0x43) == word(0x1DB) && word(0x43) == word(0x17B) && word(0x3C) == word(0x1E2) && inside(word(0x51), 16) && inside(word(0x3C), 24) && inside(word(0x43), 24)) {
            int n = 0; Text t[8]; for (int i = 0, k = texts(m, t, 8); i < k; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f && !n++) g_call = {p, (void*)onGroups, f};
            if (n == 1 && same(g_call.at - 11, "FF 15 ?? ?? ?? ?? A3 ?? ?? ?? ?? E8 ?? ?? ?? ?? FF 0D ?? ?? ?? ?? 75 0A C7 05")) { g_was = (void (*)())f; g_lock[0] = (CRITICAL_SECTION*)word(0x3C); g_lock[1] = (CRITICAL_SECTION*)word(0x43); g_tree = (ahead::Node*)word(0x51); found = true; } } }
    snprintf(why, size, found ? "the way through all groups was found" : NOT_FOUND); return found;
}
static bool set(bool on) { if (on) { g_memory.n = 0; if (patch::lead(g_call)) return true; } bool ok = patch::undo(g_call); return patch::quiet() && ok && !on; }
static int tell(char* o, int size) { // since the last time
    static LONGLONG s[2]; static unsigned n[2], f, w; double ms[2]; LARGE_INTEGER q; QueryPerformanceFrequency(&q); for (int i = 0; i < 2; i++) { LONGLONG v = g_sum[i]; unsigned k = g_n[i]; ms[i] = k != n[i] ? (v - s[i]) * 1e3 / q.QuadPart / (k - n[i]) : 0; s[i] = v; n[i] = k; }
    unsigned a = g_frames, b = g_own, d = a - f, e = b - w; f = a; w = b; return snprintf(o, size, "%d groups, once through %.3f ms without, %.3f ms with; the client had to go itself in %u of %u frames", g_memory.n, ms[0], ms[1], e, d);
}
} }
