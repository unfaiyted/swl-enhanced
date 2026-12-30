// The tilt of the camera belongs to the player: what it was when they last turned it, and who else has moved it since. No Windows calls, so it is tested natively. Radians, more is looking further down, times in seconds. See docs/movement.md, "Only you tilt the camera".
#pragma once
#include <math.h>
#include <stdio.h>
namespace tilt {
enum Who { LEVEL, WATER, OTHER, WHO };
const float LEAST = .0009f; // a twentieth of a degree: less is not worth a line
inline double deg(double a) { return a * 57.29577951308232; }
struct Keep {
    bool known = false; float kept = 0;
    float look(float now, float& moved) { // the tilt it should have. moved: how far somebody else had turned it
        moved = 0; if (!known) { if (fabsf(now) < 4) { known = true; kept = now; } return now; } if (now != kept) moved = now - kept; return kept;
    }
    void turned(float now) { if (fabsf(now) < 4) { known = true; kept = now; } } // by the player
};
// Somebody who moves it does so for many frames in a row: one line for all of them.
struct Tally {
    int n = 0; float sum = 0, most = 0; double first = 0, last = 0;
    void add(float moved, double t) { if (!(fabsf(moved) >= LEAST)) return; if (!n++) { first = t; sum = most = 0; } last = t; sum += moved; if (fabsf(moved) > fabsf(most)) most = moved; }
    bool due(double t) const { return n && (t - last > .5 || t - first > 3); }
};
// A stick that hardly leaves its dead zone, worn or under a resting thumb, also tilts the view, slowly, as if the game did it.
struct Rest {
    enum { BARELY = 12 }; int n = 0; float sum = 0, most = 0; double first = 0, last = 0; // BARELY: so many hundredths beyond the dead zone
    void add(float turned, float out, double t) { if (!turned) return; if (!n++) { first = t; sum = most = 0; } last = t; sum += turned; if (out > most) most = out; }
    bool due(double t) const { return n && (t - last > .3 || t - first > 5); }
    bool tells(float dead) const { return most < dead + BARELY / 100.f && fabs(deg(sum)) >= .5; }
};
struct Lines { // of each kind at most two in a minute, and 30 in all
    double at[2] = {-1e9, -1e9}; int all = 0; bool may(double t) { double& a = at[all % 2]; if (all >= 30 || t - a < 60) return false; a = t; all++; return true; }
};
}
