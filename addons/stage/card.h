// The director's card, docs/showcase.md: which scene, what to do, how it stands and what comes next. Drawn on the finished frame, after the pictures and films were taken from it. tools/shoot writes its words into card.txt, one "key=value" a line, UTF-8.
#pragma once
#include <stdio.h>
#include <string.h>
#include <string>
#include <vector>
#include "addon.h"
namespace card {
struct Words { char no[24], title[80], place[64], say[400], state[16], note[160], next[160]; int best, secs, from; }; // state: ready, change (to another way to play), away (to the list of characters), waits, records, saves, saved, busy, trouble. secs: how long it may be; from: seconds that lie before now already
struct Card { Words w = {}; bool on = false; unsigned began = 0; char was[16] = ""; };
inline void put(char* o, size_t cap, const std::string& v) { size_t n = v.size() < cap - 1 ? v.size() : cap - 1; while (n && n < v.size() && ((unsigned char)v[n] & 0xC0) == 0x80) n--; memcpy(o, v.data(), n); o[n] = 0; } // never half a letter
inline Words read(const std::string& t) {
    Words w = {}; for (size_t i = 0; i < t.size();) { size_t e = t.find('\n', i); if (e == t.npos) e = t.size(); std::string l = t.substr(i, e - i); i = e + 1; if (!l.empty() && l.back() == '\r') l.pop_back(); size_t q = l.find('='); if (q == l.npos) continue; std::string k = l.substr(0, q), v = l.substr(q + 1);
        if (k == "no") put(w.no, sizeof w.no, v); else if (k == "title") put(w.title, sizeof w.title, v); else if (k == "place") put(w.place, sizeof w.place, v); else if (k == "say") put(w.say, sizeof w.say, v); else if (k == "state") put(w.state, sizeof w.state, v); else if (k == "note") put(w.note, sizeof w.note, v); else if (k == "next") put(w.next, sizeof w.next, v); else if (k == "best") w.best = atoi(v.c_str()); else if (k == "secs") w.secs = atoi(v.c_str()); else if (k == "from") w.from = atoi(v.c_str()); }
    return w;
}
inline std::vector<std::string> wrap(const AddonCanvas* c, float size, float wide, const char* s, size_t most) {
    std::vector<std::string> o; std::string line; for (const char* p = s; *p;) { const char* e = strchr(p, ' '); std::string word = e ? std::string(p, e) : p, with = line.empty() ? word : line + " " + word; if (!line.empty() && c->textWidth(c, size, with.c_str()) > wide) { o.push_back(line); line = word; } else line = with; p = e ? e + 1 : p + strlen(p); }
    if (!line.empty()) o.push_back(line); if (o.size() > most) { o.resize(most); o.back() += " ..."; } return o;
}
inline std::vector<std::string> spread(const AddonCanvas* c, float size, float wide, const char* s) { // buttons and what they do, five spaces between them: none is cut in two
    std::vector<std::string> o; std::string all = s, line; for (size_t i = 0; i < all.size();) { size_t e = all.find("     ", i); std::string part = all.substr(i, e == all.npos ? e : e - i), with = line.empty() ? part : line + "     " + part; if (!line.empty() && c->textWidth(c, size, with.c_str()) > wide) { o.push_back(line); line = part; } else line = with; i = e == all.npos ? all.size() : e + 5; }
    if (!line.empty()) o.push_back(line); return o;
}
// Colours are those of our windows (ui/SwlPadArt.as): black, white, gold for what is asked, green for done.
enum : unsigned { GROUND = 0xE0000000, TEXT = 0xFFFFFFFF, SOFT = 0xFFD2D2D2, FAINT = 0xFFAAAAAA, GOLD = 0xFFFFD24A, COIN = 0xFFFFD98A, BAD = 0xFFFF8A7A, GOOD = 0xFF9BE3B0, RED = 0xFFE5483B, LINE = 0x50FFFFFF, TRACK = 0xFF444444 };
inline void draw(const AddonCanvas* c, Card& k, unsigned tick) {
    const Words& w = k.w; if (strcmp(k.was, w.state)) { strcpy(k.was, w.state); k.began = tick; } const float W = 560, X = 16, R = W - 16; auto is = [&](const char* s) { return !strcmp(w.state, s); };
    static std::string of; static float wideNo, wideBest; static std::vector<std::string> say, note, next; std::string all = std::string(w.say) + "|" + w.note + "|" + w.no + "|" + w.next; if (all != of) { of = all; say = wrap(c, 17, R - X, w.say, 5); note = wrap(c, 14, R - X - 16, w.note, 2); next = spread(c, 14, R - X, w.next); wideNo = c->textWidth(c, 14, w.no); wideBest = c->textWidth(c, 13, "one of the best"); } // measuring makes a font each time, so once for each text
    const bool rec = is("records"); int s = rec ? w.from + (int)((tick - k.began) / 1000) : 0; if (rec && s > w.secs) s = w.secs; float y = 42; const float H = y + say.size() * 22 + 8 + 26 + note.size() * 18 + (next.empty() ? 0 : next.size() * 18 + 10) + 6;
    c->panel(c, (c->width - W) / 2, 14, W, H); c->box(c, 0, 0, W, H, 5, GROUND); c->box(c, 0, 0, 3, H, 1, rec ? RED : is("saved") ? GOOD : is("trouble") ? BAD : GOLD);
    c->text(c, X, 11, 14, FAINT, w.no, 0); c->text(c, X + wideNo + 12, 9, 17, TEXT, w.title, 0); if (w.best) { c->box(c, R - wideBest - 13, 15, 7, 7, 3.5f, GOLD); c->text(c, R, 12, 13, COIN, "one of the best", 2); } else c->text(c, R, 12, 13, FAINT, w.place, 2); c->box(c, X, 34, R - X, 1, 0, LINE);
    for (auto& l : say) { c->text(c, X, y, 17, TEXT, l.c_str(), 0); y += 22; } y += 8;
    char t[64]; unsigned col = rec ? RED : is("saved") ? GOOD : is("trouble") ? BAD : is("waits") ? COIN : TEXT; if (rec) snprintf(t, sizeof t, "Recording  %d of %d s", s, w.secs); else snprintf(t, sizeof t, "%s", is("ready") ? "Ready" : is("change") ? "First change how you play" : is("away") ? "Not here" : is("waits") ? "Waiting for it to begin" : is("saves") ? "Saving" : is("saved") ? "Saved" : is("busy") ? "The tool plays this one" : is("trouble") ? "Not taken" : w.state);
    c->box(c, X, y + 5, 9, 9, 4.5f, col); c->text(c, X + 16, y, 16, col, t, 0); if (rec) { c->box(c, X + 200, y + 7, R - X - 200, 5, 2.5f, TRACK); if (w.secs > 0 && s > 0) c->box(c, X + 200, y + 7, (R - X - 200) * s / w.secs, 5, 2.5f, RED); } y += 26;
    for (auto& l : note) { c->text(c, X + 16, y - 2, 14, SOFT, l.c_str(), 0); y += 18; } y += 4; for (auto& l : next) { c->text(c, X, y, 14, COIN, l.c_str(), 0); y += 18; }
}
}
