// While you aim, the client holds the mouse: it puts the pointer in the middle again and again and turns the camera by how far each message is from there. A hidden pointer that is put somewhere is also
// locked to the window by Wine and XWayland. With MouseCamera=0 the client gets a pointer of its own while a controller is in use: what it sets and asks for is only a pair of numbers, the right stick moves them, and
// the real mouse is neither moved, nor held, nor heard. While the client shows a pointer everything is as ever. See docs/movement.md, "The real mouse".
#pragma once
#include "patch.h"
namespace mouse {
using patch::U8;
typedef BOOL (WINAPI *Set)(int, int); typedef BOOL (WINAPI *Get)(LPPOINT);
static const WPARAM MARK = 0x5357; static void (*g_log)(const char*, ...); static volatile DWORD* g_recentre; static ULONG_PTR g_tag; static void** g_setAt; static void** g_getAt; static Set oSet; static Get oGet;
static volatile LONG g_inside, g_on, g_aim, g_waiting; static volatile DWORD g_entered, g_postedAt; static HWND volatile g_wnd; static SRWLOCK g_lock = SRWLOCK_INIT; static POINT g_at; static U8* g_entry[2]; static unsigned g_dropped;
struct In { In() { InterlockedIncrement(&g_inside); } ~In() { InterlockedDecrement(&g_inside); } };
static bool own() { return g_on && g_aim; } // the client's pointer is the pretended one
static POINT at() { AcquireSRWLockShared(&g_lock); POINT p = g_at; ReleaseSRWLockShared(&g_lock); return p; }
static LPARAM client(POINT p) { ScreenToClient(g_wnd, &p); return MAKELPARAM(p.x, p.y); }
static WPARAM keys() { auto d = [](int k) { return GetKeyState(k) < 0; }; return (d(VK_LBUTTON) ? MK_LBUTTON : 0) | (d(VK_RBUTTON) ? MK_RBUTTON : 0) | (d(VK_SHIFT) ? MK_SHIFT : 0) | (d(VK_CONTROL) ? MK_CONTROL : 0) | (d(VK_MBUTTON) ? MK_MBUTTON : 0); }
static void tell() { // one message on its way is enough: where the pointer is, is filled in when the client takes it, as Windows does it
    if (InterlockedExchange(&g_waiting, 1) && GetTickCount() - g_postedAt < 100) return; g_postedAt = GetTickCount(); if (!PostMessageA(g_wnd, WM_MOUSEMOVE, MARK << 16, client(at()))) g_waiting = 0;
}
static bool push(int dx, int dy) { // the right stick. false: move the real one
    if (!own() || !g_wnd) return false; RECT r; if (!GetClientRect(g_wnd, &r)) return false; POINT o = {}; ClientToScreen(g_wnd, &o);
    AcquireSRWLockExclusive(&g_lock); g_at.x += dx; g_at.y += dy; if (g_at.x < o.x) g_at.x = o.x; if (g_at.y < o.y) g_at.y = o.y; if (g_at.x >= o.x + r.right) g_at.x = o.x + r.right - 1; if (g_at.y >= o.y + r.bottom) g_at.y = o.y + r.bottom - 1; ReleaseSRWLockExclusive(&g_lock);
    tell(); return true;
}
static BOOL WINAPI hSet(int x, int y) {
    In in; U8* from = (U8*)__builtin_return_address(0); if (g_on && (from == g_entry[0] || (from == g_entry[1] && g_aim))) { g_entered = GetTickCount(); g_aim = 1; } // it begins to aim: the pointer may still be shown, but not for long
    if (!own()) return oSet(x, y);
    *g_recentre = GetTickCount(); AcquireSRWLockExclusive(&g_lock); bool moved = g_at.x != x || g_at.y != y; g_at.x = x; g_at.y = y; ReleaseSRWLockExclusive(&g_lock); if (moved) tell(); return TRUE;
}
static BOOL WINAPI hGet(LPPOINT p) { In in; if (!own() || !p) return oGet(p); *p = at(); return TRUE; }
static void see(MSG* m, bool taken) { // twice for most messages: from the hook on the queue, and from PeekMessage
    UINT e = m->message; if (e < WM_MOUSEFIRST || e > WM_MOUSELAST) return; static MSG was; if (e == WM_MOUSEMOVE && was.message == e && was.lParam == m->lParam && was.wParam == m->wParam && was.time == m->time && was.hwnd == m->hwnd) { if (taken) was.message = 0; return; }
    if (e == WM_MOUSEMOVE && m->wParam >> 16 == MARK) { if (taken) g_waiting = 0; if (!own()) { m->message = WM_NULL; return; } POINT p = at(); m->lParam = client(p); m->pt = p; m->wParam = keys(); was = *m; return; }
    if (!own() || m->hwnd != g_wnd) return; if (e == WM_MOUSEMOVE) { m->message = WM_NULL; if (taken) g_dropped++; return; }
    POINT p = at(); m->pt = p; m->lParam = e == WM_MOUSEWHEEL || e == WM_MOUSEHWHEEL ? MAKELPARAM(p.x, p.y) : client(p); // a button is pressed where the client believes the pointer to be
}
// From the pad's thread. on: the setting, a controller, and the world. button: a real mouse button is down.
static void step(bool on, HWND w, bool button, DWORD tick) {
    if (!g_setAt) return; g_wnd = w; static DWORD next; static bool drag, hidden; static int lines; bool turned = on != (g_on != 0); if (!turned && (LONG)(tick - next) < 0) return; next = tick + 15;
    CURSORINFO ci = {}; ci.cbSize = sizeof ci; if (!GetCursorInfo(&ci)) return; bool shown = ci.flags & CURSOR_SHOWING; if (shown) drag = false; else if (!hidden) drag = button; hidden = !shown; // with a pointer up, holding a mouse button hides it as well: that is your hand
    bool aim = on && w && !shown && !drag; if (on && tick - g_entered < 200) aim = true; if (turned) { g_on = on; if (lines++ < 20) g_log("mouse: %s", on ? "the camera belongs to the controller, yours is free" : "as the game has it"); }
    if (aim && !g_aim) { POINT p; if (oGet(&p)) { AcquireSRWLockExclusive(&g_lock); g_at = p; ReleaseSRWLockExclusive(&g_lock); } }
    if (aim != (g_aim != 0)) { g_aim = aim; if (!aim && g_dropped) { static int n; if (n++ < 10) g_log("mouse: %u real movements kept from the camera", g_dropped); g_dropped = 0; } }
}
static void start(void** (*slot)(const char*), void (*poke)(void**, void*), volatile DWORD* recentre, ULONG_PTR tag, void (*log)(const char*, ...)) {
    g_log = log; g_recentre = recentre; g_tag = tag; g_setAt = slot("SetCursorPos"); g_getAt = slot("GetCursorPos"); if (!g_setAt || !g_getAt) { g_setAt = 0; log("mouse: this client is not as expected, it keeps the mouse"); return; }
    HMODULE m = GetModuleHandleA(0); U8 *a = patch::only(m, "8B 54 24 2C 8B 44 24 28 52 50 FF 15 ?? ?? ?? ?? E8 ?? ?? ?? ?? 8B 4C 24 24 6A 00 6A 08 6A 18"), *b = patch::only(m, "8B 55 F8 8B 45 F4 52 50 FF 15 ?? ?? ?? ?? 85 FF 74 05 E8");
    g_entry[0] = a ? a + 16 : 0; g_entry[1] = b ? b + 14 : 0; log("mouse: ready%s", a && b ? "" : ", without the place where aiming begins"); oSet = (Set)*g_setAt; oGet = (Get)*g_getAt; poke(g_setAt, (void*)hSet); poke(g_getAt, (void*)hGet);
}
static bool stop(void (*poke)(void**, void*)) { if (!g_setAt) return true; g_on = g_aim = 0; poke(g_setAt, (void*)oSet); poke(g_getAt, (void*)oGet); g_setAt = 0; Sleep(30); for (int i = 0; i < 100 && g_inside; i++) Sleep(10); return !g_inside; }
}
