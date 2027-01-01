// When following has to end. The game's own follow ends when you walk, when they are 25 m away and when they are gone; this is everything else. No Windows and no client in here, so it can be tested by itself.
#pragma once
#include <math.h>
namespace follow {
enum Why { GOES, GAME, INPUT, FIGHT, WINDOW, DEAD, THEIRS, FRONT, ZONE, STUCK, LONG, AWAY, BLIND };
static const char* const WORDS[] = {"", "", "", "a fight began", "a window opened", "you died", "they died", "the game was not in front", "you came to another place", "something is in the way", "the time is up", "they are too far away", "it is not known whether you fight"}; // empty: the player did it, and knows
struct Seen { // one moment
    unsigned now, steps, input;              // ms; how often the client has gone on following; presses by the player so far
    bool going, front, world, screen, pointer; // going: the client has somebody to follow. screen, pointer: ours, or the game's, is up
    int combat, fallen;                      // combat: -1 not known. fallen: 1 you, 2 they
    float x, y, z, dist;                      // you; metres to them, below 0 if not known
};
static const unsigned MOST = 10 * 60000; // whatever the setting says: nobody is walked about for longer without touching anything
static unsigned limit(int minutes) { return minutes < 1 ? 60000 : minutes > 10 ? MOST : (unsigned)minutes * 60000; }
[[maybe_unused]] static int known(int combat, int age) { return age < 30000 ? combat : -1; } // the UI says it anew every 20 s. If it is silent for longer it is being loaded again or has died, and nobody would notice a fight
static float wanted(float m) { return !(m > 3) ? 3.f : m > 4.5f ? 4.5f : m; } // within 5 m the client walks at the pace of the one ahead, so a larger distance would only be jerky
struct Rest { // standing near them. A little room between stopping and going on, so nobody trips along
    bool on = false; bool stands(float dist, float want) { if (dist < 0) return on = false; return on = on ? dist < want + .4f : dist <= want; }
};
struct Watch {
    Seen first = {}, last = {}; unsigned most = 0, stepAt = 0, freeAt = 0; bool screen = false, pointer = false; float x = 0, y = 0, z = 0;
    static float apart(float a, float b, float c, const Seen& s) { a -= s.x; b -= s.y; c -= s.z; return sqrtf(a * a + b * b + c * c); }
    void anchor(const Seen& s) { freeAt = s.now; x = s.x; y = s.y; z = s.z; }
    void begin(const Seen& s, int minutes) { first = last = s; most = limit(minutes); stepAt = s.now; screen = s.screen; pointer = s.pointer; anchor(s); }
    Why look(const Seen& s) {
        const Seen w = last; last = s; const unsigned age = s.now - first.now;
        if (s.input != first.input) return INPUT;
        if (!s.going) return w.dist > 23 ? AWAY : GAME;
        if (!s.front) return FRONT; if (!s.world) return ZONE; if (s.fallen == 1) return DEAD; if (s.fallen == 2) return THEIRS; if (s.combat > 0) return FIGHT; if (s.combat < 0) return BLIND;
        if (!s.screen) screen = false; if (!s.pointer) pointer = false; if (age > 800 && ((s.screen && !screen) || (s.pointer && !pointer))) return WINDOW; // what was up from the start does not count until it has been away: the one it was started from may still be closing, and the chat line opens and closes one as well
        if (s.steps != w.steps) { if (apart(w.x, w.y, w.z, s) > 8 + (s.now - stepAt) * .02f) return ZONE; stepAt = s.now; } else if (s.now - stepAt > 1500) return ZONE; // a jump no legs can make; or the client moves nobody any more, as while it loads
        if (s.dist >= 0 && s.dist <= 5.5f) anchor(s); else if (apart(x, y, z, s) > .5f) anchor(s); else if (s.now - freeAt > 3000) return STUCK;
        return age >= most ? LONG : GOES;
    }
};
}
