// The lines our chat window keeps, for each tab of the game's chat, and the two files our UI reads them from. No Windows calls, so test/history_test.cpp can check it; chat.h is the rest.
// A fight writes up to a hundred lines a second. They never push out what somebody has said: of a full tab the oldest line of the fight goes first. The UI (SwlPadLog.as) does the same with what it keeps.
#pragma once
#include <string.h>
#include <list>
#include <string>
#include <vector>
namespace history {
enum { KEEP = 120, FIGHT = 40, ALL = 600, NEWS = 40, PILE = 80 }; // lines of a tab, as many as our window shows; of these the latest lines of the fight, which do not go before older words; of all tabs; in chat.xml at least; that came since chatall.xml was written, then it is written again
static inline bool fights(const std::string& channel) { // the game's own report of every blow. All else is kept as something said to the player
    std::string c = channel; for (char& x : c) if (x >= 'A' && x <= 'Z') x += 32; for (const char* w : {"incoming", "outgoing", "combat", "damage", "kills"}) if (c.find(w) != c.npos) return true; return false;
}
static inline void quoted(std::string& o, const std::string& s) { for (char c : s) if (c == '&') o += "&amp;"; else if (c == '<') o += "&lt;"; else if (c == '"') o += "&quot;"; else o += c; }
struct Line { unsigned n; int tab; bool fight; std::string xml; }; // xml: made once, when the line comes
struct Tab { std::string name; int lines = 0, fight = 0; };
struct Lines {
    std::list<Line> all; std::vector<Tab> tabs; unsigned count = 0, whole = 0; // count: the number of the newest line. whole: of the newest one in chatall.xml, set by who has written it
    int tab(const std::string& name) { for (size_t i = 0; i < tabs.size(); i++) if (tabs[i].name == name) return (int)i; tabs.push_back({name}); return (int)tabs.size() - 1; }
    void drop(int tab, bool fight) { for (auto i = all.begin(); i != all.end(); ++i) if (i->tab == tab && (!fight || i->fight)) { tabs[i->tab].lines--; tabs[i->tab].fight -= i->fight; all.erase(i); return; } }
    void put(unsigned n, const std::string& name, const std::string& channel, std::string xml) {
        int t = tab(name); bool f = fights(channel); count = n; all.push_back({n, t, f, std::move(xml)}); Tab& a = tabs[t]; a.lines++; a.fight += f; if (a.lines > KEEP) drop(t, a.fight > FIGHT);
        if (all.size() > ALL) { int most = 0; for (size_t i = 0; i < tabs.size(); i++) if (tabs[i].fight > tabs[most].fight) most = (int)i; if (tabs[most].fight > FIGHT) drop(most, true); else { for (size_t i = 0; i < tabs.size(); i++) if (tabs[i].lines > tabs[most].lines) most = (int)i; drop(most, false); } } // from the fullest tab: a whisper in a quiet one stays
    }
    void add(const std::string& name, const std::string& channel, const std::string& from, const std::string& text, const char* at, const std::string& links) {
        std::string o; o.reserve(text.size() + links.size() + name.size() + channel.size() + from.size() + 80); unsigned n = count + 1; o = "<L n=\"" + std::to_string(n) + "\" w=\""; quoted(o, name); o += "\" c=\""; quoted(o, channel); o += "\" f=\""; quoted(o, from); o += "\" t=\""; quoted(o, text); o += "\" h=\""; quoted(o, at); if (!links.empty()) { o += "\" k=\""; quoted(o, links); } o += "\"/>\n"; put(n, name, channel, std::move(o));
    }
    std::string file(bool everything) { // chatall.xml has all, chat.xml what came since, and never fewer than the latest 40. "a": after this number nothing is missing in it but what is no longer kept. So a UI that has fallen behind reads chatall.xml and then has no gap
        unsigned after = everything ? 0 : whole; if (!everything && all.size() > NEWS) { auto i = all.end(); for (int k = 0; k < NEWS; k++) --i; if (i->n - 1 < after) after = i->n - 1; } else if (!everything) after = 0;
        std::string o = "<Chat a=\"" + std::to_string(after) + "\">\n"; auto from = all.end(); while (from != all.begin()) { auto b = std::prev(from); if (b->n <= after) break; from = b; } size_t room = 20; for (auto i = from; i != all.end(); ++i) room += i->xml.size(); o.reserve(room + 20); for (auto i = from; i != all.end(); ++i) o += i->xml; return o + "</Chat>\n";
    }
    bool piled() const { return count - whole >= PILE; }
};
}
