// Mouse and keyboard with our hotbars, Mode=1, or Mode=2 with extra ones (docs/styles.md): the keys of the hotbars on the client's own thread. The rules are in keymap.h, the keys themselves are sent by the controller thread (core.cpp).
// While this style is not in use, turn() is one look at a number.
#pragma once
#include <windows.h>
#include "keymap.h"
#include "typing.h"
namespace bars {
static SRWLOCK g_lock = SRWLOCK_INIT; static pad::KeyMap g_keys; static pad::KeyGate g_gate; static volatile bool g_on, g_world, g_window; // g_window: a window of ours is open
static bool front() { DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); return p == GetCurrentProcessId(); }
static bool may(DWORD t) { return g_gate.may(g_on, front(), g_world, typing::g_field, typing::g_on || g_window, cursor::shown(), t); } // with the lock held
static bool turn(int vk, bool down, bool again) { // a real key, on the thread of the client. true: the game must not see it
    if (!g_on) return false; AcquireSRWLockExclusive(&g_lock); bool eat;
    if (!down) eat = g_keys.up(vk) == pad::KeyMap::EAT;
    else { DWORD t = GetTickCount(); bool shift = typing::real(VK_SHIFT), alt = typing::real(VK_MENU); if (!again && (vk == VK_RETURN || typing::slash(vk, shift))) g_gate.chat(t);
        eat = g_keys.down(vk, shift, typing::real(VK_CONTROL), alt, again, may(t)) == pad::KeyMap::EAT; if (!eat && g_keys.turned(VK_MENU)) typing::g_eaten[VK_MENU] = false; } // Alt with a key that is not ours: the client may see Alt after all, as for Alt+Enter
    ReleaseSRWLockExclusive(&g_lock); return eat;
}
static void set(const pad::Desk& d) { AcquireSRWLockExclusive(&g_lock); g_keys.set(d); ReleaseSRWLockExclusive(&g_lock); }
static bool take(pad::KeyMap::Event& e) { return g_keys.take(e); } // from the controller thread, and from no other
static void forget() { AcquireSRWLockExclusive(&g_lock); g_keys.forget(); for (pad::KeyMap::Event e; g_keys.take(e);) {} ReleaseSRWLockExclusive(&g_lock); typing::g_eaten[VK_MENU] = false; }
static void look(bool world, bool window, DWORD t) { g_world = world; g_window = window; AcquireSRWLockExclusive(&g_lock); may(t); ReleaseSRWLockExclusive(&g_lock); } // the gate has to know since when the game is in front
static bool ours(POINT p) { HWND w = WindowFromPoint(p); DWORD id = 0; if (w) GetWindowThreadProcessId(w, &id); return id == GetCurrentProcessId(); } // a click that we send goes to whatever is under the real mouse
}
