// "/perf try <switch>": for what helps single moments. The player does the same thing once a round, for example opens the map, in turns with the switch off and on; what counts is what the long frames of a round cost.
#pragma once
#include "stutter.h"
namespace action {
enum { SETTLE = 1, ROUND = 5, PAIRS = 6 }; // seconds, seconds, and pairs of rounds
static struct State { int at = -1, half = 0, pair = 0, opened = 0; bool on = false, was = false, counting = false; LONGLONG from = 0; std::vector<float> ms; double first = 0; std::vector<double> d, off, with; } g_a; static LONGLONG g_f; static void (*g_tell)(const char*, ...);
static bool running() { return g_a.at >= 0; }
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static void half(bool on) { g_a.on = on; auto& t = tweak::g_all[g_a.at]; if (!tweak::turn(t, on)) { g_tell("Perf: %s did not go %s, so this ends.", t.name, on ? "on" : "off"); bool was = g_a.was; g_a = State(); tweak::turn(t, was); return; } g_a.counting = false; g_a.ms.clear(); g_a.from = now(); }
static void frame(float ms) { if (g_a.counting) g_a.ms.push_back(ms); }
static double mean(const std::vector<double>& v) { double s = 0; for (double x : v) s += x / v.size(); return s; }
static void finish(bool stopped) {
    State a = g_a; auto& t = tweak::g_all[a.at]; g_a = State(); tweak::turn(t, a.was); perf::Verdict v = perf::verdict(a.d); if (v.n < perf::LEAST) { g_tell("Perf: %s: only %d pairs, too few to say.", t.name, v.n); return; }
    g_tell("Perf: %s%s: long frames cost %.0f ms a round without, %.0f with.", t.name, stopped ? ", stopped early" : "", mean(a.off), mean(a.with)); if (v.sign) g_tell("  %+.0f ms (between %+.0f and %+.0f), %s", v.mean, v.low, v.high, v.sign < 0 ? "better" : "worse"); else g_tell("  no clear difference (between %+.0f and %+.0f ms)", v.low, v.high);
    if (t.set == tweak::loadwait::set && grow::g_callCount) { if (a.opened) g_tell("  The UI waited for %d files.", a.opened); else g_tell("  The UI had to wait for no file in all that time, so this says nothing about it. What was opened once is kept: try after a restart."); }
}
static void begin(const char* name, LONGLONG freq, void (*tell)(const char*, ...)) {
    g_tell = tell; g_f = freq; int i = tweak::find(name); if (running()) { tell("Perf: a try is running already. /perf stop ends it."); return; } if (i < 0 || tweak::g_all[i].kind == tweak::START) { tell("Perf: try what? /perf try <switch>, for example loadwait."); return; }
    auto& t = tweak::g_all[i]; if (!t.on && !tweak::able(t)) { tell("Perf: %s is left out, %s.", t.name, t.why); return; } g_a = State(); g_a.was = t.on; g_a.at = i;
    tell("Perf: %d rounds of %d seconds. At each \"now\" do the same thing once, for example open the map and close it again.", PAIRS * 2, SETTLE + ROUND); half(perf::onFirst(0));
}
static void step() {
    if (!running()) return; double gone = (double)(now() - g_a.from) / g_f; if (!g_a.counting) { if (gone >= SETTLE) { g_tell("Perf: now (%d of %d)", g_a.pair * 2 + g_a.half + 1, PAIRS * 2); g_a.counting = true; InterlockedExchange(&grow::g_opened, 0); } return; } if (gone < SETTLE + ROUND) return;
    double lost = stutter::lost(g_a.ms); g_a.opened += InterlockedExchange(&grow::g_opened, 0); if (!g_a.half) { g_a.first = lost; g_a.half = 1; half(!g_a.on); return; }
    double on = g_a.on ? lost : g_a.first, off = g_a.on ? g_a.first : lost; g_a.d.push_back(on - off); g_a.with.push_back(on); g_a.off.push_back(off); g_a.half = 0; if (++g_a.pair < PAIRS) half(perf::onFirst(g_a.pair)); else finish(false);
}
}
