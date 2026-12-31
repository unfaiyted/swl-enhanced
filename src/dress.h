// The dressing room's camera: near your head, chest, legs or feet, or all of you, beside our window and not behind it. The client keeps its own camera; only while that window asks for it do we choose the point it
// looks at, in the one call that finds it (0x4D724A), and how far away it is (+0x50). From these, and its own turn (yaw +0x5C, tilt +0x58), the client then works out the place itself, with its look for walls. See docs/movement.md.
#pragma once
#include "patch.h"
#include "level.h"
namespace dress {
enum { SCREEN = 29, YAW = 0x5C, TILT = 0x58, REAL = 0x48, ASKED = 0x4C, WAY = 0x50, SPEED = 0x80, SEEN = 0x7C, PARTS = 6 }; // the camera's numbers. How far away it is: REAL after the walls, ASKED by the player, WAY there now, at SPEED. SEEN: 0 to 1, the character fades when the camera is close
 static const float PI = 3.14159265f, HALF = .57735f; // HALF: half the height of the picture at a distance of 1, for a view of 60 degrees
struct Aim { float turn, up, dist; }; // degrees from the front; height above the ground and distance, in metres
static const Aim AIMS[PARTS] = {{0, .95f, 3.1f}, {0, 1.62f, .85f}, {0, 1.3f, 1.4f}, {0, .55f, 1.5f}, {0, .16f, .95f}, {180, 1.2f, 1.9f}}; // whole, head, upper body, legs, feet, back
struct Eye { float turn = 0, up = .95f, dist = 3.1f, side = 0;
    void hold() { if (up < .05f) up = .05f; if (up > 2.3f) up = 2.3f; if (dist < .5f) dist = .5f; if (dist > 6) dist = 6; }
    void to(const Aim& a) { turn += remainderf(a.turn - turn, 360); up = a.up; dist = a.dist; } // the short way round
    void near_(const Eye& o, float k) { turn += (o.turn - turn) * k; up += (o.up - up) * k; dist += (o.dist - dist) * k; side += (o.side - side) * k; }
    void by(float t, float u, float zoom) { turn += t; up += u * dist * HALF * 2; dist *= powf(.88f, zoom); hold(); } }; // u: of the height of the picture. zoom: steps, up is nearer
// The point the camera has to look at. foot: where the character stands, f: which way the camera looks, was: the client's own point, w: how much of ours
inline void ahead(const float* q, float* f) { float x = q[0], y = q[1], z = q[2], r = q[3]; f[0] = 2 * (x * z + r * y); f[1] = 2 * (y * z - r * x); f[2] = 1 - 2 * (x * x + y * y); }
inline void place(const float* foot, const float* f, const float* was, const Eye& e, float w, float* o) {
    float s = e.side * e.dist * HALF, c[3] = {foot[0] - f[2] * s, foot[1] + e.up, foot[2] + f[0] * s}; for (int i = 0; i < 3; i++) o[i] = was[i] + (c[i] - was[i]) * w; // side: how far right of the middle you stand
}
static void (*g_log)(const char*, ...); static bool g_found, g_tried; static patch::Call g_call; static volatile bool g_on; static volatile LONG g_lost;
static Eye g_want; static volatile LONG g_lock; struct Hold { Hold() { while (InterlockedExchange(&g_lock, 1)) Sleep(0); } ~Hold() { InterlockedExchange(&g_lock, 0); } }; // written by the controller thread, read by the game's
static Eye g_eye; static float g_w, g_yaw, g_tilt; static bool g_fresh; static char *g_cam; static LARGE_INTEGER g_at; static float g_from, g_way, g_near, g_time, g_ask, g_foot[3], g_f[3]; static const float* g_end; /* where the picture was really taken from */ // on the game's thread only, while on. g_cam: the player's camera, which is no object of its own but lies in the client, so it is always there
extern "C" { void* swlpad_pathWas; }
static bool good(const float* p, int n) { for (int i = 0; i < n; i++) if (!(p[i] > -1e6f && p[i] < 1e6f)) return false; return true; }
static void tell(const char* cam) { // once in each opening: what we asked for, and what came of it. The last picture, so with what was true then
    static int n; if (n++ >= 20) return; float d[3]; for (int i = 0; i < 3; i++) d[i] = g_end[i] - g_foot[i]; float l = -(d[0] * g_f[0] + d[2] * g_f[2]);
    g_log("dressing room: asked for %.2f m away, %.2f m up, %.2f to the side; the camera is %.2f away, %.2f up, %.2f to the side; walls leave %.2f, you are seen %.0f%%", g_way, g_eye.up, g_eye.side * g_eye.dist * HALF, l, d[1], d[2] * g_f[0] - d[0] * g_f[2], *(float*)(cam + REAL), *(float*)(cam + SEEN) * 100);
}
extern "C" void __cdecl swlpad_dress(char* cam, const float* foot, float* at, const float* q) { // the client has just found the point to look at; next it goes back from there and looks for walls
    patch::In in; if (!g_on || g_lost || cam != g_cam || !good(foot, 3) || !good(at, 3) || !good(q, 4)) return; LARGE_INTEGER t, hz; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&hz); float dt = (float)((double)(t.QuadPart - g_at.QuadPart) / hz.QuadPart); g_at = t; if (!(dt > 0 && dt < .1f)) dt = .016f;
    float &yaw = *(float*)(cam + YAW), &tilt = *(float*)(cam + TILT), &way = *(float*)(cam + WAY), &real = *(float*)(cam + REAL), &ask = *(float*)(cam + ASKED), seen = *(float*)(cam + SEEN); bool first = g_fresh;
    if (!first && yaw == 0 && g_yaw != 0) { tilt = g_tilt; g_lost = 1; return; } // the game's window looks at your face, and lets go again: from then on it is the client's
    if (first) g_near = 0; else if (seen < 1) { float n = real + .25f * (1 - seen) + .01f; if (n > g_near && n < 2) g_near = n; } // so close that the client makes you fade: over .25 m, so this is where you are whole again
    Eye want; { Hold h; if (g_want.dist < g_near) g_want.dist = g_near; want = g_want; }
    if (first) { g_eye = want; g_w = g_time = 0; g_tilt = tilt; g_yaw = yaw; g_from = g_way = way; g_ask = -1; }
    float was = g_time; g_time += dt; if (was < 1 && g_time >= 1) tell(cam);
    g_eye.near_(want, 1 - expf(-dt * 9)); g_w += dt * 3; if (g_w > 1) g_w = 1; float w = g_w * g_w * (3 - 2 * g_w), f[3]; ahead(q, f); place(foot, f, at, g_eye, w, at); memcpy(g_foot, foot, 12); memcpy(g_f, f, 12);
    Hold h; if (!g_on) return; g_fresh = false; // switched off meanwhile: off() has the last word
    bool free = real >= g_way - .05f; way = g_way = g_from + (g_eye.dist - g_from) * w; *(float*)(cam + SPEED) = 0; if (free) real = way; // no wall held it, so it need not trail behind. If there is one now, the client stops at it
    if (g_ask < 0 && ask < 1.5f) { g_ask = ask; ask = 3; } // through your own eyes, or nearly: there the client would not show you
    yaw = g_yaw = remainderf(PI + g_eye.turn * PI / 180, 2 * PI); tilt = g_tilt * (1 - w); level::swlpad_vanity = 1; // the next frame. And "only you tilt the camera" is told that this one has its own view
}
// The third value it is given (a place to write to) is only used for drawing lines while testing; what the client goes on with is written to where ecx points
__attribute__((naked)) static void onPath() { __asm__("pushl %ecx; pushl 20(%esp); pushl 20(%esp); pushl 20(%esp); pushl 20(%esp); call *_swlpad_pathWas; " PATCH_SAVE "pushl 180(%esp); pushl 164(%esp); pushl 180(%esp); pushl %edi; call _swlpad_dress; leal 16(%esp),%esp; " PATCH_LOAD "leal 4(%esp),%esp; ret $16"); }

