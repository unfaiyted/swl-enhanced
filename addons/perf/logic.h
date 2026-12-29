// The arithmetic of the addon "perf", without Windows, so test/perf_test.cpp can check it.
#pragma once
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <algorithm>
#include <functional>
#include <string>
#include <vector>
namespace perf {
// ---------- frame times ----------
struct Stat { int n = 0, over33 = 0, over50 = 0, over100 = 0; double seconds = 0, fps = 0, median = 0, low1 = 0, low01 = 0, longest = 0; };
// low1, low01: the mean of the slowest 1 % and 0.1 % of the frames, as frames per second. At least one frame.
static inline Stat stat(std::vector<float> ms) {
    Stat s; s.n = (int)ms.size(); if (!s.n) return s; std::sort(ms.begin(), ms.end(), std::greater<float>()); double sum = 0;
    for (float v : ms) { sum += v; s.over33 += v > 33; s.over50 += v > 50; s.over100 += v > 100; } if (sum <= 0) return s;
    auto low = [&](int part) { int k = std::max(1, s.n / part); double t = 0; for (int i = 0; i < k; i++) t += ms[i]; return t > 0 ? 1000 * k / t : 0; };
    s.seconds = sum / 1000; s.fps = 1000 * s.n / sum; s.median = s.n % 2 ? ms[s.n / 2] : (ms[s.n / 2 - 1] + ms[s.n / 2]) / 2; s.low1 = low(100); s.low01 = low(1000); s.longest = ms[0]; return s;
}

// ---------- comparing on and off ----------
// Blocks come in pairs, one with and one without. Every second pair starts with the other one (off on, on off, ...), so that something that only drifts pushes neighbouring pairs in opposite directions: it widens the spread instead of looking like a gain.
static inline bool onFirst(int pair) { return pair % 2 != 0; }
struct Verdict { int n = 0; double mean = 0, low = 0, high = 0; int sign = 0; }; // in percent. sign: 0 no clear difference
static inline double student(int df) { static const double t[] = {0, 12.706, 4.303, 3.182, 2.776, 2.571, 2.447, 2.365, 2.306, 2.262, 2.228, 2.201, 2.179, 2.160, 2.145, 2.131, 2.120, 2.110, 2.101, 2.093, 2.086, 2.080, 2.074, 2.069, 2.064, 2.060, 2.056, 2.052, 2.048, 2.045, 2.042}; return df < 1 ? 1e9 : df > 30 ? 1.96 + 2.5 / df : t[df]; }
static inline double change(double off, double on) { return off > 0 ? (on - off) / off * 100 : 0; }
enum { LEAST = 4 }; // with fewer pairs we do not say anything
static inline Verdict verdict(const std::vector<double>& d) { // the differences of the pairs: mean and its 95 % range
    Verdict v; v.n = (int)d.size(); if (!v.n) return v; for (double x : d) v.mean += x / v.n; double q = 0; for (double x : d) q += (x - v.mean) * (x - v.mean);
    if (v.n < 2) { v.low = -1e9; v.high = 1e9; return v; } double half = student(v.n - 1) * sqrt(q / (v.n - 1) / v.n); v.low = v.mean - half; v.high = v.mean + half;
    if (v.n >= LEAST) v.sign = v.low > 0 ? 1 : v.high < 0 ? -1 : 0; return v;
}

// ---------- processor cores ----------
struct Cpu { int core = 0, eff = 0; double speed = 0; }; // core: processors with the same number share one. eff: Windows' efficiency class, higher is faster. speed: highest clock, or what a timing test found; 0 not known
struct Plan { unsigned long long render = 0, main = 0; bool two = false; int fast = 0, slow = 0; const char* by = "all alike"; };
// Which processors the two threads may use. two: there are fast and slow ones. Then the render thread gets the fast ones without the core of processor 0, where the rest of the client and the system like to be, if at least two cores are left; the main thread gets all fast ones.
// All alike: the render thread is left as it is (0), the main thread may go everywhere.
static inline Plan plan(const std::vector<Cpu>& c, unsigned long long allowed) {
    Plan p; int n = (int)std::min<size_t>(c.size(), 64); auto may = [&](int i) { return allowed >> i & 1; }; std::vector<bool> quick(n, true); int lo = 1 << 30, hi = -1; double top = 0, bottom = 1e30; bool known = true;
    for (int i = 0; i < n; i++) if (may(i)) { lo = std::min(lo, c[i].eff); hi = std::max(hi, c[i].eff); top = std::max(top, c[i].speed); bottom = std::min(bottom, c[i].speed); known &= c[i].speed > 0; }
    if (hi > lo && hi >= 0) { p.two = true; p.by = "efficiency class"; for (int i = 0; i < n; i++) quick[i] = c[i].eff == hi; }
    else if (known && top > 0 && bottom < top * .8) { p.two = true; p.by = "clock"; for (int i = 0; i < n; i++) quick[i] = c[i].speed > top * .88; } // a few percent are only better and worse pieces of the same kind
    for (int i = 0; i < n; i++) if (may(i)) { if (!p.two || quick[i]) p.main |= 1ull << i; (p.two && !quick[i] ? p.slow : p.fast)++; }
    if (!p.two) return p; std::vector<int> cores; for (int i = 0; i < n; i++) if (p.main >> i & 1 && c[i].core != c[0].core) { p.render |= 1ull << i; if (std::find(cores.begin(), cores.end(), c[i].core) == cores.end()) cores.push_back(c[i].core); }
    if (cores.size() < 2) p.render = p.main; return p;
}

// ---------- frame limit ----------
// When the next frame may be shown. A frame that comes late starts a new count, so that nothing is made up for by a run of short frames.
static inline long long nextShow(long long last, long long now, long long period) { long long t = last + period; return last <= 0 || t < now ? now : t; }

// Words for a line of the table: letters, digits, minus. Nothing in it can break the file.
static inline void tidy(const char* s, char* o, int size) { int n = 0; for (; *s && n < size - 1 && n < 24; s++) { char c = *s; if ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '-') o[n++] = c; else if (n && o[n - 1] != '-') o[n++] = '-'; } while (n && o[n - 1] == '-') n--; o[n] = 0; }

