// While you aim, the client holds the mouse: it puts the pointer in the middle again and again and turns the camera by how far each message is from there. A hidden pointer that is put somewhere is also
// locked to the window by Wine and XWayland. With FreeMouse=1 the client gets a pointer of its own while a controller is in use: what it sets and asks for is only a pair of numbers, the right stick moves them, and
// the real mouse is neither moved, nor held, nor heard. While the client shows a pointer everything is as ever. See docs/movement.md, "The real mouse".
#pragma once
#include "patch.h"
#include "cursor.h"
#include "look.h"
#include "noattack.h"
#include "classic.h"
#include "due.h"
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
// Our hotbars for mouse and keyboard, with FreeClicks (docs/styles.md): the pointer is there all the time, the left and the right button are not the client's, everything else of the mouse is. Held and moved, the right one turns the camera:
// the movements go to the pretended pointer as those of the stick do, and the real one is out of sight and stays where it was. g_circle: an ability waits for a place on the ground, so the left button is the client's.
static volatile bool g_row, g_circle; static volatile LONG g_view; /* 1: the right button is down, 2: and it has moved */ static POINT g_home, g_last; static DWORD g_backAt, g_upAt;
// With a pointer of the game: a click of the player on their way through, for our UI to look who stands there. The client gets it as ever. A drag, or a button held for long, is none.
static volatile bool g_tells; static volatile LONG g_taps; struct Tap { enum { LONG_ = 400, MOVED = 4 }; bool down = false; POINT at = {}; DWORD when = 0; bool see(UINT e, POINT p, DWORD t, bool shown) { // true: a click has ended. The same message may come twice. shown counts at the press alone: while the button is down the client hides its pointer
    if (e == WM_LBUTTONDOWN || e == WM_LBUTTONDBLCLK) { down = shown; at = p; when = t; return false; } if (e != WM_LBUTTONUP || !down) return false; down = false; return t - when < LONG_ && abs(p.x - at.x) <= MOVED && abs(p.y - at.y) <= MOVED; } };
