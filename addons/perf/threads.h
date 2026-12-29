// The arithmetic behind t_texlod.h: no Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <math.h>
namespace threads {
// texlod: may this object keep the place its textures are sorted by? At most `move` metres on each axis and `grow` metres of radius from the place that was last handed on, so nothing adds up over time.
// The client itself adds 10 m of slack to every such distance. A fresh entry stands at -10000 and is always handed on, and so is anything that is not a number.
static bool rests(const float was[3], float wasRadius, const float now[3], float radius, float move = .5f, float grow = .25f) {
    return fabsf(now[0] - was[0]) <= move && fabsf(now[1] - was[1]) <= move && fabsf(now[2] - was[2]) <= move && fabsf(radius - wasRadius) <= grow;
}
}