// ---------- results of comparisons ----------
struct Row { std::string when, zone, label, off, on; int pairs = 0; double fpsOff = 0, fpsOn = 0, lowOff = 0, lowOn = 0, spikesOff = 0, spikesOn = 0; Verdict fps, low1, spikes, render, main; }; // fps, low1, render, main: change in percent; spikes: frames over 50 ms a minute
static inline std::string line(const Row& r) { // for results.csv, one line
    char b[500]; auto v = [](const Verdict& q) { char c[80]; snprintf(c, sizeof c, ",%.2f,%.2f,%.2f,%d", q.mean, std::max(q.low, -999.), std::min(q.high, 999.), q.sign); return std::string(c); };
    snprintf(b, sizeof b, ",%d,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f", r.pairs, r.fpsOff, r.fpsOn, r.lowOff, r.lowOn, r.spikesOff, r.spikesOn); return r.when + "," + r.zone + "," + r.label + "," + r.off + "," + r.on + b + v(r.fps) + v(r.low1) + v(r.spikes) + v(r.render) + v(r.main);
}
static const char ROW_HEAD[] = "time,zone,compared,without,with,pairs,fps_without,fps_with,low1_without,low1_with,over50_per_min_without,over50_per_min_with,fps_pct,fps_from,fps_to,fps_clear,low1_pct,low1_from,low1_to,low1_clear,over50_diff,over50_from,over50_to,over50_clear,render_pct,render_from,render_to,render_clear,main_pct,main_from,main_to,main_clear";
static inline bool parse(const std::string& s, Row* r) {
    std::vector<std::string> f; size_t a = 0; for (size_t i = 0; i <= s.size(); i++) if (i == s.size() || s[i] == ',') { f.push_back(s.substr(a, i - a)); a = i + 1; } if (f.size() != 32 || f[0] == "time") return false; auto n = [&](int i) { return atof(f[i].c_str()); };
    auto v = [&](int i) { Verdict q; q.n = (int)n(5); q.mean = n(i); q.low = n(i + 1); q.high = n(i + 2); q.sign = (int)n(i + 3); return q; }; *r = {f[0], f[1], f[2], f[3], f[4], (int)n(5), n(6), n(7), n(8), n(9), n(10), n(11), v(12), v(16), v(20), v(24), v(28)}; return true;
}
static inline std::vector<Row> newest(const std::vector<Row>& all) { // the last result of everything that was compared, the largest gain first
    std::vector<Row> o; for (size_t i = all.size(); i--;) { bool have = false; for (auto& q : o) have |= q.label == all[i].label && q.off == all[i].off && q.on == all[i].on; if (!have) o.push_back(all[i]); } std::stable_sort(o.begin(), o.end(), [](const Row& a, const Row& b) { return a.fps.mean > b.fps.mean; }); return o;
}
static inline std::string table(const std::vector<Row>& rows) { // to be read by people
    std::string t; char b[300]; snprintf(b, sizeof b, "%-24s %5s %7s %7s  %-24s %-24s %-24s %s\r\n", "compared", "pairs", "fps", "with", "fps", "1% low", "frames > 50 ms a minute", "zone, time"); t += b;
    auto w = [](const Verdict& v, const char* unit) { char c[80]; if (!v.sign) snprintf(c, sizeof c, v.n < LEAST ? "too few pairs" : "not clear (%+.1f..%+.1f)", v.low, v.high); else snprintf(c, sizeof c, "%+.1f%s (%+.1f..%+.1f)", v.mean, unit, v.low, v.high); return std::string(c); };
    for (auto& r : rows) { snprintf(b, sizeof b, "%-24.40s %5d %7.1f %7.1f  %-24s %-24s %-24s %s, %s\r\n", r.label.c_str(), r.pairs, r.fpsOff, r.fpsOn, w(r.fps, " %").c_str(), w(r.low1, " %").c_str(), w(r.spikes, "").c_str(), r.zone.c_str(), r.when.c_str()); t += b; }
    if (rows.size() > 4) t += "In brackets: the range that holds the true value in 95 of 100 cases. So of 20 things that change nothing, about one still looks clear: repeat what matters.\r\n"; return t;
}
}
