// Mouse and keyboard with our hotbars, Mode=1, or Mode=2 with extra ones (docs/styles.md): the keys of the hotbars on the client's own thread. The rules are in keymap.h, the keys themselves are sent by the controller thread (core.cpp).
// While this style is not in use, turn() is one look at a number.
#pragma once
#include <windows.h>
#include "keynames.h"
#include "typing.h"
#include "classic.h"
#include "due.h"
namespace bars {
static SRWLOCK g_lock = SRWLOCK_INIT; static pad::KeyMap g_keys; static pad::KeyGate g_gate; static volatile bool g_on, g_world, g_window, g_asks, g_through, g_heard; static volatile int g_asked; static pad::GameKeys g_theirs; static pad::KeyNames g_names; static pad::Desk g_desk; // g_window: a window of ours is open for a controller; g_asks: the window of the hotbars waits for a key, g_asked: and this button of the mouse was pressed; g_through: a click can be given an ability (noattack.h); g_heard: the UI has told the keys of the game, g_theirs
static bool front() { DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); return p == GetCurrentProcessId(); }
static int may(DWORD t) { return g_gate.may(g_on, front(), g_world, typing::g_field, typing::g_on, g_window, t, focus::now()); } // with the lock held
static bool writes(int vk, bool shift, bool ctrl, bool alt) { static const int chat[] = {pad::gameKey("Chat_FastReply"), pad::gameKey("Chat_FastTell"), pad::gameKey("ActivateCommandInput")}; int i = g_theirs.what(vk, shift, ctrl, alt); for (int c : chat) if (i >= 0 && i == c) return true; return false; } // the game opens its chat line with it
static bool turn(int vk, bool down, bool again) { // a real key, on the thread of the client. true: the game must not see it
    if (!g_on) return false; AcquireSRWLockExclusive(&g_lock); bool eat;
    if (!down) eat = g_keys.up(vk) == pad::KeyMap::EAT;
    else { DWORD t = GetTickCount(); bool shift = typing::real(VK_SHIFT), ctrl = typing::real(VK_CONTROL), alt = typing::real(VK_MENU);
        eat = g_keys.down(vk, shift, ctrl, alt, again, may(t)) == pad::KeyMap::EAT; static int last; static DWORD when; const bool twice = vk == last && typing::g_when == when; last = vk; when = typing::g_when; /* the same message, by the other way */ if (!eat && !again && !twice) g_gate.pressed(t, vk == VK_RETURN || typing::slash(vk, shift) || writes(vk, shift, ctrl, alt), vk == VK_RETURN, vk == VK_ESCAPE, focus::now(), typing::g_field); /* only if the game gets it: a slot may have / */ if (!eat && g_keys.turned(VK_MENU)) typing::g_eaten[VK_MENU] = false; } // Alt with a key that is not ours: the client may see Alt after all, as for Alt+Enter
    ReleaseSRWLockExclusive(&g_lock); return eat;
}
static bool buttonOf(UINT e, WPARAM w, int* vk, bool* down) { // which button of the mouse a message is about
    switch (e) { case WM_LBUTTONDOWN: case WM_LBUTTONDBLCLK: case WM_LBUTTONUP: *vk = VK_LBUTTON; *down = e != WM_LBUTTONUP; return true; case WM_RBUTTONDOWN: case WM_RBUTTONDBLCLK: case WM_RBUTTONUP: *vk = VK_RBUTTON; *down = e != WM_RBUTTONUP; return true;
        case WM_MBUTTONDOWN: case WM_MBUTTONDBLCLK: case WM_MBUTTONUP: *vk = VK_MBUTTON; *down = e != WM_MBUTTONUP; return true; case WM_XBUTTONDOWN: case WM_XBUTTONDBLCLK: case WM_XBUTTONUP: *vk = HIWORD(w) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2; *down = e != WM_XBUTTONUP; return true; } return false; }
