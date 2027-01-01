// onesweep: when a window of the game's interface is closed, the client lets the Flash engine look through all its memory for what is not used any more (docs/client/loading.md). One look takes about 10 ms, and it is done for each window. At a teleport and at a change of zone all windows close one after the other, so one frame has eight such looks and more in a row.
// Here, while the client goes through its windows to close and open them, the look is put off, and done once: before the first window is opened, or at the latest when the client is through with them. So it never lasts into anything else, not even to the end of the frame, and until then nothing new is made that would need the memory: at no time there is more in use than before the first window closed.
// A window that closes alone, or anywhere else, is swept for at once as ever, unless the switch `latesweep` (t_latesweep.h) is on, which puts that look off for some frames. So is everything while addresses are short, and if the client should not come back from such a round (then the marks of it are thrown away after two seconds).
// Everything of this runs on the client's main thread, where the interface lives.
// The same places can also just take notes (switch "watch"): who closes or opens the interface, by which of the marks, how long that took. One line in the log each time; nothing is changed by that.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_osHold, *swlpad_osPast; } // the client's own small function at that place; where it goes on when the look is left out
namespace tweak { namespace onesweep {
using patch::U8; enum { SWEEP = 48, STUCK = 2000 }; // SWEEP: which function of a movie does it
typedef void (__cdecl *Set)(const void*, const void*); typedef void (__fastcall *Round)(void*); typedef void (__stdcall *Open)(void*);
static patch::Call g_call[10]; static U8*** g_ui; static volatile bool g_want; static int g_depth; static DWORD g_since; static void* g_due; static volatile LONG g_work; // g_ui: where the client keeps its list of windows. g_due: the movie that waits for its look. g_work: rounds under way
static volatile unsigned g_asked, g_once, g_alone, g_most; static unsigned g_now; static double g_ms, g_long; // since the last time. g_now: put off in this round
static volatile bool g_late; static bool g_lone; static DWORD g_loneFrom, g_loneAt; static int g_loneFrames; static volatile unsigned g_lateAsked, g_lateOnce; static double g_lateMs, g_lateLong; // for latesweep. g_lone: what is due came from windows that closed alone. From: the first of them, At: the latest; Frames: since then
struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } };
static void* movie() { U8* m = (U8*)*g_ui; U8* w = m ? *(U8**)(m + 0x44) : 0; return w ? *(void**)(w + 0x10) : 0; } // as the client finds it at that place
static void sweep() { // with nothing due it does nothing
    void* m = g_due; g_due = 0; unsigned n = g_now; g_now = 0; bool lone = g_lone; g_lone = false; if (!m || m != movie()) return; // another interface by now: the old one took its memory with it
    LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a); (*(void (__fastcall***)(void*))m)[SWEEP](m); QueryPerformanceCounter(&b); double t = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; if (lone) { g_lateOnce = g_lateOnce + 1; g_lateMs += t; if (t > g_lateLong) g_lateLong = t; } if (!n) return; g_once = g_once + 1; g_ms += t; if (t > g_long) g_long = t; if (n > g_most) g_most = n;
}
// ---------- the notes ----------
static volatile bool g_notes; static DWORD g_marks, g_minute; static int g_lines; static unsigned g_opened, g_gone; static bool g_known; // marks: as last seen; opened, gone: windows opened and files let go, ever
static const DWORD MATTER = 0x1F; // 1: the character is in the world and nothing covers it, which some 100 of the 140 windows ask for. 4, 8, 16: any of these takes the 1 away
struct Note { // of one of the client's steps, written when it is over
    LARGE_INTEGER a; unsigned o, g; bool on; Note() : o(g_opened), g(g_gone), on(g_notes) { if (on) QueryPerformanceCounter(&a); }
    void say(const char* what, const U8* by, DWORD from, DWORD to) { if (!on || !g_say) return; LARGE_INTEGER f, b; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&b); double ms = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; if (from == to && ms < 1 && o == g_opened && g == g_gone) return;
        DWORD m = GetTickCount() / 60000; if (m != g_minute) { g_minute = m; g_lines = 0; } if (g_lines++ >= 40) return; char c[24] = "", s[240]; if (by && patch::inside(by)) snprintf(c, sizeof c, " by %x", (unsigned)(by - patch::g_base + 0x400000)); snprintf(s, sizeof s, "the interface: %s%s, marks %lx to %lx, %.0f ms, %u windows opened, %u files let go", what, c, from, to, ms, g_opened - o, g_gone - g); g_say(s); }
};
struct Turn { Work in; Turn() { if (!g_depth++) g_since = GetTickCount(); } ~Turn() { if (g_depth > 0 && !--g_depth) sweep(); } };
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_osAsk(void* m) { // 1: later
    g_gone++;
    if (g_depth && GetTickCount() - g_since > STUCK) { g_depth = 0; g_due = 0; g_now = 0; g_lone = false; } // this look does it for all
    if (g_late && !g_depth && !g_short && m && (!g_due || g_due == m)) { DWORD t = GetTickCount(); if (!g_due) g_loneFrom = t; g_due = m; g_lone = true; g_loneAt = t; g_loneFrames = 0; g_lateAsked = g_lateAsked + 1; return 1; }
    if (!g_want || !g_depth || g_short || !m || (g_due && g_due != m)) { g_alone = g_alone + 1; return 0; } // what is owed stays owed: the core may leave this look out (src/sweep.h, onFull)
    g_due = m; g_now++; g_asked = g_asked + 1; return 1;
}
__attribute__((naked)) static void onSweep() { __asm__(PATCH_IN PATCH_SAVE "pushl %ecx; call _swlpad_osAsk; addl $4,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; " PATCH_OUT "jmp *_swlpad_osHold; 1: " PATCH_OUT "pushl _swlpad_osPast; popl (%esp); ret"); } // ecx: the movie. The return address is the only thing changed
template <int I> __attribute__((force_align_arg_pointer)) static void __cdecl onSet(const void* a, const void* b) {
    Note n; const U8* by = 0; DWORD to = 0, from = 0; if (n.on) { to = ((const DWORD*)b)[2]; from = g_known ? g_marks : to; g_marks = to; g_known = true; if (I < 4) { by = ((const U8* const*)((const U8*)a + (I == 1 ? 0x48 : 0x44)))[1]; if (by) by -= 5; } } // a lies in the frame of the client's function: who called it stands right above
    { Turn t; ((Set)g_call[I].was)(a, b); } if ((from ^ to) & MATTER) n.say("the marks change", by, from, to);
} // the client changes the state its windows go by, and each of them answers at once
template <int I> __attribute__((force_align_arg_pointer)) static void __fastcall onRound(void* all) { Note n; { Turn t; ((Round)g_call[I].was)(all); } n.say(I == 5 ? "in or out of the world" : I == 6 ? "made anew, closing" : I == 7 ? "made anew, opening" : "all windows close", 0, g_marks, g_marks); } // or goes through all of them
__attribute__((force_align_arg_pointer)) static void __stdcall onOpen(void* w) { Work in; g_opened++; if (g_due) sweep(); ((Open)g_call[9].was)(w); }
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* s = only(m, "8B 77 44 8B 4E 10 85 C9 74 05 E8 ?? ?? ?? ?? 8B 76 10 8B 16 8B 82 C0 00 00 00 8B CE FF D0 8B CE E8 ?? ?? ?? ?? 8D 4D E0"); // a window's file has been let go: hold the movie, look through its memory, let go of it
    U8* who = s ? s - 0x158 : 0; if (!s || !same(who, "55 8B EC 83 EC 34 A1") || !target(s + 10)) return false;
    U8* told = 0; { Text t[8]; int n = texts(m, t, 8); const char* sig = "55 8B EC 51 8B 55 08 8B 0D ?? ?? ?? ?? E8 ?? ?? ?? ?? 59 5D C3"; for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 24; p < e && (p = (U8*)memchr(p, 0x55, e - p)); p++) if (same(p, sig) && target(p + 13) == who) { if (told) return false; told = p; } } if (!told) return false;
    U8* mark = only(m, "8B 0D ?? ?? ?? ?? C7 45 D8 00 00 00 00 E8 ?? ?? ?? ?? 8B 4D F8 5F 33 CD"); // the client's state has changed: the mark is set, then a round through all windows
    U8* late = only(m, "83 E2 04 33 C0 0B D0 74 05 E8 ?? ?? ?? ?? 6A 00"); // close all of them now
    U8* again = only(m, "8B 0D ?? ?? ?? ?? C6 05 ?? ?? ?? ?? 00 E8 ?? ?? ?? ?? E8"); U8* back = only(m, "8B 0D ?? ?? ?? ?? C6 05 ?? ?? ?? ?? 01 E8 ?? ?? ?? ?? 83 3D"); // the interface made anew: a round to close, one to open
    U8* open = only(m, "84 DB 74 08 56 E8 ?? ?? ?? ?? EB 08 6A 00 56 E8 ?? ?? ?? ?? 51 54"); if (!mark || !late || !again || !back || !open) return false; // one window: open or close
    U8* round = target(mark + 13); if (!round || !same(round, "55 8B EC 83 E4 F8 51 53 8B D9 8B 43 0C") || target(again + 13) != round || target(back + 13) != round) return false; U8* close = target(late + 9); if (!close || !same(close, "53 8B 1D") || !same(close + 0x41, "6A 01 57 E8") || target(close + 0x44) != target(open + 15)) return false;
    U8* set[4] = {mark - 0x22, late + 0x45, mark + 0x336, mark + 0x582}; const char* args[4] = {"8D 45 D4 50 8D 4D B8 51", "8D 45 D8 50 8D 4D BC 51", "8D 45 D8 50 8D 4D BC 51", "8D 4C 24 18 51 8D 54 24 3C 52"}; int len[4] = {8, 8, 8, 10}; U8* value = 0; // the four places that set the mark, with the same function
    for (int i = 0; i < 4; i++) { if (!inside(set[i] - 16, 32) || !same(set[i] - len[i], args[i]) || !same(set[i] + 5, "83 C4 08")) return false; U8* t = target(set[i]); if (!t || (value && t != value)) return false; value = t; } if (!same(value, "55 8B EC 83 E4 F8 83 EC 2C A1")) return false;
    U8* site[] = {s + 10, set[0], set[1], set[2], set[3], mark + 13, again + 13, back + 13, late + 9, open + 5}; void* ours[] = {(void*)onSweep, (void*)onSet<1>, (void*)onSet<2>, (void*)onSet<3>, (void*)onSet<4>, (void*)onRound<5>, (void*)onRound<6>, (void*)onRound<7>, (void*)onRound<8>, (void*)onOpen};
    for (int i = 0; i < 10; i++) { U8* t = target(site[i]); if (!t || !code(t, 16)) return false; g_call[i] = {site[i], ours[i], t}; }
    g_ui = *(U8****)(told + 9); if (!inside(g_ui)) return false; swlpad_osHold = g_call[0].was; swlpad_osPast = s + 37; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool idle() { for (int i = 0; i < 100 && g_work; i++) Sleep(50); return patch::quiet(g_work); } // a round takes as long as the windows need
