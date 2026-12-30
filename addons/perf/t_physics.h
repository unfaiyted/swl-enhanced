// physics: only counts, and what `arrive` takes away. How long the client's main thread stands still for the physics, in how many steps, and what was going on meanwhile.
// The client reads its clock after the messages of the server, not before (0x4210D7 after 0x4210AE). So the time it spent on the messages is already part of this frame's step for the world, and above 50 ms the physics is worked out twice in it, above 100 ms three times (0x8DF3F0 cuts the time into pieces of at most 50 ms and waits for each).
// The work itself is done by the threads for jobs, one piece handing on to the next. We stand at the call from the playfield and where such a piece is handed over, and note the time. The numbers say which of three it is: more steps, dear steps, or nobody free to do them.
#pragma once
namespace tweak { namespace physics {
typedef void (__stdcall* Step)(void* world, float time); typedef void (__cdecl* Work)(void*); static patch::Call g_step, g_job; static Work g_work; static volatile LONG g_open, g_busy, g_ran, g_no; static volatile LONGLONG g_from, g_first, g_worked; // open: pieces handed over and not done. busy: being done just now. worked: ticks in which at least one was. no: which step; the last piece wakes the main thread before it is quite done itself, and must not count for the next step
static const double PIECE = .05, LONG_ = 4; struct Sum { unsigned n, longs, many, jobs; double all, late, idle, steps, worst, worstTime, worstLate, worstIdle, time; unsigned worstSteps, worstJobs; }; static Sum g_sum;
static LONGLONG ticks() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; } static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1000. / f.QuadPart; }
extern "C" { __attribute__((used)) void* swlpad_phJob; void __cdecl swlpad_phHand(void** job) __asm__("_swlpad_phHand"); }
__attribute__((force_align_arg_pointer)) static void __cdecl onWork(void* what) { // on a thread for jobs
    LONG no = g_no; InterlockedIncrement(&g_ran); LONGLONG t = ticks(); InterlockedCompareExchange64(&g_first, t, 0); if (InterlockedIncrement(&g_busy) == 1) InterlockedExchange64(&g_from, t); g_work(what); LONGLONG from = g_from; if (!InterlockedDecrement(&g_busy) && no == g_no) InterlockedExchangeAdd64(&g_worked, ticks() - from); InterlockedDecrement(&g_open);
}
extern "C" __attribute__((used, force_align_arg_pointer)) void __cdecl swlpad_phHand(void** job) { if (job[0] == (void*)g_work) { InterlockedIncrement(&g_open); job[0] = (void*)onWork; } }
__attribute__((naked)) static void onJob() { __asm__(PATCH_IN PATCH_SAVE "cld; pushl 164(%esp); call _swlpad_phHand; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_phJob"); } // the job lies on the stack of the client: 128 + 32 for what is kept, 4 for the way back
__attribute__((force_align_arg_pointer)) static void __stdcall onStep(void* world, float time) {
    patch::In in; g_first = 0; g_worked = 0; g_ran = 0; LONGLONG t = ticks(); ((Step)g_step.was)(world, time); LONGLONG end = ticks(), worked = g_worked + (g_busy > 0 ? end - g_from : 0); InterlockedIncrement(&g_no); double took = ms(end - t), late = g_first ? ms(g_first - t) : 0, idle = std::max(0., took - ms(worked)); unsigned steps = 1; for (double r = time - PIECE; r > 1.2e-7; r -= PIECE) steps++;
    Sum& s = g_sum; s.n++; s.all += took; if (steps > 1) s.many++; if (took < LONG_) return; s.longs++; s.time += took; s.steps += steps; s.jobs += g_ran; s.late += late; s.idle += idle; if (took > s.worst) { s.worst = took; s.worstTime = time * 1000; s.worstLate = late; s.worstIdle = idle; s.worstSteps = steps; s.worstJobs = g_ran; }
}
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* s = only(m, "74 12 8B 86 94 00 00 00 51 F3 0F 11 04 24 50 E8 ?? ?? ?? ?? F3 0F 10 86 CC 00 00 00"); if (!s) return false; s += 15; U8* f = target(s); if (!f || !same(f, "53 8B DC 83 EC 08 83 E4 F0 83 C4 04 55 8B 6B 04") || !same(f + 0x41, "F3 0F 10 05") || !inside(*(float**)(f + 0x45)) || **(float**)(f + 0x45) != (float)PIECE) return false; // the pieces of at most 50 ms
    U8* j = only(m, "8D 44 24 04 50 83 C8 FF 89 54 24 0C C7 44 24 08 ?? ?? ?? ?? 66 C7 44 24 18 00 01 E8 ?? ?? ?? ?? 83 C4 04 8B E5 5D C2 04 00"); if (!j) return false; U8 *w = *(U8**)(j + 16), *g = target(j + 27); if (!g || !code(w, 80) || !same(w, "55 8B EC 56 8B 75 08 85 F6 75 19") || !same(g, "55 8B EC 83 E4 F8 83 EC 0C 53 8B 5D 08")) return false;
    g_work = (Work)w; swlpad_phJob = g; g_step = {s, (void*)onStep, f}; g_job = {j + 27, (void*)onJob, g}; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    if (on) { g_sum = {}; if (patch::lead(g_step) && patch::lead(g_job)) return true; } bool ok = patch::undo(g_job); ok = patch::undo(g_step) && ok; ok = patch::quiet() && ok; return patch::quiet(g_open) && patch::quiet(g_busy) && ok && !on; // a piece that was handed over still leads through here
}
static int tell(char* o, int size) { // since the last time
    Sum s = g_sum; g_sum = {}; double n = s.longs ? s.longs : 1; int k = snprintf(o, size, "%u times waited for the physics, %.2f ms on average; in more than one step because the frame was over 50 ms: %u; from %.0f ms on: %u", s.n, s.n ? s.all / s.n : 0, s.many, LONG_, s.longs);
    if (s.longs && k < size) k += snprintf(o + k, size - k, ", on average %.1f ms, %.1f steps, %.0f pieces of work, the first one begun after %.1f ms, nobody at work for %.1f; the longest %.1f ms in %u steps for %.0f ms of time, %u pieces, begun after %.1f, nobody at work for %.1f", s.time / n, s.steps / n, s.jobs / n, s.late / n, s.idle / n, s.worst, s.worstSteps, s.worstTime, s.worstJobs, s.worstLate, s.worstIdle); return std::min(k, size - 1);
}
} }