static bool click(MSG* m) { // a real button of the mouse, on the thread of the client, once for each time it goes down or up. true: the game must not see it
    int vk; bool down; if (!g_on || !buttonOf(m->message, m->wParam, &vk, &down)) return false; static UINT last; static DWORD when; if (down && m->message == last && m->time == when) return false; last = down ? m->message : 0; typing::g_down[vk] = down; typing::g_touched[vk] = false; when = m->time; /* the same one again, by the other way: it was let through */
    static bool answer[8]; if (down) answer[vk] = false; else if (answer[vk]) { answer[vk] = mouse::g_ate[vk] = false; return true; } if (g_asks && vk != VK_LBUTTON && down && front()) { g_asks = false; /* one answer for one question: if the window is gone, the button is not */ g_asked = vk; answer[vk] = mouse::g_ate[vk] = true; return true; } AcquireSRWLockExclusive(&g_lock); int r = pad::KeyMap::PASS; const int side = vk == VK_LBUTTON ? 0 : vk == VK_RBUTTON ? 1 : -1;
    if (!down) { r = g_keys.up(vk); if (mouse::g_ate[vk] && side < 0) { mouse::g_ate[vk] = false; r = pad::KeyMap::EAT; } }
    else if (!(side >= 0 && (cursor::shown() || classic::g_on || mouse::g_row || mouse::g_circle || mouse::g_stay))) r = g_keys.down(vk, typing::real(VK_SHIFT), typing::real(VK_CONTROL), typing::real(VK_MENU), false, may(GetTickCount())); // with a pointer the left and the right button are for windows; an ability with a circle is set down by them; and with ViewButton or as in The Secret World they turn the view and choose
    if (down) g_gate.clicked(); if (side >= 0) { if (down) { int n = r == pad::KeyMap::THROUGH ? g_keys.ability(vk) : 0; noattack::g_now[side] = n ? noattack::FIRST + n - 1 : 0; } if (r == pad::KeyMap::EAT) mouse::g_ate[vk] = down; }
    else if (down) mouse::g_ate[vk] = r == pad::KeyMap::EAT; ReleaseSRWLockExclusive(&g_lock); return r == pad::KeyMap::EAT;
}
static void again() { g_keys.through = g_through; g_keys.set(g_desk, g_theirs); } // with the lock held
static void set(const pad::Desk& d) { AcquireSRWLockExclusive(&g_lock); g_desk = d; again(); ReleaseSRWLockExclusive(&g_lock); }
static void way(bool through) { if (through == g_through) return; AcquireSRWLockExclusive(&g_lock); g_through = through; again(); ReleaseSRWLockExclusive(&g_lock); }
static volatile LONG g_learned; static void learn() { // the names of all keys, on the thread of the client: they depend on the layout of its keyboard
    HKL k = GetKeyboardLayout(0); auto name = [](UINT scan, bool more, char16_t* o) { *o = 0; if (scan && GetKeyNameTextW((LONG)(scan << 16 | (more ? 1u << 24 : 0)), (wchar_t*)o, pad::KeyNames::LONG_) <= 0) *o = 0; };
    for (int vk = 8; vk < 256; vk++) name(MapVirtualKeyExW(vk, MAPVK_VK_TO_VSC, k) & 0xFF, pad::KeyNames::extended(vk), g_names.name[vk]); const int mods[] = {VK_CONTROL, VK_SHIFT, VK_MENU}; for (int i = 0; i < 3; i++) name(MapVirtualKeyW(mods[i], MAPVK_VK_TO_VSC) & 0xFF, false, g_names.mod[i]); g_learned = 1; }
static int told(const char* line, HWND w) { // the keys of the game, from our UI. How many are news; -1: another line. From the controller thread, the only one that changes them
    if (!pad::uiCommand(line, "gamekeys")) return -1; static DWORD at; if (!g_learned || GetTickCount() - at > 2000) { g_learned = 0; if (typing::errand(learn, w)) for (int i = 0; i < 50 && !g_learned; i++) Sleep(4); else learn(); at = GetTickCount(); } pad::GameKeys g = g_theirs; int n = pad::parseGameKeys(line, g_names, &g); if (n > 0) { AcquireSRWLockExclusive(&g_lock); g_theirs = g; again(); ReleaseSRWLockExclusive(&g_lock); } return n; }
static bool take(pad::KeyMap::Event& e) { return g_keys.take(e); } // from the controller thread, and from no other
static void forget() { AcquireSRWLockExclusive(&g_lock); g_keys.forget(); for (pad::KeyMap::Event e; g_keys.take(e);) {} ReleaseSRWLockExclusive(&g_lock); typing::g_eaten[VK_MENU] = false; g_asks = false; g_asked = 0; for (auto& m : typing::g_mods) m = false; for (auto& d : typing::g_down) d = false; }
static void check(DWORD t, bool (*held)(int)) { // a key whose end nobody has told us, as it went to another window: what we hold for it must not stay down. From the controller thread, now and then
    static DWORD next; static unsigned char up[256]; if (!due::at(t, next)) return; next = t + 50; const bool swap = GetSystemMetrics(SM_SWAPBUTTON);
    for (int vk = 1; vk < 256; vk++) { if (!g_keys.turned(vk)) { up[vk] = 0; continue; } int is = swap && vk < 3 ? 3 - vk : vk; if (typing::g_touched[vk] || held(vk) || GetAsyncKeyState(is) < 0) { up[vk] = 0; continue; } if (++up[vk] < 4) continue; up[vk] = 0; AcquireSRWLockExclusive(&g_lock); g_keys.lost(vk); ReleaseSRWLockExclusive(&g_lock); } }
static void look(bool world, bool window, DWORD t) { g_world = world; g_window = window; AcquireSRWLockExclusive(&g_lock); may(t); ReleaseSRWLockExclusive(&g_lock); } // the gate has to know since when the game is in front
static bool ours(POINT p) { HWND w = WindowFromPoint(p); DWORD id = 0; if (w) GetWindowThreadProcessId(w, &id); return id == GetCurrentProcessId(); } // a click that we send goes to whatever is under the real mouse
}
