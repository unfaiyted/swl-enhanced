// "When you pick up a controller" (PickUp in [Settings], docs/styles.md): with mouse and keyboard, whether somebody has pressed a button of a controller. The UI hears of it as a number and asks; the press itself does nothing. No Windows calls, so it can be tested natively.
#pragma once
#include <stdint.h>
namespace pad {
struct PickUp {
    enum { NOTHING = 0, ASK = 1, ALWAYS = 2, SCAN = 3000, LOOK = 20 }; // SCAN: how often one is looked for, LOOK: how often its buttons are read, in ms
    bool there = false; uint32_t prev = 0; unsigned n = 0; // n: presses so far
    void gone() { there = false; }
    void rest() { prev = ~0u; } // another window is in front, or no world: what is held there means nothing here
    bool look(uint32_t down) { // true: a new press. What was held when the controller came, or while we were not looking, is none. Sticks are not asked: a worn one is never at rest
        if (!there) { there = true; prev = down; return false; } bool hit = (down & ~prev) != 0; prev = down; if (hit) n = (n + 1) % 99; return hit;
    }
    int told(bool used) const { return used || there ? (int)n + 1 : 0; } // r in state.xml: 0 no controller, otherwise one is there, and another number than before is a press. used: it plays, or chooses in a window of ours
};
}
