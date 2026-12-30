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
// The logarithm of the ratio, times 100. Averages of plain percentages lean to one side: twice as fast is +100, half as fast only -50.
static inline double change(double off, double on) { return off > 0 && on > 0 ? 100 * log(on / off) : 0; }
static inline double percent(double l) { return 100 * (exp(l / 100) - 1); }
enum { LEAST = 4 }; // with fewer pairs we do not say anything
// The differences of the pairs in their order: mean and its 95 % range. What drifts adds something to the pairs that began without and takes it from those that began with; that part is found and taken out, else it would hide a real gain in the spread.
static inline Verdict verdict(const std::vector<double>& d) {
    Verdict v; int n = v.n = (int)d.size(); if (!n) return v; double side = 0, sy = 0, sxy = 0; for (int i = 0; i < n; i++) { double c = onFirst(i) ? -1 : 1; side += c; sy += d[i]; sxy += c * d[i]; }
    v.mean = sy / n; if (n < 3) { v.low = -1e9; v.high = 1e9; return v; } double D = (double)n * n - side * side, drift = (n * sxy - side * sy) / D, q = 0; v.mean = (sy - drift * side) / n;
    for (int i = 0; i < n; i++) { double r = d[i] - v.mean - (onFirst(i) ? -drift : drift); q += r * r; } double half = student(n - 2) * sqrt(q / (n - 2) * n / D); v.low = v.mean - half; v.high = v.mean + half;
    if (n >= LEAST) v.sign = v.low > 0 ? 1 : v.high < 0 ? -1 : 0; return v;
}
static inline Verdict percent(Verdict v) { v.mean = percent(v.mean); v.low = percent(v.low); v.high = v.high > 500 ? 1e9 : percent(v.high); return v; }
// Do all blocks have the same frame rate, with and without? Then something holds it there (a limit, the screen), and no gain could show.
static inline bool capped(const std::vector<double>& fps) { int n = (int)fps.size(); if (n < 2 * LEAST) return false; double m = 0, q = 0; for (double f : fps) m += f / n; for (double f : fps) q += (f - m) * (f - m); return m > 0 && sqrt(q / (n - 1)) < m * .003; }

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

// How much of its working time does a thread share its core? busy: how busy each processor was over a while, 0 to 1; here: in which part of the looks the thread was on it; work: how busy the thread itself was. What it does itself is taken out of the sums, for it may have been on both halves in that while.
static inline double otherHalf(const std::vector<Cpu>& c, const std::vector<double>& busy, const std::vector<double>& here, double work) {
    double r = 0; for (size_t i = 0; i < c.size(); i++) if (here[i] > 0) { double free = 1; for (size_t k = 0; k < c.size(); k++) if (k != i && c[k].core == c[i].core) free *= 1 - std::min(1., std::max(0., busy[k] - here[k] * work)); r += here[i] * (1 - free); } return std::min(1., r);
}

// ---------- frame limit ----------
// When the next frame may be shown. A frame that comes late starts a new count, so that nothing is made up for by a run of short frames.
static inline long long nextShow(long long last, long long now, long long period) { long long t = last + period; return last <= 0 || t < now ? now : t; }

// Words for a line of the table: letters, digits, minus. Nothing in it can break the file.
static inline void tidy(const char* s, char* o, int size) { int n = 0; for (; *s && n < size - 1 && n < 24; s++) { char c = *s; if ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '-') o[n++] = c; else if (n && o[n - 1] != '-') o[n++] = '-'; } while (n && o[n - 1] == '-') n--; o[n] = 0; }

