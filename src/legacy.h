// Free camera: the character walks where the stick points, as seen on the screen, and the camera stays where it is. While aiming, the client turns the character to the camera in every frame;
// one call in its movement code is led through here, which takes that back and turns the character with the client's own function instead. Only the facing is ever set, never a position or a speed. See docs/movement.md.
#pragma once
#include "patch.h"
#include "steer.h"
#include "keep.h"
namespace legacy {
static void (*g_log)(const char*, ...); static volatile bool g_on; static bool g_found, g_tried; static patch::Call g_call; static unsigned g_lines;
static volatile bool g_out; static volatile float g_stick; // from the controller thread: the stick is out, and where to
static volatile DWORD g_attackAt, g_freeAt; static volatile bool g_facing, g_attacked; static volatile float g_heading, g_camera; static volatile LONG g_asked, g_done; // to it
static volatile DWORD g_outAt, g_dodgeAt; static bool g_dodged, g_dodgeKeys[4]; // the stick was out last; a dodge begun before the character had turned, on the controller thread only
typedef void* (*Mode)(); // takes its number in eax
static void *g_mode, *g_setRot, *g_setPan, *g_pos, *g_mounted; static char *g_cam, **g_ctrl; static volatile int* g_glue;
#define SAY(...) do { if (g_lines++ < 80) g_log(__VA_ARGS__); } while (0)

// ---- the client's functions, which take their arguments in registers ----
static void setRot(char* body, const float* q) { int a, c, d; __asm__ volatile("pushl $1; call *%[f]" : "=a"(a), "=c"(c), "=d"(d) : "a"(body), "D"(q), [f] "m"(g_setRot) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
static void setPan(float v) { int a, c, d; __asm__ volatile("pushl %[v]; call *%[f]" : "=a"(a), "=c"(c), "=d"(d) : [v] "a"(v), "S"(g_cam), [f] "m"(g_setPan) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
static float* position(void* who) { float* p; int c, d; __asm__ volatile("call *%[f]" : "=a"(p), "=c"(c), "=d"(d) : "S"(who), [f] "m"(g_pos) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return p; }
static bool mounted(void* who) { int a, c, d; __asm__ volatile("call *%[f]" : "=a"(a), "=c"(c), "=d"(d) : "a"(who), [f] "m"(g_mounted) : "memory", "cc"); return a & 0xFF; }
static bool turnable(char* body) { // as the client asks before it turns somebody
    void* m; int c, d; __asm__ volatile("call *%[f]" : "=a"(m), "=c"(c), "=d"(d) : "a"(**(int**)(body + 0x124)), [f] "m"(g_mode) : "memory", "cc", "xmm0", "xmm1"); return ((bool (__attribute__((thiscall))*)(void*))(*(void***)m)[7])(m);
}
static bool may(char* who) { void* s = *(void**)(who + 0x420); return s && ((bool (__attribute__((thiscall))*)(void*, int, int))(*(void***)s)[11])(s, 0x69, 0); } // not stunned, not held by a scene
static bool forced(char* who) { return ((bool (__attribute__((thiscall))*)(void*))(*(void***)who)[23])(who); }
static bool casting(char* who) { char* q = *(char**)(who + 0x428); if (!q) return false; char** a = *(char***)(q + 0x5C); int n = *(int*)(q + 0x60); if (!a || n > 64) return false; for (int i = 0; i < n; i++) if (a[i] && *(int*)(a[i] + 0x40) == 4) return true; return false; }

// ---- once per frame, at the point where the client has moved the character and is about to turn it ----
static int deg(float a) { return (int)lroundf(a * 180 / steer::PI); }
static void report(char* who, float want, bool moving, DWORD now) { // half a second into a walk: did it work?
    static DWORD at; static float x, z, cam; static bool told; if (!moving || g_facing) { at = 0; return; }
    float* p = g_pos ? position(who) : 0; static float last; if (!at || fabsf(steer::wrap(want - last)) > .1f) { at = now; last = want; told = false; cam = g_camera; if (p) x = p[0], z = p[2]; return; }
    if (told || now - at < 600 || !p) return; told = true; float dx = p[0] - x, dz = p[2] - z, l = sqrtf(dx * dx + dz * dz);
    static int n; if (n++ < 30) g_log("move: stick %d, character %d off, walked %.1f m %d off, camera moved %d", deg(g_stick), deg(steer::wrap(g_heading - want)), l, l > .3f ? deg(steer::wrap(atan2f(dx, dz) - want)) : 0, deg(steer::wrap(g_camera - cam)));
}
static bool frame(char* f, char* who) { // f: the client's local variables
    char* body = who ? *(char**)(who + 0x20) : 0; char* ctrl = *g_ctrl; if (!body || !ctrl || *(int*)(ctrl + 0x18) != 5 || forced(who)) return false; // 5: aiming. Anything else already leaves the character alone
    static LARGE_INTEGER was, hz; LARGE_INTEGER t; QueryPerformanceCounter(&t); if (!hz.QuadPart) QueryPerformanceFrequency(&hz); float dt = (float)(t.QuadPart - was.QuadPart) / hz.QuadPart; was = t; if (!(dt > 0 && dt < .1f)) dt = .016f;
    LONG asked = g_asked; bool out = g_out; DWORD outAt = g_outAt, now = GetTickCount(); /* the clock last: what the controller thread notes in between must not lie ahead of it, or the difference is huge */ float heading = steer::yawOf((float*)(body + 0xA0)), pan = *(float*)(g_cam + 0x5C), camera = steer::wrap(heading + pan), want = heading; bool moving = *(float*)(f + 0x50) != 0 || *(float*)(f + 0x58) != 0;
    bool facing = g_attacked && (now - g_attackAt < 700 || (now - g_attackAt < 8000 && casting(who))); float most = 100;
    if (!facing && moving && !out && now - outAt > 250) { g_heading = heading; g_camera = camera; g_facing = false; g_freeAt = now; return false; } // real keys, not our stick: as the game has it, so that the mouse steers. A moment later than the stick, as the client hears of our key after we let go of it
    if (facing) { want = camera; } else if (out && moving) { want = steer::wrap(camera + g_stick); most = 14 * dt; } // half a turn in a quarter of a second
    float goal = want; int* mode = *(int**)(body + 0x110); if (mode && *mode == 1 && *(int**)(body + 0x124) && fabsf(steer::wrap(want - heading)) > .002f && may(who) && turnable(body)) {
        if (mounted(who)) { float r = *(float*)(body + 0x188) * dt; if (r > 0 && r < most) most = r; }
        want = steer::towards(heading, want, most); alignas(16) float q[4]; steer::quatOf(want, q); setRot(body, q); setPan(steer::wrap(camera - want)); // the camera hangs on the character: turn it back by as much
    } else want = heading;
    *(int*)(g_cam + 0x64) = 1; if (*g_glue == 1 || *g_glue == 2) *g_glue = 3; // no swinging back behind the character, and no last turn to the camera
    g_heading = want; g_camera = camera; g_facing = facing; g_freeAt = now; if (g_done != asked) { g_done = asked; SAY("move: attack, facing the middle of the screen, turned %d, %d left", deg(steer::wrap(want - heading)), deg(steer::wrap(goal - want))); }
    report(who, goal, moving && out, now); return true;
}
extern "C" { void* swlpad_moveWas; }
extern "C" void __cdecl swlpad_move(char* f, char* who) { InterlockedIncrement(&patch::g_in); if (g_on && frame(f, who)) f[0x23] = 0; InterlockedDecrement(&patch::g_in); } // 0x23: turn the character to the camera
__attribute__((naked)) static void onMove() { __asm__(PATCH_SAVE "pushl 8(%ebp); leal 168(%esp),%eax; pushl %eax; call _swlpad_move; leal 8(%esp),%esp; " PATCH_LOAD "jmp *_swlpad_moveWas"); }

static bool find(HMODULE m) {
    using namespace patch; U8* f = only(m, "55 8B EC 83 E4 F0 81 EC B4 00 00 00 F6 05 ?? ?? ?? ?? 01 53 56 57 C7 84 24 8C 00 00 00 00 00 00 00 75 19"); if (!f || !inside(f, 0x14E0)) return false;
    static const struct { int at; const char* sig; } K[] = { // the parts we rely on, as far from the function's start as they are in the installed client
        {0x17A, "E8 ?? ?? ?? ?? 8B 00 8B 40 18 83 C4 04 83 F8 05 74 12 8B 13 8B 42 5C 8B CB FF D0 C6 44 24 23 00"}, {0x2B1, "80 7C 24 23 00"}, {0xAA7, "E8 ?? ?? ?? ?? 80 7C 24 23 00 0F 10 40 14 0F 11 44 24 30 0F 84"},
        {0xB93, "80 7C 24 23 00 F3 0F 11 83 E0 01 00 00 74 0F C7 05 ?? ?? ?? ?? 01 00 00 00"}, {0xBBC, "8B 45 08 E8 ?? ?? ?? ?? 84 C0 75"}, {0xBDE, "8B 83 24 01 00 00 8B 00 E8 ?? ?? ?? ?? 8B 10 8B C8 8B 42 1C FF D0 84 C0 74 0D 6A 01 8D 7C 24 34 8B C3 E8"},
        {0xC39, "F3 0F 11 25 ?? ?? ?? ?? EB 03 0F 57 E4 C6 05 ?? ?? ?? ?? 00 C7 05 ?? ?? ?? ?? 03 00 00 00"}, {0xCA9, "C7 40 64 01 00 00 00 E8"}, {0xCB8, "8B 8E 20 04 00 00 8B 01 8B 50 2C 6A 00 6A 69 FF D2 84 C0"}, {0x136D, "BE ?? ?? ?? ?? E8"}};
    for (auto& k : K) if (!same(f + k.at, k.sig)) { g_log("move: byte check at +%X failed", k.at); return false; }
    U8 *ctl = target(f + 0x17A), *xf = target(f + 0xAA7), *mo = target(f + 0xBBF), *al = target(f + 0xBE6), *ro = target(f + 0xC00), *pa = target(f + 0x1372); if (!ctl || !xf || !mo || !al || !ro || !pa) return false;
    if (!same(ctl, "55 8B EC 83 E4 F8 83 EC 08 83 3D ?? ?? ?? ?? 00 56 57 75") || !same(ro, "55 8B EC 83 E4 F0 0F 28 0F 83 EC 1C 56 8B F0 0F 10 86 A0 00 00 00") || !same(pa, "55 8B EC F3 0F 10 45 08 83 EC 08 0F 5A C0") || !same(al, "83 F8 07 77 2F FF 24 85") || !same(mo, "83 B8 A8 00 00 00 00 74 18 80 B8 C4 00 00 00 00")) return false;
    g_cam = *(char**)(f + 0x136E); g_ctrl = *(char***)(ctl + 11); g_glue = *(int**)(f + 0xBA2 + 2); if (*(char**)(f + 0xC3D) != g_cam + 0x5C || !inside(g_cam, 0x100) || !inside(g_ctrl) || !inside((void*)g_glue)) return false;
    g_mode = al; g_setRot = ro; g_setPan = pa; g_mounted = mo; U8* p = only(m, "FF D2 85 C0 75 0B 0F 57 C0 5E 5B 8B E5 5D C2 04 00 8B F0 E8 ?? ?? ?? ?? F3 0F 10 40 08 0F 16 00"); g_pos = p ? target(p + 19) : 0; // only for the report in the log
    g_call = {f + 0xAA7, (void*)onMove, xf}; swlpad_moveWas = xf; return true;
}
static void update(bool on) {
    if (on == g_on) return; if (on && !g_tried) { g_tried = true; g_found = find(GetModuleHandleA(0)); if (!g_found) g_log("move: this client is not as expected, so the camera stays as it is"); }
    if (!g_found) return; if (on) { g_on = true; if (!patch::lead(g_call)) { g_on = g_found = false; g_log("move: could not be switched on (%lu)", GetLastError()); return; } } else { patch::undo(g_call); g_on = false; }
    g_log(on ? "move: free camera on" : "move: free camera off");
}
// ---- for the controller thread ----
static bool live() { DWORD at = g_freeAt; return g_on && GetTickCount() - at < 200; } // the game is walking by our rules
static bool walk(float x, float y, bool out, bool* wasd) { DWORD now = GetTickCount(); if (out) { g_stick = atan2f(x, y); g_outAt = now; } /* at rest it points nowhere: a frame that is just turning must not turn there */ g_out = out; if (!out || !live()) { g_dodged = false; return false; } if (g_dodged && now - g_dodgeAt < 60) { memcpy(wasd, g_dodgeKeys, 4); return true; } g_dodged = false; steer::walk(g_stick, g_camera, g_heading, g_facing, wasd); return true; }
static void attack() { // called before the key goes out: the character should be facing the right way when the ability starts
    if (!live()) return; g_attacked = true; g_attackAt = GetTickCount(); LONG n = InterlockedIncrement(&g_asked); for (int i = 0; i < 12 && g_done != n; i++) Sleep(4);
}
static void rest() { g_out = false; g_dodged = false; } // all is let go: a window opens, another program is in front
static bool dodge(bool* wasd) { // called before Shift goes out. The client asks once which walking keys are down (0x42DFB2) and sends one of four ways, as seen from the character. Pulled round and dodged at once, it still faces the old way and W would dodge there; so the key that leads to the stick goes down first. Nothing waits
    if (!live() || !g_out || g_facing) return false; float a = steer::wrap(g_camera + g_stick - g_heading); steer::one(a, g_dodgeKeys); if (g_dodgeKeys[0]) return false;
    g_dodged = true; g_dodgeAt = GetTickCount(); memcpy(wasd, g_dodgeKeys, 4); SAY("move: dodge, the character still had %d to turn, so with %c", deg(a), g_dodgeKeys[1] ? 'S' : g_dodgeKeys[2] ? 'A' : 'D'); return true;
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) { patch::undo(g_call); g_on = false; } }
}