struct Turn { // how far the hand has moved, though the pointer is put back again and again: movements from before that may still be on their way
    enum { FAR_ = 80, STILL = 3 };
    static bool arrived(POINT p, POINT home, POINT last) { auto d = [](POINT a, POINT b) { return abs(a.x - b.x) + abs(a.y - b.y); }; return d(p, home) < d(p, last); }
    static bool far_(POINT p, POINT home) { return abs(p.x - home.x) > FAR_ || abs(p.y - home.y) > FAR_; }
};
static bool push(int dx, int dy);
static void back() { *g_recentre = g_backAt = GetTickCount(); oSet(g_home.x, g_home.y); }
static void viewMoved(POINT p) { // on the client's thread, a real movement while the right button is down
    if (g_view == 1) { if (abs(p.x - g_home.x) < Turn::STILL && abs(p.y - g_home.y) < Turn::STILL) return; g_view = 2; }
    if (g_backAt && Turn::arrived(p, g_home, g_last)) { g_last = g_home; g_backAt = 0; } int dx = p.x - g_last.x, dy = p.y - g_last.y; g_last = p; if (dx || dy) push(dx, dy);
    if (Turn::far_(p, g_home) && (!g_backAt || GetTickCount() - g_backAt > 200)) back();
}
static void viewEnd() { if (InterlockedExchange(&g_view, 0) != 2) return; POINT c = g_home; back(); ScreenToClient(g_wnd, &c); g_x = c.x; g_y = c.y; }
static volatile bool g_stay; // a window of ours is open without a controller: the pointer is needed all the time
static bool seen() { if (!own() || g_view == 2) return false; if (g_stay) return true; if (!g_moved) return false; if (GetTickCount() - g_movedAt < 2000) return true; g_moved = 0; return false; } // the client hides the pointer while you aim, so one is shown where the real mouse is, for as long as it moves and a little longer
// Where the real mouse is, for the real pointer. Once it is over another screen nothing tells us: Hyprland without focus-follows-mouse leaves the pointer with the game, sends no movements and keeps showing the cursor the game set last.
// So the last movement has to say it. g_left: it went on over the edge, to where there is another screen. g_near: it ended close to such an edge, too close to be sure.
static volatile bool g_left, g_near, g_stirred; static volatile DWORD g_stirredAt; static const char AWAY[] = "swlpad.away"; // window property, for the next core
static void judge(POINT p, int dx, int dy) {
    RECT c; POINT o = {}; if (!g_wnd || !GetClientRect(g_wnd, &c) || !ClientToScreen(g_wnd, &o)) return; OffsetRect(&c, o.x, o.y); RECT v; v.left = GetSystemMetrics(SM_XVIRTUALSCREEN); v.top = GetSystemMetrics(SM_YVIRTUALSCREEN); v.right = v.left + GetSystemMetrics(SM_CXVIRTUALSCREEN); v.bottom = v.top + GetSystemMetrics(SM_CYVIRTUALSCREEN);
    auto out = [&](int x, int y) { return (x < c.left && c.left > v.left) || (y < c.top && c.top > v.top) || (x >= c.right && c.right < v.right) || (y >= c.bottom && c.bottom < v.bottom); }; int m = (c.right - c.left) / 40;
    g_left = out(p.x, p.y) || out(p.x + 3 * dx, p.y + 3 * dy); g_near = out(p.x - m, p.y - m) || out(p.x + m, p.y + m);
}
static void follow(POINT p, bool ours) { // every movement that leaves the queue. ours: the stick has moved the pointer
    static POINT was; static DWORD at; if (p.x == was.x && p.y == was.y) return; DWORD t = GetTickCount(); int dx = p.x - was.x, dy = p.y - was.y; bool jump = t - at > 200 || due::since(t, *g_recentre) < 100; was = p; at = t; if (ours) return; // a jump says nothing about the way it goes
    judge(p, jump ? 0 : dx, jump ? 0 : dy); g_stirredAt = t; g_stirred = true;
}
static bool wanted(bool focused) { if (!own() || g_view == 2) return false; if (!focused || g_left || g_near || g_stay) return true; if (g_stirred && GetTickCount() - g_stirredAt >= 2000) g_stirred = false; return g_stirred; } // the client shows none: should the real one be seen? At rest over the game it goes
static bool away() { return g_on && g_free && g_left; } // on another screen, while the game shows a pointer
static LPARAM client(POINT p) { ScreenToClient(g_wnd, &p); return MAKELPARAM(p.x, p.y); }
static WPARAM keys() { auto d = [](int k) { return GetKeyState(k) < 0 && !(k < 8 && g_ate[k]); }; return (d(VK_LBUTTON) ? MK_LBUTTON : 0) | (d(VK_RBUTTON) ? MK_RBUTTON : 0) | (d(VK_SHIFT) ? MK_SHIFT : 0) | (d(VK_CONTROL) ? MK_CONTROL : 0) | (d(VK_MBUTTON) ? MK_MBUTTON : 0); }
static void tell() { // one message on its way is enough: where the pointer is, is filled in when the client takes it, as Windows does it
    if (InterlockedExchange(&g_waiting, 1) && GetTickCount() - g_postedAt < 100) return; g_postedAt = GetTickCount(); if (!PostMessageA(g_wnd, WM_MOUSEMOVE, MARK << 16, client(at()))) g_waiting = 0;
}
// Even turning. The client takes the camera's turn once a frame, at one place: it asks where the pointer is, turns by how far that is from the middle, and moves the pointer back by as much (0xFC71D0, 0x4A66E0).
// That question is answered here, so the share of a frame can be put in at the very moment it is asked for. g_look: where the answer returns to; 0: not found, then the stick moves the pointer about every 4 ms as before.
static U8* g_look; static volatile LONG g_full; static look::Even g_even; static look::Count g_count; static bool g_fed;
// g_want: the setting. g_live: and the client asks here. If it no longer does for longer than LATE (another program has put itself over its question), the stick moves the pointer as before until it asks again.
static const double LATE = .25; static bool g_want, g_live; static double g_asked = -1;
// Now and then the client asks but does not turn, nor put the pointer back (0x4A66E0, +0x28 and +0x29). Then what it was offered is taken away again at its next question, or it would all pile up and whip the camera round afterwards.
static POINT g_since, g_offered; // how far we have moved the pointer since the last question, and what the client was offered with that one and has not taken yet
static LONG g_late, g_took; static float g_loose; static volatile bool g_ours; // up and down only: what the stick moved while the client was turning, what the client got with its last question, how exact that is, and whether the pointer was ours then
static void put(int x, int y) { g_at.x = x; g_at.y = y; g_since = g_offered = {}; g_late = 0; } // with the lock held: somebody else says where the pointer is
static double seconds() { static LARGE_INTEGER f; LARGE_INTEGER t; if (!f.QuadPart) QueryPerformanceFrequency(&f); QueryPerformanceCounter(&t); return (double)t.QuadPart / f.QuadPart; }
static bool room(RECT& r) { POINT o = {}; if (!GetClientRect(g_wnd, &r) || !ClientToScreen(g_wnd, &o)) return false; OffsetRect(&r, o.x, o.y); return true; }
static void shift(const RECT& r, int dx, int dy) { // with the lock held
    POINT p = g_at; g_at.x += dx; g_at.y += dy; if (g_at.x < r.left) g_at.x = r.left; if (g_at.y < r.top) g_at.y = r.top; if (g_at.x >= r.right) g_at.x = r.right - 1; if (g_at.y >= r.bottom) g_at.y = r.bottom - 1; g_since.x += g_at.x - p.x; g_since.y += g_at.y - p.y; g_count.moved(dx, dy);
}
static bool push(int dx, int dy) { // the right stick. false: move the real one
    RECT r; if (!own() || !g_wnd || !room(r)) return false; AcquireSRWLockExclusive(&g_lock); shift(r, dx, dy); ReleaseSRWLockExclusive(&g_lock); tell(); return true;
}
static bool turn(float vx, float vy, bool even) { // from the pad's thread, while the right stick is out: so many steps a second. false: it has to push them itself
    if (!g_look || !own() || !g_wnd) return false; g_fed = true; AcquireSRWLockExclusive(&g_lock); double t = seconds(); g_count.held(vx, vy, t);
    if (even != g_want) { g_want = even; g_even.clear(); g_even.begin(t); } g_live = even && t - g_asked < LATE; if (even) g_even.feed(vx, vy, t); even = g_live; ReleaseSRWLockExclusive(&g_lock); return even;
}
static void settle() { // after each round of the pad's thread, whichever way it went: a stick that nobody spoke of stands still
    if (!g_fed) { AcquireSRWLockExclusive(&g_lock); double t = seconds(); if (!own()) g_even.clear(); else if (!g_even.still()) g_even.feed(0, 0, t); g_count.held(0, 0, t); ReleaseSRWLockExclusive(&g_lock); } g_fed = false;
    if (g_full) { static int lines; char s[400]; AcquireSRWLockExclusive(&g_lock); g_count.say(s, sizeof s, g_want); g_full = 0; ReleaseSRWLockExclusive(&g_lock); if (lines++ < 60) g_log("%s", s); }
}
static void frame() { // the client is about to turn the camera
    int x = 0, y = 0; RECT r; AcquireSRWLockExclusive(&g_lock); double t = seconds(); POINT was = g_at; g_asked = t; g_at.x -= g_offered.x; g_at.y -= g_offered.y; g_offered = {};
    if (g_want) { g_at.x -= g_since.x; g_at.y -= g_since.y; g_since = {}; g_live = true; g_even.take(t, x, y); } // what the old way has pushed during a long frame is in the share already
    if (x || y) { ReleaseSRWLockExclusive(&g_lock); bool may = room(r); AcquireSRWLockExclusive(&g_lock); if (may) shift(r, x, y); }
    g_offered = g_since; g_since = {}; g_took = g_offered.y + g_late; g_loose = g_late || !g_want ? 3.5f : .5f; g_late = 0; g_ours = true; bool moved = g_at.x != was.x || g_at.y != was.y; if (g_count.frame(t)) g_full = 1; ReleaseSRWLockExclusive(&g_lock); if (moved) tell();
}
static bool given(int& y, float& loose) { y = g_took; loose = g_loose; return g_ours; } // on the thread of the client, while it turns the camera: how far the stick has moved the pointer up or down. false: it was the real one, or the pointer has been put back since: that question is done with
static BOOL WINAPI hSet(int x, int y) {
    In in; g_ours = false; U8* from = (U8*)__builtin_return_address(0); if (g_on && (from == g_entry[0] || (from == g_entry[1] && g_aim))) { g_entered = GetTickCount(); g_aim = 1; } // it begins to aim: the pointer may still be shown, but not for long
    if (!own()) return oSet(x, y);
    *g_recentre = GetTickCount(); AcquireSRWLockExclusive(&g_lock); bool moved = g_at.x != x || g_at.y != y; LONG late = from == g_entry[0] || from == g_entry[1] ? 0 : g_late + g_since.y; put(x, y); g_late = late; if (g_want && !g_live) g_even.begin(seconds()); ReleaseSRWLockExclusive(&g_lock); if (moved) tell(); return TRUE;
}
static BOOL WINAPI hGet(LPPOINT p) { In in; U8* from = (U8*)__builtin_return_address(0); if (!own() || !p) { if (from == g_look) g_ours = false; return oGet(p); } if (from == g_look) frame(); *p = at(); return TRUE; }
static bool deaf(int vk, bool (*held)(int)) { return vk > 0 && vk < 7 && vk != VK_CANCEL && ((g_on && g_still && g_aim && !(g_row && (vk > VK_RBUTTON || (vk == VK_LBUTTON && g_circle)))) || g_ate[vk]) && !held(vk); } // the client also asks which buttons are down
static bool button(MSG* m, bool taken) { // a real mouse button or the wheel while you aim: not for the client. A press it did hear of gets its end
    UINT e = m->message; bool still = g_on && g_still && g_aim; if (e == WM_MOUSEMOVE || (ULONG_PTR)GetMessageExtraInfo() == g_tag) return false; if (e == WM_MOUSEWHEEL || e == WM_MOUSEHWHEEL) { if (g_row) return false; if (still) { if (taken && own()) hand(m, e); m->message = WM_NULL; } return still; }
    int vk = e >= WM_XBUTTONDOWN ? HIWORD(m->wParam) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2 : e >= WM_MBUTTONDOWN ? VK_MBUTTON : e >= WM_RBUTTONDOWN ? VK_RBUTTON : VK_LBUTTON; bool up = e == WM_LBUTTONUP || e == WM_RBUTTONUP || e == WM_MBUTTONUP || e == WM_XBUTTONUP;
    if (g_row && (vk > VK_RBUTTON || (vk == VK_LBUTTON && g_circle))) still = false; if (e == WM_LBUTTONUP && taken) g_down = 0; bool eat = up ? g_ate[vk] : still; if (taken) { if (eat && own()) hand(m, e); if (eat && !up) { static int n; if (n++ < 10) g_log("mouse: a real button, kept from the game"); } g_ate[vk] = eat && !up; if (vk == VK_RBUTTON && g_row) { if (up) viewEnd(); else if (eat && own()) { g_home = g_last = m->pt; g_backAt = 0; g_view = 1; } } } if (eat) m->message = WM_NULL; return eat;
}
static void see(MSG* m, bool taken) { // twice for most messages: from the hook on the queue, and from PeekMessage
    UINT e = m->message; if (e < WM_MOUSEFIRST || e > WM_MOUSELAST) return; noattack::see(e, taken); static MSG was; if (e == WM_MOUSEMOVE && was.message == e && was.lParam == m->lParam && was.wParam == m->wParam && was.time == m->time && was.hwnd == m->hwnd) { if (taken) was.message = 0; return; }
    if (e == WM_MOUSEMOVE && taken && m->hwnd == g_wnd && m->wParam >> 16 != MARK && g_view != 2) follow(m->pt, (ULONG_PTR)GetMessageExtraInfo() == g_tag);
    if (e == WM_MOUSEMOVE && m->wParam >> 16 == MARK) { if (taken) g_waiting = 0; if (!own()) { m->message = WM_NULL; return; } POINT p = at(); m->lParam = client(p); m->pt = p; m->wParam = keys(); was = *m; return; }
    if (classic::g_on && taken && m->hwnd == g_wnd) { if ((ULONG_PTR)GetMessageExtraInfo() != g_tag) classic::see(e, m->pt, m->time, m->hwnd, g_circle); else if (e != WM_MOUSEMOVE) classic::click(e, m->pt, m->time, m->hwnd, true); }
    if (static Tap tap; g_tells && taken && m->hwnd == g_wnd && (e == WM_LBUTTONDOWN || e == WM_LBUTTONDBLCLK || e == WM_LBUTTONUP) && (ULONG_PTR)GetMessageExtraInfo() != g_tag && tap.see(e, m->pt, m->time, !own() && cursor::shown())) g_taps++;
    if (m->hwnd != g_wnd || button(m, taken) || !own()) return; if (e == WM_MOUSEMOVE) { static LPARAM last; if (taken && m->lParam != last) { last = m->lParam; g_dropped++; if (g_view) viewMoved(m->pt); if (g_view != 2) hand(m, e); } m->message = WM_NULL; return; }
    POINT p = at(); m->pt = p; m->lParam = e == WM_MOUSEWHEEL || e == WM_MOUSEHWHEEL ? MAKELPARAM(p.x, p.y) : client(p); // a button is pressed where the client believes the pointer to be
}
static const char* told(DWORD tick) { // f in state.xml: place in 1/10000, left button down, presses left and right, notches of the wheel, place of the last press. Empty: the mouse is not in use
    static char s[96]; static DWORD next; static LONG lefts, rights, notches, down; RECT r; if (!g_still || !own() || !(g_down || seen()) || !g_wnd || !GetClientRect(g_wnd, &r) || r.right <= 0 || r.bottom <= 0) { *s = 0; return s; }
    if (*s && lefts == g_lefts && rights == g_rights && notches == g_notches && down == g_down && !due::at(tick, next)) return s; next = tick + 25; lefts = g_lefts; rights = g_rights; notches = g_notches; down = g_down;
    auto k = [](LONG v, LONG of) { int n = MulDiv(v, 10000, of); return n < 0 ? 0 : n > 10000 ? 10000 : n; }; snprintf(s, sizeof s, "%d,%d,%ld,%ld,%ld,%ld,%d,%d", k(g_x, r.right), k(g_y, r.bottom), down, lefts, rights, notches, k(g_cx, r.right), k(g_cy, r.bottom)); return s;
}
// From the pad's thread. on: the setting, a controller or a window of ours, and the world. stay: such a window. button: a real mouse button is down.
static void step(bool on, bool free, bool still, HWND w, bool button, DWORD tick, bool stay = false) {
    if (!g_setAt) return; if (g_view) { bool down = GetAsyncKeyState(GetSystemMetrics(SM_SWAPBUTTON) ? VK_LBUTTON : VK_RBUTTON) < 0; if (down) g_upAt = tick; if (!on || !g_row || tick - g_upAt > 150) viewEnd(); } else g_upAt = tick; // its end was never seen
    if (g_stay && !stay && !on && own() && !g_left) { POINT p = at(); *g_recentre = GetTickCount(); oSet(p.x, p.y); } g_stay = stay; /* back to where the client believes it to be, or it would turn the camera by all the hand has moved */ if (POINT p; w && g_wnd != w && oGet(&p)) { g_wnd = w; judge(p, 0, 0); if (RemovePropA(w, AWAY)) g_left = true; } g_wnd = w; g_still = still; if (free != (g_free != 0)) { POINT p; if (free && oGet(&p)) { AcquireSRWLockExclusive(&g_lock); put(p.x, p.y); ReleaseSRWLockExclusive(&g_lock); } g_free = free; g_log("mouse: the camera %s", free ? "listens to the controller only" : "listens to the mouse as well"); } static DWORD next; static bool drag, hidden; static int lines; bool turned = on != (g_on != 0); if (!turned && !due::at(tick, next)) return; next = tick + 15;
    int now = cursor::state(); if (now < 0) return; bool shown = now; if (shown) drag = false; else if (!hidden) drag = button; hidden = !shown; // with a pointer up, holding a mouse button hides it as well: that is your hand
    if (shown) for (int k = 1; k < 7; k++) if (g_ate[k] && GetAsyncKeyState(k) >= 0) g_ate[k] = false; // its end was never seen
    bool aim = on && w && !shown && !drag; if (on && tick - g_entered < 200) aim = true; if (turned) { g_on = on; if (lines++ < 20) g_log("mouse: %s", !on ? "as the game has it" : stay ? "for a window of ours" : "a controller plays"); }
    if (aim && !g_aim) { POINT p; if (oGet(&p)) { if (stay) { POINT c = p; ScreenToClient(w, &c); g_x = c.x; g_y = c.y; } AcquireSRWLockExclusive(&g_lock); put(p.x, p.y); ReleaseSRWLockExclusive(&g_lock); } }
    if (aim != (g_aim != 0)) { g_aim = aim; if (!aim && g_dropped) { static int n; if (n++ < 10) g_log("mouse: %u real movements kept from the camera", g_dropped); g_dropped = 0; } }
}
static void start(void** (*slot)(const char*), void (*poke)(void**, void*), volatile DWORD* recentre, ULONG_PTR tag, void (*log)(const char*, ...)) {
    g_log = log; g_recentre = recentre; g_tag = tag; g_setAt = slot("SetCursorPos"); g_getAt = slot("GetCursorPos"); if (!g_setAt || !g_getAt) { g_setAt = 0; log("mouse: this client is not as expected, it keeps the mouse"); return; }
    HMODULE m = GetModuleHandleA(0); U8 *a = patch::only(m, "8B 54 24 2C 8B 44 24 28 52 50 FF 15 ?? ?? ?? ?? E8 ?? ?? ?? ?? 8B 4C 24 24 6A 00 6A 08 6A 18"), *b = patch::only(m, "8B 55 F8 8B 45 F4 52 50 FF 15 ?? ?? ?? ?? 85 FF 74 05 E8");
    U8* c = patch::only(m, "8D 4C 24 10 51 FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 74 27 8D 54 24 10 52 50 FF 15"); g_look = c && *(void***)(c + 7) == g_getAt ? c + 11 : 0; log(g_look ? "look: the place where the camera is turned is known" : "look: the place where the camera is turned is not found, no even turning");
    g_entry[0] = a ? a + 16 : 0; g_entry[1] = b ? b + 14 : 0; log("mouse: ready%s", a && b ? "" : ", without the place where aiming begins"); oSet = (Set)*g_setAt; oGet = (Get)*g_getAt; poke(g_setAt, (void*)hSet); poke(g_getAt, (void*)hGet);
}
static bool stop(void (*poke)(void**, void*)) { if (!g_setAt) return true; if (g_left && g_wnd) SetPropA(g_wnd, AWAY, (HANDLE)1); g_on = g_aim = 0; poke(g_setAt, (void*)oSet); poke(g_getAt, (void*)oGet); g_setAt = 0; Sleep(30); for (int i = 0; i < 100 && g_inside; i++) Sleep(10); return !g_inside; }
}
