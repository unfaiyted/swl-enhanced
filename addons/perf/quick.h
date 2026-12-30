// The vertex shaders for many things at once hold the numbers of up to 584 of them in one array, and the compiler needs one to two seconds for that array alone. With 2 elements it needs some hundredths of that, and what comes out differs in five numbers only, all of them the size of the array.
// So: made with 2 and with 3 elements, the difference between the two says how each number grows, and the real size is put in. The check value inside is worked out anew. Then it is the same to the byte as made the slow way (test/readytwin.h: all that a computer has). Whatever looks different from that is made the slow way.
// Pure, without Windows, so ./build.sh test can check it.
#pragma once
#include "shipped.h"
namespace brief {
using namespace shipped; enum { FEW = 2, LARGE = 64 };
// A number, or some of them with + - * / and brackets: what a preprocessor leaves of a size. False: anything else
struct Sum { const char *p, *e; bool ok = true; int deep = 0; void space() { while (p < e && (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n')) p++; } bool is(char c) { space(); if (p < e && *p == c) { p++; return true; } return false; }
    long long one() { if (++deep > 50) ok = false; long long v = 0; if (!ok) return 0; if (is('(')) { v = all(); if (!is(')')) ok = false; } else { space(); if (p >= e || *p < '0' || *p > '9') { ok = false; return 0; } while (p < e && *p >= '0' && *p <= '9' && v < 1 << 24) v = v * 10 + *p++ - '0'; } deep--; return v; }
    long long part() { long long v = one(); while (ok) { if (is('*')) v *= one(); else if (is('/')) { long long d = one(); if (!d) { ok = false; return 0; } v /= d; } else break; if (v > 1 << 28 || v < -(1 << 28)) ok = false; } return v; }
    long long all() { long long v = part(); while (ok) { if (is('+')) v += part(); else if (is('-')) v -= part(); else break; } return v; } };
// The one large array declared in a preprocessed source: what stands between its brackets, and the value. False: none or several
inline bool array(const std::string& t, size_t& from, size_t& to, U& n) {
    int found = 0; for (size_t a = 0; (a = t.find('[', a)) != t.npos;) { size_t b = t.find(']', ++a); if (b == t.npos) break; Sum s = {t.data() + a, t.data() + b}; long long v = s.all(); s.space(); if (!s.ok || s.p != s.e || v <= LARGE) continue; size_t c = b + 1; while (c < t.size() && strchr(" \t\r\n", t[c]) && t[c]) c++; if (c >= t.size() || t[c] != ';' || v > 4096) return false; found++; from = a; to = b; n = (U)v; } return found == 1;
}
inline std::string with(const std::string& t, size_t from, size_t to, U n) { return t.substr(0, from) + std::to_string(n) + t.substr(to); }
// a and b: made with FEW and one more. Gives what n would have given
inline bool grow(const std::string& a, const std::string& b, U n, std::string& out) {
    if (a.size() != b.size() || a.size() < 44 || n <= FEW || memcmp(a.data(), b.data(), 4) || memcmp(a.data() + 20, b.data() + 20, 12)) return false; auto p = (const U8*)a.data(), q = (const U8*)b.data(); U parts = get(p + 28), size = (U)a.size(), step = 0; if (parts > 32 || 32 + parts * 4 > size || memcmp(p + 32, q + 32, parts * 4)) return false; out = a; auto o = (U8*)&out[0];
    for (int turn = 0; turn < 2; turn++) for (U i = 0; i < parts; i++) { U at = get(p + 32 + i * 4); if (at > size - 8) return false; U len = get(p + at + 4); if (len > size - 8 - at || len % 4 || memcmp(p + at, q + at, 8)) return false; bool code = !memcmp(p + at, "SHEX", 4), info = !memcmp(p + at, "RDEF", 4); if (code == (turn == 1)) continue; // first the code: how many registers one element takes
            for (U k = at + 8; k < at + 8 + len; k += 4) { U x = get(p + k), y = get(q + k), d = y - x; if (!d) continue; if (code) { if (step || !d || d > 64 || x > 4096) return false; step = d; } else if (!info || (d != 1 && d != step * 16 && d != step << 18)) return false; if (d == step << 18 && (x >> 16) + (unsigned long long)step * 4 * (n - FEW) > 0xFFFF) return false; U v = x + (n - FEW) * d; memcpy(o + k, &v, 4); } if (code && !step) return false; }
    U s[4]; check(o, size, s); memcpy(o + 4, s, 16); return step != 0;
}
}
