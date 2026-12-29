// A new version of our UI was installed while the game runs: reloads it by itself, at a moment when that disturbs nothing.
// Which version is running is kept in the environment of the game's process: it outlives a swap of the core and ends with the game.
#pragma once
#include <stdint.h>
namespace fresh {
enum What { NOTHING, WAITS, PRESS, FAILED };
struct Reload {
    enum { SETTLE = 2000, CALM = 1000, ANSWER = 20000 }; // ms: the files are all there, the player does nothing, the UI should have spoken
    uint64_t running = 0, file = 0, asked = 0; uint32_t fileAt = 0, calmAt = 0, askedAt = 0; bool calm = false, told = false, waiting = false;
    void look(uint64_t f, uint32_t t) { if (f != file) { file = f; fileAt = t; told = false; } } // the file as it is now, 0: none
    void loaded() { running = file; waiting = told = false; }                                   // the UI has started and is what lies there
    bool news() const { return file && running && file != running; }
    What step(bool on, bool quiet, uint32_t t) { // PRESS once for each version; if the UI does not come back it is said once and left at that
        if (!quiet) calm = false; else if (!calm) { calm = true; calmAt = t; }
        if (waiting) { if (t - askedAt < ANSWER) return NOTHING; waiting = false; return FAILED; }
        if (!on || !news() || asked == file || t - fileAt < SETTLE) return NOTHING;
        if (calm && t - calmAt >= CALM) { asked = file; askedAt = t; waiting = true; return PRESS; }
        if (!told && t - fileAt > SETTLE + 2 * CALM) { told = true; return WAITS; } return NOTHING;
    }
};
}