// The client's name of a zone, for a cell of a table: without what separates cells or lines, one space at a time, 40 bytes at most and no half letter at the end
static inline std::string cell(const char* s) { std::string o; for (; *s; s++) { unsigned char c = *s; if (c <= ' ' || c == 127 || c == ',' || c == ';' || c == '"' || c == '\'' || c == '`') { if (!o.empty() && o.back() != ' ') o += ' '; } else o += (char)c; } if (o.size() > 40) { size_t n = 40; while (n && ((unsigned char)o[n] & 0xC0) == 0x80) n--; o.resize(n); } while (!o.empty() && o.back() == ' ') o.pop_back(); return o; }
struct Named { // number and name come one after the other, so for a moment the new number stands beside the old name. A name counts once it is another than before the change, or has stayed beside the number for WAIT
    enum { WAIT = 3000 }; std::vector<std::pair<std::string, std::string>> known; std::string zone, name, seen, before; unsigned at = 0;
    const std::string& of(const std::string& z) const { static const std::string none; for (auto& k : known) if (k.first == z) return k.second; return none; }
    void look(const char* number, const char* raw, unsigned now) { std::string n = cell(raw); if (zone != number) { zone = number; before = seen; at = now; name = of(zone); } if (!n.empty() && n != name && (n != before || now - at >= WAIT)) { name = n; bool had = false; for (auto& k : known) if (k.first == zone) { k.second = n; had = true; } if (!had) known.push_back({zone, n}); } seen = n; }
};

// ---------- sets of switches ----------
struct Bits { // one place for each switch. The places change from version to version, so files have the names of switches and never this. A 32-bit compiler has no number of 128 bits
    enum { PLACES = 128 }; unsigned long long w[2] = {}; Bits() {} Bits(decltype(nullptr)) {} // = 0, and no other number
    static Bits one(int i) { Bits b; if (i >= 0 && i < PLACES) b.w[i / 64] = 1ull << i % 64; return b; }
    explicit operator bool() const { return (w[0] | w[1]) != 0; } bool operator==(const Bits& o) const { return w[0] == o.w[0] && w[1] == o.w[1]; } bool operator!=(const Bits& o) const { return !(*this == o); }
    Bits& operator|=(const Bits& o) { w[0] |= o.w[0]; w[1] |= o.w[1]; return *this; } Bits& operator&=(const Bits& o) { w[0] &= o.w[0]; w[1] &= o.w[1]; return *this; } Bits& operator^=(const Bits& o) { w[0] ^= o.w[0]; w[1] ^= o.w[1]; return *this; }
    Bits operator|(Bits o) const { return o |= *this; } Bits operator&(Bits o) const { return o &= *this; } Bits operator^(Bits o) const { return o ^= *this; } Bits operator~() const { Bits b; b.w[0] = ~w[0]; b.w[1] = ~w[1]; return b; }
};
template <class Name> static inline std::string names(const Bits& m, int count, Name name, const char* between) { std::string s; for (int i = 0; i < count; i++) if (m & Bits::one(i)) { if (!s.empty()) s += between; s += name(i); } return s.empty() ? "none" : s; }
static inline std::vector<std::string> split(const std::string& s, char at) { std::vector<std::string> o; for (size_t a = 0, b; a < s.size(); a = b + 1) { b = std::min(s.find(at, a), s.size()); if (b > a) o.push_back(s.substr(a, b - a)); } return o; }
template <class Find> static inline Bits bits(const std::string& s, Find find) { Bits m; for (auto& n : split(s, '+')) if (int i = find(n.c_str()); i >= 0) m |= Bits::one(i); return m; } // as names(m, "+") has it. A switch that is no more is passed over
template <class Read> static inline std::string saved(Read read) { std::string b; for (int size = 1000;; size *= 2) { b.assign(size, 0); int n = read(&b[0], size); if (n < size - 1 || size > 60000) { b.resize(strlen(b.c_str())); return b; } } } // read(room, size): Windows cuts what is longer than the room, and gives size - 1
// A settings file as text, with these keys of one section set. All else stays as it is: comments, other keys, other sections, the ends of lines. As Windows reads it: the first section of that name, the first key in it, large or small letters alike
typedef std::vector<std::pair<std::string, std::string>> Keys;
static inline std::string withKeys(const std::string& t, const std::string& section, const Keys& keys) {
    auto trim = [](std::string s) { size_t a = s.find_first_not_of(" \t\r"), b = s.find_last_not_of(" \t\r"); return a == s.npos ? std::string() : s.substr(a, b - a + 1); };
    auto low = [](std::string s) { for (auto& c : s) if (c >= 'A' && c <= 'Z') c += 32; return s; };
    const std::string end = t.find("\r\n") != t.npos || t.empty() ? "\r\n" : "\n"; std::vector<char> done(keys.size(), 0); std::string o; size_t last = 0; int in = 0; // in: 0 before the section, 1 in it, 2 after. last: behind its last line that is not empty
    auto rest = [&] { std::string r; for (size_t i = 0; i < keys.size(); i++) if (!done[i]) r += keys[i].first + "=" + keys[i].second + end; if (!r.empty() && last && o[last - 1] != '\n') r = end + r; o.insert(last, r); };
    for (size_t a = 0; a < t.size();) {
        size_t n = t.find('\n', a), z = n == t.npos ? t.size() : n + 1; std::string l = t.substr(a, z - a), w = trim(l.substr(0, l.find('\n'))); a = z;
        if (!w.empty() && w[0] == '[') { if (in == 1) { rest(); in = 2; } else if (!in && low(w.substr(1, w.find(']') - 1)) == low(section)) in = 1; }
        else if (in == 1 && !w.empty() && w[0] != ';') if (size_t e = w.find('='); e != w.npos) for (size_t i = 0; i < keys.size(); i++) if (!done[i] && low(trim(w.substr(0, e))) == low(keys[i].first)) { done[i] = 1; l = keys[i].first + "=" + keys[i].second + (l.back() != '\n' ? "" : l.size() > 1 && l[l.size() - 2] == '\r' ? "\r\n" : "\n"); break; }
        o += l; if (in == 1 && !w.empty()) last = o.size();
    }
    if (!in) { if (!o.empty() && o.back() != '\n') o += end; o += "[" + section + "]" + end; last = o.size(); in = 1; } if (in == 1) rest(); return o;
}
static inline std::vector<std::string> pieces(const std::string& s, size_t most) { std::vector<std::string> o; size_t a = 0; while (s.size() - a > most) { size_t b = s.rfind(' ', a + most); if (b == s.npos || b <= a + most / 2) b = a + most; o.push_back(s.substr(a, b - a)); a = b + (s[b] == ' '); } o.push_back(s.substr(a)); return o; } // a long text as lines

