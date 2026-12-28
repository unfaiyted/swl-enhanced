// Whose pointer Windows shows, and what the client wants of it. The client hides its pointer with ShowCursor(FALSE) until the count is below 0, then SetCursor(NULL); Wine then gives the game's window an empty X cursor.
// Under Wayland that empty cursor stays in effect on another screen for as long as the pointer belongs to the game, which without focus-follows-mouse is until the next click. So there are two things to keep apart:
// what the client wants, which shown() says and all our decisions stand on, and what is really shown. "Raised": the client wants no pointer, and Windows shows an arrow all the same. See docs/movement.md.
#pragma once
#include <windows.h>
namespace cursor {
typedef HCURSOR (WINAPI *Set)(HCURSOR); typedef int (WINAPI *Show)(BOOL);
static void (*g_log)(const char*, ...); static bool (*g_hide)(), (*g_want)(); // g_hide: the client shows a pointer and we draw one of our own, so the real one is blank. g_want: if the client shows none, we want the real one all the same
static Set oSet; static Show oShow; static void **g_setAt, **g_showAt; static volatile LONG g_inside, g_raised; static int g_extra; // g_extra: how far we have moved the count up
static HCURSOR volatile g_game; static HCURSOR g_arrow; static HWND volatile g_wnd; static DWORD g_thread; static volatile bool g_blank, g_off;
static const char KEPT[] = "swlpad.cursor", RAISED[] = "swlpad.raised"; // window properties: hand the game's cursor and our share of the count to the next core
struct In { In() { InterlockedIncrement(&g_inside); } ~In() { InterlockedDecrement(&g_inside); } };
static int state() { // does the client show a pointer? -1: not known
    if (g_raised) return 0; CURSORINFO ci = {}; ci.cbSize = sizeof ci; if (!GetCursorInfo(&ci)) return -1; return (ci.flags & CURSOR_SHOWING) && !g_raised; }
static bool shown() { return state() > 0; }
static bool hide() { return !g_off && g_hide(); }

// ---------- on the window's own thread: count and cursor belong to it ----------
static void raise() {
    g_raised = 1; do g_extra++; while (oShow(TRUE) < 0 && g_extra < 100); HCURSOR was = oSet(g_arrow); if (was && !g_blank) g_game = was;
    static int lines; if (lines++ < 10) g_log("pointer: the game hides it, the real one is shown"); }
static void lower() { for (; g_extra > 0; g_extra--) oShow(FALSE); g_blank = hide(); oSet(g_blank ? 0 : g_game); g_raised = 0; } // first gone, then said
static HCURSOR WINAPI hSet(HCURSOR c) { In in; HCURSOR was = g_game; g_game = c; if (g_raised) return was; bool b = hide(); g_blank = b; HCURSOR r = oSet(b ? 0 : c); return was ? was : r; }
static int WINAPI hShow(BOOL s) { // the client goes on until the count has the sign it wants, so it is told its own
    In in; if (GetCurrentThreadId() != g_thread) return oShow(s); if (!g_raised) { int n = oShow(s); if (!s && n < 0 && !g_off && g_want()) raise(); return n; }
    if (!s) { oShow(TRUE); g_extra++; return oShow(FALSE) - g_extra; } int n = oShow(TRUE) - g_extra; if (n >= 0) lower(); return n;
}
// Every frame. Compares with what is really set: a switch there and back between two frames, or Windows setting the window's own cursor, would slip through otherwise.
static void sync(HWND w) {
    if (!oSet) return; bool b = hide(), up = oShow && g_want(); if (!up && !g_raised && !b && !g_blank && g_wnd) return; if (GetWindowThreadProcessId(w, 0) != GetCurrentThreadId()) return;
    if (!g_wnd) { g_wnd = w; g_thread = GetCurrentThreadId(); if (HANDLE h = RemovePropA(w, KEPT)) { if (!g_game) g_game = (HCURSOR)h; g_blank = true; } if (HANDLE h = RemovePropA(w, RAISED)) { g_extra = (int)(INT_PTR)h; g_raised = 1; } }
    if (up && !g_raised && !state()) raise(); else if (!up && g_raised) lower();
    if (g_raised) { if (GetCursor() != g_arrow) oSet(g_arrow); }
    else if (b) { if (HCURSOR c = GetCursor()) { oSet(0); if (!g_game) g_game = c; } g_blank = true; }
    else if (g_blank) { oSet(g_game); g_blank = false; }
}

static void start(void** (*slot)(const char*), void (*poke)(void**, void*), bool (*hides)(), bool (*wants)(), void (*log)(const char*, ...)) {
    g_log = log; g_hide = hides; g_want = wants; g_arrow = LoadCursorA(0, (LPCSTR)IDC_ARROW); if (!(g_setAt = slot("SetCursor"))) { log("pointer: SetCursor import not found, the game's pointer stays visible"); return; }
    oSet = (Set)*g_setAt; if ((g_showAt = slot("ShowCursor"))) { oShow = (Show)*g_showAt; poke(g_showAt, (void*)hShow); } else log("pointer: ShowCursor import not found, the real one stays hidden while you aim"); poke(g_setAt, (void*)hSet);
}
// Everything as the client wants it. errand runs a function on the window's thread; if that is busy, the next core takes over what is left, and without one the client's own loops put the count right.
static bool stop(void (*poke)(void**, void*), bool (*errand)(void (*)(), HWND)) {
    if (!g_setAt) return true; g_off = true; auto undo = [] { if (g_raised) lower(); else if (g_blank) { oSet(g_game); g_blank = false; } };
    if (g_wnd && (g_raised || g_blank) && !errand(undo, g_wnd)) { if (g_raised) SetPropA(g_wnd, RAISED, (HANDLE)(INT_PTR)g_extra); if (g_game) SetPropA(g_wnd, KEPT, (HANDLE)g_game); g_log("pointer: the game's thread is busy, left to the next core"); }
    poke(g_setAt, (void*)oSet); if (g_showAt) poke(g_showAt, (void*)oShow); g_setAt = g_showAt = 0; Sleep(30); for (int i = 0; i < 100 && g_inside; i++) Sleep(10); return !g_inside;
}
}
