#include <stdarg.h>
#include <stdio.h>
#include "../src/hidpad.h"
static void lg(const char* f, ...) { va_list a; va_start(a, f); vprintf(f, a); va_end(a); puts(""); }
int main() { static HidPad p; if (!p.open(lg)) { puts("no DualSense"); return 1; }
    ds::State s = {}; DWORD t = GetTickCount(); while (GetTickCount() - t < 1500) { if (!p.poll(&s)) { puts("lost"); return 1; } Sleep(4); }
    printf("live %d buttons %04x lt %d rt %d L %d,%d R %d,%d\n", p.live(), s.buttons, s.lt, s.rt, s.lx, s.ly, s.rx, s.ry); }
