// keepui: a teleport within the zone. The client takes the mark for "in the world" away and gives it back 25 ms later, in the same frame, and so closes every window of the world and opens them all again before a picture is drawn: most of the half second it stands still (docs/client/loading.md). Here a few windows stay instead.
// Everything of the client's stays as it is: its state, its marks, every message and what is told to the server. Only when it asks one of the windows below whether it should be open (always the same question, at one place), and the answer has just become no while the state is "teleport within the zone", the answer is yes. Moments later the mark is back and the answer is yes by itself.
// Only windows by name, each of them read: they show your own character by news of the client, and nothing of a place or of others. Name tags, target, group, cast bars, damage numbers, shops, talks, bags and all the rest are closed and opened as ever, at the same moment, so nobody is seen or can be chosen sooner or later.
// Nothing is held beyond the frame: if the mark is not back when the interface is about to move on, the windows are closed at once, before a picture shows them. The same if any other state comes (loading, another zone, logging out), if the character is not the same one afterwards, or when this is switched off.
// Our own UI learns of it through SwlPadArrive. All of this runs on the client's main thread.
#pragma once
extern "C" { __attribute__((used)) volatile unsigned char swlpad_kuHold; __attribute__((used)) volatile LONG swlpad_kuIn; __attribute__((used)) void *swlpad_kuOpen, *swlpad_kuGo; } // windows are being held; somebody is in here; the client's own functions at two of the places
namespace tweak { namespace keepui {
using patch::U8; enum { INPLAY = 12, WITHIN = 13, MOST = 48 }; // the client's states: in the world, teleport within the zone
static const char* const STAY[] = {"SwlPadBar", "SwlPadSmall", "SwlPadDesk", "AbilityBar", "UltimateAbility", "LeftWeaponStatus", "RightWeaponStatus", "LeftEnergy", "RightEnergy", "HUDXPBar", "Compass", "HUDBackground", "LatencyWindow", "DodgeBar", "MissionTracker", "GetEffects"};
typedef void (__cdecl *State)(int); typedef void (__fastcall *Round)(void*); struct Who { void* it; DWORD kind, number; };
static patch::Call g_call[3]; static Round g_round; static U8 **g_all, **g_world; static volatile bool g_want; static Who g_who; static void* g_kept[MOST]; static void* g_shut[MOST]; static int g_nKept, g_nShut; // for this teleport
static volatile unsigned g_times, g_stayed, g_closed, g_late, g_other, g_changed; static int g_lines; // since the last time: teleports within the zone, windows that stayed and that did not; let go before the mark was back: by the frame, by another state, by another character
static const char* name(const U8* w) { const U8* s = w + 0x24; return *(DWORD*)(s + 0x14) >= 16 ? *(const char* const*)s : (const char*)s; } // of a window
static bool listed(const char* n) { for (auto s : STAY) if (!strcmp(s, n)) return true; return false; }
static bool who(Who& o) { // the player's character: where it lies and its number. false: there is none
    void* w = *g_world; if (!w) return false; void** v = *(void***)w; o.it = ((void* (__fastcall*)(void*))v[4])(w); const DWORD* id = o.it ? ((const DWORD* (__fastcall*)(void*))v[10])(w) : 0; if (!id) return false; o.kind = id[0]; o.number = id[1]; return true;
}
static void once(void** a, int& n, void* w) { for (int i = 0; i < n; i++) if (a[i] == w) return; if (n < MOST) a[n++] = w; }
static void letGo() { swlpad_kuHold = 0; onesweep::Turn t; g_round(*g_all); } // the client goes through all its windows as it does by itself, and closes them
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_kuAsk(U8* w) { // the client's answer is no
    if (!w[0x44]) return 0; bool stays = listed(name(w)); once(stays ? g_kept : g_shut, stays ? g_nKept : g_nShut, w); return stays;
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_kuFrame() { if (!swlpad_kuHold) return; g_late = g_late + 1; letGo(); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_kuState(int world, int state) { // the client's state has changed, and its windows are about to learn
    auto on = (State)g_call[1].was; if (state == WITHIN && !world && g_want && !swlpad_kuHold && who(g_who)) { g_nKept = g_nShut = 0; swlpad_kuHold = 1; on(world); if (!g_nKept) swlpad_kuHold = 0; return; }
    if (!swlpad_kuHold) { on(world); return; }
    Who now; bool back = state == INPLAY && world, same = back && who(now) && now.it == g_who.it && now.kind == g_who.kind && now.number == g_who.number; if (!same) { if (back) g_changed = g_changed + 1; else g_other = g_other + 1; letGo(); on(world); return; }
    swlpad_kuHold = 0; g_times = g_times + 1; g_stayed = g_stayed + g_nKept; g_closed = g_closed + g_nShut;
    if (g_say && g_lines < 40) { g_lines++; char s[500]; int n = snprintf(s, sizeof s, "keepui: a teleport within the zone, %d windows were closed as ever, %d stayed:", g_nShut, g_nKept); for (int i = 0; i < g_nKept && n < (int)sizeof s - 40; i++) n += snprintf(s + n, sizeof s - n, " %.30s", name((U8*)g_kept[i])); g_say(s); }
    on(world);
}
#define KU_IN "lock; incl _swlpad_kuIn; "
#define KU_OUT "lock; decl _swlpad_kuIn; "
__attribute__((naked)) static void onOpen() { __asm__(KU_IN "call *_swlpad_kuOpen; testb %al,%al; jne 1f; cmpb $0,_swlpad_kuHold; je 1f; " PATCH_SAVE "pushl %esi; call _swlpad_kuAsk; addl $4,%esp; movl %eax,156(%esp); " PATCH_LOAD "1: " KU_OUT "ret"); } // eax: the window's condition, esi: the window. The answer goes into the saved eax
__attribute__((naked)) static void onState() { __asm__(KU_IN "pushl %edi; pushl 8(%esp); call _swlpad_kuState; addl $8,%esp; " KU_OUT "ret"); } // edi: the new state
__attribute__((naked)) static void onFrame() { __asm__("cmpb $0,_swlpad_kuHold; je 1f; " KU_IN PATCH_SAVE "call _swlpad_kuFrame; " PATCH_LOAD KU_OUT "1: jmp *_swlpad_kuGo"); } // edi and the stack: for the client's function
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* open = only(m, "8D 4E 5C 51 E8 ?? ?? ?? ?? 83 C4 04 E8 ?? ?? ?? ?? 8A D8 84 DB 74 40 80 7E 44 00 75 3A 83 7E 48 00 74 34 8B 0D ?? ?? ?? ?? 8B 11 8B 42 10 FF D0 85 C0"); // should this window be open?
    U8* state = only(m, "83 FF 0C 0F 94 C2 0F B6 C2 50 E8 ?? ?? ?? ?? 83 C4 04 5F 5E 5B 8B E5 5D C2 04 00"); // the last step after a change of state: in the world or not
    U8* go = only(m, "F3 0F 10 44 24 18 51 8D 7E 04 F3 0F 11 04 24 E8 ?? ?? ?? ?? F3 0F 10 44 24 18 51 F3 0F 11 04 24 56 E8"); if (!open || !state || !go || !same(open + 0xAD, "3A 5E 44 0F 84")) return false; // the interface moves on, once a frame
    U8 *test = target(open + 12), *mark = target(state + 10), *move = target(go + 15); if (!test || !mark || !move || !same(test, "55 8B EC 51 56 8B F0 8B 06 83 C0 FE 83 F8 07") || !code(mark, 0x170) || !same(mark, "55 8B EC 83 EC 54") || !same(mark + 0x147, "8B 0D ?? ?? ?? ?? C7 45 D8 00 00 00 00 E8")) return false;
    char why[96]; if (!onesweep::can(why, sizeof why) || onesweep::g_call[5].at != mark + 0x154) return false; U8* round = (U8*)onesweep::g_call[5].was; if (!round || !same(round, "55 8B EC 83 E4 F8 51 53 8B D9 8B 43 0C") || !same(round + 0x4B, "8B CF E8")) return false; U8* one = target(round + 0x4D); if (!one || one > open || open - one > 0x400) return false; // it asks at the place above. The round comes from onesweep: that one leads the call to it, and may be on already
    g_all = *(U8***)(mark + 0x149); g_world = *(U8***)(open + 37); if (!inside(g_all) || !inside(g_world)) return false; g_round = (Round)round; g_call[0] = {open + 12, (void*)onOpen, test}; g_call[1] = {state + 10, (void*)onState, mark}; g_call[2] = {go + 15, (void*)onFrame, move}; swlpad_kuOpen = test; swlpad_kuGo = move; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { g_times = g_stayed = g_closed = g_late = g_other = g_changed = 0; g_lines = 0; if (lead(g_call[2]) && lead(g_call[0]) && lead(g_call[1])) { g_want = true; return true; } } // the place that begins it comes last
    g_want = false; for (int i = 0; i < 100 && (swlpad_kuHold || swlpad_kuIn); i++) Sleep(50); if (swlpad_kuHold) return false; // what is held is closed or open again within the frame
    bool ok = true; for (auto& c : g_call) ok = undo(c) && ok; return quiet(swlpad_kuIn) && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    unsigned t = g_times, k = g_stayed, c = g_closed, l = g_late, s = g_other, w = g_changed; g_times = g_stayed = g_closed = g_late = g_other = g_changed = 0;
    return snprintf(o, size, "%u teleports within the zone, %u windows stayed, %u closed and opened; given up: %u the way was longer than a frame, %u for another state, %u another character", t, k, c, l, s, w);
}
} }
