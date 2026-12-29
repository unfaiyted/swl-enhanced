// What an addon says about its settings: cards.ini, beside its options.ini. No Windows calls, so it can be tested natively. The format is described in docs/addons.md.
//   [Addon]        About=one line    Groups=names, with commas, in the order of the tabs
//   [<setting>]    Group=  Name=  About=  Notice=  Measured=  State=  Recommended=
// Everything is optional, and what is not known here is passed over: an older or newer file does no harm.
#pragma once
#include <string.h>
#include <string>
#include <vector>
namespace cards {
struct Card { std::string key, group, name, about, notice, measured, state, wanted; }; // wanted: the recommended value, empty: none
struct Cards {
    std::string about; std::vector<std::string> groups; std::vector<Card> all;
    const Card* find(const char* key) const { for (auto& c : all) if (same(c.key, key)) return &c; return 0; }
    static bool same(const std::string& a, const char* b) { size_t i = 0; for (; i < a.size() && b[i]; i++) if (low(a[i]) != low(b[i])) return false; return i == a.size() && !b[i]; }
    static char low(char c) { return c >= 'A' && c <= 'Z' ? (char)(c + 32) : c; }
};
enum { TEXT = 900, WORD = 40, GROUPS = 8, MOST = 128 }; // bytes of a text and of a name; how many groups, the rest goes to the last tab; how many settings
inline std::string cut(const char* a, const char* b, size_t most) { // without the spaces around it, and never in the middle of a letter
    while (a < b && (unsigned char)*a <= 32) a++; while (b > a && (unsigned char)b[-1] <= 32) b--; std::string s(a, b - a); if (s.size() <= most) return s;
    size_t n = most; while (n > 0 && ((unsigned char)s[n] & 0xC0) == 0x80) n--; s.resize(n); return s;
}
inline bool state(const std::string& s) { for (auto n : {"recommended", "nogain", "untested", "testing"}) if (s == n) return true; return false; }
inline Cards parse(const char* t) {
    Cards o; int in = -1; /* -1: nowhere, 0: the addon, 1: the last card */ if (!strncmp(t, "\xEF\xBB\xBF", 3)) t += 3;
    while (*t) {
        const char* e = t + strcspn(t, "\r\n"); const char* a = t; t = e + strspn(e, "\r\n"); while (a < e && (*a == ' ' || *a == '\t')) a++;
        if (a == e || *a == ';' || *a == '#') continue;
        if (*a == '[') { const char* z = (const char*)memchr(a, ']', e - a); in = -1; if (!z) continue; std::string n = cut(a + 1, z, WORD); if (n == "Addon") in = 0; else if (!n.empty() && o.all.size() < MOST) { Card c; c.key = n; o.all.push_back(c); in = 1; } continue; }
        const char* q = (const char*)memchr(a, '=', e - a); if (!q || in < 0) continue; std::string k = cut(a, q, WORD); q++;
        if (in == 0) { if (k == "About") o.about = cut(q, e, 200); else if (k == "Groups") while (q <= e) { const char* c = (const char*)memchr(q, ',', e - q); if (!c) c = e; std::string g = cut(q, c, WORD); if (!g.empty() && o.groups.size() < GROUPS) o.groups.push_back(g); q = c + 1; } continue; }
        Card& c = o.all.back();
        if (k == "Group") c.group = cut(q, e, WORD); else if (k == "Name") c.name = cut(q, e, 24); else if (k == "About") c.about = cut(q, e, TEXT); else if (k == "Notice") c.notice = cut(q, e, TEXT); else if (k == "Measured") c.measured = cut(q, e, TEXT);
        else if (k == "State") { c.state = cut(q, e, WORD); if (!state(c.state)) c.state.clear(); } else if (k == "Recommended") c.wanted = cut(q, e, 15);
    }
    for (auto& c : o.all) { bool known = c.group.empty(); for (auto& g : o.groups) known |= g == c.group; if (!known && o.groups.size() < GROUPS) o.groups.push_back(c.group); } // a group that is named nowhere else
    return o;
}
inline std::string xml(const std::string& s) { std::string t; for (char c : s) { if (c == '&') t += "&amp;"; else if (c == '<') t += "&lt;"; else if (c == '"') t += "&quot;"; else if ((unsigned char)c >= 32) t += c; } return t; }
}
