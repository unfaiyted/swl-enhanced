// What is said in the chat, without its markup, and the links that were in it. Everything here was written by other players, so a link is only one if every part of it is exactly as the game's own client writes it
// (docs/chat-links.md); anything else is plain text. No part of the markup is handed on: only numbers, and the name and the letters of a build.
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <string>
#include <vector>
namespace links {
enum { LONGEST = 400, MOST = 6, CODE = 1000 }; // bytes of a line, links in it, letters of a build's code
struct Link { char kind; int from, size, back; uint32_t colour; std::string what; }; // i an item, b a build. from, size: its words in the line, in bytes; back: how many letters from its beginning to the end of the line, as Flash counts them. colour: what the sender's client gave it, 0 if none
static inline std::string plain(const std::string& s, std::vector<Link>* out = 0);
static inline bool hex(char c) { return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F'); }
static inline bool number(const char*& p, const char* e, int base, uint32_t* v) { // at least one digit, no sign, no more than 32 bits
    uint64_t n = 0; const char* s = p; for (; p < e && p - s < 10 && (base == 16 ? hex(*p) : *p >= '0' && *p <= '9'); p++) { n = n * base + (*p <= '9' ? *p - '0' : (*p | 32) - 'a' + 10); if (n > 0xFFFFFFFFu) return false; } *v = (uint32_t)n; return p > s; }
static inline bool starts(const std::string& s, const char* k) { return !s.compare(0, strlen(k), k); }
// "itemref://1/2/3/4/5/6/a:b:c:d/a:b:c:d/a:b:c:d", six decimal numbers and three keys of four: the 18 as decimal numbers. "buildref://name/code": the name and the code. Empty if it is anything else.
static inline std::string item(const std::string& href) {
    if (!starts(href, "itemref://")) return ""; const char *p = href.data() + 10, *e = href.data() + href.size(); std::string o; char n[16]; uint32_t v, all = 0;
    for (int i = 0; i < 18; i++) { if (i) { if (p >= e || *p != (i < 7 || (i - 6) % 4 == 0 ? '/' : ':')) return ""; p++; } if (!number(p, e, i < 6 ? 10 : 16, &v)) return ""; if (i < 3) all |= v; snprintf(n, sizeof n, i ? ",%u" : "%u", v); o += n; }
    return p == e && all ? o : "";
}
static inline std::string build(const std::string& href) {
    size_t m = href.find('/', 11); if (!starts(href, "buildref://") || m == std::string::npos || m == 11 || m > 11 + 120 || m + 1 >= href.size() || href.size() - m - 1 > CODE) return "";
    for (size_t i = 11; i < m; i++) if ((unsigned char)href[i] < 32 || href[i] == 127 || strchr("<>&\"|", href[i])) return ""; std::string name = plain(href.substr(11, m - 11)); if (name != href.substr(11, m - 11)) return ""; // letters that are none
    for (size_t i = m + 1; i < href.size(); i++) { char k = href[i]; if (!((k >= '0' && k <= '9') || (k >= 'a' && k <= 'z') || (k >= 'A' && k <= 'Z') || k == '+' || k == '=')) return ""; } return href.substr(11);
}
static inline std::string value(const std::string& tag, const char* name) { // of an attribute, with quotation marks of either kind (players keep links in script files of their own) or without
    std::string k = std::string(" ") + name + "="; size_t i = tag.find(k); if (i == std::string::npos) return ""; i += k.size(); if (i < tag.size() && (tag[i] == '"' || tag[i] == '\'')) { size_t e = tag.find(tag[i], i + 1); return e == std::string::npos ? "" : tag.substr(i + 1, e - i - 1); } size_t e = tag.find_first_of(" >", i); return tag.substr(i, e == std::string::npos ? e : e - i); }
static inline int letters(const std::string& s, size_t from) { int n = 0; for (size_t i = from; i < s.size(); i++) { unsigned char c = s[i]; if ((c & 0xC0) != 0x80) n += c >= 0xF0 ? 2 : 1; } return n; }

static inline std::string plain(const std::string& s, std::vector<Link>* out) { // no markup, no control characters, valid UTF-8
    std::string o; Link in = {}; bool on = false; if (out) out->clear(); size_t i = 0;
    for (; i < s.size() && o.size() < LONGEST;) {
        unsigned char c = s[i];
        if (c == '<') {
            size_t e = s.find('>', i); char a = i + 1 < s.size() ? s[i + 1] : 0;
            if (e != std::string::npos && (((a | 32) >= 'a' && (a | 32) <= 'z') || a == '/')) {
                std::string t = s.substr(i, e - i + 1); if ((a | 32) == 'b' && (t[2] | 32) == 'r') o += ' ';
                if (out && starts(t, "<a ")) { std::string h = value(t, "href"); in = {}; in.kind = 'i'; in.what = item(h); if (in.what.empty()) { in.kind = 'b'; in.what = build(h); } on = !in.what.empty(); in.from = (int)o.size(); }
                else if (on && starts(t, "<font ")) { std::string v = value(t, "color"); const char* p = v.data() + 1; uint32_t n; if (v.size() > 1 && v.size() < 8 && v[0] == '#' && number(p, v.data() + v.size(), 16, &n) && p == v.data() + v.size()) in.colour = n; }
                else if (on && t == "</a>") { on = false; in.size = (int)o.size() - in.from; bool named = in.size > 2 && o[in.from] == '[' && o.back() == ']';
                    if (!named && in.size > 0 && in.from && o[in.from - 1] == '[' && e + 1 < s.size() && s[e + 1] == ']' && o.size() < LONGEST) { in.from--; in.size += 2; named = true; } // the brackets around the link instead of in it; the last one is the next letter
                    if (named && out->size() < MOST) out->push_back(in); }
                i = e + 1; continue;
            }
        }
        if (c == '&') { static const struct { const char* k; char v; } E[] = {{"&lt;", '<'}, {"&gt;", '>'}, {"&amp;", '&'}, {"&quot;", '"'}, {"&apos;", '\''}, {"&nbsp;", ' '}}; bool was = false; for (auto& e : E) if (!s.compare(i, strlen(e.k), e.k)) { o += e.v; i += strlen(e.k); was = true; break; } if (was) continue; }
        if (c < 0x20 || c == 0x7F) { if (!o.empty() && o.back() != ' ') o += ' '; i++; continue; } if (c < 0x80) { o += c; i++; continue; }
        size_t n = c >= 0xC2 && c < 0xE0 ? 1 : (c & 0xF0) == 0xE0 ? 2 : c >= 0xF0 && c < 0xF5 ? 3 : 0; bool ok = n && i + n < s.size(); for (size_t k = 1; ok && k <= n; k++) ok = ((unsigned char)s[i + k] & 0xC0) == 0x80;
        if (ok) { o.append(s, i, n + 1); i += n + 1; } else { o += (char)(0xC0 | c >> 6); o += (char)(0x80 | (c & 0x3F)); i++; } // a lone byte: Latin-1
    }
    while (!o.empty() && o.back() == ' ') o.pop_back(); if (out) for (auto& l : *out) l.back = letters(o, l.from); return o;
}
// For the log, when a name in brackets has not become a link: how it was written, never what. Letters as x, digits as 9, words between the tags as ~. Empty if there is nothing to tell
static inline std::string shape(const std::string& s, size_t found) {
    size_t refs = 0; for (size_t i = 0; (i = s.find("ref://", i)) != std::string::npos; i++) refs++; if (refs <= found) { size_t a = s.find('['), b = a == std::string::npos ? a : s.find(']', a); return !refs && !found && b != std::string::npos && b > a + 3 && s.find('<') == std::string::npos ? "plain text, no link in it" : ""; }
    std::string o; bool in = false, word = false; for (size_t i = 0; i < s.size() && o.size() < 300; i++) { unsigned char c = s[i]; if (c == '<') in = true; bool keep = strchr("<>[]\"'=/:&;#", c) && c;
        if (in) { static const char* K[] = {"itemref://", "buildref://", "href", "font", "color", "style"}; bool was = false; for (auto k : K) if (!s.compare(i, strlen(k), k)) { o += k; i += strlen(k) - 1; was = true; break; } if (!was) o += keep || c == ' ' ? (char)c : c >= '0' && c <= '9' ? '9' : 'x'; word = false; }
        else if (strchr("[]<&", c) && c) { o += (char)c; word = false; } else if (!word) { o += '~'; word = true; }
        if (c == '>') in = false; } return o;
}
// For the UI: "i,<back>,<letters>,<colour>,<numbers>|b,...,<name>/<code>"
static inline std::string told(const std::string& text, const std::vector<Link>& a) {
    std::string o; char n[64]; for (auto& l : a) { snprintf(n, sizeof n, "%s%c,%d,%d,%u,", o.empty() ? "" : "|", l.kind, l.back, l.back - letters(text, l.from + l.size), l.colour); o += n + l.what; } return o;
}
}
