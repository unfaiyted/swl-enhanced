// The screens before the world: login, character list, character creation. No Windows calls, so it can be unit-tested natively.
// Two parts of the UI say where the game is: "front <n> <v>" with v 0 = the world, or on the way there, 1 = SwlPadLogin marks a choice and wants the buttons,
// 2 = SwlPadLogin is there but this needs the pointer, 4 = it is there and does not see any screen it knows, 5 = like 1, in character creation: the right stick turns the character (the UI reads it from z), L1 / R1 / L2 / R2 go to the UI too, and R3 takes the pointer, 3 = the world's UI is gone and nobody else has spoken. Until somebody speaks this counts as before the world.
#pragma once
#include <math.h>
#include <stdlib.h>
#include "settings.h"
#include "due.h"

namespace pad {
inline int parseFront(const char* s) { // -1 if it is another line. The second form is said by a world UI that does not know "front"
    static const char pre[] = "] WARNING: Scaleform.SwlPad - controller link is up"; if (const char* v = uiCommand(s, "front")) return *v >= '0' && *v <= '5' && (!v[1] || v[1] == '\r') ? *v - '0' : -1;
    if (*s != '[' || !(s = strchr(s, ']')) || strncmp(s, "] [ID:", 6)) return -1; for (s += 6; *s >= '0' && *s <= '9'; s++) {}
    size_t n = sizeof pre - 1; return !strncmp(s, pre, n) && (!s[n] || s[n] == '\r') ? 0 : -1;
}
struct Front {
    int told = -1; bool marks = true; // marks: the d-pad was used last, so Cross is for the marked choice; otherwise for the pointer
    uint32_t block = 0, prev = 0, rep = 0, at = 0, aim = 0, goneAt = 0; bool aiming = false, gone = false, counting = false; int was = -2;
    void line(int v) { if (v < 0) return; if (v == 3) { if (told == 0) gone = true; counting = false; return; } gone = lent = false; if ((v == 1 || v == 5) && told != v) marks = true; told = v; } // the login screens may speak before the world's UI has gone, so that counts only if nobody else is there
    void look(bool now, uint32_t tick) { // the UI may only be loading again, so a while without it. Reticle, now: the game keeps putting the pointer in the middle: that is the world, whatever the UI (or a missing one) says
        if (gone) { if (!counting) { counting = true; goneAt = tick; } else if (tick - goneAt > 3000) { gone = false; told = 3; } }
        if (!now) { aiming = false; return; } if (!aiming) { aiming = true; aim = tick; } else if (tick - aim > 1000 && (told == -1 || told == 3 || gone)) { told = 0; gone = false; }
    }
    // The clip on the character list says 0 when it goes, and it goes with the list: up to state 7 that is not the world yet, or the login screen again.
    bool lent = false; void state(int s) { if (s >= 1 && s <= 7) { if (told == 0 && !gone) { told = 4; lent = true; } } else if (s > 7 && lent) { lent = false; if (told == 4) told = 0; } }
    bool on() const { return told != 0; }
    bool asks() const { return told == 1 || told == 5; } // our clip marks a choice
    char cam[10] = "101010100"; uint32_t camAt = 0; // the right stick in creation, as Menu::z
    int link() const { return !on() ? 0 : asks() && marks ? 2 : 1; } // for the UI: 1 the pointer is in use, 2 the marks are
    // Hands presses to the UI and returns what is left for the pointer and the keys of [FrontEnd].
    uint32_t route(uint32_t down, float lx, float ly, float rx, float ry, uint32_t now, Menu& m) {
        if (was != told) { was = told; block |= down; rep = 0; } block &= down; down &= ~block; // a button held while the screen changes means nothing on the next one
        if (!asks()) { prev = down; return down; }
        const bool make = told == 5; const uint32_t pad4 = 15, cross = 1u << 12, square = 1u << 14, zoom = make ? 1u << LT | 1u << RT : 0, sides = make ? 1u << LB | 1u << RB : 0, ui = 1u << 13 | 1u << 15 | 1u << 4;
        if (marks && (make ? down & ~prev & 1u << R3 : rx * rx + ry * ry > .16f)) { marks = false; block |= down; prev = 0; rep = 0; return 0; }
        if (make && marks) { if (now - camAt >= 30) { camAt = now; auto q = [&](float a) { int v = rx * rx + ry * ry < .04f ? 10 : (int)(a * 10 + 10.5f); return v < 0 ? 0 : v > 20 ? 20 : v; }; snprintf(cam, sizeof cam, "1010%02d%02d0", q(rx), q(ry)); } memcpy(m.z, cam, sizeof cam); }
        uint32_t d = down; if (marks && lx * lx + ly * ly > .36f) { bool h = lx * lx > ly * ly; d |= 1u << (h ? (lx > 0 ? 3 : 2) : (ly > 0 ? 0 : 1)); }
        uint32_t hit = d & ~prev; prev = d;
        if (!marks) { if (hit & (pad4 | (make ? 1u << R3 : 0))) { marks = true; block |= down; prev = 0; rep = 0; return 0; } for (int i = 0; i < NBTN; i++) if (hit & ui & 1u << i) m.push(i); return down & (cross | square | zoom | (make ? 1u << RB : 0)); } // the first press only brings the mark back
        const uint32_t again = pad4 | zoom; for (int i = 0; i < NBTN; i++) if (hit & (again | cross | square | sides | ui) & 1u << i) { m.push(i); if (again >> i & 1) { rep = 1u << i; at = now + 350; } }
        if (!(d & rep)) rep = 0; else if (due::reached(now, at)) { for (int i = 0; i < NBTN; i++) if (rep >> i & 1) m.push(i); at = now + 120; }
        return 0;
    }
};

// Way 2: without our clip the d-pad puts the pointer on the game's own buttons, and Cross clicks there as it does anyway. Nothing is pressed by itself and no key is sent.
// Where the buttons are follows from the size of the picture, as in the game's layout code. Not offered: deleting, renaming and buying a slot; those stay with the stick.
struct Spot { int x, y; };
struct Hops {
    enum { MOST = 12 }; Spot at[MOST]; int n = 0, rows = 0, first = 0, cur = 0, kind = 0; // the rows of the list come first, then the bar from left to right. kind: 0 none, 1 login, 2 characters, 3 waiting
    bool pending = false, seen = false; uint32_t since = 0, prev = 0, block = 0, rep = 0, next = 0;
    static int kindOf(int state) { return state == 1 ? 1 : state == 6 ? 2 : state >= 2 && state <= 7 ? 3 : 0; } // the client's login state, see early.h. Later states belong to the world
    void lay(int state, bool steam, int w, int h) {
        n = rows = first = 0; int k = w >= 640 && h >= 480 ? kindOf(state) : 0; auto put = [&](float x, float y) { at[n++] = {(int)lroundf(x), (int)lroundf(y)}; };
        if (k == 1 && steam) { float s = h / 1080.f, y = h - 5 - 21 * s; put(10 + 88 * s, y); put(20 + 264 * s, y); put(30 + 440 * s, y); put(w / 2.f, h - 5 - 27 * s); put(w - 10 - 88 * s, y); first = 3; } // quit, settings, credits, play, link account
        else if (k == 1) { for (float x : {72.5f, 207.5f, 342.5f, 477.5f, w - 87.5f}) put(x, h - 26.f); first = 4; } // quit, settings, account, credits, login
        else if (k == 2) { rows = 4; for (int i = 0; i < 4; i++) put(w / 2.f - 313.5f, h / 2.f - 199 + i * 99.55f); for (float x : {72.5f, 207.5f, 342.5f, w - 87.5f}) put(x, h - 26.f); first = 7; } // four characters fit; quit, settings, account, next
        else if (k == 3) put(w / 2.f, h / 2.f + 40); // Cancel, which moves a little when the bar below the text appears
        kind = k; if (cur >= n) cur = first;
    }
    int go(int b) const { // d-pad: 0 up, 1 down, 2 left, 3 right
        if (cur < rows) return b == 0 ? (cur > 0 ? cur - 1 : cur) : b == 1 ? (cur < rows - 1 ? cur + 1 : first) : b == 3 ? first : cur;
        return b == 2 ? (cur > rows ? cur - 1 : cur) : b == 3 ? (cur < n - 1 ? cur + 1 : cur) : b == 0 && rows ? rows - 1 : cur;
    }
    void off() { kind = 0; n = 0; pending = false; prev = 0; rep = 0; }
    // x, y: the pointer, in the same measure. Returns the spot to put it on, or -1; takes the d-pad (and the press that only brought the pointer) out of `down`.
    int step(uint32_t& down, bool stick, int state, bool steam, int w, int h, int x, int y, uint32_t now) {
        int was = kind; lay(state, steam, w, h); if (kind != was) { cur = first; pending = kind == 1 || kind == 2; since = now; block |= down; } // on a new screen the pointer goes to its main button
        block &= down; down &= ~block; if (stick) { pending = false; seen = true; } uint32_t d = down & 15, hit = down & ~prev; prev = down; if (!n) return -1; down &= ~15u;
        if (pending && (hit || (seen && now - since > 700))) { bool mine = hit & (15 | 1u << 12); pending = false; seen = true; if (mine) { block |= hit; down &= ~hit; } rep = 0; return cur; }
        if (hit) seen = true; int b = -1; for (int i = 0; i < 4; i++) if (hit & d & 1u << i) { b = i; rep = 1u << i; next = now + 350; }
        if (b < 0) { if (!(d & rep)) { rep = 0; return -1; } if (!due::reached(now, next)) return -1; for (int i = 0; i < 4; i++) if (rep >> i & 1) b = i; next = now + 160; }
        if (abs(x - at[cur].x) > 24 || abs(y - at[cur].y) > 12) return cur; // away from the marks: back to the last one first
        int to = go(b); if (to == cur) return -1; cur = to; return to;
    }
};
}