// ---------- results of comparisons ----------
struct Row { std::string when, zone, label, off, on; int pairs = 0; double fpsOff = 0, fpsOn = 0, lowOff = 0, lowOn = 0, spikesOff = 0, spikesOn = 0; Verdict fps, low1, spikes, render, main; int longOff = 0, longOn = 0; std::string name; }; // name: of the zone, may be missing. long: blocks thrown away for a frame of over a second. fps, low1, render, main: change in percent; spikes: frames over 50 ms a minute
static inline std::string line(const Row& r) { // for results.csv, one line
    char b[500]; auto v = [](const Verdict& q) { char c[80]; snprintf(c, sizeof c, ",%.2f,%.2f,%.2f,%d", q.mean, std::max(q.low, -999.), std::min(q.high, 999.), q.sign); return std::string(c); };
    snprintf(b, sizeof b, ",%d,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f", r.pairs, r.fpsOff, r.fpsOn, r.lowOff, r.lowOn, r.spikesOff, r.spikesOn); return r.when + "," + r.zone + "," + r.label + "," + r.off + "," + r.on + b + v(r.fps) + v(r.low1) + v(r.spikes) + v(r.render) + v(r.main) + "," + std::to_string(r.longOff) + "," + std::to_string(r.longOn) + "," + r.name;
}
static const char ROW_HEAD[] = "time,zone,compared,without,with,pairs,fps_without,fps_with,low1_without,low1_with,over50_per_min_without,over50_per_min_with,fps_pct,fps_from,fps_to,fps_clear,low1_pct,low1_from,low1_to,low1_clear,over50_diff,over50_from,over50_to,over50_clear,render_pct,render_from,render_to,render_clear,main_pct,main_from,main_to,main_clear,thrown_without,thrown_with,zone_name";
static inline bool parse(const std::string& s, Row* r) {
    std::vector<std::string> f; size_t a = 0; for (size_t i = 0; i <= s.size(); i++) if (i == s.size() || s[i] == ',') { f.push_back(s.substr(a, i - a)); a = i + 1; } if ((f.size() != 34 && f.size() != 35) || f[0] == "time") return false; auto n = [&](int i) { return atof(f[i].c_str()); };
    auto v = [&](int i) { Verdict q; q.n = (int)n(5); q.mean = n(i); q.low = n(i + 1); q.high = n(i + 2); q.sign = (int)n(i + 3); return q; }; *r = {f[0], f[1], f[2], f[3], f[4], (int)n(5), n(6), n(7), n(8), n(9), n(10), n(11), v(12), v(16), v(20), v(24), v(28), (int)n(32), (int)n(33), f.size() > 34 ? f[34] : ""}; return true; // 34: from before there were names
}
static inline std::vector<Row> rows(FILE* f) { std::vector<Row> o; std::string l; char b[1200]; while (fgets(b, sizeof b, f)) { l += b; if (l.back() != '\n' && !feof(f)) continue; l.resize(strcspn(l.c_str(), "\r\n")); Row r; if (parse(l, &r)) o.push_back(r); l.clear(); } return o; } // of any length: two lists of switches are in each
// The last result of everything that was compared, for each zone. One with too few pairs never takes the place of a full one. First what is clear, then the rest, each with the largest gain first.
static inline std::vector<Row> newest(const std::vector<Row>& all) {
    std::vector<Row> o; for (int full = 1; full >= 0; full--) for (size_t i = all.size(); i--;) { if ((all[i].pairs >= LEAST) != (full == 1)) continue; bool have = false; for (auto& q : o) have |= q.zone == all[i].zone && q.label == all[i].label && q.off == all[i].off && q.on == all[i].on; if (!have) o.push_back(all[i]); }
    auto rank = [](const Row& r) { return r.pairs < LEAST ? 2 : r.fps.sign ? 0 : 1; }; std::stable_sort(o.begin(), o.end(), [&](const Row& a, const Row& b) { return rank(a) != rank(b) ? rank(a) < rank(b) : a.fps.mean > b.fps.mean; }); return o;
}
static inline std::string table(const std::vector<Row>& rows) { // to be read by people
    std::string t; char b[400]; snprintf(b, sizeof b, "%-20s %5s %7s %7s  %-30s %-15s %-15s %-11s %s\r\n", "compared", "pairs", "fps", "with", "gain", "1% low", "> 50 ms a min", "over 1 s", "zone, time"); t += b;
    auto two = [](double a, double c) { char s[40]; snprintf(s, sizeof s, "%.0f -> %.0f", a, c); return std::string(s); };
    for (auto& r : rows) { char g[80]; auto& v = r.fps; if (r.pairs < LEAST) snprintf(g, sizeof g, "too few pairs"); else if (!v.sign) snprintf(g, sizeof g, "not clear (%+.1f to %+.1f %%)", v.low, v.high); else snprintf(g, sizeof g, "%+.1f %% (%+.1f to %+.1f)", v.mean, v.low, v.high);
        snprintf(b, sizeof b, "%-20.40s %5d %7.1f %7.1f  %-30s %-15s %-15s %-11s %s, %s\r\n", r.label.c_str(), r.pairs, r.fpsOff, r.fpsOn, g, two(r.lowOff, r.lowOn).c_str(), two(r.spikesOff, r.spikesOn).c_str(), two(r.longOff, r.longOn).c_str(), (r.zone + (r.name.empty() ? "" : " " + r.name)).c_str(), r.when.c_str()); t += b; }
    return t + "\r\nOnly the gain decides; the columns behind it are for information. In brackets: the range that holds the true value in 95 of 100 cases. So of 20 things that change nothing, about one still looks clear: repeat what matters.\r\nOver 1 s: blocks that were thrown away because one frame took longer than a second. Many more with a switch than without it speak against the switch.\r\n";
}
}
