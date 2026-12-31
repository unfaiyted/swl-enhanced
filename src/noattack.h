// What a click does while the game aims, for our hotbars with mouse and keyboard only ([Style1] LeftClick, RightClick, and a slot with a button of the mouse as its key; docs/styles.md). While it aims, the client uses what is under the reticle on a click, and otherwise the slot whose number
// stands in one of two places, 101 for the left button and 103 for the right one. Those numbers point to an empty slot for a real click that shall attack nobody, to the ability of one of our slots if that has the button, and to the client's own for a click that we send. Nothing is written but these two numbers, in memory.
#pragma once
#include "patch.h"
namespace noattack {
enum { EMPTY = 107, FIRST = 100, LAST = 111 }; // 107 is Shortcutbar_8, which holds nothing
static void (*g_log)(const char*, ...); static volatile int* g_at[2]; static int g_was[2]; static bool g_tried; static volatile bool g_on; static ULONG_PTR g_tag; static volatile int g_rest[2], g_now[2]; /* what a real click gets: g_now, for the one that is going on, else g_rest; 0 is the client's own */ static int real(int i) { return g_now[i] ? g_now[i] : g_rest[i] ? g_rest[i] : g_was[i]; }
static bool find(HMODULE m) { // the left number is read at two places, the right one at one
    using namespace patch; U8 *l = only(m, "8B 3D ?? ?? ?? ?? 8D 74 24 38 E8 ?? ?? ?? ?? 8B 08 57 51 E8"), *k = only(m, "8B 3D ?? ?? ?? ?? 8D 74 24 40 E8 ?? ?? ?? ?? 8B 10 57 52 E8"), *r = only(m, "8B 3D ?? ?? ?? ?? 8D 74 24 48 E8 ?? ?? ?? ?? 8B 00 57 50 E8");
    if (!l || !k || !r) return false; int *a = *(int**)(l + 2), *b = *(int**)(r + 2); if (a != *(int**)(k + 2) || a == b || !inside(a) || !inside(b)) return false; g_at[0] = a; g_at[1] = b; return true;
}
static bool ready() { if (!g_tried) { g_tried = true; if (!find(GetModuleHandleA(0))) g_log("clicks: this client is not as expected, a click attacks as ever"); } return g_at[0] != 0; }
static void update(bool on, bool left = true, bool right = true) { // from the controller thread. left, right: that button attacks nobody
    g_rest[0] = left ? EMPTY : 0; g_rest[1] = right ? EMPTY : 0; if (on == g_on) return; if (on && !ready()) return; if (!g_at[0]) return;
    if (on) { for (int i = 0; i < 2; i++) { int v = *g_at[i]; if (v < FIRST || v > LAST || v == EMPTY) return; g_was[i] = v; } g_on = true; for (int i = 0; i < 2; i++) *g_at[i] = real(i); }
    else { g_on = false; Sleep(5); for (int i = 0; i < 2; i++) *g_at[i] = g_was[i]; } /* a message that is being looked at has set its number by then */ g_log("clicks: %s", !on ? "as the game has them" : left && right ? "a click talks and opens doors, and does not attack" : "each button as it was chosen");
}
static void see(UINT e, bool taken) { // on the client's thread, just before it gets the message
    if (!g_on || !taken) return; int i = e == WM_LBUTTONDOWN || e == WM_LBUTTONUP || e == WM_LBUTTONDBLCLK ? 0 : e == WM_RBUTTONDOWN || e == WM_RBUTTONUP || e == WM_RBUTTONDBLCLK ? 1 : -1; if (i >= 0) *g_at[i] = (ULONG_PTR)GetMessageExtraInfo() == g_tag ? g_was[i] : real(i);
}
static void start(ULONG_PTR tag, void (*log)(const char*, ...)) { g_tag = tag; g_log = log; }
static void stop() { update(false); }
}
