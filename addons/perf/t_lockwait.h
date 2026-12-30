// lockwait: only counts. The client has one lock for all drawing. The thread that draws holds it for a whole picture, the main thread takes it to change anything that is drawn, and the loaders take it to make buffers and textures (docs/client/models.md). This says who waits for it, for whom, how long, and how much of it fell into long frames.
//  - Every way into any lock goes through the client's table of imports. While this is on, its entry leads to a few bytes of ours that ask only: is it this lock? If not, on to Windows at once. These bytes are never given back (one page of its own, not of this DLL), as any thread may be on them at any time, and the client keeps their address in a register at 47 places, across work of its own. So when this goes off, 0 is written over the lock's address in them: from then on they lead everybody to Windows and nobody to us, whoever still comes.
//  - That is one write of 4 bytes, inside one instruction and one aligned piece of 8: a processor that runs through it sees the old address or the new one.
//  - Threads wait for the lock in here, up to a whole picture, so they have a count of their own: every other switch waits for patch::g_in when it goes off.
//  - If the lock is free it is taken as ever. If not, the time until it is ours is measured. Everything is written while the lock is held, so by one thread at a time.
//  - "For whom" is who held it when the wait began. If several stand in line, another may have come in between.
//  - A frame is from one time the drawing thread takes the lock for a picture to the next. The main thread waiting while a picture is drawn is usual and need not make the frame longer; the drawing thread waiting always does.
#pragma once
extern "C" { __attribute__((used)) void* swlpad_lockWas; }
namespace tweak { namespace lockwait {
using patch::U8; typedef long long L; enum { DRAWS, MAIN, OTHER, KINDS, PLACES = 24, LONG_ = 33 };
struct Wait { unsigned n; L ticks, longest; void add(L t) { n++; ticks += t; if (t > longest) longest = t; } };
struct Place { U8 *who, *held; int kind; Wait w; }; // where the one who waited wanted in, and where the one he waited for had come in
struct Seen { unsigned times, frames, longs, waited; Wait w[KINDS][KINDS]; Place at[PLACES]; L inLong, byOther, mainLong, mostLong; }; // waited: long frames in which the drawing thread waited more than 1 ms. inLong, byOther, mainLong: the drawing thread's waits in long frames, those for a loader, the main thread's
static CRITICAL_SECTION* g_lock; static void** g_slot; static U8 *g_frame, *g_stub; static void* g_was; static Seen g_s, g_out; static U8* volatile g_site; static L g_last, g_f, g_now[3]; static bool g_over; static volatile LONG g_want, g_work; // g_now: this frame's waits of the drawing thread, for loaders, and of the main thread
struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } }; static bool idle() { for (int i = 0; i < 80 && g_work; i++) Sleep(50); return patch::quiet(g_work); } // no new ones come in when this is asked
static L now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static int kind(DWORD id) { return id && id == g_render ? DRAWS : id && id == g_main ? MAIN : OTHER; }
static void note(L t, int me, int him, U8* at, U8* held) {
    g_s.w[me][him].add(t); if (me == DRAWS) { g_now[0] += t; if (him == OTHER) g_now[1] += t; } if (me == MAIN) g_now[2] += t;
    Place* p = 0; for (auto& x : g_s.at) { if (x.w.n && x.who == at && x.held == held && x.kind == me) { p = &x; break; } if (!p || x.w.ticks < p->w.ticks) p = &x; } if (!(p->w.n && p->who == at && p->held == held && p->kind == me)) *p = {at, held, me, {}}; p->w.add(t); } // no room: the least makes way
static void frame() {
    L t = now(), d = t - g_last; if (g_last && d < g_f * 2) { g_s.frames++; if (d * 1000 >= g_f * LONG_) { g_s.longs++; g_s.waited += g_now[0] * 1000 >= g_f; g_s.inLong += g_now[0]; g_s.byOther += g_now[1]; g_s.mainLong += g_now[2]; if (g_now[0] > g_s.mostLong) g_s.mostLong = g_now[0]; } }
    g_last = t; memset(g_now, 0, sizeof g_now); if (g_want) { g_out = g_s; g_s = {}; InterlockedExchange(&g_want, 0); } }
