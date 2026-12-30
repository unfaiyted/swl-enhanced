// outside: right after a teleport and while a zone loads, the client wants every texture at once. Then each thread that has read one takes it in itself, and for that it holds the one lock all drawing waits for (docs/client/loading.md). For most of them that is over at once, but a few are PNG or TGA and are unpacked under the lock: 3 to 6 ms for a piece of the ground, 20 ms for a wall. The drawing thread and the main thread wait meanwhile.
// Here the same thread unpacks such a picture just before it takes the lock, with the same function of d3dx11 and the same numbers. Then it takes the lock, looks whether everything the result depends on is still the same, and goes the client's way; where the client would unpack, it gets what is ready. What the texture looks like and the order in which textures come in stay as they are: the thread does the same things one after the other as before.
// How a picture is unpacked and handed over is that of "unpack" (t_unpack.h), which leaves these to the client. Both may be on, or one of them.
// Until now the lock saw to it that only one picture was unpacked at a time. Now it is two, as each takes some 10 to 40 MB while it lasts. When addresses are short, everything goes the client's way.
// There is a second way in: who asks for a texture (0xD69B80) whose file has arrived but still waits for its turn takes it in on the spot, under the lock, also while one walks. That cannot be cut out from inside: the caller holds the entry, the request and its place in the queue, and all of them may be gone once the lock was let go. It could be done before the lock is taken, but nobody knows yet whether it matters, so for now it is only counted.
#pragma once
namespace tweak { namespace outside {
namespace U = unpacking; using patch::U8; typedef void (__stdcall *Take)(U8*, DWORD, U8*, DWORD); typedef void (__stdcall *In)(U8*, U8*, void*); typedef void (WINAPI *Lock)(CRITICAL_SECTION*); enum { AT_ONCE = 2, LATE = 5000 }; // LATE, ms: nobody waits longer for his turn
static patch::Call g_call, g_second; static CRITICAL_SECTION* g_lock; static Lock *g_enter, *g_leave; static HANDLE g_turns; static volatile bool g_want; static volatile LONG g_work; // g_enter, g_leave: as the client has them, so that "lockwait" sees us as well
static volatile LONG g_done, g_used, g_other, g_failed; static volatile LONG g_us, g_longest; static volatile LONG g_sec, g_secUs, g_secLong, g_secPic, g_secPicUs; // since the last time; sec: the second way, Pic: of these the ones to unpack. us: thousandths of a ms together
struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } };
static bool look(U8* m, DWORD index, U8* file, DWORD type, U::Want& w) { U8** all = U::at<U8**>(m, 0x18); return all && U::want(all[index], type, file, w); } // with the lock of the textures held
static void most(volatile LONG& to, LONG us) { for (LONG l = to; us > l; l = to) if (InterlockedCompareExchange(&to, us, l) == l) break; }
__attribute__((force_align_arg_pointer)) static void __stdcall onTake(U8* m, DWORD index, U8* file, DWORD type) {
    Work in; Take was = (Take)g_call.was; auto dev = (ID3D11Device*)*U::g_dev; if (!g_want || g_short || !dev) { was(m, index, file, type); return; }
    U::Job j = {}; auto second = (CRITICAL_SECTION*)(m + 0xAC); (*g_enter)(second); bool ours = look(m, index, file, type, j.want); (*g_leave)(second); if (!ours) { was(m, index, file, type); return; } // nearly all: in the client's own format, nothing to unpack
    bool turn = WaitForSingleObject(g_turns, LATE) == WAIT_OBJECT_0; if (turn) {
        double t = U::now(); j.data = U::at<U8*>(file, 8); j.dev = dev; dev->AddRef(); j.hr = U::work(j); ReleaseSemaphore(g_turns, 1, 0); if (j.hr < 0 && !j.no) InterlockedIncrement(&g_failed);
        LONG us = (LONG)((U::now() - t) * 1e3); InterlockedIncrement(&g_done); InterlockedExchangeAdd(&g_us, us); most(g_longest, us);
    }
    (*g_enter)(g_lock); (*g_enter)(second); U::Want w; bool fits = turn && (j.hr >= 0 || j.no) && look(m, index, file, type, w) && U::fits(j, w); // the order in which the client takes them. It may take them again inside
    if (fits) { U::g_used = false; U::g_who = GetCurrentThreadId(); U::g_now = &j; } was(m, index, file, type); if (fits) { U::g_now = 0; U::g_who = 0; fits = U::g_used; U::g_used = false; }
    (*g_leave)(second); (*g_leave)(g_lock); InterlockedIncrement(fits ? &g_used : &g_other); if (j.tex) j.tex->Release(); if (j.dev) j.dev->Release(); // the file is the client's
}
__attribute__((force_align_arg_pointer)) static void __stdcall onSecond(U8* m, U8* r, void* z) { // both locks are held
    Work in; U::Want w; bool pic = g_want && look(m, U::at<DWORD>(r, 0xC), U::at<U8*>(r, 0x14), U::at<DWORD>(r, 4), w); double t = U::now(); ((In)g_second.was)(m, r, z); LONG us = (LONG)((U::now() - t) * 1e3); // r may be gone now
    InterlockedIncrement(&g_sec); InterlockedExchangeAdd(&g_secUs, us); most(g_secLong, us); if (pic) { InterlockedIncrement(&g_secPic); InterlockedExchangeAdd(&g_secPicUs, us); }
}
static bool find() {
    using namespace patch; HMODULE m = client(); char why[96]; if (!m || !U::can(why, sizeof why)) return false;
    U8* p = only(m, "80 B9 38 02 00 00 00 74 1A 8B 93 E8 00 00 00 8B 4D 08 52 8B 93 C4 00 00 00 51 50 52 E8 ?? ?? ?? ?? EB 18"); if (!p) return false; p += 28; // all textures wanted at once? Then the thread that has read it takes it in
    U8* f = target(p); if (!f || !same(f, "55 8B EC 51 83 7D 14 00 53 8B 5D 08 56 57 75 19") || !same(f + 0x29, "8B 35 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D6") || !same(f + 0x51, "8D BB AC 00 00 00") || !same(f + 0xBE, "6A 00 50 53 E8") || !same(f + 0xC7, "8B 35") || !same(f + 0xF2, "C2 10 00")) return false;
    g_enter = *(Lock**)(f + 0x2B); g_lock = *(CRITICAL_SECTION**)(f + 0x30); g_leave = *(Lock**)(f + 0xC9); if (!inside(g_enter) || !inside(g_lock, sizeof *g_lock) || !inside(g_leave)) return false; g_call = {p, (void*)onTake, f};
    U8* q = only(m, "83 F9 02 75 15 83 3B 00 74 10 80 3D ?? ?? ?? ?? 00 75 07 C7 43 44 01 00 00 00 8B 7C 24 14 8B 30 8B 58 14 6A 00 50 57 E8 ?? ?? ?? ?? 56"); if (!q || target(q + 39) != target(f + 0xC2)) return false; g_second = {q + 39, (void*)onSecond, target(q + 39)}; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; static bool hands; if (on) { if (!g_turns) g_turns = CreateSemaphoreA(0, AT_ONCE, AT_ONCE, 0); if (!g_turns) return false; g_done = g_used = g_other = g_failed = g_us = g_longest = g_sec = g_secUs = g_secLong = g_secPic = g_secPicUs = 0; bool ok = hands || U::handing(true); hands = true; /* counted once, however often this is called */ g_want = true; if (ok && lead(g_call) && lead(g_second)) return true; }
    g_want = false; bool ok = undo(g_call); ok = undo(g_second) && ok; for (int i = 0; i < 100 && g_work; i++) Sleep(50); ok = quiet(g_work) && ok; if (ok) { CloseHandle(g_turns); g_turns = 0; } if (hands) { hands = false; ok = U::handing(false) && ok; } return quiet() && ok && !on; // first nobody hands over any more, then the places go
}
static int tell(char* o, int size) { // since the last time
    LONG n = InterlockedExchange(&g_done, 0), u = InterlockedExchange(&g_used, 0), k = InterlockedExchange(&g_other, 0), f = InterlockedExchange(&g_failed, 0), us = InterlockedExchange(&g_us, 0), l = InterlockedExchange(&g_longest, 0);
    LONG s = InterlockedExchange(&g_sec, 0), su = InterlockedExchange(&g_secUs, 0), sl = InterlockedExchange(&g_secLong, 0), sp = InterlockedExchange(&g_secPic, 0), sq = InterlockedExchange(&g_secPicUs, 0);
    return snprintf(o, size, "%ld pictures unpacked before the drawing lock was taken, longest %.1f ms, together %.0f ms the lock was free; %ld of them used, %ld not, %ld failed. Taken in on the spot: %ld in %.0f ms, longest %.1f, of these %ld to unpack in %.0f ms%s", n, l / 1e3, us / 1e3, u, k, f, s, su / 1e3, sl / 1e3, sp, sq / 1e3, g_short ? "; addresses are short, so it rests" : "");
}
} }
