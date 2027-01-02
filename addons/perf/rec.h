// "/perf record": one recording of a whole dungeon run. The arithmetic and the files, without Windows, so test/rec_test.cpp can check it; record.h is the rest. docs/performance.md, "A whole run".
// One clock for all files: t_ms, milliseconds since the recording began. Nothing here grows with the length of a recording but the files and a row for each minute and fight.
#pragma once
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <algorithm>
#include <string>
#include <vector>
#include "stutter.h"
#include "halts.h"
namespace rec {
enum { FIGHT = 1, LOADING = 2, AWAY = 4, LONGEST_MIN = 120, HITCH = 25 }; // marks of a frame. AWAY: another window was in front. HITCH: ms from which a frame may be one
static const float UNIT = .02f; // ms
typedef unsigned char U8; typedef unsigned short U16; typedef unsigned U32;
// ---------- frames.bin: every frame in two bytes ----------
// "SWLREC1\n", then numbers of 16 bits: up to 0xFFEF the length of a frame in 0.02 ms; 0xFFFE and 32 bits: a longer one, in 0.02 ms; 0xFFFF, 32 bits, 16 bits: the next frame begins at this t_ms, with these marks from here on. The last comes about once a second, so a file that breaks off loses only its end.
static const char MAGIC[] = "SWLREC1\n"; enum { LONG_ONE = 0xFFFE, SYNC = 0xFFFF, MOST_SHORT = 0xFFEF };
struct Packer { // into a place that is there from the start
    enum { ROOM = 32 << 10 }; U8 b[ROOM]; int n = 0; bool lost = false;
    void put(U32 v, int bytes) { for (int i = 0; i < bytes; i++) b[n++] = (U8)(v >> 8 * i); }
    bool room(int k) { if (n + k <= ROOM) return true; lost = true; return false; }
    void sync(U32 t, U16 marks) { if (!room(8)) return; put(SYNC, 2); put(t, 4); put(marks, 2); }
    void frame(float ms) { if (!room(6)) return; float u = ms / UNIT + .5f; if (!(u >= 0)) u = 0; if (u <= MOST_SHORT) put((U32)u, 2); else { put(LONG_ONE, 2); put(u > 4e9f ? 4000000000u : (U32)u, 4); } }
};
template <class F> static bool frames(FILE* f, F each) { // each(t_ms at its end, ms, marks). False: not such a file
    char m[8]; if (fread(m, 1, 8, f) != 8 || memcmp(m, MAGIC, 8)) return false; double t = 0; unsigned marks = 0; U8 b[8]; auto num = [&](int k) { U32 v = 0; for (int i = 0; i < k; i++) v |= (U32)b[i] << 8 * i; return v; };
    while (fread(b, 1, 2, f) == 2) { U32 v = num(2); if (v == SYNC) { if (fread(b, 1, 4, f) != 4) break; t = num(4); if (fread(b, 1, 2, f) != 2) break; marks = num(2); continue; } if (v == LONG_ONE) { if (fread(b, 1, 4, f) != 4) break; v = num(4); } else if (v > MOST_SHORT) break; double ms = v * (double)UNIT; t += ms; each(t, ms, marks); }
    return true;
}

// ---------- in front of a file ----------
struct Held { // a fixed piece of memory. What the disk does not take (it is full) stays here for the next time, and what then has no room is left out whole: so a file never goes on in the middle of a line or a frame
    enum { ROOM = 48 << 10 }; char b[ROOM]; int n = 0; bool failed = false;
    template <class W> void flush(W write) { if (!n) return; int w = write(b, n); w = std::min(std::max(w, 0), n); if (w < n) { failed = true; memmove(b, b + w, n - w); } n -= w; } // write: gives back how many bytes it took
    template <class W> void put(const void* p, int k, W write) { if (n + k > ROOM) flush(write); if (n + k <= ROOM) memcpy(b + n, p, k), n += k; }
};

// ---------- many frames in little room ----------
struct Hist {
    enum { FINE = 1200, BINS = 2400 }; // to 120 ms in steps of 0.1, then in steps of 1
    unsigned n[BINS] = {}, all = 0, over[4] = {}; double sum[BINS] = {}, ms = 0, apart = 0; float longest = 0, was = -1; // over: 25, 50, 100, 250 ms. apart: from each frame to the next, which says how even they come
    static int bin(double v) { int i = v < 120 ? (int)(v * 10) : FINE + (int)std::min(v - 120, (double)(BINS - FINE - 1)); return i < 0 ? 0 : i; }
    void add(float v) { int i = bin(v); n[i]++; sum[i] += v; all++; ms += v; longest = std::max(longest, v); static const float L[] = {25, 50, 100, 250}; for (int k = 0; k < 4; k++) over[k] += v >= L[k]; if (was >= 0) apart += fabs(v - was); was = v; }
    double fps() const { return ms > 0 ? 1000. * all / ms : 0; }
    double low(int part) const { // the mean of the slowest 1/part of the frames, as frames a second, as perf::stat has it
        if (!all) return 0; unsigned want = std::max(1u, all / part), left = want; double s = 0; for (int i = BINS - 1; i >= 0 && left; i--) if (n[i]) { unsigned k = std::min(n[i], left); s += sum[i] / n[i] * k; left -= k; } return s > 0 ? 1000 * want / s : 0; }
    double median() const { unsigned k = 0; for (int i = 0; i < BINS; i++) { k += n[i]; if (k * 2ull >= all && n[i]) return sum[i] / n[i]; } return 0; }
    double uneven() const { return all > 1 ? apart / (all - 1) : 0; }
};
struct Usual { // what a frame takes just now: the middle one of the last 64
    float v[64]; int n = 0, at = 0; float now = 0;
    float add(float ms) { v[at] = ms; at = (at + 1) % 64; if (n < 64) n++; if (at % 8 == 0 || n < 16) { float s[64]; memcpy(s, v, n * sizeof *v); std::nth_element(s, s + n / 2, s + n); now = s[n / 2]; } return now; }
};
static inline bool isHitch(float ms, float usual) { return ms >= HITCH && ms >= 1.5f * usual; } // steady 30 fps are slow, but no hitch

// ---------- what our interface says of itself (ui/SwlPadRecord.as) ----------
// All numbers; the only words are the names of our own parts. T: its own clock in ms.
//   b T                                   it has begun, or begun anew
//   n <kind> <id> <name>                  a part (p) or a signal of the game (g)
//   e T <microseconds>                    what one of its small functions costs
//   s T steps ms calls worst part signals drawn players enemies window opened clips [| at:ms:part:its_ms ...]      each second; the slow steps behind the bar
//   m T <kind> id:calls:ms:most ...       each minute, in several lines
//   o T | at:ms:part:its_ms ...           for a marked moment (moment.h): slow steps that were before it
struct Slow { double t; int ms, part, own; }; // t: when the step ended
struct Second { double t = 0; int steps = 0, ms = 0, calls = 0, worst = 0, part = -1, signals = 0, drawn = 0, players = -1, enemies = -1, window = 0, opened = 0, clips = 0, slows = 0; Slow slow[6]; };
struct Sum { int id, calls, ms, most; };
struct Said { char what = 0, kind = 0; double t = 0; int id = 0; char name[48] = ""; double each = 0; Second sec; Sum sums[16]; int n = 0; };
static inline void slowOnes(const char* s, Second* e) { if (const char* p = strchr(s, '|')) for (p++; e->slows < 6;) { while (*p == ' ') p++; Slow w; int n = 0; if (sscanf(p, "%lf:%d:%d:%d%n", &w.t, &w.ms, &w.part, &w.own, &n) != 4 || !n) break; e->slow[e->slows++] = w; p += n; } }
static inline bool parse(const char* s, Said* o) { // anything may be in it
    *o = Said(); char c = 0, k = 0; int at = 0; if (sscanf(s, "%c %n", &c, &at) != 1 || !at) return false; o->what = c; s += at;
    if (c == 'b') return sscanf(s, "%lf", &o->t) == 1; if (c == 'e') return sscanf(s, "%lf %lf", &o->t, &o->each) == 2 && o->each >= 0 && o->each < 1e5;
    if (c == 'n') { if (sscanf(s, "%c %d %47[a-zA-Z0-9 ,:'-]", &k, &o->id, o->name) != 3 || (k != 'p' && k != 'g') || o->id < 0 || o->id > 199) return false; o->kind = k; for (char* p = o->name; *p; p++) if (*p == ',') *p = ';'; return true; }
    if (c == 's') { Second& e = o->sec; if (sscanf(s, "%lf %d %d %d %d %d %d %d %d %d %d %d %d", &o->t, &e.steps, &e.ms, &e.calls, &e.worst, &e.part, &e.signals, &e.drawn, &e.players, &e.enemies, &e.window, &e.opened, &e.clips) != 13) return false; e.t = o->t;
        slowOnes(s, &e); return true; }
    if (c == 'o') { if (sscanf(s, "%lf", &o->t) != 1) return false; o->sec.t = o->t; slowOnes(s, &o->sec); return o->sec.slows > 0; }
    if (c == 'm') { int n = 0; if (sscanf(s, "%lf %c%n", &o->t, &k, &n) != 2 || (k != 'p' && k != 'g')) return false; o->kind = k; for (s += n; o->n < 16;) { while (*s == ' ') s++; Sum& u = o->sums[o->n]; if (sscanf(s, "%d:%d:%d:%d%n", &u.id, &u.calls, &u.ms, &u.most, &n) != 4 || u.id < 0 || u.id > 199) break; s += n; o->n++; } return o->n > 0; }
    return false;
}
// Its clock and ours: a line reaches us between 0 and some 60 ms after it was said, so the shortest way of the last minutes is nearly none.
struct Clock { double off = 0, best[4] = {}; int n = 0, k = 0; bool on = false; void begin() { on = false; n = k = 0; } double take(double said, double heard) { double d = heard - said; if (on && fabs(d - off) > 5000) begin(); if (!on) { on = true; for (auto& b : best) b = d; } if (++n % 60 == 0) { k = (k + 1) % 4; best[k] = d; } best[k] = std::min(best[k], d); off = *std::min_element(best, best + 4); return said + off; } double at(double said) const { return said + off; } };

// ---------- why was it long? ----------
enum Why { ZONE, SWEEP, OURS, SCRIPTS, FILES, SHADERS, PEOPLE, CARD, WINDOW, MAIN, RENDER, FLASH, HELPERS, OUTSIDE, UNKNOWN, WHYS };
static const char* const WHY[] = {"loading", "clean-up", "ours", "scripts", "files", "shaders", "people", "card", "window", "main", "render", "flash", "helpers", "outside", "unknown"}; // in hitches.csv
static const char* const SAID[] = {"a loading screen or a new zone", "clean-up of the memory of all Flash windows", "our interface", "scripts of the interface, the game's and ours", "waiting for a file", "making shaders", "people and monsters arriving", "waiting for the graphics card", "a window that opened", "other work of the main thread", "other work of the drawing thread", "drawing Flash windows", "waiting for the game's helper threads", "neither thread worked: the screen, the driver or another program", "not known"};
struct Hitch {
    double t = 0; float ms = 0, usual = 0, since = -1; unsigned marks = 0; bool counted = false; stutter::Frame f; // t: its end. since: ms from the one before. counted: the client's own times of this frame are there
    int meshes = 0, texKb = 0, figures = -1, came = 0, came1 = 0, uiFiles = 0; float uiFilesMs = 0; double script = -1; int scriptSteps = 0; double sweep = 0; int stepMs = 0, part = -1, partMs = 0; // script: ms of all scripts of the interface in it, the client's and ours, -1: not known; scriptSteps: how many steps ran at once. came: figures more than the frame before; came1: in the second before. sweep: ms of a clean-up in it. step: the slowest step of our interface in it
    int signals = -1, drawn = -1, opened = 0, clips = 0, window = 0, chat = 0, players = -1, enemies = -1, sinceZone = -1; double steps = 0; // of the second before. steps: ms of all our steps in the frame
};
static inline Why why(const Hitch& h) { // the largest part that we know of, if it explains the time that is too much
    float more = std::max(1.f, h.ms - h.usual); if (h.marks & LOADING || h.ms >= 3000) return ZONE; if (h.sweep >= .4 * more) return SWEEP; if (std::max((double)h.stepMs, h.steps) >= .5 * more) return OURS; if (h.script >= .5 * more) return SCRIPTS; if (h.sinceZone >= 0 && h.sinceZone < 5 && h.ms >= 50) return ZONE; if (!h.counted) return UNKNOWN;
    switch (stutter::cause(h.f)) { case stutter::LOAD: return FILES; case stutter::GPU: return CARD; case stutter::FLASH: return FLASH; case stutter::JOBS: return HELPERS; case stutter::SHADER: return SHADERS; case stutter::WAIT: return OUTSIDE;
        case stutter::MAIN: return h.came > 0 ? PEOPLE : h.clips > 0 || h.opened > 0 ? WINDOW : MAIN; default: return h.f.shaders > 0 ? SHADERS : RENDER; }
}
static const char HITCHES[] = "t_ms,ms,usual_ms,since_last_ms,fight,loading,away,cause,part,step_ms,part_ms,steps_ms,client,main_ms,render_ms,load_ms,gpu_ms,flash_ms,script_ms,script_steps,jobs_ms,shaders,meshes,tex_kb,figures,figures_new,figures_new_1s,ui_files,ui_files_ms,sweep_ms,signals_1s,chat_lines_1s,chat_drawn_1s,opened_1s,clips_1s,window,players,enemies,since_zone_s,zone\r\n";
static inline std::string line(const Hitch& h, const char* part, const char* zone) {
    char b[600]; snprintf(b, sizeof b, "%.0f,%.1f,%.1f,%.0f,%d,%d,%d,%s,%s,%d,%d,%.0f,%s,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%d,%.1f,%d,%d,%d,%d,%d,%d,%d,%.1f,%.1f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%s\r\n", h.t, h.ms, h.usual, h.since, !!(h.marks & FIGHT), !!(h.marks & LOADING), !!(h.marks & AWAY), WHY[why(h)], h.part >= 0 ? part : "", h.stepMs, h.partMs, h.steps, h.counted ? stutter::NAMES[stutter::cause(h.f)] : "",
        h.f.main, h.f.render, h.f.load, h.f.gpu, h.f.flash, h.script, h.scriptSteps, h.f.jobs, h.f.shaders, h.meshes, h.texKb, h.figures, h.came, h.came1, h.uiFiles, h.uiFilesMs, h.sweep, h.signals, h.chat, h.drawn, h.opened, h.clips, h.window, h.players, h.enemies, h.sinceZone, zone); return b;
}
static inline void beside(Hitch* h, const Second& e) { // its slow steps
    for (int i = 0; i < e.slows; i++) { const Slow& w = e.slow[i]; if (w.t < h->t - h->ms - 12 || w.t - w.ms > h->t + 12) continue; h->steps += w.ms; if (w.ms > h->stepMs) h->stepMs = std::min(w.ms, (int)ceil(h->ms)), h->part = w.part, h->partMs = w.own; }
}
static inline void join(Hitch* h, const Second& e) { // e: a second of our interface, on the clock of the recording
    beside(h, e); double from = h->t - h->ms; if (e.t >= from && e.t - 1000 - h->ms < from) { if (h->signals < 0 || e.t < from + 1000) { h->signals = e.signals; h->drawn = e.drawn; h->opened = e.opened; h->clips = e.clips; h->window = e.window; } h->players = e.players; h->enemies = e.enemies; }
}

// ---------- folders of marked moments (moment.h) ----------
static inline bool ownFolder(const std::string& n) { int k = 0; return n.size() >= 20 && n.size() < 60 && sscanf(n.c_str(), "%*4[0-9]-%*2[0-9]-%*2[0-9]_%*2[0-9]-%*2[0-9]-%*2[0-9]_%n", &k) == 0 && k == 20 && n.find_first_of("\\/.:*?") == n.npos; }
static inline std::vector<std::string> tooMany(std::vector<std::string> v, size_t keep) { v.erase(std::remove_if(v.begin(), v.end(), [](const std::string& n) { return !ownFolder(n); }), v.end()); std::sort(v.begin(), v.end()); v.resize(v.size() > keep ? v.size() - keep : 0); return v; } // the oldest: their names begin with the time. What we did not name is never among them

// ---------- the end: what the files say ----------
static inline std::vector<std::string> cells(const std::string& l) { std::vector<std::string> o; size_t a = 0; for (;;) { size_t e = l.find(',', a); o.push_back(l.substr(a, e == l.npos ? l.npos : e - a)); if (e == l.npos) break; a = e + 1; } return o; }
template <class F> static bool table(const std::string& path, const std::vector<const char*>& want, F each) { // each(the wanted cells). A line that was cut off is left out
    FILE* f = fopen(path.c_str(), "rb"); if (!f) return false; char b[1200]; std::vector<int> at; size_t many = 0; while (fgets(b, sizeof b, f)) { std::string l = b; bool whole = !l.empty() && l.back() == '\n'; while (!l.empty() && (l.back() == '\n' || l.back() == '\r')) l.pop_back(); auto c = cells(l);
        if (at.empty()) { many = c.size(); for (auto w : want) { int i = (int)(std::find(c.begin(), c.end(), w) - c.begin()); at.push_back(i < (int)c.size() ? i : -1); } continue; } if (!whole || c.size() != many) continue; std::vector<std::string> v; for (int i : at) v.push_back(i < 0 ? "" : c[i]); each(v); } fclose(f); return true;
}
struct Row { double from = 0, to = 0, fps = 0, median = 0, low1 = 0, low01 = 0, longest = 0, uneven = 0, seconds = 0; int hitches = 0, frames = 0; }; // a minute or a fight
static inline Row row(const Hist& h, double from, double to) { Row r; r.from = from; r.to = to; r.fps = h.fps(); r.median = h.median(); r.low1 = h.low(100); r.low01 = h.low(1000); r.longest = h.longest; r.uneven = h.uneven(); r.seconds = h.ms / 1000; r.frames = h.all; return r; }
struct Change { double from, to; std::vector<int> before, after; }; // a loading screen, and the long frames just before and just after it, in ms
struct Part { std::string name; double calls = 0, ms = 0, most = 0, fight = 0; };
struct Marked { double t; std::string word; }; struct Each { double t, ms; int why, step; std::string part; }; // a moment the player marked; a hitch by itself. step: ms of our slowest step in it
struct Report {
    std::vector<Marked> marks; std::vector<Each> each; bool moment = false; // moment: no recording of a run, but the seconds around one mark (moment.h)
    Hist all, fight, calm; std::vector<Row> minutes, fights; std::vector<Change> changes; double around = 0; int moving = 0; double last = 0, loading = 0, away = 0; int hitches = 0, size[4] = {}; // size: 25 to 50, to 100, to 250, longer. Not those of loading screens
    int by[WHYS] = {}, loads = 0; double lost[WHYS] = {}, gap = 0; int even = 0; // lost: ms above the usual. gap: the middle time between two; even: of 100, how many come within a fifth of it
    double uiMs = 0, uiSeconds = 0, partsTo = 0, uiFightMs = 0, uiFightSeconds = 0, steps = 0, own = 0, chat = 0, chatMost = 0, signals = 0, signalsMost = 0; int uiWorst = 0, players = 0, enemies = 0; double meterMs = 0, meterMost = 0, others = 0, othersMost = 0, server = 0; int loads_ = 0, cores = 0; double script = 0, scriptSteps = 0, turns = 0, two = 0, three = 0, scriptSeconds = 0, logLines = 0, logMs = 0, logMost = 0; std::vector<Part> parts, heard; std::vector<std::string> spent; std::vector<halts::Stop> stops; bool stood = false; // stops: where the main thread stood for downloads, stood: they were counted. spent: on what the loading screens were, as in swlpad.log (loads.h)
};
static inline bool read(const std::string& dir, Report* r) { // of a recording that is over, or broke off. On a thread that nobody waits for
    enum { REST = 5000, SHORT = 5000 }; FILE* f = fopen((dir + "frames.bin").c_str(), "rb"); if (!f) return false; auto h = std::vector<Hist>(2); Hist &minute = h[0], &one = h[1]; int at = -1; bool in = false; double from = 0, end = 0; std::vector<char> fights; // for each second: was there a fight?
    auto close = [&] { if (in && end - from >= SHORT) { r->fights.push_back(row(one, from, end)); } in = false; }; auto turn = [&] { if (at >= 0 && minute.all) r->minutes.push_back(row(minute, at * 60000., at * 60000. + 60000)); minute = Hist(); };
    // The client begins to leave, and is busy with arriving, while its interface does not call that loading: so the time around a loading screen counts with it, or its long frames would be the longest of the whole run
    enum { LEAVES = 1200, ARRIVES = 2000 }; auto& moves = r->changes; bool ok = frames(f, [&](double t, double ms, unsigned m) { if (!(m & LOADING)) return; if (moves.empty() || t - ms - moves.back().to > LEAVES + ARRIVES) moves.push_back({t - ms, t}); else moves.back().to = t; }); if (!ok) { fclose(f); return false; } rewind(f); size_t mv = 0;
    auto change = [&](double t, double ms, size_t& i) -> Change* { while (i < moves.size() && t - ms >= moves[i].to + ARRIVES) i++; return i < moves.size() && t > moves[i].from - LEAVES ? &moves[i] : 0; };
    ok = frames(f, [&](double t, double ms, unsigned m) { r->last = std::max(r->last, t); if (int k = (int)(t / 60000); k != at) { turn(); at = k; } if (m & LOADING) { r->loading += ms; return; } if (m & AWAY) { r->away += ms; return; } if (change(t, ms, mv)) { r->around += ms; return; } float v = (float)ms; r->all.add(v); minute.add(v); (m & FIGHT ? r->fight : r->calm).add(v);
        if (m & FIGHT) { size_t s = (size_t)(t / 1000); if (s < 20000) { if (fights.size() <= s) fights.resize(s + 1); fights[s] = 1; } if (in && t - end > REST) close(); if (!in) { in = true; from = t - ms; one = Hist(); } end = t; one.add(v); } }); fclose(f); if (!ok) return false; turn(); close(); auto fought = [&](double t) { size_t s = (size_t)std::max(0., t / 1000); return s < fights.size() && fights[s]; };
    std::vector<float> gaps; table(dir + "hitches.csv", {"t_ms", "ms", "usual_ms", "loading", "away", "cause", "since_last_ms", "step_ms", "part"}, [&](const std::vector<std::string>& v) { double t = atof(v[0].c_str()), ms = atof(v[1].c_str()); int w = 0; while (w < UNKNOWN && v[5] != WHY[w]) w++; if (v[4] == "1") return; if (v[3] == "1") { r->loads++; return; } { size_t i = 0; if (Change* c = change(t, ms, i)) { r->moving++; (t - ms / 2 < c->from ? c->before : c->after).push_back((int)(ms + .5)); return; } } if (r->each.size() < 20000) r->each.push_back({t, ms, w, atoi(v[7].c_str()), v[8]}); r->hitches++; r->size[ms < 50 ? 0 : ms < 100 ? 1 : ms < 250 ? 2 : 3]++; r->by[w]++; r->lost[w] += std::max(0., ms - atof(v[2].c_str())); if (double g = atof(v[6].c_str()); g > 0) gaps.push_back((float)g);
        for (auto& x : r->minutes) if (t >= x.from && t < x.to) x.hitches++; for (auto& x : r->fights) if (t >= x.from && t <= x.to) x.hitches++; });
    if (gaps.size() > 4) { r->gap = stutter::usual(gaps); int k = 0; for (float g : gaps) k += fabs(g - r->gap) < .2 * r->gap; r->even = 100 * k / (int)gaps.size(); }
    table(dir + "seconds.csv", {"t_ms", "steps", "ms", "worst_ms", "measuring_ms", "signals", "chat_lines", "players", "enemies", "recorder_ms", "recorder_most_ms", "ui_seconds", "others_cores", "wineserver_cores", "cores", "script_ms", "script_steps", "script_turns", "script_two", "script_three", "log_lines", "log_ms", "log_most_ms", "log_flush_ms", "log_flush_most_ms"}, [&](const std::vector<std::string>& v) { double t = atof(v[0].c_str()), ms = atof(v[2].c_str()); auto n = [&](int i) { return atof(v[i].c_str()); }; r->chat += n(6); r->chatMost = std::max(r->chatMost, n(6)); r->meterMs += n(9); r->meterMost = std::max(r->meterMost, n(10)); if (!v[12].empty()) r->others += n(12), r->server += n(13), r->loads_++, r->othersMost = std::max(r->othersMost, n(12)), r->cores = (int)n(14); if (n(17) > 0) r->scriptSeconds++, r->script += n(15), r->scriptSteps += n(16), r->turns += n(17), r->two += n(18), r->three += n(19); r->logLines += n(20); r->logMs += n(21) + n(23); r->logMost = std::max({r->logMost, n(22), n(24)}); double u = n(11); if (u <= 0) return;
        r->steps += n(1); r->uiMs += ms; r->uiSeconds += u; r->uiWorst = std::max(r->uiWorst, (int)n(3)); r->own += n(4); r->signals += n(5); r->signalsMost = std::max(r->signalsMost, n(5)); r->players = std::max(r->players, (int)n(7)); r->enemies = std::max(r->enemies, (int)n(8)); if (fought(t - 500)) r->uiFightMs += ms, r->uiFightSeconds += u; });
    bool deaf = false; table(dir + "events.csv", {"what", "value", "t_ms"}, [&](const std::vector<std::string>& v) { if (v[0] == "mark" && r->marks.size() < 500) r->marks.push_back({atof(v[2].c_str()), v[1]}); if (v[0] == "a moment") r->moment = true; if (v[0] == "loading screen" && r->spent.size() < 200) r->spent.push_back(v[1]); if (v[0] == "downloads are not counted") deaf = true; });
    r->stood = table(dir + "downloads.csv", {"t_ms", "ms", "kind", "number", "figure", "figure_age_ms", "who"}, [&](const std::vector<std::string>& v) { if (r->stops.size() >= 20000) return; halts::Stop s; s.t = atof(v[0].c_str()); s.ms = atof(v[1].c_str()); s.kind = (unsigned)atol(v[2].c_str()); s.number = (unsigned)strtoul(v[3].c_str(), 0, 10); s.figure = atol(v[4].c_str()); s.age = atof(v[5].c_str()); s.who = v[6]; size_t i = 0; s.zone = change(s.t, s.ms, i); r->stops.push_back(s); }) && !deaf;
    table(dir + "parts.csv", {"t_ms", "kind", "name", "calls", "ms", "most_ms"}, [&](const std::vector<std::string>& v) { r->partsTo = std::max(r->partsTo, atof(v[0].c_str())); auto& L = v[1] == "part" ? r->parts : r->heard; Part* p = 0; for (auto& x : L) if (x.name == v[2]) p = &x; if (!p) { if (L.size() > 200) return; L.push_back({v[2]}); p = &L.back(); } p->calls += atof(v[3].c_str()); p->ms += atof(v[4].c_str()); p->most = std::max(p->most, atof(v[5].c_str())); });
    std::sort(r->parts.begin(), r->parts.end(), [](const Part& a, const Part& b) { return a.ms > b.ms; }); std::sort(r->heard.begin(), r->heard.end(), [](const Part& a, const Part& b) { return a.calls > b.calls; }); return true;
}
static inline std::string clock(double ms) { char b[24]; int s = (int)(ms / 1000 + .5); snprintf(b, sizeof b, s < 3600 ? "%d:%02d" : "%d:%02d:%02d", s < 3600 ? s / 60 : s / 3600, s < 3600 ? s % 60 : s / 60 % 60, s % 60); return b; }
static inline int often(const Report& r) { int w = -1; for (int i = 0; i < WHYS; i++) if (r.by[i] && (w < 0 || r.by[i] > r.by[w])) w = i; return w; }
static inline double load(const Report& r) { return r.loads_ ? r.others / r.loads_ : -1; } // processors that other programs kept busy; -1: not known
static inline bool busy(const Report& r) { return r.cores && load(r) >= .25 * r.cores; } // too busy to say much about the game alone
static inline std::vector<std::string> summary(const Report& r, const char* file) { // for the chat
    std::vector<std::string> o; char b[400]; auto add = [&] { o.push_back(b); }; auto part = [](const Hist& h) { char c[120]; if (!h.all) return std::string("none"); snprintf(c, sizeof c, "%.0f fps, 1%% low %.0f, longest %.0f ms", h.fps(), h.low(100), h.longest); return std::string(c); };
    char with[120] = ""; if (load(r) >= 0) snprintf(with, sizeof with, busy(r) ? " Other programs kept %.0f of %d processors busy, which can make it slower." : " Other programs: %.0f of %d processors.", load(r), r.cores); snprintf(b, sizeof b, "Perf: recorded %s, %d %s, %s of it in fights, %s in loading screens.%s", clock(r.last).c_str(), (int)r.fights.size(), r.fights.size() == 1 ? "fight" : "fights", clock(r.fight.ms).c_str(), clock(r.loading).c_str(), with); add(); snprintf(b, sizeof b, "  Fights: %s. Outside: %s.", part(r.fight).c_str(), part(r.calm).c_str()); add();
    snprintf(b, sizeof b, "  Hitches: %d. 25 to 50 ms: %d, to 100: %d, to 250: %d, longer: %d.", r.hitches, r.size[0], r.size[1], r.size[2], r.size[3]); add();
    if (r.uiSeconds > 0) { snprintf(b, sizeof b, "  Our interface: %.1f%% of the time (in fights %.1f%%), the cause of %d of them.", r.uiMs / r.uiSeconds / 10, r.uiFightSeconds > 0 ? r.uiFightMs / r.uiFightSeconds / 10 : 0, r.by[OURS]); add(); } else { snprintf(b, sizeof b, "  Our interface has said nothing, so its share is not known."); add(); }
    int w = often(r); snprintf(b, sizeof b, "  %s%s. The report: %s", w < 0 ? "No hitch" : "Most often: ", w < 0 ? "" : (std::string(SAID[w]) + " (" + std::to_string(r.by[w]) + ")").c_str(), file); add(); return o;
}
static inline std::string text(const Report& r, const std::string& head) { // report.txt
    std::string o = (r.moment ? "SWL Enhanced, a moment that was marked\r\n" : "SWL Enhanced, a recording of how the game ran\r\n") + head + "\r\n"; char b[400]; auto add = [&](const char* f, auto... v) { snprintf(b, sizeof b, f, v...); o += b; o += "\r\n"; }; if (r.moment) {} else if (load(r) >= 0) add("Other programs kept %.1f of %d processors busy, at most %.1f; the helper of Wine %.1f. %s", load(r), r.cores, r.othersMost, r.server / r.loads_, busy(r) ? "THAT IS A LOT: compare this only with a recording under the same load." : "Compare it only with a recording under a similar load."); else add("%s", "How busy other programs kept the computer is not known, so do not compare this with another recording."); o += "\r\n"; for (auto& l : summary(r, "this file")) o += l + "\r\n";
    auto rows = [&](const char* name, const std::vector<Row>& L) { o += "\r\n"; add("%-17s %8s %5s %7s %7s %8s %8s %9s %8s", name, "seconds", "fps", "middle", "1% low", "0.1% low", "longest", "unevenness", "hitches"); for (auto& x : L) add("%-17s %8.0f %5.0f %7.1f %7.0f %8.0f %8.0f %9.2f %8d", (clock(x.from) + " to " + clock(x.to)).c_str(), x.seconds, x.fps, x.median, x.low1, x.low01, x.longest, x.uneven, x.hitches); };
    Row whole[3] = {row(r.all, 0, r.last), row(r.fight, 0, r.last), row(r.calm, 0, r.last)}; o += "\r\n"; add("%-17s %8s %5s %7s %7s %8s %8s %9s", "", "seconds", "fps", "middle", "1% low", "0.1% low", "longest", "unevenness"); const char* N[] = {"all", "in fights", "outside"}; for (int i = 0; i < 3; i++) add("%-17s %8.0f %5.0f %7.1f %7.0f %8.0f %8.0f %9.2f", N[i], whole[i].seconds, whole[i].fps, whole[i].median, whole[i].low1, whole[i].low01, whole[i].longest, whole[i].uneven);
    add("Middle: the length of an ordinary frame in ms. 1%% low: frames a second of the slowest hundredth. Unevenness: ms from one frame to the next. Without loading screens and the moments just before and after them%s.", r.away > 0 ? " and without the time in which another window was in front" : "");
    o += "\r\nHitches by cause: frames from 25 ms on, and at least half as long again as usual\r\n"; std::vector<int> w; for (int i = 0; i < WHYS; i++) if (r.by[i]) w.push_back(i); std::sort(w.begin(), w.end(), [&](int a, int c) { return r.lost[a] > r.lost[c]; }); for (int i : w) add("%6d  %7.0f ms  %s", r.by[i], r.lost[i], SAID[i]); add("In loading screens: %d more, not counted. %s", r.loads, r.hitches ? "ms: how much longer than usual they were, together." : ""); if (r.gap > 0) add("Between two of them mostly %.1f s%s.", r.gap / 1000, r.even >= 50 ? ", and evenly: something comes at regular times" : "");
    if (r.moving) { double most = 0; for (auto& c : r.changes) for (auto* l : {&c.before, &c.after}) for (int v : *l) most = std::max(most, (double)v); add("Leaving and arriving: %d more, at most %.0f ms. They belong to the change of zone and are not counted above, nor in the frames a second.", r.moving, most); auto list = [](const std::vector<int>& l) { std::string s; for (size_t i = 0; i < l.size() && i < 10; i++) s += (i ? ", " : "") + std::to_string(l[i]); return l.empty() ? std::string("none") : s + (l.size() > 10 ? ", ..." : "") + " ms"; }; for (auto& c : r.changes) if (!c.before.empty() || !c.after.empty()) add("  %s, loading for %.1f s. Leaving: %s. Arriving: %s.", clock(c.from).c_str(), (c.to - c.from) / 1000, list(c.before).c_str(), list(c.after).c_str()); }
    if (!r.marks.empty()) { o += "\r\n"; add("%s", r.moment ? "Every long frame, and when it was: seconds before (-) or after the mark" : "Marked moments, with the long frames from 20 s before to 5 s after each. Seconds before (-) or after the mark"); for (auto& m : r.marks) { add("%8s  %s", clock(m.t).c_str(), m.word.c_str()); int left = 0; for (auto& e : r.each) { double s = (e.t - m.t) / 1000; if (!r.moment && (s < -20 || s > 5)) continue; if (left++ >= 40) continue; char p[80] = ""; if (e.step > 0) snprintf(p, sizeof p, ", our slowest step %d ms (%s)", e.step, e.part.c_str()); add("  %+7.1f s  %5.0f ms  %s%s", s, e.ms, SAID[e.why], p); } if (!left) add("%s", "             no long frame"); if (left > 40) add("             and %d more", left - 40); if (r.moment) break; } }
    if (!r.moment) rows("fights", r.fights), rows("minutes", r.minutes);
    if (r.turns > 0) { double s = r.scriptSeconds; o += "\r\n"; add("Scripts of the whole interface, the game's and ours: %.1f ms of each second, %.1f steps a second, %.2f ms a step. Two steps in one frame: %.1f%% of the frames, three or more: %.1f%%. That happens after long frames, and makes the next one longer.", r.script / s, r.scriptSteps / s, r.script / std::max(1., r.scriptSteps), 100 * r.two / r.turns, 100 * r.three / r.turns); }
    if (r.uiSeconds > 0) { o += "\r\n"; add("Our interface: %.0f steps a second, %.2f ms a step, %.1f ms of each second, in fights %.1f. The slowest step %d ms. Of that about %.1f ms a second are this measuring.", r.steps / r.uiSeconds, r.steps > 0 ? r.uiMs / r.steps : 0, r.uiMs / r.uiSeconds, r.uiFightSeconds > 0 ? r.uiFightMs / r.uiFightSeconds : 0, r.uiWorst, r.own / r.uiSeconds);
        double s = r.uiSeconds, c = r.partsTo > 0 ? std::min(s, r.partsTo / 1000) : s; if (s - c > 2) add("The parts are added up once a minute, so what follows is from the first %.0f seconds of %.0f.", c, s); for (auto& p : r.parts) if (p.ms > 0) add("%8.2f ms a second, at most %3.0f at once, %7.1f calls a second  %s", p.ms / c, p.most, p.calls / c, p.name.c_str()); if (!r.moment) add("Signals of the game: %.1f a second, at most %.0f. Most near at one time: %d players, %d enemies.", r.signals / s, r.signalsMost, r.players, r.enemies); for (auto& p : r.heard) if (p.calls > 0) add("%8.1f a second  %s", p.calls / c, p.name.c_str()); }
    if (!r.spent.empty()) { o += "\r\nWhat the loading screens were spent with, in seconds. The sums overlap\r\n"; for (auto& l : r.spent) o += l + "\r\n"; o += "\r\n"; }
    if (r.stood) { halts::Sum s = halts::sum(r.stops); o += "\r\n"; if (!s.n) add("%s", "Downloads: the main thread never stood for one."); else {
        add("Downloads: the main thread stood %d times for a file that was still on its way, %.0f ms in all, the longest %.0f ms. In loading screens and just around them: %d of them, %.0f ms.", s.n, s.ms, s.most, s.zones, s.zoneMs); for (auto& x : s.who) add("%6d  %7.0f ms  %s", x.n, x.ms, x.name.c_str()); std::string l; for (auto& x : s.kind) { snprintf(b, sizeof b, "%s%s %d, %.0f ms", l.empty() ? "" : "; ", x.name.c_str(), x.n, x.ms); l += b; } add("They were: %s. The longest:", l.c_str());
        for (auto& x : s.ten) { char age[64] = ""; if (x.figure) snprintf(age, sizeof age, ", %.1f s after the figure was made", x.age / 1000); add("  %8s  %6.0f ms  %u:%u  %s%s%s", clock(x.t).c_str(), x.ms, x.kind, x.number, x.who.empty() ? "not known" : x.who.c_str(), age, x.zone ? ", at a loading screen" : ""); }
        if (s.known) add("If everything a figure wears had been ordered when the figure was made: of the %d whose figure is known, %.0f ms, about %.0f ms would be left. Reckoned as if the files came one after the other.", s.known, s.knownMs, s.left); add("%s", "A file that another thread had ordered already, and that the main thread then waited for, is not in this count."); } }
    if (r.moment) return o; double all = std::max(1., r.last / 1000); add("Chat lines: %.0f, at most %.0f in a second.", r.chat, r.chatMost); if (r.logLines > 0) add("The game's own log: %.0f lines, the game waited %.1f ms for them, the longest %.1f ms.", r.logLines, r.logMs, r.logMost); add("The recording itself: %.2f ms of each second on a thread of its own, at most %.1f ms at a time. The game's own threads only note the time of each frame.", r.meterMs / all, r.meterMost); return o;
}
}
