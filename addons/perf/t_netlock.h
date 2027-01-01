// netlock: only counts. The client has one lock for all its downloads (0x25B2F64). Its thread for downloads holds it while the library for downloads works, and whoever orders a file or asks how it stands waits for it. This says who still waited, at which place and how long: for /perf, and to see whether `fetch` does what it should. docs/client/loading.md, "The third of them".
//  - At each place where the client takes this lock directly, the operand that names Windows' function names ours instead: one write of 4 bytes, never across a border of the cache's lines. If the lock is free it is taken as ever. If not, the time until it is ours is measured.
//  - Everything is written while that lock is held, so by one thread at a time.
//  - Not counted: the five places of the client's own statistics (0x94FCF0 to 0x94FF1B) and one that looks how many are under way (0x9600C8), which keep the address of Windows' function in a register, the thread for downloads itself where it does the same, and the download sign, which counts for itself (`loadsign`).
//  - Threads wait in here for as long as the lock is taken, so they have a count of their own.
// Runs while `fetch` is on, and without it while Record is on or a recording runs, to compare with.
#pragma once
namespace tweak { namespace netlock {
using patch::U8; enum { COUNTS = 1, FETCH = 2, SITES = 40, LEAST = 8 }; typedef void(WINAPI* Enter)(CRITICAL_SECTION*);
static CRITICAL_SECTION* g_lock; static void** g_was; static void* g_to; static U8* g_site[SITES]; static int g_sites; static LONG g_users; static volatile LONG g_work; // site: the operands. was: the client's import they named
struct Place { U8* at; unsigned n[3]; double ms[3], most[3]; }; static Place g_place[SITES]; static unsigned g_taken; static volatile LONG g_new; // of the main thread, the drawing thread, others. new: begin again, asked for by /perf, done by who has the lock
static double ms(LONGLONG t) { static double f; if (!f) { LARGE_INTEGER q; QueryPerformanceFrequency(&q); f = 1e3 / q.QuadPart; } return t * f; } static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
__attribute__((force_align_arg_pointer)) static void WINAPI onEnter(CRITICAL_SECTION* c) {
    InterlockedIncrement(&g_work); U8* at = (U8*)__builtin_return_address(0) - 6; double t = -1; DWORD e = GetLastError(); if (!TryEnterCriticalSection(c)) { LONGLONG a = now(); ((Enter)*g_was)(c); t = ms(now() - a); }
    if (g_new) { memset(g_place, 0, sizeof g_place); g_taken = 0; InterlockedExchange(&g_new, 0); } g_taken++;
    if (t >= 0) { DWORD me = GetCurrentThreadId(); int k = me == g_main ? 0 : me == g_render ? 1 : 2; for (auto& p : g_place) if (p.at == at || !p.at) { p.at = at; p.n[k]++; p.ms[k] += t; p.most[k] = std::max(p.most[k], t); break; } } SetLastError(e); InterlockedDecrement(&g_work);
}
static bool find() {
    using namespace patch; static bool looked, ok; if (looked) return ok; looked = true; HMODULE m = client(); if (!m) return false;
    U8* a = only(m, "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? F6 45 14 20 8B 5D 10 C6 44 24 13 00 75"); if (!a) return false; g_lock = *(CRITICAL_SECTION**)(a + 1); g_was = *(void***)(a + 7); if (!inside(g_lock, sizeof *g_lock) || !inside(g_was)) return false; // 0x95663F: ordering a file
    Text t[8]; int n = texts(m, t, 8); for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 16; p < e && (p = (U8*)memchr(p, 0x68, e - p)); p++) { if (*(CRITICAL_SECTION**)(p + 1) != g_lock) continue; U8* q = p + 5; if (*q == 0x8B && (q[1] == 0xF8 || q[1] == 0xF0)) q += 2; // the lock's address on the stack; at two places a register is kept in between
        if (q[0] != 0xFF || q[1] != 0x15 || *(void***)(q + 2) != g_was || (q[6] == 0xD9 && q[7] == 0x05) || (((DWORD)q + 2) & 63) > 60) continue; if (g_sites == SITES) return false; g_site[g_sites++] = q + 2; } // D9 05: the place of `loadsign`
    g_to = (void*)onEnter; return ok = g_sites >= LEAST;
}
static bool put(U8* at, void** to) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)at, (LONG)to); VirtualProtect(at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 4); return true; }
static bool use(LONG who, bool on) { // true: done
    if (on) { if (!find()) return false; if (!g_users) { memset(g_place, 0, sizeof g_place); g_taken = 0; g_new = 0; for (int i = 0; i < g_sites; i++) put(g_site[i], &g_to); } g_users |= who; return true; } // a place that could not be written is not counted, nothing more
    if (!(g_users & who)) return true; g_users &= ~who; if (g_users) return true; bool ok = true; for (int i = 0; i < g_sites; i++) if (*(void***)g_site[i] == &g_to && !put(g_site[i], g_was)) { patch::g_led = true; ok = false; } return patch::quiet(g_work) && ok;
}
static int tell(char* o, int size) { // since the last time. Taken as it is: if somebody writes just then, one wait may be missing
    static const char* const WHO[] = {"the main thread", "the drawing thread", "others"}; Place p[SITES]; memcpy(p, g_place, sizeof p); unsigned taken = g_taken; if (g_new) { memset(p, 0, sizeof p); taken = 0; } InterlockedExchange(&g_new, 1); // nobody came since the last time
    int k = 0; auto add = [&](const char* f, auto... v) { if (k < size) k += snprintf(o + k, size - k, f, v...); }; add("the lock of the downloads was taken %u times, with fetch %s", taken, g_users & FETCH ? "on" : "off"); bool any = false;
    for (int w = 0; w < 3; w++) { unsigned n = 0; double all = 0, most = 0; for (auto& x : p) { n += x.n[w]; all += x.ms[w]; most = std::max(most, x.most[w]); } if (!n) continue; any = true; add("; %s waited for it %u times, %.1f ms in all, the longest %.1f", WHO[w], n, all, most);
        for (int i = 0; i < 3; i++) { Place* b = 0; for (auto& x : p) if (x.n[w] && (!b || x.ms[w] > b->ms[w])) b = &x; if (!b) break; add("%s at %X %u times, %.1f, longest %.1f", i ? "," : ":", (unsigned)(b->at - patch::g_base) + 0x400000, b->n[w], b->ms[w], b->most[w]); b->n[w] = 0; } }
    if (!any) add("%s", "; nobody waited for it"); return std::min(k, size - 1);
}
} }
