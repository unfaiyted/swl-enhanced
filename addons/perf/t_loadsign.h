// loadsign: the game's top bar asks once a second how many files are still to be downloaded, for its small sign that something is being downloaded (GetTotalRemainingDownloads, 0xBE8B90; the bar's own script, SlotUpdateInterval). To add up five numbers the client takes the lock of all downloads (0x25B2F64), which its thread for downloads can hold for 300 ms while it waits for an answer from the network. Read in docs/client/loading.md, "A file that is not there yet".
//  - Here the client only asks for the lock if it is free. If not, it gets the number of the last time, a second old, and asks again a second later: the sign comes or goes a second late, never not at all.
//  - Only these two functions, which nothing in the client but Flash calls, and of its windows only that bar: no loading screen ends by this number. The other one says how many seconds are left (0xBE8C50) and is asked when the mouse is over the sign.
//  - The first time there is no number yet: whoever asks then waits as without us.
// What this does not help against: whoever orders a file or wants one at once waits for the same lock, and has to. That is `fetch`, which takes the long wait itself away.
// It counts without the switch too, while Record is on or a recording runs: then the client waits as ever, and we look how long.
#pragma once
extern "C" { __attribute__((used)) int swlpad_lsLast[2]; __attribute__((used)) void* swlpad_lsBack[2]; } // the last answers; the ends of the two functions in the client
namespace tweak { namespace loadsign {
using patch::U8; enum { COUNTS = 1, QUICK = 2 }; typedef void(WINAPI* Lock)(void*); typedef BOOL(WINAPI* Try)(void*);
static U8 *g_at[2], *g_second; static void** g_was; static void* g_to[2]; static const volatile int* g_failed; static const volatile float* g_left; static volatile LONG g_users, g_on; static bool g_known[2]; // at: the operands that name Windows' function. second: where the first one goes on after it has the lock for the second time
struct Sum { unsigned asked, busy, waited; double ms, most; }; static Sum g_sum; // since the last /perf. busy: got the last number instead of waiting
static double ms(LONGLONG t) { static double f; if (!f) { LARGE_INTEGER q; QueryPerformanceFrequency(&q); f = 1e3 / q.QuadPart; } return t * f; } static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_lsAsk(int which, int queued, U8* from, CRITICAL_SECTION* lock) { // true: the lock is taken and the client goes on. false: it is not, and the client's function ends with the last answer
    bool again = !which && from == g_second; if (!again) g_sum.asked++;
    if (!TryEnterCriticalSection(lock)) { if (g_on && g_known[which]) return g_sum.busy++, 0; LONGLONG a = now(); ((Lock)*g_was)(lock); double m = ms(now() - a); g_sum.waited++; g_sum.ms += m; if (m > g_sum.most) g_sum.most = m; }
    if (which) swlpad_lsLast[1] = (int)(long long)*g_left, g_known[1] = true; else if (again) swlpad_lsLast[0] = queued + *g_failed, g_known[0] = true; return 1; // the client adds the same: what waits and what is under way it has already, in esi
}
// In the place of EnterCriticalSection(lock), at two calls in the one function and one in the other. Not taken: back to the end of the client's function, which takes its registers from the stack as after an answer of its own
#define LS_ENTER(name, which, last, back) __attribute__((naked)) static void name() { __asm__(PATCH_IN "movl (%esp),%eax; pushl 4(%esp); pushl %eax; pushl %esi; pushl $" which "; call _swlpad_lsAsk; addl $16,%esp; testl %eax,%eax; je 1f; " PATCH_OUT "ret $4; 1: addl $8,%esp; movl _swlpad_lsLast+" last ",%eax; " PATCH_OUT "jmp *_swlpad_lsBack+" back); }
LS_ENTER(onFiles, "0", "0", "0") LS_ENTER(onSeconds, "1", "4", "4")
#undef LS_ENTER
static bool find() {
    using namespace patch; static bool looked, found; if (looked) return found; looked = true; HMODULE m = client(); if (!m) return false;
    U8* a = only(m, "8B 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D7 8B 35 ?? ?? ?? ?? 2B 35 ?? ?? ?? ?? A1 ?? ?? ?? ?? 2B 05 ?? ?? ?? ?? 8B 1D ?? ?? ?? ?? C1 FE 02 03 35 ?? ?? ?? ?? C1 F8 02 03 05 ?? ?? ?? ?? 68 ?? ?? ?? ?? 03 F0 FF D3"); if (!a || !same(a + 0x67, "68 ?? ?? ?? ?? FF D7 8B 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D3 8D 04 37 5F 5E 5B 8B E5 5D C3")) return false; // 0xBE8BBC: takes the lock, adds up, lets go; once more for the last number; the end
    U8* b = only(m, "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? D9 05 ?? ?? ?? ?? D9 7D FE 68 ?? ?? ?? ?? 0F B7 45 FE 0D 00 0C 00 00 89 45 F4 D9 6D F4 DF 7D F0 8B 75 F0 D9 6D FE FF 15 ?? ?? ?? ?? 8B C6 5E 8B E5 5D C3"); if (!b) return false; // 0xBE8C7C
    void* lock = *(void**)(a + 7); void** enter = *(void***)(a + 2); if (*(void**)(a + 0x68) != lock || *(void**)(b + 1) != lock || *(void***)(b + 7) != enter || !inside(enter) || !inside(lock, sizeof(CRITICAL_SECTION)) || !inside(*(void**)(a + 0x70)) || !inside(*(void**)(b + 13))) return false;
    g_at[0] = a + 2; g_at[1] = b + 7; g_was = enter; g_second = a + 0x6E; g_failed = *(int**)(a + 0x70); g_left = *(float**)(b + 13); g_to[0] = (void*)onFiles; g_to[1] = (void*)onSeconds; swlpad_lsBack[0] = a + 0x7E; swlpad_lsBack[1] = b + 0x39; return found = true;
}
static bool put(U8* at, void** to) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)at, (LONG)to); VirtualProtect(at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 4); return true; }
static bool use(LONG who, bool on) { // led through us as long as somebody wants it: the switch, or who counts
    bool ok = true; if (on) { if (!find()) return false; if (g_users & who) return true; if (who == QUICK) { g_known[0] = g_known[1] = false; } if (!g_users) for (int i = 0; i < 2; i++) ok = put(g_at[i], &g_to[i]) && ok; InterlockedOr(&g_users, who); if (ok) { if (who == QUICK) InterlockedExchange(&g_on, 1); return true; } }
    if (!(g_users & who)) return !on; if (who == QUICK) InterlockedExchange(&g_on, 0); InterlockedAnd(&g_users, ~who); if (g_users) return !on; for (int i = 0; i < 2; i++) if (!put(g_at[i], g_was)) { patch::g_led = true; ok = false; } return patch::quiet() && ok && !on;
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, "%s", ok ? "both places were found" : NOT_FOUND); return ok; }
static bool set(bool on) { if (on) g_sum = {}; return use(QUICK, on); }
static int tell(char* o, int size) { // since the last time
    Sum s = g_sum; g_sum = {}; int n = snprintf(o, size, "the game asked %u times how many files are still to come; ", s.asked); if (n >= size) return size - 1;
    if (g_users & QUICK) n += snprintf(o + n, size - n, "%u times the lock was taken and it got the last number at once; ", s.busy); if (n >= size) return size - 1; return std::min(n + snprintf(o + n, size - n, "it waited %u times, %.1f ms in all, the longest %.1f", s.waited, s.ms, s.most), size - 1);
}
} }
