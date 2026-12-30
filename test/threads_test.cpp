// The arithmetic of texlod (addons/perf/threads.h), with random input against a plain model, and what first reads from Linux (turns.h).
#include "../addons/perf/threads.h"
#include "../addons/perf/turns.h"
#include <stdio.h>
#include <random>
static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL threads: %s\n", w); } }
int main() {
    using namespace threads; std::mt19937 r(5); auto in = [&](float a, float b) { return std::uniform_real_distribution<float>(a, b)(r); }; float nan = NAN, inf = INFINITY;
    { float a[3] = {1, 2, 3}, b[3] = {1.5f, 1.5f, 3.5f}, c[3] = {1, 2, 3.51f}, n[3] = {1, nan, 3}, i[3] = {inf, 2, 3}, fresh[3] = {-10000, -10000, -10000};
      ck("a little further rests", rests(a, 1, b, 1.25f)); ck("one axis too far", !rests(a, 1, c, 1)); ck("grown", !rests(a, 1, a, 1.3f)); ck("not a number", !rests(a, 1, n, 1) && !rests(n, 1, a, 1) && !rests(a, nan, a, 1) && !rests(a, 1, a, nan) && !rests(i, 1, i, 1)); ck("a fresh entry", !rests(fresh, 1, a, 1)); }
    { bool near = true, exact = true; int handed = 0; for (int o = 0; o < 200; o++) { float at[3] = {in(-900, 900), in(-50, 200), in(-900, 900)}, rad = in(.1f, 30), kept[3] = {-10000, -10000, -10000}, kr = 1; float speed = in(0, .3f);
        for (int s = 0; s < 500; s++) { for (float& x : at) x += in(-speed, speed * 1.4f); rad = fabsf(rad + in(-.05f, .05f)); if (!rests(kept, kr, at, rad)) { for (int i = 0; i < 3; i++) kept[i] = at[i]; kr = rad; handed++; exact &= rests(kept, kr, at, rad); } for (int i = 0; i < 3; i++) near &= fabsf(kept[i] - at[i]) <= .5f; near &= fabsf(kr - rad) <= .25f; } }
      ck("never further off than allowed, however long it creeps", near && exact); ck("and most of it is left out", handed < 200 * 500 / 4); }
    { auto a = turns::sched("123456789012 5000000 42\n"); ck("schedstat", a.ok && a.ran == 123456789012. && a.waited == 5e6); ck("schedstat, too short", !turns::sched("").ok && !turns::sched("7").ok && !turns::sched("x y").ok);
      auto b = turns::stat("77 (a b) c) R 1 2 3 4 5 6 7 8 9 10 1100 22 0 0 15 -5 30 0 99\n"); ck("stat, with a bracket in the name", b.ok && b.ticks == 1122 && b.nice == -5 && b.state == 'R' && b.minor == 7 && b.major == 9); ck("stat, cut off", !turns::stat("77 (a) R 1 2 3").ok && !turns::stat("77 a R").ok && !turns::stat("").ok && !turns::stat("7 (a)").ok);
      ck("limits", turns::raise("Limit Soft Hard Units\nMax nice priority         0                    31                   \nMax realtime priority 0 0\n") == 31 && turns::raise("Max nice priority         0                    0  \n") == 0 && turns::raise("Max nice priority         unlimited  unlimited \n") == 40 && turns::raise("Max nice priority         0  unlimited \n") == 40 && turns::raise("nothing") == -1); }
    printf("threads: %d checks, %d failed\n", g_n, g_bad); return g_bad != 0;
}
