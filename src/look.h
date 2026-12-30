// The right stick turns the camera: how fast, how that is shared out among the frames of the game, and how even it comes out. No Windows calls, so it is tested natively. See docs/movement.md, "Even turning".
#pragma once
#include <math.h>
#include <stdio.h>
#include <string.h>
#include "mapper.h"
namespace look {
const double MOST = .05; // seconds: a frame longer than this turns no further, and a stick not read for this long stands for nothing. So a hitch does not whip the camera round
// Steps of the mouse a second. r: how far the stick is out, beyond the dead zone
inline void rate(const pad::Config& c, float rx, float ry, float r, float& vx, float& vy) {
    float n = (r - c.lookDz) / (1 - c.lookDz); if (n > 1) n = 1; float k = powf(n, c.curve) / r;
    pad::straighten(rx, ry, c.straight); vx = (c.invertX ? -rx : rx) * k * c.lookX; vy = (c.invertY ? ry : -ry) * k * c.lookY;
}
// The thread of the controller says how fast it turns, about every 4 ms; each frame of the game takes what belongs to the time since the one before, to the moment it asks. Times in seconds.
struct Even {
    float vx = 0, vy = 0; double at = 0, fed = 0, last = 0, x = 0, y = 0, fx = 0, fy = 0; // at: x and y hold everything until then; fx, fy: parts of a step, for the next frame
    void flow(double t) { double e = t < fed + MOST ? t : fed + MOST; if (e > at) { x += vx * (e - at); y += vy * (e - at); } if (t > at) at = t; }
    void feed(float to, float up, double t) { flow(t); vx = to; vy = up; fed = t; }
    bool still() const { return !vx && !vy; }
    void begin(double t) { flow(t); x = y = fx = fy = 0; last = t; } // the client has turned without us until now
    void clear() { vx = vy = 0; x = y = fx = fy = 0; }
    bool take(double t, int& ix, int& iy) {
        flow(t); double gap = t - last, k = gap > MOST ? MOST / gap : 1; last = t; fx += x * k; fy += y * k; x = y = 0;
        ix = (int)fx; iy = (int)fy; fx -= ix; fy -= iy; if (still()) fx = fy = 0; return ix || iy;
    }
};
// While the stick is held still every frame should turn by its own length. How far is it from that? Counted the same way with and without Even.
struct Count {
    enum { ENOUGH = 600 }; float vx = 0, vy = 0; double since = 0, last = 0; int moves = 0, x = 0, y = 0, n = 0, kinds[4] = {}, off[202] = {}; double square = 0, went = 0, due = 0;
    void held(float to, float up, double t) { float d = hypotf(to - vx, up - vy), v = hypotf(vx, vy); if (d > .05f * v || (!v && d)) { vx = to; vy = up; since = t; } }
    void moved(int ix, int iy) { moves++; x += ix; y += iy; }
    bool frame(double t) { // true: enough for a report
        double v = hypot(vx, vy), d = t - last; if (last && v && since < last - .01 && d > 0 && d < MOST) {
            double along = (x * vx + y * vy) / v, even = v * d, e = fabs(along - even) / even * 100; n++; kinds[moves > 3 ? 3 : moves]++; off[e < 200 ? (int)e : 201]++; square += e * e; went += along; due += even; }
        last = t; moves = x = y = 0; return n >= ENOUGH;
    }
    void say(char* o, size_t size, bool even) { // and begins anew
        int left = n / 100, w = 201; while (w > 0 && (left -= off[w]) >= 0) w--;
        snprintf(o, size, "look: %d frames with the stick held still%s: the turn is off its even share by %.0f%% as a rule, by over %d%% in 1 of 100; %.1f%% of what the stick asks for; movements in a frame: none %d, one %d, two %d, more %d", n, even ? ", even turning" : "", n ? sqrt(square / n) : 0, w, due ? went * 100 / due : 0, kinds[0], kinds[1], kinds[2], kinds[3]);
        n = 0; memset(kinds, 0, sizeof kinds); memset(off, 0, sizeof off); square = went = due = 0;
    }
};
}