static bool find(HMODULE m) { // the same function as in level.h
    using namespace patch; U8* p = only(m, "55 8B EC 83 E4 F0 83 EC 64 F3 0F 10 45 08 F3 0F 5E 05 ?? ?? ?? ?? 53 56 57 8B F9 8B 0D"); if (!p || !inside(p, 0x240)) return false;
    if (!same(p + 0x44, "F3 0F 10 43 40 0F 16 43 38 0F C6 C0 4E 8D 44 24 30 8B CB 0F 29 44 24 20") || !same(p + 0x74, "F3 0F 10 47 5C") || !same(p + 0x95, "F3 0F 10 47 58")) return false; // where the character stands; the turn and the tilt
    if (!same(p + 0x181, "0F 10 06 8D 4C 24 40 51 8D 54 24 54 52 8D 44 24 28 50 51 0F 29 44 24 50 F3 0F 10 44 24 28 8D 4C 24 40 8B D7 F3 0F 11 04 24 E8 ?? ?? ?? ?? 8B C3") || !same(p + 0x1F6, "0F 10 06 8D 4C 24 30 51 8D 54 24 54 52 8D 44 24 48 50 51 0F 29 44 24 50 F3 0F 10 44 24 28 8D 4C 24 70 F3 0F 11 04 24 51 8B F7 E8 ?? ?? ?? ?? 0F 28 00 8B 45 0C")) return false; // what the call gets, and that the walls come after it with the point ecx was given
    U8* path = target(p + 0x1AA); if (!path || !same(path, "55 8B EC 83 E4 F0 81 EC 64 02 00 00") || !same(path + 0x29, "56 89 4C 24 54") || !same(path + 0xDE4, "D9 03 8B 44 24 58 8B 8C 24 6C 02 00 00 D9 18 D9 43 04 D9 58 04 D9 43 08 D9 58 08")) return false; // it answers where ecx points
    U8* walls = target(p + 0x220); if (!walls || !same(walls + 0xAB, "F3 0F 10 4E 50 0F C6 C9 00 0F 59 C1 0F 58 07")) return false; // from there back by +0x50
    U8* end = only(m, "B9 ?? ?? ?? ?? F3 0F 11 01 BA ?? ?? ?? ?? 57 0F C6 C0 09 0F 13 02 F3 0F 10 00"); if (!end || !inside(*(char**)(end + 1), 12)) return false; g_end = *(float**)(end + 1);
    U8* v = only(m, "F3 0F 10 05 ?? ?? ?? ?? 51 BE ?? ?? ?? ?? F3 0F 11 04 24 E8 ?? ?? ?? ?? F6 05"); if (!v || !inside(*(char**)(v + 10), 0x1A4)) return false; g_cam = *(char**)(v + 10); // the camera, as in level.h
    g_call = {p + 0x1AA, (void*)onPath, path}; swlpad_pathWas = path; return true;
}
static void off(bool stays = false) { // stays: the game's own window is there, which looks at your face
    if (!g_on) return; patch::undo(g_call); Hold h; g_on = false; if (!g_lost && !g_fresh) { *(float*)(g_cam + YAW) = stays ? PI : 0; *(float*)(g_cam + TILT) = g_tilt; level::swlpad_vanity = 1; } if (!g_fresh && g_ask >= 0 && *(float*)(g_cam + ASKED) == 3) *(float*)(g_cam + ASKED) = g_ask; // fresh: no picture came in between, so nothing was changed. The distance: the client goes back by itself to what you asked for
}
enum { THEIRS = 1000000 }; static void view(unsigned v) { // 0: the client's camera; THEIRS: that, and the game's own window stays. Otherwise 1 + part + 10 * side: how far right of the middle you are to stand, in hundredths of half the height of the picture. part 9: only the side
    if (!v || v >= THEIRS) { off(v != 0); return; } if (!g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("dressing room: this client is not as expected, so the camera stays as the game has it"); } if (!g_found) return;
    { Hold h; unsigned part = (v - 1) % 10; if (part < PARTS) g_want.to(AIMS[part]); g_want.side = (v - 1) / 10 % 1000 / 100.f; } if (g_on) return;
    g_fresh = true; g_lost = 0; if (!patch::lead(g_call)) { g_log("dressing room: the camera could not be led (%lu)", GetLastError()); patch::undo(g_call); g_found = false; return; } g_on = true; static int n; if (n++ < 10) g_log("dressing room: our camera");
}
static void by(unsigned v) { Hold h; g_want.by((int)(v / 100000 % 10000) - 1000, ((int)(v / 100 % 1000) - 500) / 100.f, (int)(v % 100) - 50); } // the mouse: degrees + 1000, hundredths of the picture's height + 500, notches + 50, each in its digits
static void stick(float x, float y, float in, float out, float dead, float dt) { // the right stick turns and goes up and down, the triggers go nearer and away
    if (!g_on) return; float l = sqrtf(x * x + y * y), k = l > dead ? (l > 1 ? 1 : (l - dead) / (1 - dead)) : 0; k *= k; if (l > 0) x *= k / l, y *= k / l; if (fabsf(x) > 2 * fabsf(y)) y = 0; else if (fabsf(y) > 2 * fabsf(x)) x = 0; // a thumb is never quite straight
    if (x || y || in > .1f || out > .1f) { Hold h; g_want.by(x * 170 * dt, y * .9f * dt, ((in > .1f ? in : 0) - (out > .1f ? out : 0)) * 9 * dt); }
}
static void step(bool may) { if (g_on && (!may || g_lost)) off(); } // every time round
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { off(); }
}
