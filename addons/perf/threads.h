// The arithmetic behind t_texlod.h and t_partrate.h: no Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <math.h>
namespace threads {
// texlod: may this object keep the place its textures are sorted by? At most `move` metres on each axis and `grow` metres of radius from the place that was last handed on, so nothing adds up over time.
// The client itself adds 10 m of slack to every such distance. A fresh entry stands at -10000 and is always handed on, and so is anything that is not a number.
static bool rests(const float was[3], float wasRadius, const float now[3], float radius, float move = .5f, float grow = .25f) {
    return fabsf(now[0] - was[0]) <= move && fabsf(now[1] - was[1]) <= move && fabsf(now[2] - was[2]) <= move && fabsf(radius - wasRadius) <= grow;
}
// partrate: may this particle effect sit out this frame? The client adds up the time an effect has waited and hands all of it over next time, as it does for effects out of sight, so it runs at the right speed.
enum { CLOSE = 20, AWAY = 45 }; // metres from the camera to the box around the effect
static bool sitsOut(unsigned frame, unsigned id, float waited, float age, const float eye[3], const float low[3], const float high[3]) {
    float d = 0; for (int i = 0; i < 3; i++) { if (!(low[i] <= high[i])) return false; float a = low[i] > eye[i] ? low[i] - eye[i] : eye[i] > high[i] ? eye[i] - high[i] : 0; d += a * a; } // no box yet: not touched
    if (!(d > CLOSE * CLOSE) || !(age > .25f) || !(waited >= 0)) return false; // the first quarter second of an effect is always whole
    unsigned every = d > AWAY * AWAY ? 3 : 2; if (waited > (every == 3 ? .045f : .030f)) return false; // below about 33 frames a second nothing is left out, far away below 22
    return (frame + (id * 2654435761u >> 16)) % every != 0; // spread, so that not all of them work in the same frame
}
}
