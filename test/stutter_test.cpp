// What /perf says about long frames.
#include "../addons/perf/stutter.h"
#include <stdio.h>
using namespace stutter; static int n, bad; static void ck(const char* w, bool ok) { n++; if (!ok) { bad++; printf("FAIL stutter: %s\n", w); } }
static Frame f(float total, float main, float render, float load = 0, float flash = 0, float jobs = 0, int shaders = 0, float gpu = 0) { Frame r; r.gpu = gpu; r.total = total; r.main = main; r.render = render; r.load = load; r.flash = flash; r.jobs = jobs; r.shaders = shaders; return r; }
int main() {
    ck("a steady 30 frames a second are no stutter", !isLong(34, 32) && isLong(70, 32)); ck("a short one at a high rate is none either", !isLong(25, 9) && isLong(40, 9));
    ck("usual: the middle one, so a few long ones do not count", usual({10, 300, 11, 9, 10}) == 10); ck("usual: nothing known", usual({}) == 0);
    ck("load", cause(f(200, 190, 12, 150)) == LOAD); ck("main", cause(f(100, 80, 15)) == MAIN); ck("render", cause(f(60, 12, 50)) == RENDER); ck("flash", cause(f(60, 12, 50, 0, 40)) == FLASH);
    ck("jobs", cause(f(60, 12, 50, 0, 2, 30)) == JOBS); ck("shader", cause(f(60, 12, 50, 0, 2, 3, 2)) == SHADER); ck("wait", cause(f(100, 8, 15)) == WAIT); ck("both busy: the longer one", cause(f(60, 40, 50)) == RENDER);
    ck("the render thread waiting for the graphics card is not work", cause(f(60, 12, 55, 0, 0, 0, 0, 40)) == GPU && cause(f(60, 12, 55, 0, 0, 0, 0, 5)) == RENDER); ck("a file goes before everything else", cause(f(300, 290, 280, 280, 0, 0, 0, 200)) == LOAD);
    Frame b = around(f(300, 290, 20, 280), f(60, 10, 50), f(12, 6, 11), 12); ck("a long load does not colour the frame beside it", b.main == 10 && b.load == 0 && cause(b) == RENDER); Frame c = around(f(12, 6, 11), f(60, 10, 12), f(20, 6, 90), 12); ck("no part is longer than the frame", c.render == 60);
    ck("what long frames cost", lost({10, 10, 10, 60, 10, 110, 20}) == 150 && lost({}) == 0 && lost({30, 31, 34, 30}) == 0);
    Frame a = around(f(12, 5, 90), f(100, 8, 10), f(12, 6, 11, 3, 0, 0, 1), 12); ck("the times of the neighbours count", a.total == 100 && a.main == 8 && a.render == 90 && a.load == 3 && a.shaders == 1);
    ck("new frames in the ring", fresh(5, 9, 300) == 4 && fresh(298, 3, 300) == 5 && fresh(7, 7, 300) == 0); printf("stutter: %d checks, %d failed\n", n, bad); return bad != 0;
}
