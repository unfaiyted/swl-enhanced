// lumps: every frame the client works out for each fixed thing how much detail it needs at its distance, and orders the meshes of the new step. Usually about 7 change in a frame, but when running into a new part up to 600 at once: 2 ms for ordering and 10 ms for taking them in, in one frame.
// With this a frame has a share (lumps.h). What is over it keeps its step, and the client asks again at its next look by itself, as it still sees the difference. Nothing is remembered by us.
// Only for what is in the picture already, with more or less detail. What is not there yet, and what is to go, passes at once: this way also carries treasures and other things to click on, what figures hold, and models of spells, and none of it may appear later than without us. Characters do not come here at all: they have nobody to order meshes from, and the client is then not even asked by us.
// Ours stand at two calls: the look at all things, to know where a frame begins, and the look at one. For that one call we put ourselves in the place of the one who orders its meshes, so we hear the step the client has chosen; then we pass it on, or give the thing its old step back.
#pragma once
#include "lumps.h"
namespace tweak { namespace lumped {
using patch::U8; typedef __attribute__((stdcall, regparm(1))) void (*Look)(char* thing, float dist, float size); typedef __attribute__((thiscall)) bool (*Order)(void* who, int step); // the thing comes in eax
enum { SHOWN = 0x29, HAD = 0x2A, WHO = 0x2C }; // of a thing: the step in the picture, the step asked for last, who orders its meshes
static patch::Call g_call[2]; static Look g_look; static void (*g_all_)(); static ::lumps::Share g_s; static bool g_in; static int g_step; // the last three only on the thread that looks
static volatile unsigned g_new, g_changed, g_gone, g_late, g_frames, g_most, g_lump; static volatile double g_long;
static __attribute__((thiscall)) bool hear(void*, int step) { g_step = step; return true; } static void* g_ears[] = {(void*)hear}; static void* g_we[] = {g_ears};
static __attribute__((stdcall, regparm(1))) void onOne(char* t, float dist, float size) {
    void*& who = *(void**)(t + WHO); void* w = who; if (!g_in) { patch::In in; return g_look(t, dist, size); } if (!w) return g_look(t, dist, size); // the first: a look that began before we were there
    int had = (signed char)t[HAD], shown = (signed char)t[SHOWN]; enum { NONE = 1000 }; g_step = NONE; who = g_we; g_look(t, dist, size); who = w; int step = g_step; if (step == NONE) return; // as before
    if (!g_s.take(step, had, shown)) { t[HAD] = (char)had; return; }
    if (step < 0) g_gone = g_gone + 1; else if (::lumps::Share::free(step, had, shown)) g_new = g_new + 1; else g_changed = g_changed + 1; (*(Order**)w)[0](w, step);
}
static void onAll() {
    patch::In in; LARGE_INTEGER a, b, f; QueryPerformanceCounter(&a); g_in = true; g_all_(); g_in = false; QueryPerformanceCounter(&b); QueryPerformanceFrequency(&f); double ms = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; if (ms > g_long) g_long = ms;
    unsigned left = g_s.left, took = g_s.took; if (left) { g_late = g_late + left; g_frames = g_frames + 1; if (left > g_most) g_most = left; } if (took > g_lump) g_lump = took; g_s.end();
}
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* one = only(m, "F3 0F 59 D2 F3 0F 11 54 24 04 8B C6 F3 0F 11 04 24 E8 ?? ?? ?? ?? 5F 8B E5 5D 8B E3 5B C2 04 00"); // the look at one thing, at the end of the way to it from the camera
        U8* all = only(m, "0F 82 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 ?? 3B 83 78 74 01 74 35"); U8 *f = one ? target(one + 17) : 0, *g = all ? target(all + 6) : 0; // the look at all. The ?? is the byte "checks" changes
        ok = f && g && inside(f, 0x170) && same(f, "55 8B EC 51 53 56 8B F0 A1") && same(f + 0x138, "3A 5E 2A 74 21 8B 4E 2C 88 5E 2A 85 C9 75 0D E8 ?? ?? ?? ?? 5F 5E 5B 59 5D C2 08 00 8B 11 8B 12 0F BE C3 50 FF D2 5F 5E 5B 59 5D C2 08 00") // another step than before? Note it, and tell the one who orders, or else change at once
            && inside(g, 16) && same(g, "55 8B EC 83 EC 14 53 8B 1D")
            && only(m, "80 BE 29 02 00 00 FF 75 63 A1") && only(m, "83 BE 2C 02 00 00 00 8A 86 2A 02 00 00 88 86 29 02 00 00 74 0C"); // when meshes have come: was nothing in the picture, then show it; and now the step asked for last is the one in the picture. That is what SHOWN means to us
        if (ok) { g_call[0] = {all + 6, (void*)onAll, g}; g_call[1] = {one + 17, (void*)onOne, f}; g_all_ = (void (*)())g; g_look = (Look)f; } }
    snprintf(why, size, ok ? "the look at all things was found" : "this client is not as expected"); return ok;
}
static bool set(bool on) {
    using namespace patch; if (on) { g_s = {}; g_new = g_changed = g_gone = g_late = g_frames = g_most = g_lump = 0; g_long = 0; if (lead(g_call[0]) && lead(g_call[1])) return true; undo(g_call[1]); undo(g_call[0]); quiet(); return false; }
    bool ok = undo(g_call[1]); ok = undo(g_call[0]) && ok; return quiet() && ok;
}
static int tell(char* o, int size) { // since the last time
    int n = snprintf(o, size, "%u things came into the picture, %u changed their step, %u let go; in %u frames %u put off, at most %u at once; most in one frame %u, longest look at all %.1f ms", g_new, g_changed, g_gone, g_frames, g_late, g_most, g_lump, g_long);
    g_new = g_changed = g_gone = g_late = g_frames = g_most = g_lump = 0; g_long = 0; return n;
}
} }
