// The screens before the world: login, character list, character creation. No Windows calls, so it can be unit-tested natively.
// Two parts of the UI say where the game is: "front <n> <v>" with v 0 = the world, or on the way there, 1 = SwlPadLogin marks a choice and wants the buttons,
// 2 = SwlPadLogin is there but this needs the pointer, 3 = the world's UI is gone and nobody else has spoken. Until somebody speaks this counts as before the world.
#pragma once
#include <math.h>
#include "settings.h"

namespace pad {
inline int parseFront(const char* s) { // -1 if it is another line. The second form is said by a world UI that does not know "front"
    static const char pre[] = "] WARNING: Scaleform.SwlPad - controller link is up"; if (const char* v = uiCommand(s, "front")) return *v >= '0' && *v <= '3' && (!v[1] || v[1] == '\r') ? *v - '0' : -1;
    if (*s != '[' || !(s = strchr(s, ']')) || strncmp(s, "] [ID:", 6)) return -1; for (s += 6; *s >= '0' && *s <= '9'; s++) {}
    size_t n = sizeof pre - 1; return !strncmp(s, pre, n) && (!s[n] || s[n] == '\r') ? 0 : -1;
}
struct Front {
    int told = -1; bool marks = true; // marks: the d-pad was used last, so Cross is for the marked choice; otherwise for the pointer
    uint32_t block = 0, prev = 0, rep = 0, at = 0, aim = 0, goneAt = 0; bool aiming = false, gone = false, counting = false; int was = -2;
    void line(int v) { if (v < 0) return; if (v == 3) { if (told == 0) gone = true; counting = false; return; } gone = false; if (v == 1 && told != 1) marks = true; told = v; } // the login screens may speak before the world's UI has gone, so that counts only if nobody else is there
    void look(bool now, uint32_t tick) { // the UI may only be loading again, so a while without it. Reticle, now: the game keeps putting the pointer in the middle: that is the world, whatever the UI (or a missing one) says
        if (gone) { if (!counting) { counting = true; goneAt = tick; } else if (tick - goneAt > 3000) { gone = false; told = 3; } }
        if (!now) { aiming = false; return; } if (!aiming) { aiming = true; aim = tick; } else if (tick - aim > 1000 && (told == -1 || told == 3 || gone)) { told = 0; gone = false; }
    }
    bool on() const { return told != 0; }
    int link() const { return !on() ? 0 : told == 1 && marks ? 2 : 1; } // for the UI: 1 the pointer is in use, 2 the marks are
    // Hands presses to the UI and returns what is left for the pointer and the keys of [FrontEnd].
    uint32_t route(uint32_t down, float lx, float ly, float rx, float ry, uint32_t now, Menu& m) {
        if (was != told) { was = told; block |= down; rep = 0; } block &= down; down &= ~block; // a button held while the screen changes means nothing on the next one
        if (told != 1) { prev = down; return down; }
        if (marks && rx * rx + ry * ry > .16f) { marks = false; block |= down; prev = 0; rep = 0; return 0; }
        const uint32_t pad4 = 15, cross = 1u << 12, square = 1u << 14, ui = 1u << 13 | 1u << 15 | 1u << 4;
        uint32_t d = down; if (marks && lx * lx + ly * ly > .36f) { bool h = lx * lx > ly * ly; d |= 1u << (h ? (lx > 0 ? 3 : 2) : (ly > 0 ? 0 : 1)); }
        uint32_t hit = d & ~prev; prev = d;
        if (!marks) { if (hit & pad4) { marks = true; block |= down; prev = 0; rep = 0; return 0; } for (int i = 0; i < NBTN; i++) if (hit & ui & 1u << i) m.push(i); return down & (cross | square); } // the first press only brings the mark back
        for (int i = 0; i < NBTN; i++) if (hit & (pad4 | cross | square | ui) & 1u << i) { m.push(i); if (i < 4) { rep = 1u << i; at = now + 350; } }
        if (!(d & rep)) rep = 0; else if ((int32_t)(now - at) >= 0) { for (int i = 0; i < 4; i++) if (rep >> i & 1) m.push(i); at = now + 120; }
        return 0;
    }
};
}
