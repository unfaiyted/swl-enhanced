// addons/looks/falls.h: who may fall when. Frames of 10 ms, no client.
#include "../addons/looks/falls.h"
#include <stdio.h>
#include <string.h>
using namespace falls; static int bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); bad |= !ok; }
struct Play { // one enemy, one ability of yours. Times in ms; -1: never
    double die = 1000, news = 990, land = 1300, swing = 900, over = 2000, leave = 1e9, anim = -1, frame = 10, most = 600; bool aims = true, hurts = true, person = false, boss = false, scripted = false, arrivesDead = false, youFirst = true; Id him{0xC350, 77};
    double fell = -1; Fall f{}; bool said = false; Falls w;
    void go(double end = 3000) { w.most = most; double there = anim < 0 ? die : anim; bool waits = false; fell = -1; said = false;
        for (double t = arrivesDead ? die : 0; t < end; t += frame) {
            auto you = [&] { if (t >= leave) return; bool on = swing >= 0 && t >= swing && t < over, landed = t >= land; Blow b{him, 9, hurts}; Swing s{him, aims, landed}; bool holds = on && news >= 0 && t >= news && !landed && news < land; w.you(&b, holds, &s, on, t); };
            if (youFirst) you(); if (t >= there && fell < 0) waits = true; Fall d; bool now; bool h = w.look({him, t >= die, person, boss, scripted}, waits, t, &d, &now); if (now) { ck("told once", !said); said = true; f = d; } if (waits && !h) { fell = t; waits = false; } if (!youFirst) you(); } }
};
int main() {
    { Play p; p.go(); ck("your blow lands 300 ms after the death: the fall waits for it", p.fell == 1300 && p.f.why == LANDED && p.f.wait == 300 && p.f.known == 10 && p.w.held == 1 && p.w.longest == 300); }
    { Play p; p.youFirst = false; p.news = 1000; p.go(); ck("news in the same frame, you after them: still waits", p.fell >= 1300 && p.fell <= 1310 && p.f.why == LANDED); }
    { Play p; p.news = 1050; p.go(); ck("news of the blow 50 ms after the death, aimed at them: waits", p.fell == 1300 && p.f.why == LANDED); }
    { Play p; p.news = 1050; p.aims = false; p.go(); ck("the same, aimed at nobody: a frame, no more", p.fell == 1010 && p.f.why == NOT_YOURS); }
    { Play p; p.news = -1; p.go(); ck("no news at all: falls after 100 ms", p.fell == 1100 && p.f.why == NOT_YOURS); }
    { Play p; p.swing = -1; p.news = -1; p.go(); ck("you do nothing: falls at once", p.fell == 1000 && p.f.why == NOT_YOURS && !p.w.held); }
    { Play p; p.land = 2500; p.over = 2600; p.go(); ck("lands very late: the longest wait", p.fell == 1600 && p.f.why == CAP); p.w.most = 0; }
    { Play p; p.land = 2500; p.over = 1200; p.go(); ck("the ability is broken off: falls then", p.fell == 1200 && p.f.why == LANDED); }
    { Play p; p.land = 950; p.go(); ck("landed before the death: at once", p.fell == 1000 && p.f.why == HAD_LANDED); }
    { Play p; p.swing = 300; p.news = 400; p.go(); ck("your blow known 600 ms before: somebody else killed them, at once", p.fell == 1000 && p.f.why == EARLIER); }
    { Play p; p.hurts = false; p.go(); ck("a result that does no damage: at once", p.fell == 1000 && p.f.why == NO_HURT); }
    { Play p; p.person = true; p.go(); ck("a player: at once", p.fell == 1000 && p.f.why == PERSON); }
    { Play p; p.boss = true; p.go(); ck("a boss: at once", p.fell == 1000 && p.f.why == BOSS); }
    { Play p; p.scripted = true; p.go(); ck("a finishing move: at once", p.fell == 1000 && p.f.why == SCRIPTED); }
    { Play p; p.arrivesDead = true; p.go(); ck("dead when they come into view: at once, not counted", p.fell == 1000 && !p.said && !p.w.kills); }
    { Play p; p.leave = 1100; p.go(); ck("you are gone meanwhile: falls soon", p.fell > 1200 && p.fell <= 1310 && p.f.why == LOST); }
    { Play p; p.anim = 1500; p.go(); ck("the fall is told later than the blow lands: nothing to wait for", p.fell == 1500 && !p.f.held && !p.w.held); }
    { Play p; p.anim = 1100; p.go(); ck("the fall is told 100 ms after the death: waits all the same", p.fell == 1300 && p.f.held); }
    { Play p; p.frame = 100; p.land = 1350; p.go(); ck("10 frames a second", p.fell == 1400); }
    { Play p; p.go(); p.go(); ck("somebody who stood up again and is killed again", p.fell == 1300 && p.w.kills == 2); }
    { Falls w; w.you(0, 0, 0, 0, 0); Fall f; bool now; Blow b[40]; bool ok = true; for (int i = 0; i < 40; i++) { b[i] = {{0xC350, 1000u + i}, 5, true}; w.look({b[i].at, false, false, false, false}, false, 0, &f, &now); }
      double fell[40] = {}; for (double t = 10; t < 1000; t += 10) { bool landed = t >= 300; Swing s{{0, 0}, false, landed}; w.you(b, landed ? 0 : 40, &s, 1, t); for (int i = 0; i < 40; i++) if (!w.look({b[i].at, true, false, false, false}, !fell[i], t, &f, &now) && !fell[i]) fell[i] = t; } for (double t : fell) ok &= t == 300; ck("40 killed by one blow: all fall when it lands", ok && w.held == 40 && !w.waiting()); }
    { Falls w; bool now; unsigned r = 1; bool ok = true; for (double t = 0; t < 60000; t += 16) { Swing s[20]; Blow b[60]; int n = (r = r * 1664525u + 1013904223u) >> 26, m = n % 21; if (n > 60) n = 60; for (int i = 0; i < 60; i++) { r = r * 1664525u + 1013904223u; b[i] = {{0xC350, r >> 21}, r >> 5 & 7, (r & 64) != 0}; if (i < 20) s[i] = {b[i].at, (r & 32) != 0, (r & 128) != 0}; } w.you(b, n, s, m, t); for (int i = 0; i < 300; i++) { r = r * 1664525u + 1013904223u; Fall d; if (w.look({{0xC350, r >> 21}, (r >> 9 & 3) == 0, false, false, false}, true, t, &d, &now); now && d.why <= LOST && d.wait > 2000) ok = false; } } ck("a minute of noise, far too many of everything", ok); }
    puts(bad ? "FAIL looks" : "PASS looks"); return bad;
}
