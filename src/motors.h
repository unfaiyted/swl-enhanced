// The rumble service of the core. Addons ask through host->rumble; the controller thread is the only one that writes to the controller.
// The motors stop when the game is not in front, draws no pictures any more, loses the controller, or when the addon or the core goes.
#pragma once
#include <windows.h>
#include "addon.h"
#include "rumble.h"
namespace motors {
static_assert(sizeof(AddonRumble) == sizeof(rumble::Step), "one layout");
static rumble::Mixer g_mix; static rumble::Output g_out; static SRWLOCK g_lock = SRWLOCK_INIT; static volatile LONG g_can; static volatile DWORD g_drawn;
static rumble::Step g_feel[FEELS][rumble::STEPS]; static int g_feels[FEELS]; static const AddonHost* g_feelOf[FEELS]; static volatile bool g_quick; // how a button feels, see click.h. g_quick: a controller whose motors start at once
static DWORD now() { return timeGetTime(); } // to the millisecond; GetTickCount goes in steps of 16 under Windows, half a click
static void feel(const AddonHost* h, int what, const AddonRumble* s, int n) { // any thread
    if (what < 1 || what >= FEELS || n > rumble::STEPS) return; AcquireSRWLockExclusive(&g_lock); if (s && n > 0) { memcpy(g_feel[what], s, n * sizeof *s); g_feels[what] = n; g_feelOf[what] = h; } else if (g_feelOf[what] == h) { g_feels[what] = 0; g_feelOf[what] = 0; } ReleaseSRWLockExclusive(&g_lock);
}
static void click(int what) { // controller thread
    if (what < 1 || what >= FEELS) return; AcquireSRWLockExclusive(&g_lock);
    if (g_can && g_feels[what]) { rumble::Step s[rumble::STEPS]; int n = g_feels[what]; memcpy(s, g_feel[what], n * sizeof *s); if (!g_quick) for (int i = 0; i < n; i++) if (s[i].ms < 60 && (s[i].low || s[i].high)) s[i].ms = (uint16_t)(s[i].ms * 3 / 2); // real motors with a weight on them need longer to get going
        g_mix.click(g_feelOf[what], s, n, now()); } ReleaseSRWLockExclusive(&g_lock);
}
static bool offer(const AddonHost* h, const AddonRumble* s, int n) { // any thread
    AcquireSRWLockExclusive(&g_lock); bool ok = g_can != 0; if (!s || n < 1) { g_mix.drop(h); ok = true; } else ok = ok && g_mix.play(h, (const rumble::Step*)s, n, now()); ReleaseSRWLockExclusive(&g_lock); return ok;
}
static void drop(const AddonHost* h) { AcquireSRWLockExclusive(&g_lock); g_mix.drop(h); for (int i = 0; i < FEELS; i++) if (g_feelOf[i] == h) { g_feels[i] = 0; g_feelOf[i] = 0; } ReleaseSRWLockExclusive(&g_lock); }
// Controller thread, every round. can: a controller with motors is there. send(low, high): see HidPad::rumble. Costs nothing while nothing rumbles.
template <class Send> static void step(bool can, DWORD tick, void (*log)(const char*, ...), Send send) {
    const DWORD now = motors::now();
    AcquireSRWLockExclusive(&g_lock); if (!can) { g_mix.clear(); g_out.forget(); } g_can = can && !g_out.broken(); bool any = g_mix.any(); ReleaseSRWLockExclusive(&g_lock);
    if (!can || (!any && g_out.idle())) return;
    DWORD who = 0; GetWindowThreadProcessId(GetForegroundWindow(), &who); bool may = who == GetCurrentProcessId() && !rumble::frozen(tick, g_drawn); BYTE l, h;
    AcquireSRWLockExclusive(&g_lock); if (!may) g_mix.clear(); g_mix.at(now, &l, &h); ReleaseSRWLockExclusive(&g_lock);
    if (g_out.due(l, h, now)) g_out.done(l, h, now, send(l, h)); if (g_out.plays(l, h)) { AcquireSRWLockExclusive(&g_lock); g_mix.told(now); ReleaseSRWLockExclusive(&g_lock); }
    static bool said; if (g_out.broken() == said) return; said = !said; if (g_out.broken()) log("rumble: the controller takes no orders (%lu), off until it is connected again", GetLastError());
}
template <class Send> static void quit(Send send) { // the last word before the core goes
    AcquireSRWLockExclusive(&g_lock); g_can = 0; g_mix.clear(); ReleaseSRWLockExclusive(&g_lock); if (g_out.idle()) return;
    for (int i = 0; i < 25 && !send(0, 0); i++) Sleep(4); g_out.forget();
}
}
