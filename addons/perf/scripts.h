// The scripts of all Flash windows, the client's and ours: how long they took in each frame, and how many steps ran in it. The client's own "Scaleform Time" (c_flash_ms, flash_ms) is only the drawing of the interface; the scripts are inside the time of the main thread and counted nowhere. In the raid of 2026-12-31 they were 35% of what the main thread did in slow frames, while that column said 4 ms.
// Two calls are led through us, both on the main thread: the one that plays all windows (0x4211CA > 0xB16950, once a frame), and one inside a window's turn that comes once after every step (0x124B00D > 0x123E330). After a long frame a window makes up for up to two steps more, so three run in one frame (docs/client/uicode.md, E1). Only for a recording.
#pragma once
extern "C" { void *swlpad_playWas, *swlpad_stepWas; volatile LONG swlpad_playIn; }
namespace scripts {
struct Turn { LONGLONG end; unsigned us; int steps; }; enum { MANY = 1024, WINDOWS = 8 }; static Turn g_ring[MANY]; static volatile LONG g_head; // one for each frame of the main thread. steps: of the window with the most
static patch::Call g_play, g_step; static LARGE_INTEGER g_from; static struct { void* who; int n; } g_of[WINDOWS];
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_playBefore() { memset(g_of, 0, sizeof g_of); QueryPerformanceCounter(&g_from); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_playAfter() { static LONGLONG each; if (!each) { LARGE_INTEGER f; QueryPerformanceFrequency(&f); each = f.QuadPart; } LARGE_INTEGER t; QueryPerformanceCounter(&t); int n = 0; for (auto& w : g_of) if (w.n > n) n = w.n; LONG h = g_head; g_ring[h & (MANY - 1)] = {t.QuadPart, (unsigned)((t.QuadPart - g_from.QuadPart) * 1000000 / each), n}; InterlockedExchange(&g_head, h + 1); }
extern "C" __attribute__((used, fastcall)) void swlpad_stepNote(void* w) { for (auto& o : g_of) { if (!o.who) o.who = w; if (o.who == w) { o.n++; return; } } }
__attribute__((naked)) static void onPlay() { __asm__("lock; incl _swlpad_playIn; " PATCH_SAVE "call _swlpad_playBefore; " PATCH_LOAD "pushl 4(%esp); call *_swlpad_playWas; " PATCH_SAVE "call _swlpad_playAfter; " PATCH_LOAD "lock; decl _swlpad_playIn; ret $4"); } // edi: the windows; the time on the stack
__attribute__((naked)) static void onStep() { __asm__(PATCH_IN PATCH_SAVE "call @swlpad_stepNote@4; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_stepWas"); } // ecx: the window
static bool hook() {
    using namespace patch; if (g_play.at) return true; HMODULE m = tweak::client(); U8 *a = only(m, "F3 0F 10 44 24 18 51 8D 7E 04 F3 0F 11 04 24 E8 ?? ?? ?? ?? F3 0F 10 44 24 18 51 F3 0F 11 04 24 56 E8"), *b = only(m, "89 BB 40 31 00 00 8B CB E8 ?? ?? ?? ?? 8B 83 08 02 00 00 85 C0 74 07 48"); U8 *f = a ? target(a + 15) : 0, *g = b ? target(b + 8) : 0;
    if (!f || !g || !same(f, "55 8B EC 51 80 BF 80 00 00 00 00 56 75 62") || !same(g, "53 56 57 8B F9 83 7F 10 00 74 6F")) return false; swlpad_playWas = f; swlpad_stepWas = g; g_step = {b + 8, (void*)onStep, g}; g_play = {a + 15, (void*)onPlay, f}; if (!lead(g_step)) { g_play.at = 0; return false; } if (!lead(g_play)) { undo(g_step); g_play.at = 0; return false; } return true;
}
static bool unhook() { if (!g_play.at) return true; patch::undo(g_play); patch::undo(g_step); g_play.at = 0; return patch::quiet(swlpad_playIn) && patch::quiet(); }
struct Sum { double ms = 0; int steps = 0; }; // steps: the most in one turn
static Sum in(LONGLONG from, LONGLONG to, LONGLONG freq) { Sum s; LONG h = g_head; for (LONG i = std::max(0L, h - 400); i < h; i++) { const Turn t = g_ring[i & (MANY - 1)]; LONGLONG a = std::max(from, t.end - (LONGLONG)t.us * freq / 1000000), b = std::min(to, t.end); if (b <= a) continue; s.ms += (b - a) * 1000. / freq; s.steps = std::max(s.steps, t.steps); } return s; } // what of it lies in this stretch of time
}
