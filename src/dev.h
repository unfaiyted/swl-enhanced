// The developer's commands, docs/stage.md: tools/dev runs our own chat commands and gets their answers. No Windows calls, so it is tested natively; devhand.h is the rest.
// What is not listed here cannot be done, whatever the tool asks for. No command of the client is here but /reloadui, nothing that says something to others, walks, targets or uses an ability.
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <string>
#include <vector>
#include "mapper.h"
namespace dev {
enum Where { ADDON, UI, SMALL, MODE, SET }; // who does it: the addon that has the command; our interface; the small one for mouse and keyboard; the core itself
enum { CALM = 1,   // changes the picture or opens something: not in a fight, nor while nobody can tell
       YES = 2,    // replaces or puts away something of the player's: only with --yes
       ALONE = 4,  // cannot be put back: not in a sequence
       SILENT = 8, // answers nothing
       STOPS = 16, // may come while another answer is waited for
       LASTS = 32 };// says itself how long it takes
struct Rule { const char* name; const char* words; Where where; int flags, secs, quiet; }; // words: "*" one word, "+" one or more, "#" 5 to 300. secs: how long an answer may take. quiet: after so many ms without a line it is complete
static const Rule RULES[] = {
    {"perf", "", ADDON, 0, 30, 1500}, {"perf", "mark *", ADDON, 0, 10, 1500}, {"perf", "stop", ADDON, STOPS, 10, 1500}, {"perf", "record", ADDON, 0, 15, 1500}, {"perf", "record stop", ADDON, 0, 60, 2500}, {"perf", "shaders", ADDON, 0, 20, 1500}, {"perf", "config", ADDON, 0, 15, 1500},
    {"perf", "config load *", ADDON, CALM, 60, 2500}, {"perf", "ab +", ADDON, CALM | LASTS, 20, 1500}, {"perf", "try *", ADDON, CALM | LASTS, 20, 1500}, {"perf", "show", ADDON, CALM | ALONE | SILENT, 5, 1500},
    {"perf", "config save *", ADDON, YES | ALONE, 15, 1500}, {"perf", "shaders clear", ADDON, CALM | YES | ALONE, 20, 1500}, {"perf", "shaders clear all", ADDON, CALM | YES | ALONE, 20, 1500}, {"perf", "shaders restore", ADDON, CALM | YES | ALONE, 20, 1500},
    {"watch", "", ADDON, 0, 45, 1500}, {"watch", "show", ADDON, CALM | ALONE | SILENT, 5, 1500}, {"looks", "", ADDON, 0, 10, 1500},
    {"rumble", "", ADDON, 0, 10, 1500}, {"rumble", "test", ADDON, CALM, 180, 6000}, {"rumble", "test *", ADDON, CALM, 120, 6000}, {"rumble", "stop", ADDON, STOPS | SILENT, 5, 1500},
    {"status", "", ADDON, CALM | ALONE | SILENT, 5, 1500}, {"status", "clock", ADDON, CALM | ALONE | SILENT, 5, 1500}, {"status", "fps", ADDON, CALM | ALONE | SILENT, 5, 1500}, {"status", "ping", ADDON, CALM | ALONE | SILENT, 5, 1500}, {"status", "zone", ADDON, CALM | ALONE | SILENT, 5, 1500}, {"status", "target", ADDON, CALM | ALONE | SILENT, 5, 1500},
    {"pad", "cost", UI, 0, 60, 1500}, {"pad", "cost #", UI, 0, 30, 1500}, // the time measured comes on top
    {"page", "open *", SMALL, CALM, 10, 1500}, {"page", "tab *", SMALL, CALM, 10, 1500}, {"page", "row *", SMALL, CALM, 10, 1500}, {"page", "close", SMALL, 0, 10, 1500}, // of the small interface, only to look at: ui/SwlPadSmallDev.as
    {"padmode", "game", MODE, CALM, 10, 1500}, {"padmode", "controller", MODE, CALM, 10, 1500},
    {"reloadui", "", MODE, CALM, 45, 1500}, // the client's own, and the only thing here that presses a key: always the same one, as AutoReload does. The player has allowed it
    {"set", "* *", SET, CALM, 20, 3000}, // "set perf.Cores 1"
};
static const char* const SETTABLE[] = {"perf", "looks", "watch", "status"}; // the addons whose settings "set" may change. Not stage: nobody but the player switches the commands on
inline bool settable(const char* a) { for (auto s : SETTABLE) if (!strcmp(s, a)) return true; return false; }
static const struct { const char *start, *why; } REFUSED[] = { // the reason, where there is more to say than "not on the list"
    {"perf heaps", "it can make the game stand still"},
    {"watch ", "a note is for the player"}, {"padmode", "say which: padmode game, padmode controller"}, {"padsettings", "tools/stage opens our screens"}, {"padaddons", "tools/stage opens our screens"}, {"padhud", "tools/stage opens our screens"}, {"pad", "of /pad only cost; tools/stage opens our screens"},
    {"padfollow", "nobody walks for the player"}, {"follow", "nobody walks for the player"}, {"note", "these are the player's notes"}};

struct Order { const Rule* rule = 0; std::string line, words, addon, key, value; int n = 0; }; // line: as typed, without the slash. words: what comes after the name. n: for "#"
inline bool plain(const char* s, size_t least, size_t most, const char* extra) { size_t n = 0; for (; s[n]; n++) if (!((s[n] >= 'a' && s[n] <= 'z') || (s[n] >= '0' && s[n] <= '9') || strchr(extra, s[n]))) return false; return n >= least && n <= most; }
inline bool fits(const char* pattern, const std::vector<std::string>& w, int* number) { // w[0] is the name of the command
    size_t i = 1; for (const char* p = pattern; *p;) {
        const char* e = strchr(p, ' '); std::string t = e ? std::string(p, e) : std::string(p); p = e ? e + 1 : p + t.size(); if (i >= w.size()) return false; const std::string& v = w[i];
        if (t == "+") { for (; i < w.size(); i++) if (!plain(w[i].c_str(), 1, 24, "+-") || w[i][0] == '-') return false; return true; }
        if (t == "*") { if (!plain(v.c_str(), 1, 50, "+-.") || (v[0] == '-' && !(v.size() > 1 && v[1] >= '0' && v[1] <= '9'))) return false; }
        else if (t == "#") { if (!plain(v.c_str(), 1, 3, "") || (*number = atoi(v.c_str())) < 5 || *number > 300) return false; }
        else if (t != v) return false;
        i++; }
    return i == w.size();
}
inline bool parse(const char* s, Order* o, std::string* why) { // what a file says, so anything may be in it
    *o = Order(); auto no = [&](const std::string& t) { *why = t; return false; }; size_t n = strlen(s); if (n > 120) return no("too long"); std::string l; for (; *s; s++) { if ((unsigned char)*s < 32 || (unsigned char)*s > 126) return no("letters it does not know"); l += (char)pad::lower(*s); }
    std::vector<std::string> w; for (size_t i = 0; i < l.size();) { size_t e = l.find(' ', i); if (e == l.npos) e = l.size(); if (e > i) w.push_back(l.substr(i, e - i)); i = e + 1; }
    bool yes = w.size() > 1 && w.back() == "--yes"; if (yes) w.pop_back(); if (w.empty()) return no("no command"); if (w[0][0] == '/') w[0].erase(0, 1); if (w.size() > 12) return no("too many words");
    for (size_t i = 0; i < w.size(); i++) { if (i) o->line += ' '; o->line += w[i]; if (i > 1) o->words += ' '; if (i) o->words += w[i]; }
    for (auto& r : RULES) if (w[0] == r.name && fits(r.words, w, &o->n)) {
        if (r.flags & YES && !yes) return no("it puts away or replaces something that was saved. If that is meant: " + o->line + " --yes");
        if (r.where == SET) { size_t d = w[1].find('.'); if (d == w[1].npos) return no("set <addon>.<setting> <value>"); o->addon = w[1].substr(0, d); o->key = w[1].substr(d + 1); o->value = w[2]; if (!settable(o->addon.c_str())) return no("settings of perf, looks, watch and status only"); if (!plain(o->key.c_str(), 1, 24, "") || !plain(o->value.c_str(), 1, 12, "-.") || o->value.find_first_of("0123456789") == o->value.npos) return no("not a setting or a value"); }
        else if (r.where == UI && !o->n) o->n = 30;
        o->rule = &r; return true; }
    for (auto& r : REFUSED) if (!o->line.compare(0, strlen(r.start), r.start)) return no("not allowed, " + std::string(r.why)); return no("not on the list, so not allowed. tools/dev list shows it");
}
inline std::string list() { // for the tool
    std::string o; for (auto& r : RULES) { std::string l = r.name; if (*r.words) { l += ' '; for (const char* p = r.words; *p; p++) l += *p == '*' ? "<word>" : *p == '+' ? "<words>" : *p == '#' ? "<5 to 300>" : std::string(1, *p); } if (r.where == SET) l = "set <addon>.<setting> <value>"; if (r.flags & YES) l += " --yes"; if (r.flags & CALM) l += "   (not in a fight)"; if (r.flags & ALONE) l += "   (not in a sequence)"; if (r.where == SMALL) l += "   (only with the game's own controls)"; o += "line=" + l + "\n"; } return o;
}

// The answer to one command: the lines the one who does it writes from then on, until nothing more is to come
struct Job {
    enum { MOST = 400, MARGIN = 90000 }; unsigned id = 0; bool on = false, more = false; const Rule* rule = 0; std::string line, who, note; std::vector<std::string> lines; uint32_t last = 0, from = 0, limit = 0; int want = 0, got = 0; // more: it has said that there is more to come. want, got: results of a comparison. note: why it ended, if not by itself
    void begin(const Order& o, const char* whose, uint32_t t) { unsigned n = id + 1; *this = Job(); id = n; on = true; rule = o.rule; line = o.line; who = whose; from = last = t; limit = rule->secs * 1000u + o.n * 1000u; more = rule->where == UI || rule->where == SMALL; }
    void end(const char* why) { if (!on) return; on = false; note = why; }
    static bool has(const std::string& s, const char* w) { return s.find(w) != s.npos; }
    void longer(const std::string& s, const char* before, uint32_t t) { // "... 5 min 20 s": twice that, as pairs are taken again
        size_t p = s.find(before); if (p == s.npos) return; while (p && s[p - 1] >= '0' && s[p - 1] <= '9') p--; int m = 0, c = 0; if (sscanf(s.c_str() + p, "%d min %d s", &m, &c) == 2 && m >= 0 && m < 3000) { from = t; limit = (uint32_t)(m * 60 + c) * 2000u + MARGIN; } }
    void hear(const char* whose, const char* text, uint32_t t) { // a line of anybody
        if (!on || who != whose) return; std::string s; for (; *text && s.size() < 1500; text++) if ((unsigned char)*text >= 32) s += *text; if (lines.size() < MOST) lines.push_back(s); last = t; bool begins = false;
        if (!s.compare(0, 19, "Perf: counting for ")) begins = more = true, want = 0;
        else if (!s.compare(0, 16, "Perf: comparing ")) { begins = more = true; got = 0; want = 0; size_t e = s.find(" min "); if (e == s.npos) want = 9999, limit = 6 * 3600 * 1000; /* so many that it took more than one line */ else { for (size_t i = 0; i < e; i++) want += s[i] == ','; longer(s, " min ", t); } }
        else if (!s.compare(0, 6, "Perf: ") && has(s, " rounds of ")) { begins = more = true; want = 0; int n = 0, c = 0; if (sscanf(s.c_str(), "Perf: %d rounds of %d", &n, &c) == 2 && n > 0 && n < 1000 && c > 0 && c < 1000) { from = t; limit = (uint32_t)(n * c) * 2000u + MARGIN; } }
        if (begins || !more || rule->where == UI || rule->where == SMALL) return;
        if (rule->flags & LASTS) { if (want) { if (has(s, "For information only") || has(s, "stopped before the first pair")) got++; if (got >= want || has(s, "Perf: done.") || has(s, "stopped") || has(s, "giving up")) more = false; } else if (has(s, "long frames cost") || has(s, "so this ends") || has(s, "too few to say")) more = false; }
        else if (!s.compare(0, 6, "Perf: ")) more = false; // what "counting" had announced
    }
    void step(uint32_t t) { if (!on) return; if (rule->flags & SILENT || (!more && !lines.empty())) { if (t - last >= (uint32_t)rule->quiet) end(""); } else if (t - from >= limit) end(lines.empty() ? "no answer came in time" : "no more of the answer came in time"); }
};

// What was set before a sequence, as a file: one "addon.Key=value" a line, "mode=0", and "end", without which it is only half there
struct Kept { std::string addon, key, value; };
inline std::string keep(const std::vector<Kept>& k, int mode) { std::string o; for (auto& x : k) o += x.addon + "." + x.key + "=" + x.value + "\n"; return o + "mode=" + std::to_string(mode) + "\nend\n"; }
inline bool kept(const std::string& t, std::vector<Kept>* k, int* mode) {
    k->clear(); *mode = -1; bool whole = false; if (t.size() > 65536) return false;
    for (size_t a = 0; a < t.size() && !whole;) { size_t e = t.find('\n', a); if (e == t.npos) return false; std::string l = t.substr(a, e - a); a = e + 1; if (!l.empty() && l.back() == '\r') l.pop_back(); if (l == "end") { whole = true; continue; }
        if (l == "mode=0" || l == "mode=2") { *mode = l[5] - '0'; continue; } size_t d = l.find('.'), q = l.find('='); if (d == l.npos || q == l.npos || d > q) return false; Kept x = {l.substr(0, d), l.substr(d + 1, q - d - 1), l.substr(q + 1)}; if (!settable(x.addon.c_str())) return false; k->push_back(x); }
    return whole;
}

// Whoever plays: is this a moment in which something may change?
struct Facts { bool world = false, login = false, front = false, moving = false, typing = false, pointer = false; int screen = 0, mode = 0, fight = -1, window = -1; uint32_t padAt = 0; bool padUsed = false; }; // fight, window (one of the game's own is open): -1 nobody knows. padAt: when the controller was used last, if ever.
inline bool covered(const Facts& f) { return f.window < 0 ? f.pointer : f.window > 0; } // a pointer alone is no window, but as long as nobody can tell it may stand for one
inline const char* unseen(const Facts& f) { return !f.world ? "no character is in the world" : !f.front ? "the game is not in front" : 0; } // why there can be no picture of the game: nothing of the login or the account may be in it, and nothing of the desktop
inline const char* uncalm(const Facts& f) { return !f.world ? "no character is in the world" : !f.front ? "the game is not in front, so a fight could not be seen" : f.fight < 0 ? "it is not known whether there is a fight; the interface says so within some seconds" : f.fight ? "not in a fight" : 0; }
}
