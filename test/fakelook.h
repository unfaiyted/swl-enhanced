// Turning the camera as the client does it: once a frame one function asks where the pointer is (the bytes of 0xFC720A), the camera turns by how far that is from the middle, and the pointer goes back by as much from where it is by then.
// FAKE_FPS: so many frames a second, or "uneven". Writes look.csv: when it asked (microseconds), the length of the frame before, the turn. One frame is held up at 3.5 s, for 200 ms or FAKE_LONG.
// FAKE_LOOK, from 5 to 6.5 s: "asks": it asks but neither turns nor puts the pointer back, as the client does while a switch of the camera is off (such a line says how far the pointer was off, as a fourth number); "hook": another program sits over its question, so the answer goes back to that one
#include "faketilt.h"
extern "C" { HWND fk_lookWnd __attribute__((used)); void __cdecl fk_lookPos(POINT*); }
__asm__(".text\n.balign 16\n.globl _fk_lookPos\n_fk_lookPos: subl $0x20,%esp; .byte 0x8D,0x4C,0x24,0x10,0x51,0xFF,0x15; .long __imp__GetCursorPos@4; .byte 0xA1; .long _fk_lookWnd; .byte 0x85,0xC0,0x74,0x27,0x8D,0x54,0x24,0x10,0x52,0x50,0xFF,0x15; .long __imp__ScreenToClient@8\n"
    ".skip 27,0x90\nmovl 0x24(%esp),%ecx; movl 0x10(%esp),%eax; movl %eax,(%ecx); movl 0x14(%esp),%eax; movl %eax,4(%ecx); addl $0x20,%esp; ret\n");
extern "C" { extern BOOL (WINAPI *fk_getSlot)(LPPOINT) __asm__("__imp__GetCursorPos@4"); }
static BOOL (WINAPI *lookNext)(LPPOINT); static volatile int lookOver; static BOOL WINAPI lookHook(LPPOINT p) { BOOL ok = lookNext(p); lookOver++; return ok; }
static void lookPoke(BOOL (WINAPI *f)(LPPOINT)) { DWORD was; VirtualProtect(&fk_getSlot, sizeof f, PAGE_READWRITE, &was); fk_getSlot = f; VirtualProtect(&fk_getSlot, sizeof f, was, &was); }
static void lookFrame(HWND h, DWORD n) {
    static bool aims, held; static POINT mid; static FILE* o; static LARGE_INTEGER hz; static LONGLONG was, due; LARGE_INTEGER t; if (!hz.QuadPart) QueryPerformanceFrequency(&hz);
    auto us = [&] { QueryPerformanceCounter(&t); return t.QuadPart * 1000000 / hz.QuadPart; };
    if (!aims) { if (n < 1000) return; aims = true; fk_lookWnd = h; mid = {300, 170}; SetCapture(h); POINT c = mid; ClientToScreen(h, &c); SetCursorPos(c.x, c.y); pointer(false); o = fopen("look.csv", "wb"); due = us(); }
    static int k; static const char* f = getenv("FAKE_FPS"); static const int uneven[] = {5000, 7000, 12000, 6000, 21000, 8000, 8000, 34000, 5000, 9000}; due += f && atoi(f) ? 1000000 / atoi(f) : uneven[k++ % 10]; if (n > 3500 && !held) { held = true; due = us() + (getenv("FAKE_LONG") ? atoi(getenv("FAKE_LONG")) : 200) * 1000; }
    LONGLONG left; while ((left = due - us()) > 0) if (left > 2500) Sleep(1); if (left < -50000) due = us();
    static const char* odd = getenv("FAKE_LOOK"); bool now = odd && n > 5000 && n < 6500, asks = now && *odd == 'a', hook = now && !strcmp(odd, "hook"); if (hook != !!lookNext) { if (hook) { lookNext = fk_getSlot; lookPoke(lookHook); } else { lookPoke(lookNext); lookNext = 0; } }
    static const bool tilts = getenv("FAKE_TILT"); static bool leapt; if (tilts && n > 6500 && !leapt) { leapt = true; POINT q; GetCursorPos(&q); SetCursorPos(q.x, q.y + 20); } // the pointer is somewhere else, and no stick did it
    LONGLONG at = us(); POINT p; fk_lookPos(&p); int x = p.x - mid.x, y = p.y - mid.y; if (asks) { if (tilts) tiltNothing(); if (was) fprintf(o, "%lld,%lld,0,%d\n", at, at - was, x); was = at; fflush(o); return; }
    if (tilts) tiltFrame(n, (float)x, (float)y); if (x || y) { POINT q; GetCursorPos(&q); SetCursorPos(q.x - x, q.y - y); } if (tilts) tiltNothing(); if (was) fprintf(o, "%lld,%lld,%d\n", at, at - was, x); was = at; fflush(o);
}