static int g_users; // the switch, and the notes
static bool placed(bool on) { // the calls lead through here while one of the two is on. true counts even if it fails, so false has to follow in any case
    using namespace patch; bool ok = true; if (on) { if (g_users++) return true; for (int i = 9; i >= 0 && ok; i--) ok = lead(g_call[i]); return ok; } // the place that asks comes last
    if (--g_users) return true; for (auto& c : g_call) ok = undo(c) && ok; ok = idle() && ok; return quiet() && ok; // a round under way still does the look it owes, then nobody comes here any more
}
static bool set(bool on) {
    if (on) { g_asked = g_once = g_alone = g_most = 0; g_ms = g_long = 0; if (placed(true)) { g_want = true; return true; } } g_want = false; return placed(false) && !on;
}
static bool notes(bool on) { static bool is; if (on == is) return true; char why[96]; if (on) { if (!can(why, sizeof why)) return false; g_known = false; is = true; if (placed(true)) { g_notes = true; return true; } } g_notes = false; is = false; return placed(false) && !on; }
static int tell(char* o, int size) { // since the last time
    unsigned a = g_asked, n = g_once, k = g_alone, m = g_most; double t = g_ms, l = g_long; g_asked = g_once = g_alone = g_most = 0; g_ms = g_long = 0;
    return snprintf(o, size, "%u looks through the interface's memory put off while windows closed, %u made instead, %.0f ms, longest %.1f; most for one: %u; %u made at once as ever%s", a, n, t, l, m, k, g_short ? "; addresses are short, so it rests" : "");
}
} }
