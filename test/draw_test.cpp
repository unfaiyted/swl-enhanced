// What the switches about drawing decide: values that are lowered and put back, answers that are kept, uploads that repeat.
#include "../addons/perf/draw.h"
#include <stdio.h>
#include <string.h>
#include <map>
#include <memory>
#include <random>
static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL draw: %s\n", w); } }
using namespace perf;
int main() {
    { Held<float> h; float c = 200; c = follow(h, c, 100.f, false, true); ck("lowered", c == 100 && h.on); c = follow(h, c, 100.f, false, true); ck("stays", c == 100 && h.user == 200); c = 150; c = follow(h, c, 100.f, false, true); ck("the slider was moved", c == 100 && h.user == 150); c = follow(h, c, 0.f, false, false); ck("put back to where the slider is now", c == 150 && !h.on); }
    { Held<float> h; float c = 60; c = follow(h, c, 100.f, false, true); ck("never more work than asked for", c == 60 && !h.on); c = 300; c = follow(h, c, 100.f, false, true); ck("but lowered once it is higher", c == 100 && h.user == 300); c = 80; c = follow(h, c, 100.f, false, false); ck("the player's value stays when switched off", c == 80); }
    { Held<float> h; float c = 100; c = follow(h, c, 225.f, true, true); ck("a value where more is less work", c == 225 && h.user == 100); c = follow(h, c, 144.f, true, true); ck("two switches: from one to the other", c == 144 && h.user == 100); c = follow(h, c, 0.f, true, false); ck("back", c == 100); float odd = .1f + .2f; c = odd; c = follow(h, c, 225.f, true, true); c = follow(h, c, 0.f, true, false); ck("back to the very same bits", !memcmp(&c, &odd, 4)); }
    { Held<int> h; int c = 0; c = follow(h, c, 5, false, true); ck("nothing to lower", c == 0 && !h.on); c = 10; c = follow(h, c, 5, false, true); ck("whole numbers", c == 5); c = follow(h, c, 5, false, false); ck("whole numbers back", c == 10); }
    { auto m = std::make_unique<Views>(); m->clear(); std::map<uintptr_t, uintptr_t> truth; std::mt19937 r(3); bool right = true; int hits = 0; for (int i = 0; i < 400000; i++) { uintptr_t v = 0x10000 + r() % 9000 * 8; if (r() % 50 == 0) { truth[v] = r() | 1; m->forget(v); } // a new view at an address that was used before
            if (!truth.count(v)) truth[v] = r() | 1, m->forget(v); uintptr_t a; if (m->get(v, &a)) { hits++; right &= a == truth[v]; } else m->put(v, truth[v]); } ck("the answers are right", right); ck("and mostly kept", hits > 100000); uintptr_t a; m->clear(); ck("empty", !m->get(0x10000, &a)); }
    { auto p = std::make_unique<Repeats>(); p->start(); int a[8] = {1, 2, 3}, b[8] = {1, 2, 4}; p->add(100, a, 32); p->add(200, a, 32); p->add(100, b, 32); p->add(100, a, 32); p->add(200, a, 16); ck("uploads that repeat", p->uploads == 5 && p->again == 2 && p->same == 1); p->start(); p->add(100, a, 32); ck("each frame anew", p->uploads == 1 && !p->again); for (int i = 0; i < 40000; i++) { a[0] = i; p->add(1, a, 32); } ck("a full table does not hang", p->uploads == 40001); }
    { auto p = std::make_unique<Wanted>(); auto& w = *p; int a = 0, b = 0, c = 0; ck("finished ones are not our business", !w.look(&a, false, true, true) && !w.finished); ck("asked for", w.look(&a, false, false, true) && w.waiting == 1); ck("only one at a time", !w.look(&b, false, false, true) && w.waiting == 2); ck("not asked twice", !w.look(&a, true, false, true) && !w.failed);
        ck("finished", !w.look(&a, false, true, true) && w.finished == 1 && w.waiting == 1); ck("no room", !w.look(&b, false, false, false)); ck("the next one", w.look(&b, false, false, true)); ck("failed: never again", !w.look(&b, false, false, true) && w.failed == 1 && !w.look(&b, false, false, true) && !w.waiting); ck("the way is free", w.look(&c, false, false, true)); w.look(&c, false, true, true);
        ck("thrown away by the client: once more", w.look(&a, false, false, true) && w.finished == 1 && w.waiting == 1); w.look(&a, false, true, true); ck("counted right", w.finished == 2 && !w.waiting && w.failed == 1); static char many[Wanted::N * 2]; for (auto& x : many) w.look(&x, false, false, true); ck("full does not hang", w.waiting <= Wanted::N); }
    printf("draw: %d checks, %d failed\n", g_n, g_bad); return g_bad != 0;
}
