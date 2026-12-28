// While you aim, the client holds the mouse: it puts the pointer in the middle again and again and turns the camera by how far each message is from there. A hidden pointer that is put somewhere is also
// locked to the window by Wine and XWayland. With FreeMouse=1 the client gets a pointer of its own while a controller is in use: what it sets and asks for is only a pair of numbers, the right stick moves them, and
// the real mouse is neither moved, nor held, nor heard. While the client shows a pointer everything is as ever. See docs/movement.md, "The real mouse".
#pragma once
#include "patch.h"
namespace mouse {
using patch::U8;
typedef BOOL (WINAPI *Set)(int, int); typedef BOOL (WINAPI *Get)(LPPOINT);
static const WPARAM MARK = 0x5357; static void (*g_log)(const char*, ...); static volatile DWORD* g_recentre; static ULONG_PTR g_tag; static void** g_setAt; static void** g_getAt; static Set oSet; static Get oGet;
// g_free: FreeMouse, g_still: IgnoreMouseButtons; g_ate: buttons whose press the client never heard of
static volatile LONG g_inside, g_on, g_free, g_still, g_aim, g_waiting; static volatile bool g_ate[8]; static volatile DWORD g_entered, g_postedAt; static HWND volatile g_wnd; static SRWLOCK g_lock = SRWLOCK_INIT; static POINT g_at; static U8* g_entry[2]; static unsigned g_dropped; static volatile DWORD g_movedAt; static volatile LONG g_moved;
struct In { In() { InterlockedIncrement(&g_inside); } ~In() { InterlockedDecrement(&g_inside); } };
static bool own() { return g_on && g_free && g_aim; } // the client's pointer is the pretended one
static POINT at() { AcquireSRWLockShared(&g_lock); POINT p = g_at; ReleaseSRWLockShared(&g_lock); return p; }
// For our own UI: where the real mouse is and what it does while you aim, so that a click on a part of ours works though the client hears nothing of it.
static volatile LONG g_x, g_y, g_cx, g_cy, g_lefts, g_rights, g_notches, g_down;
static void hand(MSG* m, UINT e) { // before anything of the message is changed
    POINT p = {(short)LOWORD(m->lParam), (short)HIWORD(m->lParam)}; if (e == WM_MOUSEWHEEL) ScreenToClient(g_wnd, &p); if (e != WM_LBUTTONUP) { g_movedAt = GetTickCount(); g_moved = 1; g_x = p.x; g_y = p.y; }
    if (e == WM_LBUTTONDOWN || e == WM_LBUTTONDBLCLK) { g_cx = p.x; g_cy = p.y; g_down = 1; g_lefts++; } else if (e == WM_LBUTTONUP) g_down = 0; else if (e == WM_RBUTTONDOWN || e == WM_RBUTTONDBLCLK) { g_cx = p.x; g_cy = p.y; g_rights++; } else if (e == WM_MOUSEWHEEL) g_notches += (short)HIWORD(m->wParam) > 0 ? 1 : -1;
}
static bool seen() { if (!own() || !g_moved) return false; if (GetTickCount() - g_movedAt < 2000) return true; g_moved = 0; return false; } // the client hides the pointer while you aim, so we draw one where the real mouse is, for as long as it moves and a little longer
static LPARAM client(POINT p) { ScreenToClient(g_wnd, &p); return MAKELPARAM(p.x, p.y); }
static WPARAM keys() { auto d = [](int k) { return GetKeyState(k) < 0 && !(k < 8 && g_ate[k]); }; return (d(VK_LBUTTON) ? MK_LBUTTON : 0) | (d(VK_RBUTTON) ? MK_RBUTTON : 0) | (d(VK_SHIFT) ? MK_SHIFT : 0) | (d(VK_CONTROL) ? MK_CONTROL : 0) | (d(VK_MBUTTON) ? MK_MBUTTON : 0); }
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
static bool deaf(int vk, bool (*held)(int)) { return vk > 0 && vk < 7 && vk != VK_CANCEL && ((g_on && g_still && g_aim) || g_ate[vk]) && !held(vk); } // the client also asks which buttons are down
static bool button(MSG* m, bool taken) { // a real mouse button or the wheel while you aim: not for the client. A press it did hear of gets its end
    UINT e = m->message; bool still = g_on && g_still && g_aim; if (e == WM_MOUSEMOVE || (ULONG_PTR)GetMessageExtraInfo() == g_tag) return false; if (e == WM_MOUSEWHEEL || e == WM_MOUSEHWHEEL) { if (still) { if (taken && own()) hand(m, e); m->message = WM_NULL; } return still; }
    int vk = e >= WM_XBUTTONDOWN ? HIWORD(m->wParam) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2 : e >= WM_MBUTTONDOWN ? VK_MBUTTON : e >= WM_RBUTTONDOWN ? VK_RBUTTON : VK_LBUTTON; bool up = e == WM_LBUTTONUP || e == WM_RBUTTONUP || e == WM_MBUTTONUP || e == WM_XBUTTONUP;
    if (e == WM_LBUTTONUP && taken) g_down = 0; bool eat = up ? g_ate[vk] : still; if (taken) { if (eat && own()) hand(m, e); if (eat && !up) { static int n; if (n++ < 10) g_log("mouse: a real button, kept from the game"); } g_ate[vk] = eat && !up; } if (eat) m->message = WM_NULL; return eat;
}
static void see(MSG* m, bool taken) { // twice for most messages: from the hook on the queue, and from PeekMessage
    UINT e = m->message; if (e < WM_MOUSEFIRST || e > WM_MOUSELAST) return; static MSG was; if (e == WM_MOUSEMOVE && was.message == e && was.lParam == m->lParam && was.wParam == m->wParam && was.time == m->time && was.hwnd == m->hwnd) { if (taken) was.message = 0; return; }
    if (e == WM_MOUSEMOVE && m->wParam >> 16 == MARK) { if (taken) g_waiting = 0; if (!own()) { m->message = WM_NULL; return; } POINT p = at(); m->lParam = client(p); m->pt = p; m->wParam = keys(); was = *m; return; }
    if (m->hwnd != g_wnd || button(m, taken) || !own()) return; if (e == WM_MOUSEMOVE) { static LPARAM last; if (taken && m->lParam != last) { last = m->lParam; g_dropped++; hand(m, e); } m->message = WM_NULL; return; }
    POINT p = at(); m->pt = p; m->lParam = e == WM_MOUSEWHEEL || e == WM_MOUSEHWHEEL ? MAKELPARAM(p.x, p.y) : client(p); // a button is pressed where the client believes the pointer to be
}
static const char* told(DWORD tick) { // f in state.xml: place in 1/10000, left button down, presses left and right, notches of the wheel, place of the last press. Empty: the mouse is not in use
    static char s[96]; static DWORD next; static LONG lefts, rights, notches, down; RECT r; if (!g_still || !own() || !(g_down || seen()) || !g_wnd || !GetClientRect(g_wnd, &r) || r.right <= 0 || r.bottom <= 0) { *s = 0; return s; }
    if (*s && lefts == g_lefts && rights == g_rights && notches == g_notches && down == g_down && (LONG)(tick - next) < 0) return s; next = tick + 25; lefts = g_lefts; rights = g_rights; notches = g_notches; down = g_down;
    auto k = [](LONG v, LONG of) { int n = MulDiv(v, 10000, of); return n < 0 ? 0 : n > 10000 ? 10000 : n; }; snprintf(s, sizeof s, "%d,%d,%ld,%ld,%ld,%ld,%d,%d", k(g_x, r.right), k(g_y, r.bottom), down, lefts, rights, notches, k(g_cx, r.right), k(g_cy, r.bottom)); return s;
}
// From the pad's thread. on: the setting, a controller, and the world. button: a real mouse button is down.
static void step(bool on, bool free, bool still, HWND w, bool button, DWORD tick) {
    if (!g_setAt) return; g_wnd = w; g_still = still; if (free != (g_free != 0)) { POINT p; if (free && oGet(&p)) { AcquireSRWLockExclusive(&g_lock); g_at = p; ReleaseSRWLockExclusive(&g_lock); } g_free = free; g_log("mouse: the camera %s", free ? "listens to the controller only" : "listens to the mouse as well"); } static DWORD next; static bool drag, hidden; static int lines; bool turned = on != (g_on != 0); if (!turned && (LONG)(tick - next) < 0) return; next = tick + 15;
    CURSORINFO ci = {}; ci.cbSize = sizeof ci; if (!GetCursorInfo(&ci)) return; bool shown = ci.flags & CURSOR_SHOWING; if (shown) drag = false; else if (!hidden) drag = button; hidden = !shown; // with a pointer up, holding a mouse button hides it as well: that is your hand
    if (shown) for (int k = 1; k < 7; k++) if (g_ate[k] && GetAsyncKeyState(k) >= 0) g_ate[k] = false; // its end was never seen
    bool aim = on && w && !shown && !drag; if (on && tick - g_entered < 200) aim = true; if (turned) { g_on = on; if (lines++ < 20) g_log("mouse: %s", on ? "a controller plays" : "as the game has it"); }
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
