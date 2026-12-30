// letgo: only counts. When a window of the interface has thrown away a picture, the drawing thread gives its texture back the next time it draws that window (0xB16A40 once a frame, 0x125B520 for each window, 0x14AFB50 for a texture). In Agartha it once stood there for 150 ms or more. This says whether that is many textures, or one call that does not come back: how many in a frame, how long each took, and the how many-th window it was.
// The client has two ways at 0x14AFB50: any other thread only puts the texture on a list for later, the drawing thread gives it back at once. Which of the two is told apart as the client does it. One texture can be several pictures, each with a view; the time is that of a whole texture.
// The name of the window is not told: the drawing thread has none at hand.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_lgWindow; __attribute__((used)) unsigned swlpad_lgNo; }
namespace tweak { namespace letgo {
using patch::U8; typedef void (__stdcall* All)(void*); typedef void (__attribute__((thiscall)) * One)(U8*); static patch::Call g_all, g_window, g_one; enum { PICTURES = 0x25, OWNER = 0x10 }; static const double LONG_ = 5;
struct Frame { unsigned n, pictures, windows, no; double ms, one; DWORD at; }; struct Sum { unsigned frames, some, n, longs; double ms; Frame most, slow; }; static Sum g_sum; static Frame g_now; static DWORD g_thread; static volatile LONG g_later, g_else; // most: the frame with most textures. slow: the one that stood longest. no: the window with the slowest one. later: put on the list. else: given back at once, but not while the windows are drawn
static LONGLONG ticks() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; } static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1000. / f.QuadPart; }
__attribute__((force_align_arg_pointer)) static void __stdcall onAll(void* list) { // all windows of a frame
    patch::In in; g_now = {}; swlpad_lgNo = 0; g_thread = GetCurrentThreadId(); ((All)g_all.was)(list); g_thread = 0; Frame& f = g_now; Sum& s = g_sum; s.frames++; f.windows = swlpad_lgNo; if (!f.n) return;
    f.at = GetTickCount(); s.some++; s.n += f.n; s.ms += f.ms; if (f.n > s.most.n) s.most = f; if (f.ms > s.slow.ms) s.slow = f;
}
__attribute__((naked)) static void onWindow() { __asm__("lock; incl _swlpad_lgNo; jmp *_swlpad_lgWindow"); }
__attribute__((thiscall, force_align_arg_pointer)) static void onOne(U8* t) {
    patch::In in; DWORD me = GetCurrentThreadId(), owner = *(DWORD*)(*(U8**)(*(U8**)(t + OWNER) + 8) + 0x30); unsigned pictures = t[PICTURES]; if (owner != me) { InterlockedIncrement(&g_later); ((One)g_one.was)(t); return; }
    if (g_thread != me) { InterlockedIncrement(&g_else); ((One)g_one.was)(t); return; } LONGLONG a = ticks(); ((One)g_one.was)(t); double took = ms(ticks() - a); Frame& f = g_now; f.n++; f.pictures += pictures; f.ms += took; if (took > f.one) { f.one = took; f.no = swlpad_lgNo; } if (took >= LONG_) g_sum.longs++;
}
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false; U8 *a = only(m, "8D 4F 04 51 E8 ?? ?? ?? ?? 8B B7 AC 00 00 00 E8"), *w = only(m, "50 8D 4D F8 E8 ?? ?? ?? ?? 84 C0 74 13 8B 5B 28"), *o = only(m, "C7 46 08 00 00 00 00 C7 46 0C 00 00 00 00 E8 ?? ?? ?? ?? 8B 46 34 8D 4E 38"); if (!a || !w || !o) return false;
    U8 *fa = target(a + 4), *fw = target(w + 4), *fo = target(o + 14); if (!fa || !fw || !fo || !same(fa, "55 8B EC 83 EC 20 8B 4D 08 53 56 57") || w < fa || w > fa + 0x180 || !same(fw, "55 8B EC 83 EC 0C 56 8B F1 8B 06") || !same(fo, "55 8B EC 83 EC 18 56 8B F1 8B 46 10 57 8B 78 08 83 7F 30 00") || !same(fo + 0x25, "3B 47 30 74 04 C6 45 FF 01 80 7E 25 00")) return false;
    g_all = {a + 4, (void*)onAll, fa}; g_window = {w + 4, (void*)onWindow, fw}; g_one = {o + 14, (void*)onOne, fo}; swlpad_lgWindow = fw; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) { using namespace patch; if (on) { g_sum = {}; g_later = g_else = 0; if (lead(g_window) && lead(g_one) && lead(g_all)) return true; } bool ok = undo(g_all); ok = undo(g_one) && ok; ok = undo(g_window) && ok; return quiet() && ok && !on; }
static int tell(char* o, int size) { // since the last time
    Sum s = g_sum; g_sum = {}; LONG later = InterlockedExchange(&g_later, 0), other = InterlockedExchange(&g_else, 0); DWORD t = GetTickCount(); int k = snprintf(o, size, "%u frames, in %u of them textures of windows were given back by the drawing thread, %u in all in %.1f ms; %u took %.0f ms or more each; %ld were only put on the list for later, %ld given back elsewhere", s.frames, s.some, s.n, s.ms, s.longs, LONG_, later, other);
    auto one = [&](const char* what, const Frame& f) { if (k < size) k += snprintf(o + k, size - k, ". %s %u textures (%u pictures) in %.1f ms, the slowest %.1f ms, at window %u of %u, %lu s ago", what, f.n, f.pictures, f.ms, f.one, f.no, f.windows, (unsigned long)(t - f.at) / 1000); }; if (s.some) { one("The frame that took longest:", s.slow); one("With most of them:", s.most); } return std::min(k, size - 1);
}
} }
