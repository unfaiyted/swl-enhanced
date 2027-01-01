// latesweep: two more moments at which the client has the Flash engine look through all its memory at once, in the middle of a frame that is long already. In the evening of 2026-12-31 they were 53 and 27 long frames, more than those of the engine's own count (docs/performance.md).
// 1. A window of the interface closes alone, or several do one after the other. The look that follows at once (see t_onesweep.h, which has the place) is put off: until no window has closed for a moment and a frame was short, at most half a second, and always before the next window opens. So several windows need one look, and it does not fall into the frame in which they closed.
//    Not longer: what is left of a closed window may still hear the game's signals until then.
// 2. A picture or file has been loaded for a clip that is gone by now. Nothing of it has run or was ever seen, only its memory is to be had back. That look is left out; the next one finds it (src/sweep.h says when, a closing window brings one too).
// While addresses are short both are done at once, as the client does it. Everything here runs on the client's main thread. It needs the places of onesweep, not its being on: rounds through all windows are that switch's matter.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_lsPast; __attribute__((used)) void *swlpad_lsAll; } // what the client does next in its main loop; its own full look
namespace tweak { namespace latesweep {
using patch::U8; namespace O = onesweep; enum { REST = 120, MOST = 500, CHEAP = 30, FRAMES = 2 }; // ms: so long no window may have closed; longest wait; a frame that took no longer is short. FRAMES: and so many frames after the last one closed
static patch::Call g_call[2]; static volatile unsigned g_left, g_made; static DWORD g_before;
static bool due(DWORD t, DWORD took) { return t - O::g_loneFrom >= MOST || (O::g_loneFrames >= FRAMES && t - O::g_loneAt >= REST && took <= CHEAP); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_lsFrame() { // once a frame, when the interface has moved on
    DWORD t = GetTickCount(), took = t - g_before; g_before = t; if (!O::g_due || !O::g_lone || O::g_depth) return; O::g_loneFrames++; O::Work in; if (!O::g_late || g_short || due(t, took)) O::sweep();
}
extern "C" __attribute__((used)) int swlpad_lsGone() { if (g_short || !O::g_late) { g_made = g_made + 1; return 0; } g_left = g_left + 1; return 1; } // 1: leave it out
__attribute__((naked)) static void onFrame() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_lsFrame; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_lsPast"); }
__attribute__((naked)) static void onGone() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_lsGone; testl %eax,%eax; " PATCH_LOAD "jne 1f; " PATCH_OUT "jmp *_swlpad_lsAll; 1: " PATCH_OUT "ret $4"); } // one value on the stack, which the client's function clears; its answer is not used at this place
static bool find() {
    using namespace patch; HMODULE m = client(); char why[96]; if (!m || !O::can(why, sizeof why)) return false;
    U8* f = only(m, "F3 0F 10 44 24 18 51 F3 0F 11 04 24 56 E8 ?? ?? ?? ?? 3B F3 74 05 E8"); // the main loop, right after all windows have been played
    U8* g = only(m, "8B 47 08 8B 48 20 51 8B 4F 1C 83 C1 18 33 F6 E8 ?? ?? ?? ?? EB 03 8B 75 EC"); // a file has come and its clip is gone
    U8 *next = f ? target(f + 13) : 0, *all = g ? target(g + 15) : 0; if (!next || !all || !same(next, "55 8B EC 83 EC 0C 53 56 57") || !same(all, "55 8B EC 83 EC 08 53 8B D9 8B 43 04 8B 48 14 56 85 C9") || !same(all + 0x87, "5E 89 43 0C")) return false;
    U8* end = 0; for (int i = 0x8B; i < 0xA0 && !end; i++) if (all[i] == 0xC2) end = all + i; if (!end || end[1] != 4 || end[2]) return false; // it clears one value
    g_call[0] = {f + 13, (void*)onFrame, next}; g_call[1] = {g + 15, (void*)onGone, all}; swlpad_lsPast = next; swlpad_lsAll = all; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { O::g_lateAsked = O::g_lateOnce = g_left = g_made = 0; O::g_lateMs = O::g_lateLong = 0; if (O::placed(true) && lead(g_call[0]) && lead(g_call[1])) { O::g_late = true; return true; } }
    O::g_late = false; if (!on) for (int i = 0; i < 60 && O::g_due && O::g_lone; i++) Sleep(10); // what is still owed is done in the next frame. If there is none any more, the engine finds it by itself
    bool ok = undo(g_call[0]); ok = undo(g_call[1]) && ok; ok = O::placed(false) && ok; return quiet() && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    unsigned a = O::g_lateAsked, n = O::g_lateOnce, l = g_left, k = g_made; double t = O::g_lateMs, w = O::g_lateLong; O::g_lateAsked = O::g_lateOnce = g_left = g_made = 0; O::g_lateMs = O::g_lateLong = 0;
    return snprintf(o, size, "%u looks through the interface's memory put off after windows that closed alone, %u made instead, %.0f ms, longest %.1f; %u left out after files that came too late, %u of those made%s", a, n, t, w, l, k, g_short ? "; addresses are short, so it rests" : "");
}
} }
