// The arithmetic of texlod (addons/perf/threads.h), with random input against a plain model.
#include "../addons/perf/threads.h"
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
    printf("threads: %d checks, %d failed\n", g_n, g_bad); return g_bad != 0;
}
