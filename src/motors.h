// The rumble service of the core. Addons ask through host->rumble; the controller thread is the only one that writes to the controller.
// The motors stop when the game is not in front, draws no pictures any more, loses the controller, or when the addon or the core goes.
#pragma once
#include <windows.h>
#include "addon.h"
#include "rumble.h"
namespace motors {
static_assert(sizeof(AddonRumble) == sizeof(rumble::Step), "one layout");
static rumble::Mixer g_mix; static rumble::Output g_out; static SRWLOCK g_lock = SRWLOCK_INIT; static volatile LONG g_can; static volatile DWORD g_drawn; enum { FROZEN = 700 };
static bool offer(const AddonHost* h, const AddonRumble* s, int n) { // any thread
    AcquireSRWLockExclusive(&g_lock); bool ok = g_can != 0; if (!s || n < 1) { g_mix.drop(h); ok = true; } else ok = ok && g_mix.play(h, (const rumble::Step*)s, n, GetTickCount()); ReleaseSRWLockExclusive(&g_lock); return ok;
}
static void drop(const AddonHost* h) { AcquireSRWLockExclusive(&g_lock); g_mix.drop(h); ReleaseSRWLockExclusive(&g_lock); }
// Controller thread, every round. can: a controller with motors is there. send(low, high): see HidPad::rumble. Costs nothing while nothing rumbles.
template <class Send> static void step(bool can, DWORD now, void (*log)(const char*, ...), Send send) {
    AcquireSRWLockExclusive(&g_lock); if (!can) { g_mix.clear(); g_out.forget(); } g_can = can && !g_out.broken(); bool any = g_mix.any(); ReleaseSRWLockExclusive(&g_lock);
    if (!can || (!any && g_out.idle())) return;
    DWORD who = 0; GetWindowThreadProcessId(GetForegroundWindow(), &who); bool may = who == GetCurrentProcessId() && now - g_drawn < FROZEN; BYTE l, h;
    AcquireSRWLockExclusive(&g_lock); if (!may) g_mix.clear(); g_mix.at(now, &l, &h); ReleaseSRWLockExclusive(&g_lock);
    if (!g_out.due(l, h, now)) return; g_out.done(l, h, now, send(l, h)); if (g_out.broken()) log("rumble: the controller takes no orders (%lu), off until it is connected again", GetLastError());
}
template <class Send> static void quit(Send send) { // the last word before the core goes
    AcquireSRWLockExclusive(&g_lock); g_can = 0; g_mix.clear(); ReleaseSRWLockExclusive(&g_lock); if (g_out.idle()) return;
    for (int i = 0; i < 25 && !send(0, 0); i++) Sleep(4); g_out.forget();
}
}
