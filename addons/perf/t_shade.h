// shade, lampfar: figures are left out of the shadows of lamps, if these shadows are not in the picture (shade: nothing to be seen) or far away (lampfar: a look).
// A lamp with shadows has a picture of what stands still, which the client keeps. If people or animals are near the lamp, it copies that picture in every frame, for all six directions, and draws every one of them into it, also those behind the camera. If nobody is left, the client itself leaves out the whole copy and takes the picture it has.
// We stand in the class table of these lamps, before the function that gathers who is to be drawn, and take out of its six lists afterwards. Only for this one kind of question (nobody but figures); the pictures that are kept are gathered as ever.
// The lists live only until the lamp is drawn, on the same thread. The change of the table is one aligned pointer, so a thread sees either the client's function or ours.
#pragma once
#include "shade.h"
namespace tweak { namespace shades {
using patch::U8; enum { UNSEEN = 1, AWAY = 2, LOOK_ON = 4, FACES = 6, FIGURES = 0x110 }; // the last bit: only count, for `passes`
typedef __attribute__((thiscall)) bool (*Gather)(char* lamp, int without, int only); struct List { char** at; unsigned n, room; void* table; }; // the next list begins with its table
static_assert(sizeof(List) == 16, "as the client has it"); static Gather g_was; static void** g_slot; static List* g_lists; static const float* g_view; static volatile LONG g_on, g_here; static shade::Far g_far;
enum { LAMPS, SPARED, DRAWN, LEFT, FAROFF, ODD, SUMS }; static volatile unsigned g_n[SUMS]; struct Sum { unsigned n[SUMS]; }; // only for the log. They only grow, on the drawing thread; everybody who reads them keeps his own last values
static Sum since(Sum& then) { Sum d; for (int i = 0; i < SUMS; i++) { unsigned v = g_n[i]; d.n[i] = v - then.n[i]; then.n[i] = v; } return d; }
struct Here { Here() { InterlockedIncrement(&g_here); } ~Here() { InterlockedDecrement(&g_here); } }; static bool left() { Sleep(50); for (int i = 0; i < 200; i++) { if (!g_here) { Sleep(20); return true; } Sleep(5); } return false; } // as in t_texlod.h
static bool sift(char* lamp, LONG on) { // true: somebody is left
    bool act = on & (UNSEEN | AWAY); if (!act) on |= UNSEEN; // only looking: count what `shade` would do
    shade::View v = shade::view(g_view); const float* l = (const float*)(lamp + 0x50); shade::V at = {l[0], l[1], l[2]}; float radius = *(float*)(lamp + 0x60); if (!v.ok || !shade::lampIn(v, at, radius)) { g_n[ODD] = g_n[ODD] + 1; return true; } // the client only asks for lamps that light something in the picture. If this one does not, it is another camera than we think
    struct Seen { char* who; bool out; } seen[64]; int known = 0; bool any = false; unsigned out = 0, all = 0, away = 0;
    for (int f = 0; f < FACES; f++) { List& s = g_lists[f]; unsigned keep = 0; if (!s.at) continue; for (unsigned i = 0; i < s.n; i++) { char* o = s.at[i]; if (!o) { s.at[keep++] = o; any = true; continue; } int k = 0; while (k < known && seen[k].who != o) k++; bool gone;
            if (k < known) gone = seen[k].out; else { const float* box = (const float*)(o + 0x70); bool hidden = !shade::reaches(v, box, at, radius), distant = on & (AWAY | LOOK_ON) && g_far.ask(v, box, (uintptr_t)o, 30); gone = (hidden && on & UNSEEN) || (distant && on & AWAY); away += distant && !hidden; if (known < 64) seen[known++] = {o, gone}; }
            all++; out += gone; if (!gone || !act) s.at[keep++] = o; if (!gone) any = true; } s.n = keep; }
    g_n[LAMPS] = g_n[LAMPS] + 1; g_n[DRAWN] = g_n[DRAWN] + all; g_n[LEFT] = g_n[LEFT] + out; g_n[FAROFF] = g_n[FAROFF] + away; if (!any) g_n[SPARED] = g_n[SPARED] + 1; return any || !act;
}
__attribute__((thiscall, force_align_arg_pointer)) static bool onGather(char* lamp, int without, int only) { Here here; bool some = g_was(lamp, without, only); LONG on = g_on; return some && on && !without && only == FIGURES ? sift(lamp, on) : some; }
static bool find() {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); void** t = vtable(m, ".?AVOmnidirectionalShadowmap_c@@"); U8* f = t && inside(t, 16) ? (U8*)t[2] : 0;
        U8* c = only(m, "56 57 68 ?? ?? ?? ?? B9 ?? ?? ?? ?? 8D B5 90 FE FF FF E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 2B 0D ?? ?? ?? ?? 33 C0 C1 F9 03"); // where the particles are held against the picture: the camera of the frame
        if (f && c && code(f, 0x330) && same(f, "55 8B EC 83 E4 F0 81 EC 24 02 00 00 53 8B 5D 08 56 57 85 DB 75 31 81 7D 0C 10 01 00 00 75 28 F3 0F 10 41 60 8D 71 60 83 C1 50") && same(f + 0x198, "C7 44 24 1C ?? ?? ?? ?? BB ?? ?? ?? ?? C7 44 24 14 06 00 00 00") && same(f + 0x299, "39 74 24 24 76 67 8B 0D") && same(f + 0x2C4, "8D 4F 70") && same(f + 0x306, "8B 53 04 01 54 24 18 83 44 24 1C 40 83 C3 10 FF 4C 24 14 0F 85") && same(f + 0x31F, "33 C0 39 44 24 18 5F 5E 0F 95 C0 5B 8B E5 5D C2 08 00")
            && inside(*(void**)(f + 0x1A1), 96) && inside(*(void**)(c + 8), 64)) { g_lists = *(List**)(f + 0x1A1); g_view = *(const float**)(c + 8); g_was = (Gather)f; g_slot = t + 2; } } return g_was != 0;
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok; }
static bool put(bool on) { DWORD o; if (!VirtualProtect(g_slot, 4, PAGE_READWRITE, &o)) return false; void *a = (void*)onGather, *b = (void*)g_was; bool ok = InterlockedCompareExchangePointer(g_slot, on ? a : b, on ? b : a) == (on ? b : a); VirtualProtect(g_slot, 4, o, &o); return ok; }
template <int BIT> static bool set(bool on) { // on our own thread, like all of them
    if (on) { if (!g_on && !put(true)) return false; g_on = g_on | BIT; return true; } g_on = g_on & ~BIT; if (g_on) return true; bool ok = put(false); return left() && ok; }
template <int WHO> static int tell(char* o, int size) { static Sum then; Sum d = since(then); return snprintf(o, size, "lamps with figures %u, without after us %u, figures %u, left out %u, only for being far %u, other camera %u", d.n[LAMPS], d.n[SPARED], d.n[DRAWN], d.n[LEFT], d.n[FAROFF], d.n[ODD]); } // since the last time
} }
