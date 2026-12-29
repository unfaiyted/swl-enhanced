// Autorun as in Final Fantasy XIV: with L1 held, a push of the left stick keeps the character running that way after both are let go. Our own instead of the game's toggle, so that we always know whether it is on.
// It only stands in for the left stick, so camera, steering and ending are the same as when walking.
#pragma once
#include <math.h>
namespace autorun {
struct Run {
    bool on = false, rested = false, was = false; float dx = 0, dy = 1; // the way it goes, as the stick would point; rested: the stick has been in the middle since L1 went down
    enum What { NOTHING, STARTED, STOPPED };
    What stop() { bool v = on; on = false; return v ? STOPPED : NOTHING; }
    What toggle() { if (on) return stop(); dx = 0; dy = 1; on = true; return STARTED; }
    // may: L1 is held and used for nothing else. x and y are the stick, and come back as what to walk by. dz: its dead zone
    What step(bool may, float& x, float& y, float dz) {
        float l = sqrtf(x * x + y * y); bool out = l > dz; What r = NOTHING;
        if (!may) rested = false; else if (!out) rested = true; // somebody who walks already and then presses L1 wants L1
        if (may && rested && l > .6f) { bool back = on && (x * dx + y * dy) / l < -.5f; rested = false; if (back) return stop(); dx = x / l; dy = y / l; r = on ? NOTHING : STARTED; on = true; return r; }
        if (!on) return r;
        if (!out) { x = dx; y = dy; return r; } // nothing pushed: on it runs
        if (!may && l > .5f && (x * dx + y * dy) / l < -.5f) return stop(); // pulled the other way
        return r; // otherwise the stick steers for as long as it is pushed
    }
};
}
