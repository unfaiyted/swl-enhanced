// keepscene: a cutscene. The client closes every window of the world when one begins and opens them all again at its end, some 50 in one frame, which is most of the second it stands still then (docs/client/loading.md). Here a few of them rest instead: closed for the client and hidden, but not thrown away.
// The client can do that by itself: windows with one of two flags in Modules.xml (GMF_DONT_UNLOAD, GMF_PRELOAD) are only made invisible when they close, are told so (OnModuleDeactivated), and are shown again when they open (OnModuleActivated). 23 of its own windows always do. We lend that flag to the windows below for the one call that closes them at the start of a scene, and take it back at once. No answer of the client is changed: its windows are closed during the scene for everybody who asks, and it opens them itself at the end.
// Only windows by name, each of them read: nothing they hear during a scene makes a sound, shows them, or sends anything. So not the ultimate (shows itself), the quests (sounds, and changes which quest is followed), nor the windows for shops, loot, trades and rewards (would open there).
// The gauges of the two weapons, by far the largest files among them, make a sound when a weapon is ready or empty. Our own UI turns that off while it rests (SwlPadRest.hush) and on again; without our UI at rest they are closed as ever.
// If anything else than the end of the scene comes, they are thrown away as the client would have done at the start: another state (a teleport, a zone, logging out), before the client acts on it; another character or none; the character dies; addresses get short; the switch goes off. The same for a window that the client does not open again at the end.
// Our own UI rests by itself meanwhile, see SwlPadRest. All of this runs on the client's main thread.
#pragma once
extern "C" { __attribute__((used)) volatile LONG swlpad_ksIn; __attribute__((used)) volatile int swlpad_ksHeld; __attribute__((used)) void *swlpad_ksMarks, *swlpad_ksGo, *swlpad_ksDrop, *swlpad_ksShow; } // somebody is in here; how many windows rest; functions of the client: its marks, what we stand before in a frame, let go of a thing, change a value of a window
namespace tweak { namespace keepscene {
using patch::U8; enum { MOST = 24, INPLAY = 1, SCENE = 0x10, OTHER = 0x1AC, KEEP = 0x20, KEPT = 0x60, NOBODY = 0x3BAA0C40 }; // OTHER: login, character creation, loading picture, dead, ghost. KEEP: the flag we lend, KEPT: it or the other one. NOBODY: a thing that counts its users in another way
static const char* const REST[] = {"SwlPadBar", "SwlPadSmall", "SwlPadDesk", "AbilityBar", "LeftEnergy", "RightEnergy", "HUDXPBar", "Compass", "LatencyWindow", "DodgeBar", "AnimaWheelLink", "PlayerCastBar", "LeftWeaponStatus", "RightWeaponStatus"};
typedef void (__stdcall *Close)(void*, int); typedef unsigned (__cdecl *Marks)(); typedef void* (__cdecl *Value)(const void*);
static patch::Call g_call[3]; static volatile U8* g_world; static Value g_value; static const char* g_visible; static volatile bool g_want; static keepui::Who g_who; static U8* g_held[MOST]; // g_world: is the client in the world
static volatile unsigned g_scenes, g_rested, g_back, g_other, g_gone, g_left; static int g_lines; static char g_shut[700]; static bool g_said; // since the last time: scenes, windows that rested and that came back; let go for another state, for the character or another reason, because the client did not open them. g_shut: names of those closed as ever
static unsigned marks() { return ((Marks)swlpad_ksMarks)(); }
static bool listed(const char* n) { for (auto s : REST) if (!strcmp(s, n)) return true; return false; }
static void* clip(const U8* w) { const U8* h = *(U8* const*)(w + 0x108); return h && *(void* const*)(h + 0x10) ? *(void* const*)(w + 0x10C) : 0; } // the window's file, as the client asks for it. 0: gone
static void hold(U8* w) { if (*(LONG*)(w + 8) != NOBODY) InterlockedIncrement((LONG*)(w + 8)); else (*(void (__fastcall***)(void*))w)[3](w); }
__attribute__((naked)) static void __cdecl drop(void*) { __asm__("pushl %edi; pushl %esi; pushl %ebx; movl 16(%esp),%edi; call *_swlpad_ksDrop; popl %ebx; popl %esi; popl %edi; ret"); }
__attribute__((naked)) static void __cdecl show(void*, const char*, const bool*) { __asm__("pushl %edi; pushl %esi; pushl %ebx; movl 16(%esp),%esi; movl 20(%esp),%ecx; pushl 24(%esp); call *_swlpad_ksShow; addl $4,%esp; popl %ebx; popl %esi; popl %edi; ret"); }
static bool off(const char* name) { // is this value of the client's settings there, and no? A string of the client: the text or where it lies, its length, room
    struct { const char* s; DWORD pad[3], n, room, more; } t = {name, {}, (DWORD)strlen(name), 31, 0}; DWORD* v = (DWORD*)g_value(&t); if (!v || v[0] - 2 > 7) return false; return !(v[1] > 0x10 ? *(U8**)(v + 2) : (U8*)(v + 2))[0]; // every kind of value starts with a byte that is 0 for no
}
static void away(U8* w) { if (*(LONG*)(w + 8) != 1 && !w[0x44] && clip(w)) ((Close)g_call[0].was)(w, 0); drop(w); } // without the flag the client throws it away. Only we still know it: then its interface is gone, and the file went with it
static void letGo() { int n = swlpad_ksHeld; swlpad_ksHeld = 0; onesweep::Turn t; for (int i = 0; i < n; i++) away(g_held[i]); }
static void quietly() { // the gauges of the weapons rest only with our UI, which keeps them silent
    int n = swlpad_ksHeld, k = 0; for (int i = 0; i < n; i++) if (!strcmp(keepui::name(g_held[i]), "SwlPadBar")) return; onesweep::Turn t; for (int i = 0; i < n; i++) { U8* w = g_held[i]; if (strstr(keepui::name(w), "WeaponStatus")) { away(w); g_gone = g_gone + 1; } else g_held[k++] = w; } swlpad_ksHeld = k;
}
static bool still() { keepui::Who w; return keepui::who(w) && w.it == g_who.it && w.kind == g_who.kind && w.number == g_who.number; }
struct In { In() { InterlockedIncrement(&swlpad_ksIn); } ~In() { InterlockedDecrement(&swlpad_ksIn); } };
__attribute__((force_align_arg_pointer)) static void __stdcall onClose(U8* w, int how) { // the client closes one window
    In in; auto close = (Close)g_call[0].was; unsigned m; if (!g_want || how || !*g_world || ((m = marks()) & (INPLAY | SCENE | OTHER)) != SCENE) { close(w, how); return; } // only a scene has closed it
    if (!g_said) { g_said = true; g_shut[0] = 0; g_scenes = g_scenes + 1; } DWORD& flags = *(DWORD*)(w + 0x40); void* c = clip(w); const char* name = keepui::name(w); bool rests = listed(name) && !(flags & KEPT) && !g_short && swlpad_ksHeld < MOST && c && ((U8*)c)[0x50] && w[0x45] && (swlpad_ksHeld ? still() : keepui::who(g_who));
    if (!rests) { size_t l = strlen(g_shut); if (!(flags & KEPT) && c && l < sizeof g_shut - 40) snprintf(g_shut + l, 40, " %.36s", name); close(w, how); return; }
    hold(w); flags |= KEEP; close(w, how); flags &= ~(DWORD)KEEP; g_held[swlpad_ksHeld] = w; swlpad_ksHeld = swlpad_ksHeld + 1; g_rested = g_rested + 1;
}
static void note(const char* what, int n) { if (!g_say || g_lines >= 40) return; g_lines++; char s[1000]; int l = snprintf(s, sizeof s, "keepscene: %s, %d windows", what, n); for (int i = 0; i < swlpad_ksHeld; i++) l += snprintf(s + l, sizeof s - l, " %.30s", keepui::name(g_held[i])); if (g_said) snprintf(s + l, sizeof s - l, "; closed as ever:%s", g_shut); g_say(s); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_ksFrame() { // once a frame, before the interface moves on
    if (g_said) { quietly(); note("a scene has begun, at rest", swlpad_ksHeld); g_said = false; } if (!swlpad_ksHeld) return; unsigned m = marks(); int n = swlpad_ksHeld;
    if (!(m & INPLAY) || (m & (SCENE | OTHER))) { if ((m & SCENE) && !(m & OTHER) && g_want && !g_short && still()) return; note("not the end of the scene, let go", n); g_gone = g_gone + n; letGo(); return; } // the scene goes on, or something else has come
    swlpad_ksHeld = 0; int back = 0; onesweep::Turn t; for (int i = 0; i < n; i++) { U8* w = g_held[i]; if (!w[0x44]) { away(w); continue; } back++; void* c = clip(w); static const bool no = false; if (c && !strcmp(keepui::name(w), "AbilityBar") && off("ability_bar_visibility")) show((U8*)c + 0x38, g_visible, &no); drop(w); } // the bar looks at this setting only when it is made, and the client shows whatever it opens
    g_back = g_back + back; g_left = g_left + (n - back); note("the scene is over, back", back);
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_ksState(int) { if (!swlpad_ksHeld) return; int n = swlpad_ksHeld; note("the client's state changes, let go", n); g_other = g_other + n; letGo(); } // before it does anything about it
#define KS_IN "lock; incl _swlpad_ksIn; "
#define KS_OUT "lock; decl _swlpad_ksIn; "
__attribute__((naked)) static void onState() { __asm__("cmpl $0,_swlpad_ksHeld; je 1f; " KS_IN PATCH_SAVE "pushl %edi; call _swlpad_ksState; addl $4,%esp; " PATCH_LOAD KS_OUT "1: jmp *_swlpad_ksMarks"); } // edi: the new state
__attribute__((naked)) static void onFrame() { __asm__(KS_IN PATCH_SAVE "call _swlpad_ksFrame; " PATCH_LOAD KS_OUT "jmp *_swlpad_ksGo"); } // the stack: for the client's function
static bool find() {
    using namespace patch; HMODULE m = client(); char why[96]; if (!m || !keepui::can(why, sizeof why) || !onesweep::can(why, sizeof why)) return false; // both know places we need, and the calls we lead are not theirs
    U8 *site = onesweep::g_call[9].at + 10, *close = target(site), *rule = keepui::g_call[0].at - 12, *mark = (U8*)keepui::g_call[1].was; if (!close || !same(site - 3, "6A 00 56 E8") || !same(close, "55 8B EC 81 EC BC 00 00 00")) return false;
    if (!same(close + 0x289, "F6 43 40 60 74 2F 80 7B 4D 00") || !same(close + 0x2A1, "8B 75 BC 8D 4D C3 51 B9 ?? ?? ?? ?? 83 C6 38 C6 45 C3 00 E8 ?? ?? ?? ?? 83 C4 04")) return false; // the flags, and how it hides a window
    U8 *value = target(rule + 4), *shows = target(close + 0x2B4), *give = target(rule + 0xA8); if (!value || !shows || !give || !same(value, "55 8B EC 51 A1") || !same(shows, "55 8B EC 83 EC 44") || !same(give, "55 8B EC 83 E4 F8 51 8B 47 08 56 3D 40 0C AA 3B")) return false;
    const char* visible = *(const char**)(close + 0x2A9); if (!inside(visible, 9) || strcmp(visible, "_visible") || !same(mark + 0x15, "3A 05") || !inside(*(U8**)(mark + 0x17))) return false;
    U8* state = only(m, "E8 ?? ?? ?? ?? 83 E0 04 33 D2 84 DB 74 0E 0B C2 75 1A 50 6A 04 E8"); U8* go = only(m, "50 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 33 F6 3B C3 74 25 8D 48 04 8B 51 08"); if (!state || !go || go > keepui::g_call[2].at || keepui::g_call[2].at - go > 0x60) return false; // a change of state, before anything is done about it; the frame, right before the interface moves on
    U8 *ask = target(state), *next = target(go + 1); if (!ask || !next || !same(ask, "55 8B EC 83 E4 F8 83 EC 28 A1")) return false;
    g_world = *(U8**)(mark + 0x17); g_value = (Value)value; g_visible = visible; swlpad_ksShow = shows; swlpad_ksDrop = give; swlpad_ksMarks = ask; swlpad_ksGo = next; g_call[0] = {site, (void*)onClose, close}; g_call[1] = {state, (void*)onState, ask}; g_call[2] = {go + 1, (void*)onFrame, next}; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { g_scenes = g_rested = g_back = g_other = g_gone = g_left = 0; g_lines = 0; g_said = false; if (lead(g_call[2]) && lead(g_call[1]) && lead(g_call[0])) { g_want = true; return true; } } // the place that begins it comes last
    g_want = false; for (int i = 0; i < 100 && (swlpad_ksHeld || swlpad_ksIn); i++) Sleep(50); if (swlpad_ksHeld) return false; // the next frame lets go of what rests
    bool ok = true; for (auto& c : g_call) ok = undo(c) && ok; return quiet(swlpad_ksIn) && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    unsigned s = g_scenes, r = g_rested, b = g_back, t = g_other, c = g_gone, l = g_left; g_scenes = g_rested = g_back = g_other = g_gone = g_left = 0;
    return snprintf(o, size, "%u scenes, %u windows rested, %u came back; let go: %u for another state, %u for the character or another reason, %u the game did not open again", s, r, b, t, c, l);
}
} }
