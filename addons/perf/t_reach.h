// reach: how far around the camera must everything be exactly as in the client alone? For lumps and margin, which put off steps of detail. A thing's outline differs from step to step (its bounds are made from the meshes it holds, 0xCDAA10 and 0xCDB3A0), and the search for the visible, and through it the crosshair, go by that outline: see "The rule about who is seen" in docs/performance.md.
//  - The limit: from the camera to the character, and from there as far as somebody can be aimed at, and a reserve (reach.h). The crosshair of the client looks TWK_Selection_Radius + 5 m + a value of the character (0x5C0) far (0xAB09B5), our own targeting 45.
//  - The camera and the character come from the main thread: in every turn the client asks there whether the camera stands in the character we play (0x4D6192). We only look at what is handed over, and ask for that one value as the crosshair does itself in every turn.
//  - Not asked within the last turns (a scene, a loading screen, another kind of camera), or numbers that make no sense: not known, and then lumps and margin do nothing.
#pragma once
#include "reach.h"
#include "t_pointer.h"
extern "C" { void* swlpad_reachWas; }
namespace tweak { namespace reaching {
typedef unsigned U; struct Known { U turn; float eye[3], camera, aim; }; enum { FRESH = 2, STAT = 0x5C0, GET = 0xB4 / 4 }; // turns: the drawing thread is one behind
static patch::Call g_call; static const float *g_radius, *g_more; static volatile LONG g_seq; static Known g_known; // g_seq: odd while it is written
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_reachSee(char* who, const float* eye) {
    Known k = {*pointer::g_turn, {eye[0], eye[1], eye[2]}, -1, -1}; const char* m = *(const char* const*)(who + 0x20);
    if (m) { auto p = (const float*)(m + 0x38); float x = p[0] - eye[0], y = p[1] - eye[1], z = p[2] - eye[2]; k.camera = __builtin_sqrtf(x * x + y * y + z * z); typedef __attribute__((thiscall)) float (*Get)(void*, int, int); float more = (*(Get**)who)[GET](who, STAT, 0); k.aim = *g_radius + *g_more + more; }
    InterlockedIncrement(&g_seq); g_known = k; InterlockedIncrement(&g_seq);
}
__attribute__((naked)) static void onEye() { __asm__(PATCH_IN PATCH_SAVE "pushl 164(%esp); pushl %esi; call _swlpad_reachSee; addl $8,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_reachWas"); } // the character in esi, the place of the camera on the stack
static bool now(Known& k) { for (int i = 0; i < 100; i++) { LONG s = g_seq; if (!(s & 1)) { __sync_synchronize(); k = g_known; __sync_synchronize(); if (g_seq == s) return s && *pointer::g_turn - k.turn <= FRESH; } YieldProcessor(); } return false; }
static bool isAsk(patch::U8* f) { // "is the camera in this one": it asks for two bones and the place of the character, +0x20 -> +0x38
    using namespace patch; if (!f || !same(f, "55 8B EC 83 E4 F0 83 EC 2C 57 85 F6 75 19") || !same(f + 0x27, "6A 21 8B C6 8D 7C 24 14 E8") || !same(f + 0x37, "6A 23 8B C6 8D 7C 24 24 E8")) return false; U8* bone = target(f + 0x2F); if (!bone || !same(bone + 0x45, "E8")) return false; U8* place = target(bone + 0x45);
    return place && same(place, "55 8B EC 83 E4 F8 81 EC BC 00 00 00") && same(place + 0x1A, "83 7E 20 00 57 0F 85") && same(place + 0x118, "8B 8C 24 BC 00 00 00 8B 46 20 5F 33 CC 83 C0 38");
}
static bool can() {
    using namespace patch; static bool looked, ok; if (looked) return ok; looked = true; char w[96]; if (!pointer::can(w, sizeof w)) return false; HMODULE m = client(); // pointer finds the count of the turns
    U8* p = only(m, "55 8B EC 83 E4 F8 83 EC 08 56 57 8B F9 8B 0D ?? ?? ?? ?? 8B 01 8B 50 10 FF D2 8B 75 08 3B F0 74 4D 80 7E 24 00"); U8* c = p ? p + 0x72 : 0; // the character we play goes another way than all others
    U8* r = only(m, "F3 0F 10 05 ?? ?? ?? ?? F3 0F 58 05 ?? ?? ?? ?? 8B 82 B4 00 00 00 6A 00 68 C0 05 00 00 8B CE F3 0F 11 44 24"); if (!c || !same(c - 4, "8B 4D 0C 51 E8") || !isAsk(target(c)) || !r || !inside(*(void**)(r + 4)) || !inside(*(void**)(r + 12))) return false;
    g_radius = *(float**)(r + 4); g_more = *(float**)(r + 12); swlpad_reachWas = target(c); g_call = {c, (void*)onEye, target(c)}; return ok = true;
}
} }
