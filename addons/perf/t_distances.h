// distances: every frame the client goes through up to 5,000 fixed things and works out how much detail each needs at its distance. The sums are few; about three quarters of the time it waits for memory: for the thing, then for its model, then for its list of distances, one thing after the other.
// The list of all things is a plain row of pointers. So we ask for what lies ahead before the client gets there: first the thing, some things later its model and its distances. The client reads all of it itself as before, and works out everything itself: nothing can come out differently.
// We read from a thing ahead only if the client will read it in this very pass: up to the end of the list, and no more than its 5,000. What a thing points to is only asked for (prefetch), and that cannot go wrong at any address.
// Ours stands at the call for one thing, inside the pass. "lumps" stands at the call of the whole pass and at the end of the way to one thing, so the two do not meet.
#pragma once
#include <xmmintrin.h>
namespace tweak { namespace distances {
using patch::U8; struct World { int a; void* viewers; int nViewers, c; void* b; char** list; int n, room; void* d; char** list2; int n2, room2, turn; }; static_assert(offsetof(World, list) == 0x14 && offsetof(World, n) == 0x18 && offsetof(World, turn) == 0x30, "as the client has it");
enum { FAR_ = 64, NEAR_ = 32, AT_ONCE = 5000, MODEL = 0, KIND = 0x16C, BORDERS = 0x40, COARSE = 0x44, LONG_ = 0x50 }; // of a thing: its model, its list of distances and how many; of the model: what kind it is
static patch::Call g_call; static int g_far, g_near; // how far we have asked. Only the thread that draws comes here, so a plain count of who is inside will do
extern "C" { volatile LONG swlpad_distIn; void* swlpad_distWas; __attribute__((used)) void swlpad_distAsk(const World* w, int i) {
    int end = w->n; if (end > w->turn + AT_ONCE) end = w->turn + AT_ONCE; int far_ = i + FAR_ < end ? i + FAR_ : end, near_ = i + NEAR_ < end ? i + NEAR_ : end; char* const* l = w->list;
    if (g_far < i || g_far > i + FAR_ + 1) g_far = i; if (g_near < i || g_near > i + FAR_ + 1) g_near = i; // a new pass
    for (; g_far < far_; g_far++) { const char* t = l[g_far]; _mm_prefetch(t, _MM_HINT_T0); _mm_prefetch(t + LONG_ - 1, _MM_HINT_T0); }
    for (; g_near < near_; g_near++) { const char* t = l[g_near]; _mm_prefetch(*(const char* const*)(t + MODEL) + KIND, _MM_HINT_T0); _mm_prefetch(*(const char* const*)(t + BORDERS) + ((signed char)t[COARSE] - 1) * 4, _MM_HINT_T0); }
} }
__attribute__((naked)) static void onThing() { __asm__("incl _swlpad_distIn; pushl %edi; pushl %ebx; call _swlpad_distAsk; addl $8,%esp; decl _swlpad_distIn; jmp *_swlpad_distWas"); } // the world in ebx, the number in the list in edi. The client's own changes eax, ecx and edx too
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "8B 36 F3 0F 10 46 20 0F 2E 05 ?? ?? ?? ?? 9F 89 75 F8 F6 C4 44 7A 09 47 89 7D FC E9 ?? ?? ?? ?? 53 E8 ?? ?? ?? ?? F3 0F 10 05 ?? ?? ?? ?? 0F 2F 46 30 76 E3"); // one thing: no size, then the next; else the call
        U8 *f = p ? target(p + 33) : 0, *g = p ? p - 0x67 : 0; ok = f && inside(g, 0x170) && same(g, "55 8B EC 83 EC 14 53 8B 1D ?? ?? ?? ?? 83 7B 08 00 56 57 0F 84 ?? ?? ?? ?? 8B 7B 30") && same(g + 0x24, "8D 87 88 13 00 00") && same(g + 0x3A, "3B 7B 18 0F 8D") && same(g + 0x43, "8B 73 14 8D 04 BD 00 00 00 00") // the list, how many, from where on and up to where
            && same(f, "53 8B DC 83 EC 08") && inside(f, 0x150) && same(f + 0x132, "8B C6"); U8* s = ok && f[0x139] == 0xE8 ? only(m, "F7 83 6C 01 00 00 00 00 00 10 74 0A F3 0F 10 05") : 0; ok = s && inside(s, 0xE8) && same(s - 0x4F, "55 8B EC 51 53 56 8B F0 A1") && same(s + 0x35, "8A 5E 44") && same(s + 0xB1, "8B 46 40 0F BE D3 8D 7C 90 FC"); // the look at one: its model, how many distances, and the distances. Not found by the call to it, as "lumps" may stand there
        if (ok) { g_call = {p + 33, (void*)onThing, f}; swlpad_distWas = f; } }
    snprintf(why, size, ok ? "the way through all things was found" : NOT_FOUND); return ok;
}
static bool set(bool on) { if (on) { g_far = g_near = 0; return patch::lead(g_call); } bool ok = patch::undo(g_call); return patch::quiet(swlpad_distIn) && ok; }
} }
