// What Funcom's launcher does with a pointer, as far as the tests need it: buttons act on letting go, a question takes the answer the pointer was on one move ago.
#pragma once
#include "../../src/launch.h"
#include <vector>
#include <string>
struct Model { launch::Map map; // where its places are in the window. The pointer comes in window places, everything else here is the Flash's
    float wx = 0, wy = 0; /* the pointer, in the window */ bool opt = false, notes = true, lic = false, start = true, startOff = false, positive = true, licenceAsked = false, single = false; int list = -1, ask = -1, picked = 2, rows = 12, visible = 12, scroll = 0; bool dx9 = false, dead = false, mute = false; std::vector<std::string> did; float thumb = 90, downX = -1, downY = 0;
    launch::Values values() { using namespace launch; Values v; auto B = [&](int i, bool x) { v.kind[i] = 'b'; v.v[i] = x; }; auto N = [&](int i, double x) { v.kind[i] = 'n'; v.v[i] = x; }; if (dead) return v;
        for (int i = 0; i < CTLS; i++) { B(i * 2, i ? true : start); B(i * 2 + 1, ask >= 0 || (!i && startOff)); }
        for (int l = 0; l < 4; l++) { int k = V_LIST + l * L_N; B(k + L_OPEN, l == list); if (l == list) { N(k + L_X, ctls[lists[l]].x); N(k + L_Y, ctls[lists[l]].y + 20.25); N(k + L_W, 206); N(k + L_SEL, picked); N(k + L_ROWS, visible); N(k + L_ALL, rows); N(k + L_SCROLL, scroll); N(k + L_R0, 1); N(k + L_R1, 19.8); } }
        if (ask >= 0) { int k = V_ASK + ask * Q_N; N(k + Q_X, 221); B(k + Q_YES, positive); N(k + Q_BUTTONS, single ? 1 : 2); }
        B(V_OPT, opt); B(V_NOTES, notes); B(V_LIC, lic); if (!mute) { N(V_MX, map.backX(wx)); N(V_MY, map.backY(wy)); } N(V_THUMB, thumb); N(V_X, map.tx); N(V_Y, map.ty); N(V_SX, map.sx * 100); N(V_SY, map.sy * 100); B(V_DX9, dx9); return v; }
    static bool within(const launch::Box& b, float x, float y) { return x >= b.x0 && x <= b.x1 && y >= b.y0 && y <= b.y1; }
    void click(float x, float y) { using namespace launch;
        if (ask >= 0) { if (y >= 401 && y <= 446 && x >= 221 && x <= 571) { did.push_back(positive ? "YES" : "NO"); ask = -1; } return; }
        if (list >= 0) { Box h = ctls[lists[list]].at; if (within(h, x, y)) { list = -1; did.push_back("closed"); return; } float top = 80.9f + ctls[lists[list]].y + 21.25f; int r = (int)((y - top) / 18.8f); if (y > top && r < visible) { picked = scroll + r; did.push_back("row" + std::to_string(picked)); } list = -1; return; }
        if (within(adField, x, y)) { did.push_back("THE ADVERTISEMENT"); return; }
        Values v = values(); View w = look(v); for (int i = 0; i < CTLS; i++) if (w.on[i] && within(ctls[i].at, x, y)) { did.push_back(ctls[i].name);
            if (i == C_OPTIONS) { opt = !opt; notes = false; } else if (i == C_NOTES) { notes = !notes; opt = false; } else if (i == C_QUIT) { ask = 0; positive = true; } else if (i == C_RESET) { ask = 1; positive = true; } else if (i == C_START && licenceAsked) { lic = true; start = false; opt = notes = false; } else if (i == C_SLIDER) thumb = x - 532.5f; for (int l = 0; l < 4; l++) if (i == lists[l]) list = l; return; } }
    void move(float x, float y) { if (ask >= 0) positive = map.backX(wx) < 396; wx = x; wy = y; }
    void down(float x, float y) { x = map.backX(x); y = map.backY(y); downX = x; downY = y; }
    void up(float x, float y) { x = map.backX(x); y = map.backY(y); if (downX >= 0 && fabsf(downX - x) < 3 && fabsf(downY - y) < 3) click(x, y); else did.push_back("let go elsewhere"); downX = -1; }
    void wheel(int d) { did.push_back("wheel"); if (list >= 0) { scroll += d < 0 ? 1 : -1; if (scroll < 0) scroll = 0; if (scroll > rows - visible) scroll = rows - visible; } }
};
