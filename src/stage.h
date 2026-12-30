// The developer's stage, docs/stage.md: an addon opens our own screens and moves the marks in them, to take pictures. No Windows calls, so it is tested natively; stagehand.h is the rest.
// What is not listed here cannot be done: no button that chooses, confirms or sends, no key or click for the game, no walking. SwlPadStage.as looks again, at what the screen really shows.
#pragma once
#include <stdarg.h>
#include "settings.h"
namespace stage {
enum { MARK = 50, // added to the buttons we press, so that the UI knows them from the player's
       DPAD = 0xF, UPDOWN = 0x3, TABS = 1 << pad::LB | 1 << pad::RB, L2 = 1 << pad::LT, R2 = 1 << pad::RT, CIRCLE = 13 };
struct Screen { int n; const char* name; uint32_t may; };
static const Screen SCREENS[] = { // the list of what may be opened, and the buttons for each. Circle closes, in all of them
    {1, "settings", UPDOWN | TABS | L2 | R2}, {35, "controller", UPDOWN | TABS | L2 | R2}, {34, "hotbar", DPAD | TABS | L2 | R2}, // left and right would change a setting; on the drawing of the hotbar they do not, the UI knows when
    {2, "bags", DPAD | TABS},               // L2 buys slots, R2 changes the order
    {3, "menu", DPAD | TABS}, {4, "quests", DPAD | TABS}, {5, "questlist", UPDOWN}, {6, "teleport", DPAD | TABS}, {7, "gear", DPAD | TABS}, {8, "abilities", DPAD | TABS},
    {11, "minimap", UPDOWN},                // left and right change its settings
    {13, "hud", TABS | L2 | R2},            // the D-pad moves the parts of the HUD
    {14, "keyboard", DPAD | TABS},          // R2 sends the line
    {15, "chat", DPAD | TABS}, {18, "map", DPAD | TABS | L2 | R2}, {19, "agents", DPAD | TABS | L2 | R2},
    {20, "lore", DPAD | TABS | L2},         // R2 marks what is new as read
    {22, "mounts", DPAD | TABS},            // L2 and R2 change settings
    {23, "daily", DPAD | TABS}, {25, "cabal", DPAD | TABS | L2}, {26, "crafting", DPAD | TABS}, {27, "groupfinder", DPAD | TABS}, {29, "wardrobe", DPAD | TABS}};
inline const Screen* screen(int n) { for (auto& s : SCREENS) if (s.n == n) return &s; return 0; }
inline const Screen* screen(const char* name) { for (auto& s : SCREENS) if (pad::ieq(s.name, name)) return &s; return 0; }
inline int button(const char* s) { static const struct { const char* name; int b; } B[] = {{"up", 0}, {"down", 1}, {"left", 2}, {"right", 3}, {"l1", pad::LB}, {"r1", pad::RB}, {"l2", pad::LT}, {"r2", pad::RT}, {"circle", CIRCLE}}; for (auto& b : B) if (pad::ieq(b.name, s)) return b.b; return -1; }

enum { NOTHING, START, STOP, OPEN, CLOSE, PRESS, HOLD };
struct Cmd { int what = NOTHING, a = 0, b = 0; };
inline bool parse(const char* s, Cmd* c, char* why, int cap) { // "open bags", "press right", "hold l2 1500", "close", "start", "start names", "stop"
    char w[3][16] = {}; char more = 0; int n = sscanf(s, "%15s %15s %15s %c", w[0], w[1], w[2], &more); *c = Cmd(); auto no = [&](const char* t) { snprintf(why, cap, "%s", t); return false; }; if (n < 1 || n > 3) return no("not a command");
    if (pad::ieq(w[0], "start") && n <= 2) { if (n == 2 && !pad::ieq(w[1], "names") && !pad::ieq(w[1], "clean")) return no("start, start clean or start names"); c->what = START; c->a = n == 2 && pad::ieq(w[1], "names") ? 1 : 2; return true; }
    if (pad::ieq(w[0], "stop") && n == 1) { c->what = STOP; return true; } if (pad::ieq(w[0], "close") && n == 1) { c->what = CLOSE; return true; }
    if (pad::ieq(w[0], "open") && n == 2) { auto t = screen(w[1]); if (!t) return no("no such screen, or not one the stage may open"); c->what = OPEN; c->a = t->n; return true; }
    if (pad::ieq(w[0], "press") && n == 2) { int b = button(w[1]); if (b < 0) return no("not a button of the stage: up down left right l1 r1 l2 r2 circle"); c->what = PRESS; c->a = b; return true; }
    if (pad::ieq(w[0], "hold") && n >= 2) { int b = button(w[1]), ms = n == 3 ? atoi(w[2]) : 1500; if (b != pad::LT && b != pad::RT) return no("only l2 or r2 can be held"); if (ms < 100 || ms > 10000) return no("100 to 10000 milliseconds"); c->what = HOLD; c->a = b; c->b = ms; return true; }
    return no("not a command");
}
// "stage <n> no <screen> <why>": the UI refuses to show it. "stage <n> stop <why>": it ends the session. "stage <n> <screen> <deep> <names hidden> <last press> <let through>": how things are.
struct Told { int kind = 0; int screen = 0, deep = 0, tidy = 0, good = 0; unsigned press = 0; char why[32] = ""; };
inline bool parseTold(const char* s, Told* t) {
    if (!(s = pad::uiCommand(s, "stage"))) return false; *t = Told(); char e = 0; auto word = [&](const char* w) { int n = 0; for (; *w && *w != '\r' && n < 31; w++) { int l = pad::lower(*w); if ((l >= 'a' && l <= 'z') || (l >= '0' && l <= '9') || l == ' ') t->why[n++] = *w; } t->why[n] = 0; };
    if (!strncmp(s, "stop ", 5)) { t->kind = 1; word(s + 5); return true; } if (!strncmp(s, "no ", 3)) { t->kind = 2; char* q; t->screen = (int)strtol(s + 3, &q, 10); word(*q ? q + 1 : q); return true; }
    int n = sscanf(s, "%d %1d %1d %u %1d%c", &t->screen, &t->deep, &t->tidy, &t->press, &t->good, &e); if (*s < '0' || *s > '9' || !(n == 5 || (n == 6 && e == '\r'))) return false; t->kind = 3; return true;
}
struct Now { uint32_t tick; bool front, world, idle; const char* touched; }; // idle: nothing is held and nobody types. touched: what the player has just used, or null
struct Stage { // all of it on the controller thread
    enum { PAUSE = 1000, PATIENCE = 5000, DEAF = 3000, BORED = 120000 };
    int live = 0; char why[64] = "not started"; Told ui; uint32_t heard = 0, ended = 0, busyAt = 0; uint32_t sideTo = 0; int side = 0, opened = 0; // live: 1 on, 2 on and clean. opened: the screen that we have opened and nobody else has taken over
    Cmd cmd; uint32_t cmdAt = 0; unsigned no = 0; bool begun = false; char said[128] = "";
    void end(const char* reason, pad::Menu& m, uint32_t tick) { // a screen that the game or the player has opened in the meantime is left alone
        if (!live) return; if (opened && m.open == opened) m.hide(", the stage has ended"); else m.prev = ~0u; live = side = opened = 0; ended = tick; snprintf(why, sizeof why, "%s", reason);
    }
    bool ready(uint32_t tick) const { return live && ui.kind && ui.screen >= 0 && (int32_t)(tick - heard) < DEAF && (live == 1 || ui.tidy); } // for a picture
    void take(const Cmd& c, uint32_t tick) { cmd = c; cmdAt = busyAt = tick; begun = false; said[0] = 0; }
    // A line of the UI's log. True: it is dealt with, nobody else may look at it. While we are at work the UI can ask for nothing: no key, no chat line, no click, no way out of the game
    bool line(const char* s, pad::Menu& m, uint32_t tick) {
        if (!live) return false; Told t; pad::Bind b; char o[8]; int x, y; unsigned at, v;
        if (parseTold(s, &t)) { if (t.kind == 1) { char w[64]; snprintf(w, sizeof w, "%s", t.why); end(w, m, tick); } else if (t.kind == 2) { if (cmd.what == OPEN && begun && t.screen == cmd.a) { snprintf(said, sizeof said, "the UI refuses: %s", t.why); if (m.open == opened) m.hide(); opened = 0; } } else { ui = t; heard = tick; } return true; }
        if (pad::parsePress(s, &b)) { if (m.open) m.hide(); opened = 0; return true; }
        if (pad::parseQuit(s) || pad::parseEnter(s) || pad::parseType(s, o, sizeof o) || pad::parseLook(s, &x, &y)) return true;
        if (int to = pad::parseScreen(s); to && to != opened) end("another screen opened", m, tick);
        if (pad::parseSteps(s, "now", &at, &v) && at == m.opening() && at && (int)v != opened) { opened = 0; end("another screen opened", m, tick); }
        if (pad::parseFront(s) > 0) end("not in the world", m, tick);
        return false;
    }
    int fail(const char* f, ...) { va_list a; va_start(a, f); vsnprintf(said, sizeof said, f, a); va_end(a); return -1; }
    int step(const Now& n, pad::Menu& m) { // every time round: first whether we may go on, then the command. 0 still at it, 1 done, -1 no
        if (live) { if (!n.front) end("the game is not in front", m, n.tick); else if (n.touched) end(n.touched, m, n.tick); else if (!n.world) end("not in the world", m, n.tick); else if ((int32_t)(n.tick - heard) > DEAF && cmd.what != START) end("no word from the UI", m, n.tick); else if (n.tick - busyAt > BORED) end("nothing to do", m, n.tick); }
        if (side && (m.open || (int32_t)(n.tick - sideTo) >= 0)) side = 0; if (live) m.sticks(0, 0, 0, 0, false, n.tick); if (cmd.what == NOTHING) return 0; int r = work(n, m); if (r) { cmd.what = NOTHING; busyAt = n.tick; } return r;
    }
    int work(const Now& n, pad::Menu& m) {
        uint32_t t = n.tick - cmdAt;
        if (cmd.what == STOP) { end("stopped", m, n.tick); return 1; }
        if (cmd.what == START) {
            if (live && !begun) { if (live == cmd.a) return 1; return fail("already on, stop it first"); }
            if (!begun) { if (!n.front) return fail("the game is not in front"); if (!n.world) return fail("not in the world"); if (ended && (int32_t)(n.tick - ended) < PAUSE) return 0; /* the UI has to notice that it was off */ if (n.touched || !n.idle || m.open) return t < PAUSE ? 0 : fail("the player is busy: a button, a key or one of our screens");
                begun = true; ui = Told(); heard = n.tick; live = cmd.a; side = opened = 0; why[0] = 0; return 0; }
            if (!live) return fail("ended at once: %s", why); if (ready(n.tick)) return 1; if (t < PATIENCE) return 0; bool deaf = !ui.kind; end("could not start", m, n.tick); return fail(deaf ? "no answer from the UI: is it the one that belongs to this version, and are you in the world?" : "clean is not possible: the game's own chat window cannot be hidden. Switch on our chat, or start names");
        }
        if (!live) return fail("the stage is off: %s", why); const Screen* s = screen(m.open);
        if (cmd.what == HOLD) { if (m.open) return fail("close the screen first"); side = cmd.a == pad::LT ? 1 : 2; sideTo = n.tick + cmd.b; return 1; }
        if (cmd.what == OPEN) { if (said[0]) return -1; if (!begun) { begun = true; m.show(0, cmd.a); opened = cmd.a; ui.screen = -1; return 0; } if (!opened) return fail("it closed again"); return ui.screen == cmd.a ? 1 : t < PATIENCE ? 0 : fail("the UI does not show it"); }
        if (cmd.what == CLOSE || (cmd.what == PRESS && cmd.a == CIRCLE)) { if (!begun) { if (!m.open) return cmd.what == CLOSE ? 1 : fail("no screen is open"); if (!opened) return fail("not a screen of the stage"); if (cmd.what == PRESS && (ui.deep || m.deep)) return fail("circle would answer or go back here"); begun = true; m.hide(); opened = 0; return 0; } return ui.screen == 0 ? 1 : t < PATIENCE ? 0 : fail("the UI does not close it"); }
        if (!begun) { if (!s || m.open != opened) return fail("no screen of the stage is open"); if (!(s->may >> cmd.a & 1)) return fail("not allowed in %s", s->name); if (ui.screen != m.open || ui.deep) return fail("not allowed now"); begun = true; m.push(cmd.a + MARK); return 0; }
        return ui.press == m.count ? ui.good ? 1 : fail("the UI refuses: not allowed on this page") : t < PATIENCE ? 0 : fail("the UI did not take it");
    }
};
}
