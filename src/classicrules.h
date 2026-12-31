// The rules of playing with the mouse as in The Secret World, without the game: which walking keys the client shall believe to be down, and what a short click with the right button is. See classic.h.
#pragma once
namespace classic {
enum { POINTER = 0, CAMERA = 1, CHARACTER = 2, AIM = 5 }; // the client's modes of the mouse
enum { FORWARD = 9, TURNLEFT = 0xB, TURNRIGHT = 0xC, STEPLEFT = 0xD, STEPRIGHT = 0xE }; // its numbers for its walking keys
template <class Ask> bool key(int cmd, int mode, bool both, bool turns, Ask ask) { // is this walking key down, as far as the client shall know?
    const bool look = mode == CHARACTER; if (cmd == FORWARD) return ask(cmd) || (both && look); if (!turns) return ask(cmd);
    if (cmd == STEPLEFT || cmd == STEPRIGHT) return look && (ask(cmd) || ask(cmd - 2)); if (cmd == TURNLEFT || cmd == TURNRIGHT) return !look && (ask(cmd) || ask(cmd + 2)); return ask(cmd);
}
inline bool stays(bool held, bool left, bool right) { return held && left && !right; } // the right button is let go: does the camera go on with the left one? held: the real button, the others: as the client's messages have it. Alt or a scene ends both
// A short press of the right button that has turned nothing: a click. From the messages of the mouse, whose times and places are right however long a frame of the client takes. It turns the view once a frame, so how often it did says nothing, only how far.
struct Tap {
    enum { LONG_ = 400 }; bool down = false, spoilt = false; unsigned at = 0; int x = 0, y = 0, near_ = 4; long from = 0;
    static int nearOf(int height) { return height > 1080 ? height / 270 : 4; } // how far a hand may shake: more points on a finer screen
    void press(int px, int py, unsigned t, bool other, long turned, int height) { /* other: the left button is down, or an ability waits for its place on the ground */ if (down && t == at) return; /* the same message once more */ down = true; spoilt = other; at = t; x = px; y = py; from = turned; near_ = nearOf(height); }
    void move(int px, int py) { if (down && (px - x > near_ || x - px > near_ || py - y > near_ || y - py > near_)) spoilt = true; }
    void left() { spoilt = true; }
    bool release(int px, int py, unsigned t, long turned) { if (!down) return false; move(px, py); down = false; return !spoilt && t - at < LONG_ && turned - from <= 2 * near_; } // turned: points of all turns together, as the client puts the pointer back after each
};
struct Lost { // the client has missed the end of a button (another window, a loading screen, a scene) and still turns, with its pointer hidden. By itself only aiming would end that, which is refused here
    enum { WAIT = 250 }; unsigned since = 0; bool step(bool held, int mode, unsigned t) { if (held || (mode != CAMERA && mode != CHARACTER)) { since = t; return false; } if (t - since < WAIT) return false; since = t; return true; }
};
}
