// partrate: particle effects more than 20 m away are worked out every second frame, more than 45 m away every third. They are drawn in every frame, and below about 33 frames a second (far away 22) nothing is left out. This changes looks: far effects move in smaller numbers of steps.
// The client goes through all effects once a frame, on the thread that draws, and calls one function for each. We stand at this one call and may step over it, together with the two instructions after it that clear the time the effect has waited: the client then hands over all of it next time, as it does for effects out of sight.
// Nothing is shared with other threads: the list, the camera and the effects are the drawing thread's own at this point.
#pragma once
#include "threads.h"
namespace tweak { namespace partrate {
static patch::Call g_call; static unsigned* g_frame; static char** g_eye; static volatile unsigned g_seen, g_out;
extern "C" { void* swlpad_partWas; // where the client's function is
__attribute__((used, force_align_arg_pointer)) int swlpad_partOut(char* sys, float waited) { // 1: leave it out
    g_seen = g_seen + 1; char* c = *g_eye; if (!c || !threads::sitsOut(*g_frame, (unsigned)sys >> 4, waited, *(float*)(sys + 0x250), (float*)(c + 0x40), (float*)(sys + 0x100), (float*)(sys + 0x10C))) return 0; g_out = g_out + 1; return 1; } }
// eax: the effect, on the stack: the time. The client's function may change eax, ecx, edx and all xmm registers, so ours may too. 8 bytes further: past the clearing of the time
__attribute__((naked)) static void onUpdate() { __asm__(PATCH_IN "pushl %eax; pushl 8(%esp); pushl %eax; call _swlpad_partOut; addl $8,%esp; testl %eax,%eax; popl %eax; jz 1f; addl $8,(%esp); " PATCH_OUT "ret $4; 1: " PATCH_OUT "jmp *_swlpad_partWas"); }
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client();
        U8 *p = only(m, "8B 15 ?? ?? ?? ?? 8B 45 F8 2B 90 34 01 00 00 83 FA 01 76 0E F3 0F 10 46 04 0F 2F 05 ?? ?? ?? ?? 76 09 C6 45 FF 01 E9 ?? ?? ?? ?? F3 0F 10 80 14 01 00 00 0F 16 80 0C 01 00 00"), *e = only(m, "51 F3 0F 11 04 24 E8 ?? ?? ?? ?? 8B 1D ?? ?? ?? ?? F3 0F 10 43 40 8D 43 40"); // the walk through the effects, and where the camera is
        if (p && e && inside(p, 0x150) && same(p + 0x41, "F3 0F 10 80 08 01 00 00 0F 16 80 00 01 00 00") && same(p + 0x12D, "80 7D FF 00 74 1B F3 0F 10 46 04 8B 45 F8 51 F3 0F 11 04 24 E8 ?? ?? ?? ?? 0F 57 C0 F3 0F 11 46 04 8B 45 F4 40")) { U8 *at = p + 0x141, *f = target(at);
            if (f && same(f, "55 8B EC 83 E4 F0 83 EC 54 53 56 8B F0") && same(f + 0x136, "F3 0F 10 86 50 02 00 00 8B 96 4C 02 00 00") && inside(*(U8**)(p + 2)) && inside(*(U8**)(e + 13))) { g_call = {at, (void*)onUpdate, f}; g_frame = *(unsigned**)(p + 2); g_eye = *(char***)(e + 13); swlpad_partWas = f; } } }
    snprintf(why, size, g_call.at ? "the walk through the effects was found" : "this client is not as expected"); return g_call.at != 0;
}
static bool set(bool on) { if (on) { g_seen = g_out = 0; if (patch::lead(g_call)) return true; } patch::undo(g_call); bool back = patch::quiet() && patch::target(g_call.at) == g_call.was; return back && !on; } // the four bytes of the call lie in one line of 16, so a processor reads all of them old or all of them new
static int tell(char* o, int size) { unsigned a = g_seen, r = g_out; return snprintf(o, size, "seen %u, left out %u", a, r); }
} }
