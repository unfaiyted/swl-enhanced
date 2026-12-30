// Turning the camera as the client does it: once a frame one function asks where the pointer is (the bytes of 0xFC720A), the camera turns by how far that is from the middle, and the pointer goes back by as much from where it is by then.
// FAKE_FPS: so many frames a second, or "uneven". Writes look.csv: when it asked (microseconds), the length of the frame before, the turn. One frame is held up for 200 ms at 3.5 s.
extern "C" { HWND fk_lookWnd __attribute__((used)); void __cdecl fk_lookPos(POINT*); }
__asm__(".text\n.balign 16\n.globl _fk_lookPos\n_fk_lookPos: subl $0x20,%esp; .byte 0x8D,0x4C,0x24,0x10,0x51,0xFF,0x15; .long __imp__GetCursorPos@4; .byte 0xA1; .long _fk_lookWnd; .byte 0x85,0xC0,0x74,0x27,0x8D,0x54,0x24,0x10,0x52,0x50,0xFF,0x15; .long __imp__ScreenToClient@8\n"
    ".skip 27,0x90\nmovl 0x24(%esp),%ecx; movl 0x10(%esp),%eax; movl %eax,(%ecx); movl 0x14(%esp),%eax; movl %eax,4(%ecx); addl $0x20,%esp; ret\n");
static void lookFrame(HWND h, DWORD n) {
    static bool aims, held; static POINT mid; static FILE* o; static LARGE_INTEGER hz; static LONGLONG was, due; LARGE_INTEGER t; if (!hz.QuadPart) QueryPerformanceFrequency(&hz);
    auto us = [&] { QueryPerformanceCounter(&t); return t.QuadPart * 1000000 / hz.QuadPart; };
    if (!aims) { if (n < 1000) return; aims = true; fk_lookWnd = h; mid = {300, 170}; SetCapture(h); POINT c = mid; ClientToScreen(h, &c); SetCursorPos(c.x, c.y); pointer(false); o = fopen("look.csv", "wb"); due = us(); }
    static int k; static const char* f = getenv("FAKE_FPS"); static const int uneven[] = {5000, 7000, 12000, 6000, 21000, 8000, 8000, 34000, 5000, 9000}; due += f && atoi(f) ? 1000000 / atoi(f) : uneven[k++ % 10]; if (n > 3500 && !held) { held = true; due = us() + 200000; }
    LONGLONG left; while ((left = due - us()) > 0) if (left > 2500) Sleep(1); if (left < -50000) due = us();
    LONGLONG at = us(); POINT p; fk_lookPos(&p); int x = p.x - mid.x, y = p.y - mid.y; if (x || y) { POINT q; GetCursorPos(&q); SetCursorPos(q.x - x, q.y - y); } if (was) fprintf(o, "%lld,%lld,%d\n", at, at - was, x); was = at; fflush(o);
}
