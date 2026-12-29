// spread: once a frame the client's drawing thread takes in the textures that have arrived from the disk: it unpacks each and makes its smaller sizes. It always takes all that wait, and then one frame is 7 to 18 ms longer.
// With this it stops after about 3 ms and goes on in the next frame. What waits is drawn as it is while the disk is still being read: with the small version of the texture. The order stays, and nothing is left out.
// Ours stand at two calls: the step of the frame, to know when it began, and the one that gives back the place of a finished texture in the queue. There the client is told that this was the last, by the very sign it looks for: the end of its list.
// Others in the client call the same function when they need everything at once. They are not on our clock and get everything, as before.
#pragma once
#include "spread.h"
extern "C" { void *swlpad_spreadStep, *swlpad_spreadFree; }
namespace tweak { namespace spreading {
static patch::Call g_call[2]; static ::spread::Budget g_b; static LONGLONG g_from, g_last; static volatile DWORD g_who; static bool g_left; static volatile unsigned g_took, g_frames, g_over, g_late; static volatile double g_long, g_one;
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1e3 / f.QuadPart; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_spreadBegin() { g_from = g_last = now(); g_left = false; g_who = GetCurrentThreadId(); }
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_spreadOver(void* next, char* manager) { // 1: enough for this frame
    if (g_who != GetCurrentThreadId()) return 0; LONGLONG t = now(); double one = ms(t - g_last), all = ms(t - g_from); g_last = t; g_took = g_took + 1; if (one > g_one) g_one = one; if (all > g_long) g_long = all;
    return g_left = g_b.stop(all, next != *(void**)(manager + 0x30));
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_spreadEnd() { g_who = 0; g_b.end(g_left); g_frames = g_frames + 1; if (g_left) { g_over = g_over + 1; if ((unsigned)g_b.late > g_late) g_late = g_b.late; } }
__attribute__((naked)) static void onStep() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_spreadBegin; " PATCH_LOAD "pushl 4(%esp); call *_swlpad_spreadStep; " PATCH_SAVE "call _swlpad_spreadEnd; " PATCH_LOAD PATCH_OUT "ret $4"); }
__attribute__((naked)) static void onFree() { __asm__(PATCH_IN "pushl 4(%esp); call *_swlpad_spreadFree; addl $4,%esp; " PATCH_SAVE "pushl %edi; pushl %ebx; call _swlpad_spreadOver; addl $8,%esp; testl %eax,%eax; " PATCH_LOAD "je 1f; movl 0x30(%edi),%ebx; 1: " PATCH_OUT "ret"); } // ebx: the next in the queue, edi: the manager
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "E8 ?? ?? ?? ?? 8B 1E 3B 77 30 74 19 8B 4E 04 89 19 8B 16 8B 46 04 56 89 42 04 E8 ?? ?? ?? ?? 83 C4 04 FF 4F 34 8B F3 3B 5F 30 75 9D 8B 44 24 14 85 C0 74 04 C6 40 14 01"); // takes one in, out of the queue with it, the next
        U8* q = only(m, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 8B 15 ?? ?? ?? ?? 52 E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 0F 31 2B 05"); // the step of the frame
        if (p && q) { U8 *f = p - 0x30A, *step = target(q + 17), *give = target(p + 26); ok = step == f && inside(f, 16) && same(f, "55 8B EC 83 E4 F8 83 EC 44 53 8B 1D") && give && inside(give, 8); if (ok) { g_call[0] = {q + 17, (void*)onStep, step}; g_call[1] = {p + 26, (void*)onFree, give}; swlpad_spreadStep = step; swlpad_spreadFree = give; } } }
    snprintf(why, size, ok ? "the queue was found" : "this client is not as expected"); return ok;
}
static bool set(bool on) {
    using namespace patch; if (on) { g_b = {}; g_who = 0; g_took = g_frames = g_over = g_late = 0; g_long = g_one = 0; if (lead(g_call[1]) && lead(g_call[0])) return true; undo(g_call[0]); undo(g_call[1]); quiet(); return false; }
    bool ok = undo(g_call[0]); ok = undo(g_call[1]) && ok; return quiet() && ok;
}
static int tell(char* o, int size) { int n = snprintf(o, size, "%u textures taken in, %u of %u frames left some for the next, at most %u in a row; longest step %.1f ms, longest single texture %.1f ms", g_took, g_over, g_frames, g_late, g_long, g_one); g_took = g_frames = g_over = g_late = 0; g_long = g_one = 0; return n; } // since the last time
} }
