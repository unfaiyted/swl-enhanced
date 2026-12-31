// The game tells its interface the key of each of its commands, also a changed one, but only as a text for people: "Strg + Umschalt + Ä". Our UI passes these on, and here they are turned back into keys. The client takes the names from Windows, for the
// keyboard layout in use, and joins them by " + " in the order Ctrl, Shift, Alt, key; so the same names are asked for, and only a text that fits exactly one key counts. No Windows calls, so it can be tested natively; names.fill is given in core.cpp.
#pragma once
#include "keymap.h"
#include "settings.h"
namespace pad {
struct KeyNames {
    enum { LONG_ = 48 }; char16_t name[256][LONG_] = {}, mod[3][LONG_] = {}; // mod: Ctrl, Shift, Alt
    static bool extended(int vk) { return (vk >= 0x21 && vk <= 0x28) || vk == 0x2D || vk == 0x2E || vk == 0x6F || vk == 0x90; } // the keys for which the client asks for the name of the one beside the number pad
    static int begins(const char16_t* s, const char16_t* w) { int n = 0; while (w[n] && s[n] == w[n]) n++; return n && !w[n] ? n : 0; }
    static bool is(const char16_t* s, const char16_t* w) { int n = begins(s, w); return n && !s[n]; }
    int find(const char16_t* s) const { // 0: none, or it could be more than one
        if (s[0] == u'@') { char b[12] = {}; for (int i = 0; i < 11 && s[i + 1]; i++) b[i] = (char)s[i + 1]; int v = vkFromName(b); return v > 2 && v < 7 ? v : 0; } // a button of the mouse, which our UI has recognised
        for (int m = 0; m < 3; m++) if (is(s, mod[m])) return m == 0 ? 0xA2 : m == 1 ? 0xA0 : 0xA4;
        int found = 0; for (int vk = 8; vk < 0xE0; vk++) { if (!*vkName(vk) || (vk >= 0xA0 && vk <= 0xA5) || !is(s, name[vk])) continue; if (found) return 0; found = vk; } return found ? found : is(s, name[0xE2]) ? 0xE2 : 0; }
    int read(const char16_t* s, Bind* b) const { // 1: a key, 0: no key, -1: not understood
        *b = Bind(); if (!*s) return 0; bool* const is_[3] = {&b->ctrl, &b->shift, &b->alt};
        for (bool more = true; more;) { more = false; for (int m = 0; m < 3; m++) if (int n = begins(s, mod[m]); n && !*is_[m] && s[n] == u' ' && s[n + 1] == u'+' && s[n + 2] == u' ' && s[n + 3]) { *is_[m] = more = true; s += n + 3; } }
        b->vk = find(s); if (!b->vk) { *b = Bind(); return -1; } return 1; }
};
// "gamekeys <n> Toggle_Maps=M;Use_Potion=Tab": the keys of the game, whatever is not a plain letter as % and four hexadecimal digits. Returns how many of them are news, -1 if it is another line.
inline int parseGameKeys(const char* s, const KeyNames& names, GameKeys* g) {
    if (!(s = uiCommand(s, "gamekeys"))) return -1; int news = 0; while (*s && *s != '\r') {
        const char* id = s; while (*s && *s != '=' && *s != ';' && *s != '\r') s++; if (*s != '=') return news; int i = gameKey(id, s++ - id), n = 0; char16_t t[96]; bool bad = false;
        while (*s && *s != ';' && *s != '\r') { char16_t c = (unsigned char)*s++; if (c == '%') { unsigned v = 0; for (int k = 0; k < 4; k++, s++) { int d = lower(*s); d = d >= '0' && d <= '9' ? d - '0' : d >= 'a' && d <= 'f' ? d - 'a' + 10 : -1; if (d < 0) return news; v = v * 16 + d; } c = (char16_t)v; } if (n < 95 && c) t[n++] = c; else bad = true; }
        t[n] = 0; if (*s == ';') s++; if (i < 0) continue; Bind b; int r = bad ? -1 : names.read(t, &b); news += g->tell(i, r < 0 ? nullptr : &b); } return news;
}
// For the UI, in bar.xml: only what is not as the game comes. "?" is a key we could not read, "" none at all.
inline int gameKeysXml(const GameKeys& g, char* o, int cap) { int n = 0; *o = 0; for (int i = 0; i < GAMEMANY; i++) { Bind u; GameKeys::usual(i, &u); if (g.how[i] == GameKeys::USUAL || (g.how[i] == GameKeys::TOLD && GameKeys::same(u, g.key[i]))) continue; char k[40] = "?"; if (g.how[i] == GameKeys::TOLD) bindName(g.key[i], k, sizeof k); int l = snprintf(o + n, cap - n, "<V k=\"Keys.%s\" v=\"%s\"/>\n", kGame[i].id, k); if (l < 0 || l >= cap - n) { o[n] = 0; break; } n += l; } return n; }
}
