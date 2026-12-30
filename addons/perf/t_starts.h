// starts: only counts. In one turn of its main thread the client hands about 100 files to its loaders; what is wanted beyond that waits in a second queue until the next turn. If that turn is long, as at a change of zone, the loaders could be done with their 100 and have nothing to do while files wait. This says how often that queue is used and what the loaders do meanwhile, nothing else.
//  - Into the queue: the two calls of 0x950510. Out of it: the call at 0x94A9A8. A loader's work on one file: the call at 0x976B57.
//  - How many wait is the queue's own number (taken in, less taken out), so it is right also if this is switched on in between. Work that had begun before is not seen.
//  - "Nothing to do" is time in which files wait and no loader has one. A loader that has been told but has not woken yet counts as having nothing to do.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_startsIn, *swlpad_startsOut, *swlpad_startsWork; }
namespace tweak { namespace starts {
using patch::U8; typedef long long L;
struct Seen { unsigned files, times, most; L wait, longest, idle, busy; }; // files that had to wait; how often the queue filled; the most at once; how long some waited, in all and at a time; of that without any loader at work; the time of all loaders at work meanwhile, added up
struct Sum { Seen s; int waiting, busy; L last, since; // the client's threads tell us under a lock of a few steps
    void pass(L now) { L d = now - last; last = now; if (d <= 0 || !waiting) return; s.wait += d; s.busy += d * busy; if (!busy) s.idle += d; }
    void queue(int n, L now) { pass(now); if (n < 0) n = 0; if (n && !waiting) { s.times++; since = now; } if (!n && waiting && now - since > s.longest) s.longest = now - since; waiting = n; if ((unsigned)n > s.most) s.most = n; }
    void work(int by, L now) { pass(now); busy += by; }
};
static Sum g_sum; static volatile LONG g_lock; static patch::Call g_call[4];
struct Hold { Hold() { while (InterlockedExchange(&g_lock, 1)) SwitchToThread(); } ~Hold() { InterlockedExchange(&g_lock, 0); } };
static volatile LONG g_work; struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } }; // loaders in our code, each for as long as it has a file. Not in patch::g_in, which every other switch waits for
static bool idle() { for (int i = 0; i < 80 && g_work; i++) Sleep(50); return patch::quiet(g_work); } // no new ones come in when this is asked, so only the longest file is waited for
static L now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static int waiting(U8* manager) { U8* q = *(U8**)(manager + 0xD4); return q ? *(volatile int*)(q + 0x80) - *(volatile int*)q : 0; }
extern "C" { __attribute__((used, force_align_arg_pointer)) void swlpad_startsQueue(U8* manager, int more) { int n = waiting(manager) + more; Hold h; if (more) g_sum.s.files++; g_sum.queue(n, now()); } }
__attribute__((naked)) static void onIn() { __asm__(PATCH_IN PATCH_SAVE "pushl $1; pushl %ecx; call _swlpad_startsQueue; addl $8,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_startsIn"); } // the manager in ecx; the file comes in right after
__attribute__((naked)) static void onOut() { __asm__(PATCH_IN PATCH_SAVE "pushl $0; pushl %eax; call _swlpad_startsQueue; addl $8,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_startsOut"); } // the manager in eax; the file is out already
__attribute__((force_align_arg_pointer)) static void __stdcall onWork(void* manager, void* file) { Work in; { Hold h; g_sum.work(1, now()); } ((void(__stdcall*)(void*, void*))swlpad_startsWork)(manager, file); Hold h; g_sum.work(-1, now()); }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* in = only(m, "8B 96 8C 00 00 00 83 FA 64 7E 42 51 8B 4D 08 8B C4 C7 00 00 00 00 00 85 C9 74 29 89 08 8B 51 08 8D 41 08 81 FA 40 0C AA 3B 74 12 B9 01 00 00 00 F0 0F C1 08 8B CE E8 ?? ?? ?? ?? EB 49 8B 11 8B 42 0C FF D0 8B CE E8");
        U8* out = only(m, "83 FA 64 7D 6D 8D BE D0 00 00 00 8B FF 8D 44 24 20 50 57 E8 ?? ?? ?? ?? 84 C0 74 49 8B 44 24 20 51 8B CC C7 01 00 00 00 00 85 C0 74 26 89 01 8B 48 08 83 C0 08 81 F9 40 0C AA 3B 74 0B BA 01 00 00 00 F0 0F C1 10 EB 0B 8B 4C 24 24 8B 01 8B 50 0C FF D2 8B C6 E8 ?? ?? ?? ?? 8B 86 8C 00 00 00 83 F8 64 7C A8");
        U8* work = only(m, "85 F6 74 5B 83 3E 00 74 3A 51 8B 4E 04 8B C4 C7 00 00 00 00 00 85 C9 74 22 89 08 8B 51 08 8D 41 08 81 FA 40 0C AA 3B 74 0B B9 01 00 00 00 F0 0F C1 08 EB 07 8B 11 8B 42 0C FF D0 8B 0E 51 E8");
        U8 *a = in ? target(in + 54) : 0, *b = in ? target(in + 70) : 0, *c = out ? target(out + 85) : 0, *d = work ? target(work + 62) : 0;
        ok = a && a == b && c && d && same(a, "55 8B EC 83 E4 F8 83 EC 08 56 8B B1 D4 00 00 00 8D 86 80 00 00 00") && same(c, "55 8B EC 83 E4 F8 83 EC 0C 53 56 57 8B F8 8D 87 8C 00 00 00") && same(d, "55 8B EC 83 E4 F8 81 EC E4 00 00 00 53 8B 5D 08 56 57");
        U8* pop = ok ? target(out + 19) : 0; ok = pop && same(pop, "55 8B EC 83 E4 F8 83 EC 14 53 8B 5D 08 56 8B 73 04 57 8B 06 8B 8E 80 00 00 00 3B C8 76 57"); // where the queue has its two numbers
        if (ok) { swlpad_startsIn = a; swlpad_startsOut = c; swlpad_startsWork = d; g_call[0] = {in + 54, (void*)onIn, a}; g_call[1] = {in + 70, (void*)onIn, a}; g_call[2] = {out + 85, (void*)onOut, c}; g_call[3] = {work + 62, (void*)onWork, d}; } }
    snprintf(why, size, ok ? "only counts" : "this client is not as expected"); return ok;
}
static bool set(bool on) {
    using namespace patch; bool ok = true; if (on) { g_sum = {}; g_sum.last = now(); for (auto& c : g_call) ok = lead(c) && ok; if (ok) return true; }
    for (auto& c : g_call) ok = undo(c) && ok; ok = quiet() && ok; return idle() && ok && !on;
}
static int say(char* o, int size, const Seen& s, double f) { // f: ticks a millisecond
    if (!s.files && !s.wait) return snprintf(o, size, "the limit of 100 files a turn was not reached"); return snprintf(o, size, "%u files over the limit of 100 a turn, %u times, up to %u waiting at once; some waited for %.1f ms in all, %.1f at most in one go; meanwhile %.1f loaders were at work, and for %.1f ms none", s.files, s.times, s.most, s.wait / f, s.longest / f, s.wait ? (double)s.busy / s.wait : 0., s.idle / f); }
static int tell(char* o, int size) { Seen s; { Hold h; L t = now(); g_sum.pass(t); if (g_sum.waiting && t - g_sum.since > g_sum.s.longest) g_sum.s.longest = t - g_sum.since; s = g_sum.s; g_sum.s = {}; } LARGE_INTEGER f; QueryPerformanceFrequency(&f); return say(o, size, s, f.QuadPart / 1e3); } // since the last time
} }
