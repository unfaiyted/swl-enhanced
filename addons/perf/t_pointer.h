// pointer: "what of the UI is under the mouse?" goes through everything the UI shows, in Flash. In every frame the client asks it three times for the same place, also when the mouse rests, and twice more for each message of the mouse. See docs/client/mainthread.md, 3, and housekeeping.md, 1.
//  - The first question (0xB1B78E) is always the client's own, so a window that opens or moves under a resting mouse is noticed as before. We write down what each movie of the UI answered.
//  - The second (0xB1B0B7) comes in the same function, a few lines on, with nothing of Flash in between: the same answer again.
//  - The third (0xB1E317) decides the shape of the pointer. A movie that was asked in this very turn of the main loop, about this very place, is not asked again. If a window opened in between, the pointer has the wrong shape for one frame; clicks and what is aimed at go by the first question.
// In one turn of 32 everything is asked all the same: that says what a question costs in the game, and whether an answer would have been another one.
#pragma once
extern "C" { void *swlpad_ptAll, *swlpad_ptOne; }
namespace tweak { namespace pointer {
typedef unsigned U; enum { MOVIES = 16, CHECK = 32 }; static patch::Call g_call[4]; static const volatile U* g_turn; // the client counts its turns itself
struct Seen { void* movie; bool yes; }; static struct { U turn, x, y; void* list; bool there, yes, writing; int n; Seen m[MOVIES]; } g_at; // the last first question. Only the main thread
static struct { U first, spared, checked, other, turns, last; long long ticks, asked; } g_sum; // ticks: of the questions that were asked although we knew, `checked` of them. asked: of the first ones
static long long clock() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static bool all(void* list, const U* place) { // the client's own function takes the list in edi
    U r; void* f = swlpad_ptAll; __asm__ volatile("pushl %2; call *%3" : "=a"(r), "+D"(list) : "S"(place), "b"(f) : "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return r & 0xFF;
}
typedef U(__fastcall* One)(const U*, void*);
static bool one(const U* place, void* movie) { return ((One)swlpad_ptOne)(place, movie) & 0xFF; }
static bool mine() { return GetCurrentThreadId() == g_main; }
static bool still(const U* place) { return g_at.there && g_at.turn == *g_turn && g_at.x == place[0] && g_at.y == place[1]; }
template <class F> static bool known(bool yes, F ask) { // we know the answer: give it, or check it every so often. By a count of our own: the client's number of the turn goes up by more than one, and was never a multiple of CHECK in 2 minutes of the game
    if (g_sum.turns % CHECK) { g_sum.spared++; return yes; } long long t = clock(); bool now = ask(); g_sum.ticks += clock() - t; g_sum.checked++; g_sum.other += now != yes; return now;
}
extern "C" __attribute__((used, force_align_arg_pointer)) U swlpad_ptFirst(void* list, const U* place) {
    if (!mine()) return all(list, place); g_at.there = false; g_at.n = 0; g_at.x = place[0]; g_at.y = place[1]; g_at.list = list; g_at.turn = *g_turn; if (g_sum.last != g_at.turn) { g_sum.last = g_at.turn; g_sum.turns++; }
    g_at.writing = true; long long t = clock(); g_at.yes = all(list, place); g_sum.asked += clock() - t; g_at.writing = false; g_at.there = true; g_sum.first++; return g_at.yes;
}
extern "C" __attribute__((used, force_align_arg_pointer)) U swlpad_ptSecond(void* list, const U* place) { return mine() && still(place) && g_at.list == list ? known(g_at.yes, [&] { return all(list, place); }) : all(list, place); }
extern "C" __attribute__((used, fastcall, force_align_arg_pointer)) U swlpad_ptMovie(const U* place, void* movie) { bool yes = one(place, movie); if (g_at.writing && mine() && g_at.n < MOVIES) g_at.m[g_at.n++] = {movie, yes}; return yes; }
extern "C" __attribute__((used, fastcall, force_align_arg_pointer)) U swlpad_ptShape(const U* place, void* movie) {
    if (mine() && still(place)) for (int i = 0; i < g_at.n; i++) if (g_at.m[i].movie == movie) return known(g_at.m[i].yes, [&] { return one(place, movie); }); return one(place, movie); // the first question stops at the first yes, so later movies may not have been asked
}
__attribute__((naked)) static void onFirst() { __asm__(PATCH_IN "pushl 4(%esp); pushl %edi; call _swlpad_ptFirst; addl $8,%esp; " PATCH_OUT "ret $4"); } // eax, ecx, edx and the xmm registers belong to whoever is called, here as in the client: it calls Flash
__attribute__((naked)) static void onSecond() { __asm__(PATCH_IN "pushl 4(%esp); pushl %edi; call _swlpad_ptSecond; addl $8,%esp; " PATCH_OUT "ret $4"); }
__attribute__((naked)) static void onMovie() { __asm__(PATCH_IN "call @swlpad_ptMovie@8; " PATCH_OUT "ret"); }
__attribute__((naked)) static void onShape() { __asm__(PATCH_IN "call @swlpad_ptShape@8; " PATCH_OUT "ret"); }
static bool find() {
    using namespace patch; HMODULE m = client(); U8* a = only(m, "8B 3D ?? ?? ?? ?? 53 E8 ?? ?? ?? ?? 80 7E 68 00 8B 4E 70 88 44 24"); U8* b = only(m, "8D 4D BC 8D 7E 04 51 E8 ?? ?? ?? ?? 84 C0 0F 94 45 DB 85 F6 74"); U8* c = only(m, "8B 75 F0 8B 7E 4C 3B 7E 50 74 16 8B 17 8D 4D D8 E8 ?? ?? ?? ?? 84 C0 75 2C 83 C7 04 3B 7E 50 75 EA");
    U8* t = only(m, "BE ?? ?? ?? ?? E8 ?? ?? ?? ?? F6 05 ?? ?? ?? ?? 01 75 19 83 0D ?? ?? ?? ?? 01 E8 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 04 8B 4C 24 20"); if (!a || !b || !c || !t) return false; U8 *f = target(a + 7), *k = target(t + 5); // k: a turn begins, the clock in esi
    if (!f || target(b + 7) != f || !same(f, "55 8B EC 51 8B 07 8B 50 20 53 8B 5D 08 56 8B CF FF D2 84 C0 74 1F 8B 77 48 3B 77 4C 74 17 8B FF 8B 16 8B CB E8 ?? ?? ?? ?? 84 C0 75 11 83 C6 04 3B 77 4C 75 EB 32 C0 5E 5B 59 5D C2 04 00 5E B0 01 5B 59 5D C2 04 00")) return false;
    U8* o = target(f + 0x24); if (!o || target(c + 16) != o || !same(o, "55 8B EC 83 EC 5C A1 ?? ?? ?? ?? 33 C5 89 45 FC 53 56 33 C0 57 89 45 C0 89 45 C4 8B F2 68")) return false;
    if (!k || !same(k, "55 8B EC 83 E4 F8 83 EC 08 53 57 39 35") || !same(k + 0x23, "FF 46 38") || !inside(*(U8**)(t + 1), 0x3C)) return false; g_turn = (U*)(*(U8**)(t + 1) + 0x38);
    swlpad_ptAll = f; swlpad_ptOne = o; g_call[0] = {f + 0x24, (void*)onMovie, o}; g_call[1] = {a + 7, (void*)onFirst, f}; g_call[2] = {b + 7, (void*)onSecond, f}; g_call[3] = {c + 16, (void*)onShape, o}; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok; }
static bool set(bool on) { using namespace patch; if (on) { memset(&g_sum, 0, sizeof g_sum); g_at.there = false; bool ok = true; for (auto& c : g_call) ok &= lead(c); if (ok) return true; } bool ok = true; for (int i = 4; i--;) ok &= undo(g_call[i]); return quiet() && ok && !on; } // each call alone is right too: an answer is only used if it was written down
static int tell(char* o, int size) { // since the last time
    auto s = g_sum; memset(&g_sum, 0, sizeof g_sum); g_sum.last = s.last; LARGE_INTEGER f; QueryPerformanceFrequency(&f); double ms = 1e3 / f.QuadPart, each = s.checked ? s.ticks * ms / s.checked : 0, n = s.turns ? s.turns : 1;
    return snprintf(o, size, "%.2f questions a turn left out, worth %.3f ms a turn; the first ones take %.3f; of %u asked all the same %u had another answer", s.spared / n, s.spared / n * each, s.asked * ms / n, s.checked, s.other);
}
} }
