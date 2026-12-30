// missed.txt: the shaders the client had to make itself although `shipped` or `ready` was on, a line for each, so that somebody can send them to us and tools/shaderkeys can put them into keys.h. No Windows, so ./build.sh test can check it.
// Only what the shader is (numbers that say which options are set), the zone, how long it took. Not when, not who.
#pragma once
#include "ready.h"
namespace made {
struct Missed { std::string name; int kind = 0; U layout = 0; U8 key[KEY] = {}; int zone = 0; U us = 0; bool play = false, draws = false, known = false, many = false; }; // play: not in a loading screen; draws: the drawing waited for it; known: `ready` had it on its list but had not come to it; many: for many things at once
enum { LINES = 4000 }; // more than that nobody needs to send
static const char MISSED[] = "swlpad shaders 1\r\n# Shaders the game had to make itself while \"shipped\" or \"ready\" was on. If you send us this file, the next version can make them beforehand for everybody.\r\n# object, stage, layout of the options, options, zone, milliseconds, play or loading, drawing (it waited) or beside, known or new, single or many. No names, no times, nothing about you but the zones you were in.\r\n";
inline std::string line(const Missed& m) {
    std::string s = m.name + (m.kind == PS ? " PS " : " VS "); char b[80]; snprintf(b, sizeof b, "%08X ", m.layout); s += b; for (U8 c : m.key) { snprintf(b, sizeof b, "%02X", c); s += b; } snprintf(b, sizeof b, " %d %u.%u %s %s %s %s\r\n", m.zone, m.us / 1000, m.us / 100 % 10, m.play ? "play" : "loading", m.draws ? "drawing" : "beside", m.known ? "known" : "new", m.many ? "many" : "single"); return s + b;
}
// Which shaders does the file name already? each(id). Returns the number of lines; a line that is not ours counts, too, but nothing is made of it
template <class F> int missed(const std::string& t, F each) {
    int n = 0; for (size_t i = 0; i < t.size();) { size_t e = t.find('\n', i); if (e == t.npos) e = t.size(); std::string l = t.substr(i, e - i); i = e + 1; n++; char name[36], stage[3], hex[65]; U layout; if (l.size() > 300 || sscanf(l.c_str(), "%35s %2s %8x %64s", name, stage, &layout, hex) != 4 || strlen(hex) != 64 || (strcmp(stage, "PS") && strcmp(stage, "VS"))) continue;
        U8 key[KEY]; bool ok = true; for (int k = 0; k < KEY; k++) { U v; ok = ok && isxdigit((U8)hex[k * 2]) && isxdigit((U8)hex[k * 2 + 1]) && sscanf(hex + k * 2, "%2x", &v) == 1; if (ok) key[k] = (U8)v; } if (ok) each(id(name, *stage == 'P' ? PS : VS, key)); } return n;
}
}
