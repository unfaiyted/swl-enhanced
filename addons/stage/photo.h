// A picture for the developer's own eyes, tools/dev shot: what may be asked for, and what is covered before anything is written. No Windows calls, so it is tested natively. docs/stage.md
#pragma once
#include <stdio.h>
#include <string.h>
#include <string>
#include <vector>
namespace photo {
struct Ask { std::string name; int x = 0, y = 0, w = 1000, h = 1000; bool half = false; }; // the part in thousandths of the picture
inline const char* named(const char* s) { int n = 0; for (; s[n]; n++) if (!((s[n] >= 'a' && s[n] <= 'z') || (s[n] >= '0' && s[n] <= '9') || (s[n] == '-' && n))) n = 99; return n && n <= 48 ? 0 : "a name of small letters, digits and -"; } // 0: a good name for a file
inline const char* parse(const char* s, Ask* a) { // "name [part x y wide high] [half]". 0, or why not
    *a = Ask(); size_t n = strcspn(s, " "); if (n > 60) return "a name of small letters, digits and -"; a->name.assign(s, n); if (const char* no = named(a->name.c_str())) return no; s += n;
    if (!strncmp(s, " part ", 6)) { int k = 0; if (sscanf(s + 6, "%4d %4d %4d %4d%n", &a->x, &a->y, &a->w, &a->h, &k) != 4) return "a part is four numbers"; s += 6 + k; if (a->x < 0 || a->y < 0 || a->w < 10 || a->h < 10 || a->x + a->w > 1000 || a->y + a->h > 1000) return "the part has to lie in the picture: left, top, width, height in thousandths, at least 10 wide and high"; }
    if (!strcmp(s, " half")) { a->half = true; s += 5; } return *s ? "name [part x y wide high] [half]" : 0;
}
// bgr: three bytes a dot, no gaps, the top row first. area: left, top, right, bottom in 1/10000; all 0 covers nothing
inline bool cover(unsigned char* bgr, unsigned w, unsigned h, const int* area) {
    if (area[2] <= area[0] || area[3] <= area[1]) return false; int more = (int)h / 100 + 2; auto at = [&](int v, unsigned of, int add) { long long p = (long long)v * of / 10000 + add; return (unsigned)(p < 0 ? 0 : p > (long long)of ? of : p); };
    unsigned l = at(area[0], w, -more), t = at(area[1], h, -more), r = at(area[2], w, more), b = at(area[3], h, more); for (unsigned y = t; y < b; y++) memset(bgr + ((size_t)y * w + l) * 3, 48, (size_t)(r - l) * 3); return true;
}
inline void cut(std::vector<unsigned char>& p, unsigned* w, unsigned* h, const Ask& a) { // the part, then half the size. In place: what is written always lies before what is still to be read
    unsigned W = *w, l = W * a.x / 1000, t = *h * a.y / 1000, cw = W * a.w / 1000, ch = *h * a.h / 1000; if (!cw) cw = 1; if (!ch) ch = 1; if (cw != W || ch != *h) for (unsigned y = 0; y < ch; y++) memmove(&p[(size_t)y * cw * 3], &p[((size_t)(t + y) * W + l) * 3], (size_t)cw * 3);
    if (a.half && cw > 1 && ch > 1) { unsigned nw = cw / 2, nh = ch / 2; for (unsigned y = 0; y < nh; y++) for (unsigned x = 0; x < nw; x++) for (int c = 0; c < 3; c++) { size_t o = ((size_t)y * 2 * cw + x * 2) * 3 + c; p[((size_t)y * nw + x) * 3 + c] = (p[o] + p[o + 3] + p[o + (size_t)cw * 3] + p[o + (size_t)cw * 3 + 3] + 2) / 4; } cw = nw; ch = nh; }
    *w = cw; *h = ch; p.resize((size_t)cw * ch * 3);
}
}
