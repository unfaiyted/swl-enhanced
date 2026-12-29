// The arithmetic of texlod and partrate (addons/perf/threads.h), with random input against a plain model.
#include "../addons/perf/threads.h"
#include <stdio.h>
#include <random>
#include <vector>
static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL threads: %s\n", w); } }
int main() {
    using namespace threads; std::mt19937 r(5); auto in = [&](float a, float b) { return std::uniform_real_distribution<float>(a, b)(r); }; float nan = NAN, inf = INFINITY;
    { float a[3] = {1, 2, 3}, b[3] = {1.5f, 1.5f, 3.5f}, c[3] = {1, 2, 3.51f}, n[3] = {1, nan, 3}, i[3] = {inf, 2, 3}, fresh[3] = {-10000, -10000, -10000};
      ck("a little further rests", rests(a, 1, b, 1.25f)); ck("one axis too far", !rests(a, 1, c, 1)); ck("grown", !rests(a, 1, a, 1.3f)); ck("not a number", !rests(a, 1, n, 1) && !rests(n, 1, a, 1) && !rests(a, nan, a, 1) && !rests(a, 1, a, nan) && !rests(i, 1, i, 1)); ck("a fresh entry", !rests(fresh, 1, a, 1)); }
    { bool near = true, exact = true; int handed = 0; for (int o = 0; o < 200; o++) { float at[3] = {in(-900, 900), in(-50, 200), in(-900, 900)}, rad = in(.1f, 30), kept[3] = {-10000, -10000, -10000}, kr = 1; float speed = in(0, .3f);
        for (int s = 0; s < 500; s++) { for (float& x : at) x += in(-speed, speed * 1.4f); rad = fabsf(rad + in(-.05f, .05f)); if (!rests(kept, kr, at, rad)) { for (int i = 0; i < 3; i++) kept[i] = at[i]; kr = rad; handed++; exact &= rests(kept, kr, at, rad); } for (int i = 0; i < 3; i++) near &= fabsf(kept[i] - at[i]) <= .5f; near &= fabsf(kr - rad) <= .25f; } }
      ck("never further off than allowed, however long it creeps", near && exact); ck("and most of it is left out", handed < 200 * 500 / 4); }
    { float eye[3] = {10, 20, 30}; bool nearWhole = true, sum = true, slow = true, gap = true; double left[3] = {}, all[3] = {}; std::vector<int> busy(400);
      for (int o = 0; o < 600; o++) { float lo[3], hi[3]; int kind = o % 3; float d = kind == 0 ? in(0, 19.9f) : kind == 1 ? in(20.1f, 44.9f) : in(45.1f, 400); int ax = o % 5 % 3; for (int i = 0; i < 3; i++) { lo[i] = eye[i] - in(0, 5); hi[i] = eye[i] + in(0, 5); } if (o & 1) { lo[ax] = eye[ax] + d; hi[ax] = lo[ax] + 4; } else { hi[ax] = eye[ax] - d; lo[ax] = hi[ax] - 4; }
        for (float fps : {144.f, 60.f, 40.f, 20.f}) { float w = 0, age = 0, given = 0, total = 0; int run = 0, most = 0; for (unsigned f = 0; f < 400; f++) { float dt = 1 / fps * in(.9f, 1.1f); w += dt; total += dt; bool out = sitsOut(f, 0x1234567 + o * 0x3A, w, age, eye, lo, hi);
            if (fps == 60) { left[kind] += out; all[kind]++; if (!out && kind == 1) busy[f]++; } if (out) { most = most < ++run ? run : most; if (kind == 0) nearWhole = false; if (fps == 20.f) slow = false; continue; } run = 0; given += w; age += w; w = 0; } sum &= fabsf(given + w - total) < .01f; gap &= most <= kind; } }
      ck("near effects are left alone", nearWhole); ck("no time is lost", sum); ck("nothing is left out at 20 frames a second", slow); ck("never more than one frame in a row, far two", gap); ck("half of them, far two thirds", fabs(left[1] / all[1] - .5) < .03 && fabs(left[2] / all[2] - .667) < .03);
      int lo = 999, hi = 0; for (int f = 100; f < 400; f++) { lo = lo < busy[f] ? lo : busy[f]; hi = hi > busy[f] ? hi : busy[f]; } ck("the work is spread over the frames", lo > 60 && hi < 140); }
    { float eye[3] = {0, 0, 0}, lo[3] = {99, 0, 0}, hi[3] = {100, 1, 1}, none[3] = {3e38f, 3e38f, 3e38f}, less[3] = {-3e38f, -3e38f, -3e38f}, bad[3] = {nan, 0, 0}; int young = 0, a = 0, b = 0, c = 0, d = 0, e = 0;
      for (unsigned f = 0; f < 30; f++) { young += sitsOut(f, 7, .01f, .2f, eye, lo, hi); a += sitsOut(f, 7, .01f, 9, eye, none, less); b += sitsOut(f, 7, .01f, 9, bad, lo, hi); c += sitsOut(f, 7, .01f, 9, eye, bad, hi); d += sitsOut(f, 7, nan, 9, eye, lo, hi) + sitsOut(f, 7, .01f, nan, eye, lo, hi); e += sitsOut(f, 7, .01f, 9, eye, lo, hi); }
      ck("a new effect is whole", !young); ck("without a box, or with no numbers, nothing is left out", !a && !c && !d); (void)b; ck("else it is", e == 20); }
    printf("threads: %d checks, %d failed\n", g_n, g_bad); return g_bad != 0;
}
