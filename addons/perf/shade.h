// The arithmetic behind t_shade.h: which figures does the shadow of a lamp need? No Windows and nothing of the client, so ./build.sh test can check it.
// Rows times matrices, as the client has them: a place (x y z 1) times `m` gives its place in the picture; visible is -w..w, -w..w, 0..w.
#pragma once
#include <math.h>
#include <stdint.h>
namespace shade {
struct V { float x, y, z; };
static inline V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; } static inline V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; } static inline V operator*(V a, float f) { return {a.x * f, a.y * f, a.z * f}; }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; } static inline V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; } static inline float len(V a) { return sqrtf(dot(a, a)); }
struct Plane { V n; float d; }; // inside: n * p + d >= 0, in metres
// The camera of a frame. Not a camera with a place of its own (a map of the sun): ok is false, and then everything is kept.
struct View { Plane p[6]; int n = 0; V eye; bool ok = false; };
static View view(const float m[16]) {
    View v; auto col = [&](int i) { return Plane{{m[i], m[4 + i], m[8 + i]}, m[12 + i]}; }; Plane x = col(0), y = col(1), z = col(2), w = col(3); auto put = [&](Plane a, float s, Plane b) { Plane r = {a.n * s + b.n, a.d * s + b.d}; float l = len(r.n); if (l > 1e-5f && l < 1e9f) v.p[v.n++] = {r.n * (1 / l), r.d / l}; };
    put(x, 1, w); put(x, -1, w); put(y, 1, w); put(y, -1, w); put(z, 1, {}); put(z, -1, w); // the last one is left out if the camera sees for ever
    V a = cross(y.n, w.n), b = cross(w.n, x.n), c = cross(x.n, y.n); float det = dot(x.n, a); v.eye = (a * x.d + b * y.d + c * w.d) * (-1 / det); // where x, y and w are all 0
    v.ok = v.n >= 5 && fabsf(det) > 1e-9f && len(v.eye) < 1e6f; return v;
}
// `margin` metres beyond an edge still count as in the picture: soft edges of shadows, and things that are lit by one place for all of them.
static bool outside(const Plane& p, V a, float margin) { return dot(p.n, a) + p.d < -margin; } // not a number: false
static bool lampIn(const View& v, V lamp, float radius) { for (int i = 0; i < v.n; i++) if (outside(v.p[i], lamp, radius)) return false; return true; }
// Can the figure in this box throw a shadow of this lamp into the picture? box: three half axes and the middle, 4 numbers each.
// Its shadow lies between the box and the same box seen from the lamp, enlarged until its nearest point is at the lamp's end. That body has 16 corners; if all are beyond one edge of the picture, so is every shadow. In doubt: yes.
static bool reaches(const View& v, const float box[16], V lamp, float radius, float margin = 2) {
    if (!v.ok || !(radius > 0 && radius < 1e5f)) return true; V a[3], mid = {box[12], box[13], box[14]}; for (int i = 0; i < 3; i++) a[i] = {box[i * 4], box[i * 4 + 1], box[i * 4 + 2]};
    V c[8]; float round = 0; V lo = mid, hi = mid; for (int i = 0; i < 8; i++) { V o = a[0] * (i & 1 ? 1.f : -1.f) + a[1] * (i & 2 ? 1.f : -1.f) + a[2] * (i & 4 ? 1.f : -1.f); c[i] = mid + o; round = fmaxf(round, len(o)); lo = {fminf(lo.x, c[i].x), fminf(lo.y, c[i].y), fminf(lo.z, c[i].z)}; hi = {fmaxf(hi.x, c[i].x), fmaxf(hi.y, c[i].y), fmaxf(hi.z, c[i].z)}; }
    V gap = {fmaxf(0, fmaxf(lo.x - lamp.x, lamp.x - hi.x)), fmaxf(0, fmaxf(lo.y - lamp.y, lamp.y - hi.y)), fmaxf(0, fmaxf(lo.z - lamp.z, lamp.z - hi.z))}; float least = fmaxf(len(gap), len(mid - lamp) - round); if (!(least > .1f) || !(fabsf(mid.x) + fabsf(mid.y) + fabsf(mid.z) + round < 1e6f)) return true; // the lamp is in it or touches it: a shadow in every direction
    float most = fmaxf(1, radius / least); for (int k = 0; k < v.n; k++) { bool all = true; for (int i = 0; i < 8 && all; i++) all = outside(v.p[k], c[i], margin) && outside(v.p[k], lamp + (c[i] - lamp) * most, margin); if (all) return false; } return true;
}
// Too far from the camera for a lamp's shadow? One that stands near the limit does not flicker: it stays as it was within 2 m to both sides. What it was is kept in a small table; two figures that share a place there only lose that.
struct Far {
    enum { N = 512 }; uintptr_t who[N] = {}; bool off[N] = {};
    bool ask(const View& v, const float box[16], uintptr_t id, float limit) { if (!v.ok) return false; float d = len(V{box[12], box[13], box[14]} - v.eye); int i = (int)((id >> 4 ^ id >> 13) % N); bool was = who[i] == id && off[i]; bool now = who[i] == id ? d > (was ? limit - 2 : limit + 2) : d > limit; who[i] = id; off[i] = now; return now; }
};
}
