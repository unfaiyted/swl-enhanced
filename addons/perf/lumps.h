// How many things may change to another step of detail in one frame. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
namespace lumps {
struct Share {
    enum { LEAST = 100, FULL = 1 << 20, REST = 30 }; // a frame usually has about 7. Every frame that puts something off makes the share half as large again, so a long queue (a loading screen, a teleport) does not last; after REST frames in a row without, it begins anew. Not at once: the client asks far things in turns, 5,000 a frame
    int share = LEAST, took = 0, left = 0, calm = 0;
    // step, had, shown: -1 is nothing, 0 full detail. had: what was asked for last. shown: what is in the picture
    static bool free(int step, int had, int shown) { return step < 0 || had < 0 || shown < 0; } // letting go, and all that is not in the picture yet or about to leave it: never held up, so nothing appears later than without us
    bool take(int step, int had, int shown, bool close = false) { // true: now. false: ask again. close: where nothing may wait (reach.h)
        if (!close && !free(step, had, shown) && took >= (step ? share - share / 4 : share)) { left++; return false; } // the last quarter is for full detail, which is what is near
        if (step >= 0) took++; return true; // what appears, or is near, counts, but is not stopped
    }
    void end() { if (left) { calm = 0; if (share < FULL) share += share / 2; } else if (++calm >= REST) { share = LEAST; calm = 0; } took = left = 0; }
};
}
