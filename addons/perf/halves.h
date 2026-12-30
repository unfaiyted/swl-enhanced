// Two processors of most computers share one core. If the other one is at work, the drawing thread gets only a part of its core. How often is that so? For a line of /perf and the column half_pct.
//  - Where the drawing thread is: Windows tells a thread only about itself, so it notes it once a frame, at the place of t_frame.h.
//  - How busy each processor is: Windows' own sums, counted in steps of 10 ms or so. Hence over a second at a time.
// The two together are an estimate (perf::otherHalf): it takes for granted that who is on the other half does not look at what the drawing thread does. Changes nothing.
#pragma once
namespace halves {
struct Times { LONGLONG idle, kernel, user, a, b; ULONG n, pad; }; static_assert(sizeof(Times) == 48, "as Windows has it"); // kernel: idle included
typedef LONG(WINAPI* Query)(int, void*, ULONG, ULONG*); enum { MOST = tweak::frame::PLACES };
static bool g_held; static std::vector<perf::Cpu> g_cpu; static Times g_was[MOST]; static LONG g_seen[MOST], g_moved; static DWORD g_at; static double g_work; static ULONGLONG g_own; static bool g_shared;
static struct Sum { double half = 0, all = 0, own = 0, ms = 0; int frames = 0, moved = 0; } g_sum; // half, all: times ms
static bool read(Times* t, int n) { static auto q = (Query)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQuerySystemInformation"); ULONG got = 0; return q && q(8, t, sizeof(Times) * n, &got) == 0 && got >= sizeof(Times) * n; }
static ULONGLONG own() { FILETIME a, b, k, u; return GetProcessTimes(GetCurrentProcess(), &a, &b, &k, &u) ? (((ULONGLONG)k.dwHighDateTime + u.dwHighDateTime) << 32) + k.dwLowDateTime + (ULONGLONG)u.dwLowDateTime : 0; }
static void begin(double work) { using namespace tweak; g_at = read(g_was, (int)g_cpu.size()) ? GetTickCount() : 0; g_work = work; g_own = own(); for (int i = 0; i < MOST; i++) g_seen[i] = frame::g_places[i]; g_moved = frame::g_moves; }
static void look(double work) { // on our own thread, some times a second; work: processor time of the drawing thread so far, in ms
    using namespace tweak; if (!g_held) return; DWORD t = GetTickCount(); if (!g_at) { begin(work); return; } double ms = t - g_at; if (ms < 1000) return;
    static Times now[MOST]; int n = (int)g_cpu.size(), frames = 0; LONG seen[MOST]; for (int i = 0; i < MOST; i++) frames += seen[i] = frame::g_places[i] - g_seen[i]; ULONGLONG mine = own(); LONG moved = frame::g_moves - g_moved;
    if (frames >= 10 && ms < 5000 && read(now, n)) { std::vector<double> busy(n), here(n); double all = 0; for (int i = 0; i < n; i++) { double k = (double)(now[i].kernel - g_was[i].kernel + now[i].user - g_was[i].user), idle = (double)(now[i].idle - g_was[i].idle); busy[i] = k > 0 ? std::min(1., std::max(0., 1 - idle / k)) : 0; here[i] = (double)seen[i] / frames; all += busy[i] / n; }
        double part = std::min(1., (work - g_work) / ms); g_sum.half += ms * perf::otherHalf(g_cpu, busy, here, part); g_sum.all += ms * all; g_sum.own += std::max(0., (double)(LONGLONG)(mine - g_own) / 1e4 - (work - g_work)); g_sum.ms += ms; g_sum.frames += frames; g_sum.moved += moved; } begin(work);
}
static void hold(bool on, double work) { // while something is being counted
    if (on == g_held) return; if (!on) { g_held = false; tweak::frame::g_note = false; if (!tweak::frame::drop()) tweak::g_stuck = true; return; }
    static bool looked; if (!looked) { looked = true; SYSTEM_INFO s; GetSystemInfo(&s); g_cpu.assign(std::min<DWORD>(s.dwNumberOfProcessors, 32), {}); tweak::cores::together(g_cpu); for (size_t i = 0; i < g_cpu.size(); i++) for (size_t k = 0; k < i; k++) g_shared |= g_cpu[i].core == g_cpu[k].core; }
    if (!g_shared || !tweak::g_render || !tweak::frame::hold()) return; g_held = true; g_sum = Sum(); g_at = 0; tweak::frame::g_note = true; look(work);
}
static bool say(char* o, int size) { // false: nothing to say yet, or this computer has no such halves
    auto& s = g_sum; if (s.ms < 3000 || s.frames < 60) return false; snprintf(o, size, "  The other half of the drawing thread's core was busy about %.0f%% of the time (all processors: %.0f%%), and it changed its processor in %.0f of 100 frames. The rest of the game kept %.1f processors busy.", 100 * s.half / s.ms, 100 * s.all / s.ms, 100. * s.moved / s.frames, s.own / s.ms); return true;
}
static void cell(char* o, int size) { if (g_sum.ms < 3000 || g_sum.frames < 60) lstrcpynA(o, ",", size); else snprintf(o, size, ",%.0f", 100 * g_sum.half / g_sum.ms); g_sum = Sum(); } // for a line of the table, which begins the count anew
}
