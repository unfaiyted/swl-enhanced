// "Only you tilt the camera" (KeepTilt). The camera of the game keeps its tilt in one number (+0x58). The mouse changes it, and with it our stick; so do the game's own levelling, coming out of deep water and the vanity camera.
// We remember what it was after the player's last turn, and right before the camera is placed in each frame it is put back to that. Distance, walls and height are not touched. What was put back is said in swlpad.log. See docs/movement.md.
#pragma once
#include "patch.h"
#include "mouse.h"
#include "tilt.h"
namespace level {
using patch::U8; enum { TILT = 0x58, AUTO = 0x6A, DEEP = 0x6B, SPEED = 0x1A0 };
static void (*g_log)(const char*, ...); static volatile bool g_on; static bool g_found, g_tried; static patch::Call g_calls[3]; static char* g_cam; static const float* g_flat; // the 5 degrees the game goes back to
static float *g_shake, *g_sway; static volatile float g_out, g_dead; // from the controller thread: how far the right stick is out while it turns
static tilt::Keep g_keep; static tilt::Tally g_tally[tilt::WHO], g_jump; static tilt::Rest g_rest; static tilt::Lines g_lines[tilt::WHO + 3]; // each kind has its own, so that none can hide another
 static bool g_deep; static volatile bool g_drop; static void* g_turnWas; // on the game's thread only
extern "C" { void *swlpad_levelWas, *swlpad_vanityWas; volatile unsigned char swlpad_vanity; }
#define TELL(kind, ...) do { if (g_lines[kind].may(t)) g_log(__VA_ARGS__); } while (0)
static const char* way(float a) { return a > 0 ? "down" : "up"; }
static void settle(char* cam, double t) { // somebody else has moved it: put it back
    float& a = *(float*)(cam + TILT); if (g_drop) { g_drop = false; g_keep.known = false; g_rest = {}; g_jump = {}; for (auto& w : g_tally) w = {}; } if (swlpad_vanity) { swlpad_vanity = 0; g_keep.known = false; } // that camera has its own view
    float moved, want = g_keep.look(a, moved); if (!moved) return; bool deep = cam[DEEP]; g_tally[a == *g_flat && g_deep && !deep ? tilt::WATER : cam[AUTO] ? tilt::LEVEL : tilt::OTHER].add(moved, t); a = want;
}
static void effects(double t) { // these move only the picture and come back by themselves
    static bool was; bool on = g_shake[6] > 0 || g_sway[7] > g_sway[6]; if (on && !was) TELL(tilt::WHO + 2, "look: the game shakes the picture (%s); the tilt itself stays", g_shake[6] > 0 ? "an effect, 004E37F0" : "swaying, 004E3C40"); was = on;
}
extern "C" void __cdecl swlpad_level(char* cam) { // the camera is about to be placed
    patch::In in; if (!g_on || cam != g_cam) return; double t = mouse::seconds(); settle(cam, t); g_deep = cam[DEEP]; effects(t);
    static const char* const NAMES[] = {"the game's levelling, 004D5A50", "the game after deep water, 004D68ED", "a place we do not know"};
    for (int i = 0; i < tilt::WHO; i++) if (auto& w = g_tally[i]; w.due(t)) { TELL(i, "look: the tilt was moved without you by %s: %.2f degrees %s, at most %.2f in a frame, %d frames; put back", NAMES[i], fabs(tilt::deg(w.sum)), way(w.sum), fabs(tilt::deg(w.most)), w.n); w.n = 0; }
    if (g_jump.due(t)) { TELL(tilt::WHO, "look: the pointer had moved up or down without the stick, by up to %.0f steps in a frame, %d frames (ours, mouse.h); not taken", fabs(g_jump.most), g_jump.n); g_jump.n = 0; }
    if (g_rest.due(t)) { if (g_rest.tells(g_dead)) TELL(tilt::WHO + 1, "look: the right stick tilted the view by %.1f degrees %s in %.1f s, though it was never more than %.2f out; the dead zone is %.2f", fabs(tilt::deg(g_rest.sum)), way(g_rest.sum), g_rest.last - g_rest.first, g_rest.most, g_dead); g_rest.n = 0; }
}
static void __stdcall onTurn(char* cam, float v) { // the mouse turns the camera up or down
    patch::In in; auto go = (void (__stdcall*)(char*, float))g_turnWas; if (!g_on || cam != g_cam) { go(cam, v); return; }
    double t = mouse::seconds(); settle(cam, t); float s = *(float*)(cam + SPEED), was = *(float*)(cam + TILT); int y = 0; float loose = 0; bool ours = mouse::given(y, loose);
    if (ours && s > 0 && v) { float steps = v / s; if (fabsf(steps - y) > loose) { g_jump.add(steps - y, t); v = y * s; } } // the client's pointer is only a pair of numbers of ours, so what the stick did not put there is nobody's turn. A turn by nothing stays one: the client makes it when it begins to look round with a button held (0xAB6423), and the stick has had its turn already
    go(cam, v); float now = *(float*)(cam + TILT); g_keep.turned(now); if (ours) g_rest.add(now - was, g_out, t);
}
__attribute__((naked)) static void onPlace() { __asm__(PATCH_SAVE "pushl %edi; call _swlpad_level; leal 4(%esp),%esp; " PATCH_LOAD "jmp *_swlpad_levelWas"); }
__attribute__((naked)) static void onVanity() { __asm__("movb $1,_swlpad_vanity; jmp *_swlpad_vanityWas"); }

static bool find(HMODULE m) {
    using namespace patch; U8 *place = only(m, "55 8B EC 83 E4 F0 83 EC 64 F3 0F 10 45 08 F3 0F 5E 05 ?? ?? ?? ?? 53 56 57 8B F9 8B 0D"), *turn = only(m, "55 8B EC 83 E4 F8 51 F3 0F 10 45 0C 56 8B F1 F3 0F 59 86 A0 01 00 00 51 F3 0F 11 04 24 56 E8"),
        *vanity = only(m, "F3 0F 10 05 ?? ?? ?? ?? 51 BE ?? ?? ?? ?? F3 0F 11 04 24 E8 ?? ?? ?? ?? F6 05"), *water = only(m, "80 7F 6B 00 75 14 80 7C 24 1B 00 74 0D F3 0F 10 05 ?? ?? ?? ?? F3 0F 11 47 58"),
        *shake = only(m, "F3 0F 10 45 0C 8D 54 24 50 52 8B 15 ?? ?? ?? ?? 8D 44 24 44 50 8B 02 51 B9"), *sway = only(m, "A1 ?? ?? ?? ?? F3 0F 10 45 0C 8D 4C 24 50 51 8D 54 24 44 52 8B 10 51 B9");
    if (!place || !turn || !vanity || !water || !shake || !sway) { g_log("level: place, turn, vanity, water, shake, sway: %d%d%d%d%d%d", !!place, !!turn, !!vanity, !!water, !!shake, !!sway); return false; }
    if (!same(place + 0x51, "8D 44 24 30 8B CB 0F 29 44 24 20 E8 ?? ?? ?? ?? 8D 44 24 30 50 B9") || !same(place + 0x74, "F3 0F 10 47 5C") || !same(place + 0x95, "F3 0F 10 47 58") || !same(place + 0x1DE, "80 7F 6A 00 74 12 F3 0F 10 44 24 18 51 F3 0F 11 04 24 57 E8")) return false; // the turn and the tilt are read after our call, and the levelling comes later
    U8 *yaw = target(place + 0x5C), *up = target(turn + 0x1E), *pan = target(vanity + 0x13); if (!yaw || !up || !pan || !inside(up, 0x160)) return false;
    if (!same(yaw, "53 8B DC 83 EC 08 83 E4 F0 83 C4 04 55 8B 6B 04 89 6C 24 04 8B EC 83 EC 10 F3 0F 10 89 F0 00 00 00") || !same(pan, "55 8B EC F3 0F 10 45 08 83 EC 08 0F 5A C0") || !same(up, "55 8B EC 83 EC 0C 80 3D ?? ?? ?? ?? 00 53 8B 5D 08") || !same(up + 0x103, "80 7B 68 00 74 07 0F 57 05 ?? ?? ?? ?? F3 0F 59 45 0C F3 0F 58 43 58 F3 0F 10 4B 74") || !same(up + 0x154, "C2 08 00")) return false;
    g_cam = *(char**)(vanity + 10); g_flat = *(float**)(water + 17); g_shake = *(float**)(shake + 12); g_sway = *(float**)(sway + 1); if (!inside(g_cam, 0x1A4) || !inside(g_flat) || !inside(g_shake, 0x20) || !inside(g_sway, 0x20)) return false;
    g_calls[0] = {place + 0x5C, (void*)onPlace, yaw}; g_calls[1] = {turn + 0x1E, (void*)onTurn, up}; g_calls[2] = {vanity + 0x13, (void*)onVanity, pan}; swlpad_levelWas = yaw; g_turnWas = up; swlpad_vanityWas = pan; return true;
}
static void off() { for (int i = 3; i--;) if (g_calls[i].at) patch::undo(g_calls[i]); g_on = false; }
static void update(bool on, float dead) {
    g_dead = dead; if (on == g_on) return; if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("look: this client is not as expected, so the tilt stays as the game has it"); } if (!g_found) return;
    if (!on) off(); else { g_drop = true; g_on = true; for (auto& c : g_calls) if (!patch::lead(c)) { g_log("look: the tilt could not be kept (%lu)", GetLastError()); off(); g_found = false; return; } }
    static int n; if (n++ < 10) g_log(on ? "look: only you tilt the camera" : "look: the game may tilt the camera");
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) off(); }
#undef TELL
}
