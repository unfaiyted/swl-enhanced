// Which figures a lamp's shadow needs (addons/perf/shade.h): against rays that are followed one by one, with random cameras, lamps and boxes.
#include "../addons/perf/shade.h"
#include <stdio.h>
#include <string.h>
#include <random>
using namespace shade; static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL shade: %s\n", w); } }
static void camera(float m[16], V eye, V to, float wide, float high, float near, float far) { // rows times matrices, looking along +z
    V z = to * (1 / len(to)), up = fabsf(z.y) > .9f ? V{1, 0, 0} : V{0, 1, 0}, x = cross(up, z); x = x * (1 / len(x)); V y = cross(z, x); float a = 1 / wide, b = 1 / high, q = far / (far - near); V r[3] = {{x.x, y.x, z.x}, {x.y, y.y, z.y}, {x.z, y.z, z.z}};
    for (int i = 0; i < 3; i++) { m[i * 4] = r[i].x * a; m[i * 4 + 1] = r[i].y * b; m[i * 4 + 2] = r[i].z * q; m[i * 4 + 3] = r[i].z; } float tx = -dot(eye, x), ty = -dot(eye, y), tz = -dot(eye, z); m[12] = tx * a; m[13] = ty * b; m[14] = tz * q - q * near; m[15] = tz;
}
static bool seen(const float m[16], V p) { float o[4]; for (int i = 0; i < 4; i++) o[i] = p.x * m[i] + p.y * m[4 + i] + p.z * m[8 + i] + m[12 + i]; return fabsf(o[0]) <= o[3] && fabsf(o[1]) <= o[3] && o[2] >= 0 && o[2] <= o[3]; }
static void box(float b[16], V mid, float r, float h) { memset(b, 0, 64); b[0] = b[10] = r; b[5] = h; b[12] = mid.x; b[13] = mid.y; b[14] = mid.z; b[15] = 1; }
int main() {
    float m[16], b[16]; camera(m, {0, 2, 0}, {0, 0, 1}, 1, .6f, .1f, 500); View v = view(m); ck("a camera", v.ok && v.n == 6 && len(v.eye - V{0, 2, 0}) < .01f); ck("forward is in", seen(m, {0, 2, 10}) && !seen(m, {0, 2, -10}));
    box(b, {0, 1, 10}, .5f, 1); ck("in the picture", reaches(v, b, {0, 4, 12}, 10)); box(b, {0, 1, -10}, .5f, 1); ck("behind, the shadow goes further back", !reaches(v, b, {0, 4, -5}, 20)); ck("behind, but the shadow falls forward", reaches(v, b, {0, 4, -15}, 40)); ck("behind, forward, but the lamp ends before", !reaches(v, b, {0, 4, -15}, 8)); ck("the lamp is in it", reaches(v, b, {0, 1, -10}, 5));
    float bad[16]; memcpy(bad, b, 64); bad[13] = NAN; ck("not a number: kept", reaches(v, bad, {0, 4, -5}, 20)); bad[13] = INFINITY; ck("endless: kept", reaches(v, bad, {0, 4, -5}, 20)); ck("no radius: kept", reaches(v, b, {0, 4, -5}, 0) && reaches(v, b, {0, 4, -5}, NAN));
    float n[16]; memcpy(n, m, 64); n[5] = NAN; View w = view(n); ck("a camera of nonsense", reaches(w, b, {0, 4, -5}, 20)); memset(n, 0, 64); w = view(n); ck("no camera", !w.ok && reaches(w, b, {0, 4, -5}, 20)); n[0] = n[5] = n[10] = .01f; n[15] = 1; w = view(n); ck("a map of the sun is no camera", !w.ok && reaches(w, b, {0, 4, -5}, 20));
    ck("a lamp in the picture", lampIn(v, {0, 4, 20}, 5) && lampIn(v, {0, 4, -4}, 6) && !lampIn(v, {0, 4, -40}, 6));
    std::mt19937 r(7); auto in = [&](float a, float z) { return std::uniform_real_distribution<float>(a, z)(r); }; int out = 0, wrong = 0, idle = 0; const int N = 60000;
    for (int i = 0; i < N; i++) { V eye = {in(-300, 300), in(-20, 60), in(-300, 300)}, to = {in(-1, 1), in(-.7f, .7f), in(-1, 1)}; if (len(to) < .1f) continue; camera(m, eye, to, in(.5f, 1.6f), in(.3f, 1), .1f, in(100, 2000)); v = view(m); if (!v.ok || len(v.eye - eye) > .5f) { wrong++; continue; }
        V lamp = eye + V{in(-25, 25), in(-3, 8), in(-25, 25)}; float R = in(3, 20); V mid = lamp + V{in(-R, R), in(-6, 1), in(-R, R)}, a[3] = {{in(-1, 1), in(-1, 1), in(-1, 1)}, {in(-1, 1), in(-1, 1), in(-1, 1)}, {in(-1, 1), in(-1, 1), in(-1, 1)}}; memset(b, 0, 64); for (int k = 0; k < 3; k++) { b[k * 4] = a[k].x; b[k * 4 + 1] = a[k].y; b[k * 4 + 2] = a[k].z; } b[12] = mid.x; b[13] = mid.y; b[14] = mid.z; b[15] = 1;
        bool keep = reaches(v, b, lamp, R), hit = false; if (!keep) out++; for (int k = 0; k < 300 && !hit; k++) { V p = mid + a[0] * in(-1, 1) + a[1] * in(-1, 1) + a[2] * in(-1, 1), d = p - lamp; float l = len(d); if (l < 1e-3f || l > R) continue; float s = 1 + (R / l - 1) * in(0, 1); hit = seen(m, lamp + d * s); } if (hit && !keep) wrong++; idle += keep && !hit; }
    printf("shade: %d of %d left out, %d kept for safety\n", out, N, idle); ck("never one whose shadow is in the picture", !wrong); ck("and it is worth something", out > N / 10);
    camera(m, {0, 2, 0}, {0, 0, 1}, 1, .6f, .1f, 500); v = view(m); static Far f; auto at = [&](float d, uintptr_t id) { box(b, {0, 2, d}, .5f, 1); return f.ask(v, b, id, 30); }; ck("near and far", !at(10, 0x1000) && at(40, 0x2000)); ck("a new one at the limit", !at(29, 0x3000) && at(31, 0x4000)); bool still = true; for (int i = 0; i < 50; i++) still &= !at(29 + i % 3, 0x3000) && at(31 - i % 3, 0x4000); ck("no flicker at the limit", still); ck("over it, and back", at(33, 0x3000) && at(29, 0x3000) && !at(27, 0x3000)); View no; ck("without a camera nobody is far", !f.ask(no, b, 0x9000, 30));
    printf("shade: %d checks, %d failed\n", g_n, g_bad); return g_bad != 0;
}
