// How long the list is that the main thread walks through for every Flash window in every frame (at 0x124B120, 8.7 % of that thread in our measurement). If it grows while you play, it is a reason for falling frame rates.
// Two stand here, each by its own bit: the count for perf.csv, and the switch `walk` (t_walk.h). Only counted, nothing is changed: the call just before the walk leads through here, on the client's own thread, so nobody else has the list in hands. The client goes through the same entries a moment later.
#pragma once
#include "patch.h"
namespace flash {
enum { FIRST = 0x3158, END = 0x3154 - 8, NEXT = 0xC, MOST = 64, FAR_TOO_LONG = 4000000 };
static patch::Call g_call; static bool g_on; enum { COUNTS = 1, WALK = 2 }; static int g_users; static struct { void* movie; int count; } g_seen[MOST]; static volatile LONG g_n, g_busy; extern "C" { void* swlpad_perfWas; volatile LONG swlpad_perfAsk; void (*swlpad_perfList)(char* movie); void swlpad_perfCount(char*) __asm__("_swlpad_perfCount"); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_perfCount(char* movie) {
    LONG ask = swlpad_perfAsk; if (ask & WALK && swlpad_perfList) swlpad_perfList(movie); if (!(ask & COUNTS)) return;
    if (InterlockedCompareExchange(&g_busy, 1, 0)) return; int n = g_n, i = 0; while (i < n && g_seen[i].movie != movie) i++;
    if (i == n && n < MOST) { int k = 0; for (char *p = *(char**)(movie + FIRST), *e = movie + END; p && p != e && k < FAR_TOO_LONG; p = *(char**)(p + NEXT)) k++; g_seen[n].movie = movie; g_seen[n].count = k; g_n = n + 1; } g_busy = 0;
}
__attribute__((naked)) static void onWalk() { __asm__("cmpl $0,_swlpad_perfAsk; je 1f; " PATCH_IN PATCH_SAVE "pushl %ecx; call _swlpad_perfCount; addl $4,%esp; " PATCH_LOAD PATCH_OUT "1: jmp *_swlpad_perfWas"); }
static bool find() {
    using namespace patch; static bool looked; if (looked) return g_call.at != 0; looked = true; U8* p = only(tweak::client(), "89 BB 40 31 00 00 8B CB E8 ?? ?? ?? ?? 6A 00 8B 4B 0C 8B 11 8B 42 08 FF D0 8B B3 58 31 00 00 8D BB 54 31 00 00 8D 9B 00 00 00 00 85 FF 74 05 8D 47 F8 EB 02 33 C0 3B F0 74 15 F6 86 98 00 00 00 80 74 07 8B CE E8 ?? ?? ?? ?? 8B 76 0C EB DC");
    U8* f = p ? target(p + 8) : 0; if (!f || !same(f, "53 56 57 8B F9 83 7F 10 00")) return false; g_call = {p + 8, (void*)onWalk, f}; swlpad_perfWas = f; return true;
}
static bool use(int who, bool on) { // on the addon's own thread. The call leads through here as long as one of them wants it
    if (on) { if (!find() || (!g_users && !patch::lead(g_call))) return false; g_users |= who; if (who == WALK) InterlockedOr(&swlpad_perfAsk, WALK); return true; }
    InterlockedAnd(&swlpad_perfAsk, ~who); if (!(g_users & who)) return true; g_users &= ~who; if (!g_users) patch::undo(g_call); return patch::quiet();
}
static bool start() { return g_on = use(COUNTS, true); }
struct Seen { int movies = -1, entries = 0, longest = 0; }; // movies -1: not known
static Seen count(HANDLE end) { // about a third of a second, from the addon's thread
    Seen s; if (!g_on) return s; g_n = 0; InterlockedOr(&swlpad_perfAsk, COUNTS); WaitForSingleObject(end, 300); InterlockedAnd(&swlpad_perfAsk, ~COUNTS); for (int i = 0; i < 20 && g_busy; i++) Sleep(5);
    s.movies = g_n; for (int i = 0; i < s.movies; i++) { s.entries += g_seen[i].count; if (g_seen[i].count > s.longest) s.longest = g_seen[i].count; } return s;
}
static bool stop() { if (!g_on) return true; g_on = false; return use(COUNTS, false); }
}
