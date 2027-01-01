// addons/scenes/rules.h: files that come late, and the longer wait. No client.
#include "../addons/scenes/rules.h"
#include <stdio.h>
using namespace scenes; static int bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); bad |= !ok; }
int main() {
    { Orders* o = new Orders; o->clear(); o->ask({1010004, 7}, 100); o->ask({1010004, 7}, 150); ck("a file that comes", o->come({1010004, 7}, 400, false) && !o->come({1010004, 7}, 500, false) && !o->come({1010001, 7}, 500, false)); int n = 0; o->each(0, 1000, [&](const Orders::One& x) { n++; ck("counted from the first order", x.asked == 100 && x.came == 400); }); ck("once", n == 1);
      o->ask({1010004, 7}, 900); ck("ordered again later: a new one", o->come({1010004, 7}, 950, true)); for (U i = 0; i < 100000; i++) o->ask({1010001, i}, 1000 + i); ck("many orders: the last one is still known", o->come({1010001, 99999}, 200000, false)); delete o; }
    { Missing m; m.begin({{1, 1}, {1, 2}, {2, 1}}, {{1, 1}}); ck("what is missing", m.v.size() == 2); ck("one comes", m.look({{1, 1}, {1, 2}}, .5f) == 1 && m.v[0].after == .5f); m.begin({{2, 1}}, {}); ck("a second wait does not count it twice", m.v.size() == 2); ck("the rest", !m.look({{2, 1}, {1, 2}}, 2) && m.v[0].after == .5f && m.v[1].after == 2); }
    { Wait w; ck("not in a group or a fight", w.more(9, false, 6) == 0); ck("longer, once for each scene", w.more(9, true, 6) == 6 && w.more(9, true, 6) == 0 && w.more(10, true, 6) == 6);
      auto settle = [](auto frame, bool ours) { Wait w; double t = 1000; int f = 5, k = 0; w.held(9, t - 20); w.held(9, t); f--; /* the client counts already in the round that ends the wait */ for (;;) { t += frame(k++); if (!f) return t - 1000; if (ours && w.hold(9, f, true, t)) f = 2; f--; } }; // until the round in which the scene goes on
      auto even = [](double ms) { return [ms](int) { return ms; }; }; bool never = true, enough = true, close = true; for (double fps = 5; fps <= 30; fps += .5) never &= settle(even(1000 / fps), true) == settle(even(1000 / fps), false); ck("5 to 30 fps: not one round later than the game itself", never);
      for (double fps = 30.5; fps <= 400; fps += .5) { double ms = 1000 / fps, t = settle(even(ms), true); enough &= t > 159.99; close &= t < 160 + ms + .01 || t == settle(even(ms), false); } ck("faster: at least 160 ms", enough); ck("and not a round more than that", close);
      auto rough = [](int k) { return 33.3 + (k % 2 ? 1.2 : -1.2); }; ck("30 fps, not quite even: the same", settle(rough, true) == settle(rough, false)); ck("a long frame in between: soon over", settle([](int k) { return k == 2 ? 200. : 8.; }, true) < 240);
      Wait x; ck("a wait we did not see: left alone", !x.hold(9, 1, true, 5)); x.held(9, 0); ck("in a group: left alone", !x.hold(9, 1, false, 5)); }
    puts(bad ? "FAIL scenes_test" : "PASS scenes_test"); return bad; }
