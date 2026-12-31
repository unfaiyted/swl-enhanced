// The rules of playing with the mouse as in The Secret World, without the game: which walking keys the client shall believe to be down, and what a short click with the right button is. See classic.h.
#pragma once
namespace classic {
enum { POINTER = 0, CAMERA = 1, CHARACTER = 2, AIM = 5 }; // the client's modes of the mouse
enum { FORWARD = 9, TURNLEFT = 0xB, TURNRIGHT = 0xC, STEPLEFT = 0xD, STEPRIGHT = 0xE }; // its numbers for its walking keys
template <class Ask> bool key(int cmd, int mode, bool both, bool turns, Ask ask) { // is this walking key down, as far as the client shall know?
    const bool look = mode == CHARACTER; if (cmd == FORWARD) return ask(cmd) || (both && look); if (!turns) return ask(cmd);
    if (cmd == STEPLEFT || cmd == STEPRIGHT) return look && (ask(cmd) || ask(cmd - 2)); if (cmd == TURNLEFT || cmd == TURNRIGHT) return !look && (ask(cmd) || ask(cmd + 2)); return ask(cmd);
}
struct Tap { // a short press of the right button that has turned nothing: a click
    enum { LONG_ = 400, MOVED = 3 }; bool down = false, spoilt = false, seen = false; unsigned at = 0; long from = 0;
    bool step(bool right, bool left, bool looks, long moves, unsigned t) { // looks: the client turns the view with it, so the press was on the world and not on a window. true: it was one, just now
        if (right && !down) { down = true; spoilt = seen = false; at = t; from = moves; } if (right) { spoilt |= left; seen |= looks; return false; } if (!down) return false; down = false; return seen && !spoilt && t - at < LONG_ && moves - from <= MOVED;
    }
};
}