__attribute__((force_align_arg_pointer)) static void WINAPI onLock(CRITICAL_SECTION* c) { // only for this lock
    Work in; U8* at = (U8*)__builtin_return_address(0); if (!TryEnterCriticalSection(c)) { DWORD who = (DWORD)*(HANDLE volatile*)&c->OwningThread; U8* held = g_site; L t = now(); ((void (WINAPI*)(CRITICAL_SECTION*))g_was)(c); note(now() - t, kind(GetCurrentThreadId()), kind(who), at, held); }
    if (c->RecursionCount != 1) return; g_s.times++; g_site = at; if (at == g_frame) frame();
}
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; U8* p = only(client(), "E8 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 03 C6 A3 ?? ?? ?? ?? 3B C6 75 07 FF D3 A3"); // the drawing thread takes the lock for a picture
        ok = p && inside(*(void**)(p + 6), sizeof *g_lock) && inside(*(void**)(p + 12)); if (ok) { g_lock = *(CRITICAL_SECTION**)(p + 6); g_slot = *(void***)(p + 12); g_frame = p + 16; } }
    snprintf(why, size, "%s", ok ? "only counts" : NOT_FOUND); return ok;
}
static bool slot(void* to) { DWORD o; if (!VirtualProtect(g_slot, 4, PAGE_READWRITE, &o)) return false; InterlockedExchange((LONG*)g_slot, (LONG)to); VirtualProtect(g_slot, 4, o, &o); return true; }
static void arm(void* lock) { InterlockedExchange((LONG*)(g_stub + 4), (LONG)lock); FlushInstructionCache(GetCurrentProcess(), g_stub, 64); } // whom the bytes send to us: this lock, or with 0 nobody
static bool stub() { // cmp [esp+4], the lock; je ours; jmp [Windows]. Written once, while nobody can be on it
    U8* s = (U8*)VirtualAlloc(0, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE); if (!s) return false; const U8 a[] = {0x81, 0x7C, 0x24, 0x04, 0, 0, 0, 0, 0x0F, 0x84}, c[] = {0xFF, 0x25};
    memcpy(s, a, 10); *(int*)(s + 10) = (U8*)onLock - (s + 14); memcpy(s + 14, c, 2); *(void**)(s + 16) = s + 32; g_stub = s; return true;
}
static bool set(bool on) {
    if (on) { LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_f = f.QuadPart; if (!g_stub && !stub()) return false; g_s = {}; g_last = 0; memset(g_now, 0, sizeof g_now); g_site = 0; g_want = 0;
        void* now_ = *g_slot; if (now_ == g_stub || (g_over && now_ != g_was)) { arm(g_lock); return true; } // our bytes are still there, or somebody stands on them who may lead to them: they know the way on, and he must not become it, or it would go in a circle
        g_over = false; g_was = now_; InterlockedExchange((LONG*)(g_stub + 32), (LONG)g_was); arm(g_lock); if (slot(g_stub)) return true; arm(0); idle(); return false; }
    void* now_ = *g_slot; g_over = now_ != g_stub; bool ok = g_over || slot(g_was); arm(0); return idle() && ok; // somebody else may have put himself there since: then he leads to our bytes still, and those only on to Windows
}
static unsigned where(U8* p) { return patch::inside(p) ? (unsigned)(p - patch::g_base) + 0x400000 : 0; }
static int say(char* o, int size, const Seen& s, double f) { // f: ticks a millisecond
    static const char *me[] = {"the drawing thread", "the main thread", "loaders and others"}, *him[] = {"itself", "the main thread", "others"}; int k = 0; auto add = [&](const char* t, auto... v) { if (k < size) k += snprintf(o + k, size - k, t, v...); };
    add("taken %u times in %u frames", s.times, s.frames); for (int i = 0; i < KINDS; i++) { Wait a = {}; for (auto& w : s.w[i]) { a.n += w.n; a.ticks += w.ticks; if (w.longest > a.longest) a.longest = w.longest; } add("; %s waited %u times, %.1f ms, longest %.1f", me[i], a.n, a.ticks / f, a.longest / f); for (int j = 0; j < KINDS; j++) if (auto& w = s.w[i][j]; w.n) add("%s %.1f for %s", j && a.ticks != w.ticks ? "," : ":", w.ticks / f, j == DRAWS && i != DRAWS ? me[0] : him[j]); }
    add("; %u frames over 33 ms: in %u of them the drawing thread waited more than 1 ms, %.1f ms in all, at most %.1f, %.1f for loaders; the main thread %.1f ms", s.longs, s.waited, s.inLong / f, s.mostLong / f, s.byOther / f, s.mainLong / f);
    for (int i = 0; i < 2; i++) { const Place* p = 0; for (auto& x : s.at) if (x.w.n && x.kind == i && (!p || x.w.ticks > p->w.ticks)) p = &x; if (p) add("; %s most at %X for one from %X, %u times, %.1f ms", me[i], where(p->who), where(p->held), p->w.n, p->w.ticks / f); } return k;
}
static int tell(char* o, int size) { InterlockedExchange(&g_want, 1); for (int i = 0; g_want && i < 40; i++) Sleep(5); if (InterlockedExchange(&g_want, 0)) { g_out = g_s; g_s = {}; } return say(o, size, g_out, g_f / 1e3); } // since the last time; handed over by the drawing thread between two pictures. If none is drawn, taken as it is
} }
