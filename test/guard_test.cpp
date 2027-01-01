// The guard of the launcher, played through start by start. See src/guard.h
#include "../src/guard.h"
#include <initializer_list>
#include <stdio.h>
using namespace guard; static int bad, n; static void ck(const char* what, bool ok) { n++; if (!ok) { bad++; printf("FAIL %s\n", what); } }
struct Play { Before b = {}; bool load = true; // one launcher start after another with the same DLL
    bool start() { const Now w = next(b); load = w.load; b = {true, true, false, false, w.load ? (uint32_t)TRIED : (uint32_t)LEFT, w.bad, 0}; return load; } void closes() { b.closed = true; } void good() { b.part = GOOD; } void let() { b.part = BAD; b.closed = true; } };
int main() {
    { Play p; for (int i = 0; i < 20; i++) { ck("start pressed after a second, 20 times", p.start()); p.closes(); } ck("nothing counted", p.b.bad == 0); }
    { Play p; for (int i = 0; i < 5; i++) { ck("good, then killed", p.start()); p.good(); } }
    { Play p; ck("the first", p.start()); ck("after a crash: left out", !p.start() && p.b.bad == 1); p.closes(); ck("then tried again", p.start() && p.b.bad == 1); ck("a second crash: left out", !p.start() && p.b.bad == 2); for (int i = 0; i < 9; i++) { if (i & 1) p.closes(); ck("and stays out, however those end", !p.start() && p.b.bad == 2); } Before o = p.b; o.same = false; ck("another version: from the beginning", next(o).load && next(o).bad == 0); o = p.b; o.part = UNKNOWN; o.bad = 0; ck("asked for in the game", next(o).load); }
    { Play p; p.start(); p.start(); ck("left out, and that launcher is killed too: it was not us", p.start() && p.b.bad == 1); p.closes(); ck("it went well: forgotten", p.start() && p.b.bad == 0); }
    { Play p; p.start(); p.let(); ck("let go by itself: counts, though the launcher then closed", !p.start() && p.b.bad == 1); }
    { Play p; p.start(); p.good(); p.b.stage = 3; ck("good, but ended inside our part", !p.start()); } { Play p; p.start(); p.b.runs = true; ck("two launchers at once", p.start() && p.b.bad == 0); }
    { Before b = {}; ck("no box, or an old one", next(b).load); b = {true, true, false, true, UNKNOWN, 1, 0}; ck("a DLL that did not load changes nothing", next(b).load && next(b).bad == 1); b = {true, true, false, false, 77, 0xFFFFFFFF, 9}; ck("a damaged one does not keep it out", next(b).load); b = {true, true, false, false, TRIED, 0xFFFFFFFF, 0}; ck("the count does not turn over", next(b).bad == 1000); }
    for (uint32_t t : {0u, 0x7FFFFF00u, 0xFFFFFF00u}) { Slow s; bool out = false; for (int i = 0; i < 4; i++) out |= s.took(t + i * 100, 100, false); ck("four slow pictures", !out); ck("the fifth", s.took(t + 400, 51, false)); Slow k; out = false; for (int i = 0; i < 50; i++) out |= k.took(t + i * 3000, 100, false); ck("one every three seconds", !out); for (int i = 0; i < 50; i++) { out |= k.took(t + i * 16, 50, false); out |= k.took(t + i * 16, 500, true); } ck("50 ms are allowed, and a busy computer", !out); }
    { Stuck s; bool out = false; for (int i = 0; i < 19; i++) out |= s.look(true, 7, 100); ck("not yet", !out); for (int i = 0; i < 3; i++) out |= s.look(true, 7, 100); ck("two seconds in the same step", out); Stuck k; out = false; for (int i = 0; i < 1000; i++) { out |= k.look(true, i, 100); out |= k.look(false, 5, 100); } ck("it goes on", !out); k.look(true, 3, 0); ck("the computer has slept", !k.look(true, 3, 9000000)); }
    printf(bad ? "FAIL %d of %d\n" : "PASS guard of the launcher, %d checks\n", bad ? bad : n, n); return bad != 0; }
