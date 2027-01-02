// The Windows side of stage.h: hands the addon's commands to the controller thread and notices the player. Nothing here sends anything to the game.
#pragma once
#include <windows.h>
#include <xinput.h>
#include "addon.h"
#include "stage.h"
#include "due.h"
namespace hand {
static stage::Stage g_stage; // controller thread only
static volatile LONG g_live, g_gone, g_drop; // g_live: for the drawing thread. g_gone: the controller thread has ended. g_drop: the addon is going away
static SRWLOCK g_lock = SRWLOCK_INIT, g_turn = SRWLOCK_INIT; static AddonStageState g_state = {sizeof(AddonStageState)}; // guarded by g_lock
static int g_mode, g_door; static void (*g_order)(const char*, int); // how somebody plays, as AddonStageState has it; stage::DOOR or WAY before the world; and who hands an order to the small interface. All of the core
static volatile LONG g_phase; static stage::Cmd g_cmd; static char g_said[128]; static int g_result; // 0 free, 1 posted, 2 being done, 3 answered
static bool run(const AddonHost*, const char* words, char* answer, int size) { // on the addon's thread; the controller thread always answers, or is gone
    AcquireSRWLockExclusive(&g_turn); char why[128] = ""; bool ok = stage::parse(words, &g_cmd, why, sizeof why);
    if (ok) { g_phase = 1; while (g_phase != 3 && !g_gone) Sleep(5); if (g_phase == 3) { ok = g_result > 0; lstrcpynA(why, g_said, sizeof why); } else { ok = false; lstrcpynA(why, "our core is being replaced", sizeof why); } g_phase = 0; }
    if (size > 0) lstrcpynA(answer, why, size); ReleaseSRWLockExclusive(&g_turn); return ok;
}
static void state(const AddonHost*, AddonStageState* s) { int n = s->size; AcquireSRWLockShared(&g_lock); if (n > 0 && n <= (int)sizeof g_state) memcpy(s, &g_state, n); ReleaseSRWLockShared(&g_lock); s->size = n; if (g_gone && n >= (int)sizeof g_state) s->live = s->ready = s->shooting = 0; }
static bool dev(const AddonHost*, const char*, char*, int); // devhand.h
static const AddonStage g_face = {2, run, state, dev};
static const AddonStage* offer(const AddonHost* h, int version) { return !strcmp(h->name, "stage") && (version == 1 || version == 2) ? &g_face : 0; } // an addon only runs while it is switched on

// What the player touches. Moving the mouse shows as many small steps; one jump is the game putting its pointer somewhere, which it does all the time while the view follows the mouse
static const char* touched(const XINPUT_GAMEPAD& g, DWORD tick, bool typed, bool fresh) {
    static BYTE down[256]; static DWORD next, movedAt; static POINT was; static int steps, dist; POINT p = was; GetCursorPos(&p); int by = abs(p.x - was.x) + abs(p.y - was.y); was = p;
    if (tick - movedAt > 200) steps = dist = 0; if (by) { movedAt = tick; steps++; dist += by; } bool key = false;
    if (fresh || due::at(tick, next)) { next = tick + 30; for (int i = 1; i < 255; i++) { BYTE d = GetAsyncKeyState(i) >> 15 & 1; if (d && !down[i]) key = true; down[i] = d; } } // one that hangs since before is nobody's
    if (g.wButtons || g.bLeftTrigger > 40 || g.bRightTrigger > 40 || abs(g.sThumbLX) > 9000 || abs(g.sThumbLY) > 9000 || abs(g.sThumbRX) > 9000 || abs(g.sThumbRY) > 9000) return "the player used the controller";
    if (fresh) { steps = dist = 0; return 0; } // what is held on the controller counts from the start: it waits until that is let go
    if (typed || key) return "the player used the keyboard or the mouse"; return steps >= 5 && dist > 15 ? "the player moved the mouse" : 0;
}
// Every time round. True while the stage has the controls: then the controller thread does nothing else.
static bool step(pad::Menu& m, const XINPUT_GAMEPAD& g, DWORD tick, bool front, bool world, bool idle, bool typed, void (*log)(const char*, ...), bool small = false) {
    static bool was; static DWORD frontAt; if (!front) frontAt = tick; auto& s = g_stage; s.keys(front && s.shooting && GetAsyncKeyState(VK_F8) < 0 ? GetAsyncKeyState(VK_SHIFT) < 0 ? 2 : 1 : 0); const char* t = was || g_phase ? touched(g, tick, typed && was, !was && g_phase == 1) : 0;
    if (InterlockedExchange(&g_drop, 0)) { s.end("the addon was switched off", m, tick); s.shooting = false; } if (g_phase == 1) { g_phase = 2; s.take(g_cmd, tick); }
    if (int r = s.step({tick, front && (s.live || tick - frontAt > 300), world, idle, t, typing::g_on != 0, small, g_door}, m)) { AcquireSRWLockExclusive(&g_lock); g_result = r; lstrcpynA(g_said, s.said, sizeof g_said); ReleaseSRWLockExclusive(&g_lock); g_phase = 3; }
    if ((s.live != 0) != was) log(s.live ? "stage: on%s" : "stage: off%s, %s", s.live == 2 ? ", clean" : s.live == stage::PLAYING ? ", names hidden while the player plays" : s.live == stage::LISTING ? ", names hidden on the list of characters" : "", s.why); was = s.live != 0; g_live = s.live;
    AcquireSRWLockExclusive(&g_lock); auto& o = g_state; auto n = stage::screen(m.open); o.mode = g_mode; o.live = s.live; o.screen = m.open; lstrcpynA(o.name, n ? n->name : m.open ? "other" : "", sizeof o.name); o.ready = s.ready(tick); o.front = front; o.held = s.side; o.shooting = s.shooting; o.go = s.go; o.again = s.again; o.writing = typing::g_on != 0; o.door = g_door; o.flags = s.live == stage::PLAYING ? s.ui.flags : 0; o.handed = s.live == stage::PLAYING ? s.ui.handed : 0; lstrcpynA(o.why, s.why, sizeof o.why); ReleaseSRWLockExclusive(&g_lock); return s.owns();
}
// With mouse and keyboard, every time round: no controller is read, and the director's two buttons are F8 and Shift+F8 (they work with a controller, too), which the game has on nothing (F9 writes your place into the chat, F10 and F11 are taken, too)
static void small(pad::Menu& m, DWORD tick, bool front, bool world, bool idle, void (*log)(const char*, ...)) {
    auto& s = g_stage; static const XINPUT_GAMEPAD none = {}; step(m, none, tick, front, world, idle, false, log, true); if (*s.order) { if (g_order) g_order(s.order, (int)s.pages); s.order[0] = 0; }
}
}
