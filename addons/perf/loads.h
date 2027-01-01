// What a loading screen was spent with, so that two computers can be compared. The arithmetic alone, without Windows, so test/loads_test.cpp can check it; what it is fed with: loading.h. docs/perf-addon.md, "What a loading screen was spent with".
#pragma once
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <algorithm>
#include <string>
#include <vector>
namespace loads {
enum Kind { LOGIN, ZONE, TELEPORT }; static const char* const KIND[] = {"login", "change of zone", "teleport"};
// ---------- when one begins and ends ----------
// state: the client's login state (depth.h), -1 not known: 1 login, 6 the list of characters, 7 and 8 on the way, 9 loads the zone, 10 has told the server so, 12 in play, 13 and 14 leaves (13 came back to 12 without loading, 14 went on to 9). out: our interface says that there is no world
struct Phase {
    enum What { NOTHING, BEGINS, ENDS, DROPPED }; enum { SURE = 500, SHORT = 2000 }; // SURE: ms it has to stay over. SHORT: a teleport below this is not worth a line
    bool list = false, world = false, on = false; Kind kind = ZONE; double from = 0, to = 0; // to: when it was over first
    bool moved = false;
    What look(double now, int state, bool out) {
        const bool in = (state == 12 || state < 0) && !out, way = state >= 7 && state != 12;
        if (state >= 1 && state <= 6) { list = true; world = false; if (on) { on = false; return DROPPED; } return NOTHING; } // back to the login, or the player gave up
        if (!on) { if (in) { world = true; list = false; return NOTHING; } if (!(list && way) && !(world && (way || out))) return NOTHING; on = true; kind = list ? LOGIN : state < 0 ? ZONE : TELEPORT; moved = way || state < 0; list = world = false; from = now; to = 0; return BEGINS; }
        if (way) moved = true; if (kind == TELEPORT && (state == 14 || (state >= 7 && state <= 11))) kind = ZONE;
        if (!in) { to = 0; return NOTHING; } if (!to) to = now; if (now - to < SURE) return NOTHING; on = false; world = true;
        return !moved || (kind == TELEPORT && to - from < SHORT) ? DROPPED : ENDS; // not moved: only our interface was loaded anew
    }
};
// ---------- what decided the length ----------
enum Why { DOWNLOAD, DISK, UNPACK, DRIVER, MAIN, SERVER, OTHER, WHYS };
static const char* const WHY[] = {"downloading", "the disk", "unpacking", "the graphics driver", "the main thread's work", "the server", "waiting for something else"}, *const SHORT[] = {"downloading", "disk", "unpacking", "driver", "main thread", "server", "other"}; // in a sentence, and in the log
struct Look { // what was seen between two looks, all in ms
    double ms = 0; int state = -1, files = 0; bool came = false, away = false; // files: still to be downloaded. came: some of it arrived
    double read = 0, reading = 0, driver = 0; // read: of all threads together. reading: in which at least one read
    double game = 0, main = 0, render = 0, stood = 0; // processor time. stood: no new picture
    double ours = 0, others = 0; // processor time of our second process that makes shaders, and of all other programs
};
// Every stretch goes to one cause: the one without which it would have gone on. Several things happen at once, so this is a judgement, no measurement; the sums beside it are measured.
static inline Why judge(const Look& l, int cores) {
    if (l.stood >= .5 * l.ms && l.main >= .5 * l.ms) return MAIN; const double unpack = std::max(0., l.game - l.main - l.render - l.driver), work = l.read + l.driver + unpack; // what the loaders spend time with
    if (l.files > 0 && l.came && work < std::max(.5, cores / 8.) * l.ms) return DOWNLOAD; // it arrives, and the loaders have little to do meanwhile
    if (work >= .5 * l.ms) return l.driver >= l.read && l.driver >= unpack ? DRIVER : l.read >= unpack ? DISK : UNPACK;
    if (l.files > 0) return DOWNLOAD; return l.state == 9 || l.state == 12 || l.state < 0 ? OTHER : SERVER;
}
struct Sum {
    double ms = 0, why[WHYS] = {}, open = 0, read = 0, reading = 0, driver = 0, game = 0, main = 0, render = 0, ours = 0, others = 0, stood = 0, away = 0, server = 0; int cores = 1; // open: with a file to be downloaded. server: until the client says it is its turn no more
    void add(const Look& l) {
        if (!(l.ms > 0)) return; ms += l.ms; why[judge(l, cores)] += l.ms; if (l.files > 0) open += l.ms; if (l.away) away += l.ms; if (l.state >= 7 && l.state != 9 && l.state != 12) server += l.ms;
        read += l.read; reading += l.reading; driver += l.driver; game += l.game; main += l.main; render += l.render; ours += l.ours; others += l.others; stood += l.stood;
    }
    double unpack() const { return std::max(0., game - main - render - driver); }
    Why most() const { return (Why)(std::max_element(why, why + WHYS) - why); } bool clear() const { return ms > 0 && why[most()] >= .5 * ms; }
};
struct Counts { // since it began
    unsigned files = 0, failed = 0, reads = 0, met = 0, textures = 0, buffers = 0, shaders = 0, made = 0, ready = 0, late = 0, workers = 0; double mb = 0, readMb = 0, readMost = 0, metMs = 0, stoodMost = 0, held = 0; // files, mb: downloaded. met: reads that found the file in use. shaders: handed to the driver. made, ready: compiled by the game, taken from our store or the game's file. late: our reader took too long, so the game compiled it. held: ms the list of characters waited for our shaders before this
};
struct Computer { bool windows = false, battery = false, driver = true; int cores = 1; double sleep = 0, calc = 0, calcMost = 0, freeMb = 0, allMb = 0; unsigned open = 0, gap = 0; int helper = 0; std::string on; }; // driver: is it counted (LoadCount)? open, gap: free addresses of the game at its end, in MB, all and the largest piece; 0 not counted. helper: who made shaders, see HELPER. sleep: how long one of 1 ms really takes. calc: us for a fixed sum. on: all switches that are on
static const char* const HELPER[] = {"none", "outside", "inside the game"};
struct One { int n = 0, zone = 0, visit = 0; Kind kind = ZONE; double ms = 0; Sum sum; Counts c; Computer pc; };
static inline std::string causes(const Sum& s, const char* const* name, const char* unit) { // the largest four, without what is below a tenth of a second
    int o[WHYS]; for (int i = 0; i < WHYS; i++) o[i] = i; std::stable_sort(o, o + WHYS, [&](int a, int b) { return s.why[a] > s.why[b]; }); std::string r; char b[80]; int n = 0; for (int i : o) if (s.why[i] >= 100 && n++ < 4) { snprintf(b, sizeof b, "%s%.1f%s %s", r.empty() ? "" : ", ", s.why[i] / 1e3, unit, name[i]); r += b; } return r;
}
// Three lines or more for swlpad.log, each below what the host takes (511 letters). Only words and numbers, so a problem report lets them through (docs/report.md): the zone is its number, never its name
static inline std::string line(const One& o) {
    const Sum& s = o.sum; const Counts& c = o.c; char b[700]; auto sec = [](double ms) { return ms / 1e3; };
    snprintf(b, sizeof b, "loading %d: %s to %d, visit %d, %.1f s, %s %s (%s). Sums: downloads %u, %.1f MB, open %.1f s, %u failed; disk %u reads, %.0f MB, %.1f s, %.0f MB/s, slowest %.0f ms, in use %u times %.1f s; unpacking %.1f s; driver %.1f s, %u textures, %u buffers, %u shaders; %u compiled, %u ready-made, %u came too late; no picture %.1f s, longest %.1f; server %.1f s", o.n, KIND[o.kind], o.zone, o.visit, sec(o.ms), s.clear() ? "mostly" : "a mix, most", SHORT[s.most()], causes(s, SHORT, "").c_str(),
        c.files, c.mb, sec(s.open), c.failed, c.reads, c.readMb, sec(s.reading), s.reading > 0 ? c.readMb / sec(s.reading) : 0., c.readMost, c.met, sec(c.metMs), sec(s.unpack()), sec(s.driver), c.textures, c.buffers, c.shaders, c.made, c.ready, c.late, sec(s.stood), sec(c.stoodMost), sec(s.server)); return b;
}
static inline std::string computer(const One& o) {
    const Sum& s = o.sum; const Computer& p = o.pc; const double ms = s.ms > 0 ? s.ms : 1; char b[700]; int n = snprintf(b, sizeof b, "loading %d, computer: %s, %d processors, busy: game %.1f (main thread %.1f, drawing %.1f), our shaders %.1f (at most %u at once), other programs %.1f; a fixed sum %.0f us, at worst %.0f; a sleep of 1 ms takes %.1f; memory free %.0f of %.0f MB; helper: %s", o.n, p.windows ? "Windows" : "Wine", p.cores, s.game / ms, s.main / ms, s.render / ms, s.ours / ms, o.c.workers, s.others / ms, p.calc, p.calcMost, p.sleep, p.freeMb, p.allMb, HELPER[p.helper]);
    auto add = [&](const char* f, auto... v) { if (n < (int)sizeof b) n += snprintf(b + n, sizeof b - n, f, v...); }; if (p.open) add("; addresses free %u MB, largest piece %u MB", p.open, p.gap); if (!p.driver) add("%s", "; the graphics driver not counted"); if (p.battery) add("%s", "; on battery"); if (s.away >= 100) add("; another window in front %.1f s", s.away / 1e3); if (o.c.held >= 100) add("; the character list waited %.1f s for our shaders before", o.c.held / 1e3); return b;
}
static inline std::vector<std::string> switches(const One& o, size_t most = 480) { // which are on, in as many lines as it takes
    std::vector<std::string> v; const std::string head = "loading " + std::to_string(o.n) + ", switched on: "; std::string l = head; for (size_t a = 0; a < o.pc.on.size();) { size_t e = std::min(o.pc.on.find(' ', a), o.pc.on.size()); if (l.size() + e - a + 1 > most) { v.push_back(l); l = head; } l += (l.size() == head.size() ? "" : " ") + o.pc.on.substr(a, e - a); a = e + 1; } v.push_back(o.pc.on.empty() ? head + "none" : l); return v;
}
static inline std::string plain(const One& o) { // for /perf
    const Sum& s = o.sum; const Counts& c = o.c; char b[700]; int n = snprintf(b, sizeof b, "The last loading screen (%s) took %.0f s, %s %s. %s.", KIND[o.kind], o.ms / 1e3, s.clear() ? "mostly" : "a mix, most of it", WHY[s.most()], causes(s, WHY, " s").c_str()); auto add = [&](const char* f, auto... v) { if (n < (int)sizeof b) n += snprintf(b + n, sizeof b - n, f, v...); };
    if (c.files) add(" Downloaded: %u files, %.1f MB.", c.files, c.mb); if (c.reads) add(" Read from the disk: %.0f MB.", c.readMb); const double ms = s.ms > 0 ? s.ms : 1; if (s.ours / ms >= .5) add(" Our preparing of shaders kept %.1f of %d processors busy.", s.ours / ms, o.pc.cores); if (s.others / ms >= 1) add(" Other programs kept %.1f busy.", s.others / ms); if (o.pc.battery) add("%s", " The computer runs on battery."); return b;
}
}
