// Which textures are unpacked beforehand and what is needed for it. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <string.h>
#include <algorithm>
#include <iterator>
namespace unpack {
typedef unsigned char U8;
enum { GROUND = 1066603, TEXTURE = 1010004, SMALL = 5 }; // kinds of files. GROUND: which layer of the ground shows where, 256 x 256, always PNG. SMALL: the client keeps up to 5 of the smallest sizes when a thing is far away
// Of the other textures only 107 of 20,976 are not in the client's own format, and these 50 are large: height and relief pictures of walls, doors, stone and bark, and four drawings of 2048 x 2048. Each was looked at. What could be part of an effect (glows, clouds, silhouettes) is not here, so nothing that marks an attack on the ground can wait
static const unsigned KNOWN[] = {179771, 192876, 204878, 204890, 208910, 222576, 1109675, 3014903, 3060718, 3060743, 3151785, 3843300, 3844591, 3880420, 3880566, 3899932, 3941675, 4590580, 4601514, 4601551, 4601558, 4629929, 4653783, 4699727, 4805054, 4805888, 4836354, 4946189, 5542782, 5545165, 6159109, 6702859, 6862861, 7148878, 7173584, 7190947, 7378317, 7378325, 7378360, 7378362, 7378457, 7407244, 7579616, 9076088, 9228284, 9231756, 9231876, 9231879, 9231880, 9402375};
inline bool wanted(unsigned type, unsigned number) { return type == GROUND || (type == TEXTURE && std::binary_search(std::begin(KNOWN), std::end(KNOWN), number)); }
inline int steps(unsigned w, unsigned h) { int n = 1; for (unsigned m = w > h ? w : h; m > 1; m >>= 1) n++; return n; } // sizes down to 1 x 1
// What the client will ask for: how many sizes, from which on
struct Plan { int asked, sizes, small, first; }; // asked: the number it calls with; sizes: that many are made, after leaving out `first`; small: that many go into the small version
inline Plan plan(int all, bool full, unsigned use, unsigned less, int own) { // full: wanted in full. use, own: as the client notes them. less: sizes its settings leave out
    Plan p; int few = own ? own : SMALL; p.asked = !full ? few : use == 5 ? all : all - (int)less; p.small = all < SMALL ? all : SMALL; p.sizes = p.asked < p.small ? p.small : p.asked; p.first = all - p.sizes; return p;
}
// A TGA as the client reads it: only the plain kinds, without runs or a table of colours
struct Tga { int w, h, each; unsigned start; bool ok; }; // each: bytes of a pixel in the file; start: of the pixels, from the start of the header
inline Tga tga(const U8* h) { Tga t = {h[12] | h[13] << 8, h[14] | h[15] << 8, h[16] / 8, 18u + h[0], false}; auto two = [](int v) { return v > 0 && v <= 4096 && !(v & (v - 1)); }; t.ok = !h[1] && two(t.w) && two(t.h) && ((h[2] == 2 && (h[16] == 24 || h[16] == 32)) || (h[2] == 3 && h[16] == 8)); return t; }
inline int wide(const Tga& t) { return t.each == 1 ? 1 : 4; } // bytes of a pixel on the graphics card
inline void pixels(const U8* h, const Tga& t, U8* out) { // the upper row first, red before blue, and opaque if the file does not say
    const U8* from = h + t.start; int o = wide(t); bool up = !(h[17] & 0x20), left = h[17] & 0x10;
    for (int y = 0; y < t.h; y++) { const U8* s = from + (size_t)(up ? t.h - 1 - y : y) * t.w * t.each; U8* d = out + (size_t)y * t.w * o;
        if (t.each == 1) { if (!left) memcpy(d, s, t.w); else for (int x = 0; x < t.w; x++) d[x] = s[t.w - 1 - x]; continue; }
        for (int x = 0; x < t.w; x++, d += 4) { const U8* p = s + (size_t)(left ? t.w - 1 - x : x) * t.each; d[0] = p[2]; d[1] = p[1]; d[2] = p[0]; d[3] = t.each == 4 ? p[3] : 0xFF; } }
}
// What d3dx11 says of a picture (width, height, format and so on) stands in the first bytes of a PNG, but under Wine it unpacks the whole picture to say it, and then once more to make it. So the first picture of each sort is asked about, and for others of that sort only the size is put in.
inline unsigned crc(const U8* d, size_t n) { // as in a PNG
    static const struct Table { unsigned v[256]; Table() { for (unsigned i = 0; i < 256; i++) { unsigned c = i; for (int k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320u ^ c >> 1 : c >> 1; v[i] = c; } } } t; unsigned c = ~0u; while (n--) c = t.v[(c ^ *d++) & 0xFF] ^ c >> 8; return ~c;
}
struct Png { unsigned w, h; unsigned long long sort; bool ok; }; // sort: colours, depth, and which parts the file has in which order. ok: a file whose parts are all there up to the last one, each as its own check number says; for any other d3dx11 is asked
inline Png png(const U8* d, size_t n) {
    Png p = {}; auto word = [&](size_t i) { return (unsigned)d[i] << 24 | d[i + 1] << 16 | d[i + 2] << 8 | d[i + 3]; }; if (n < 57 || memcmp(d, "\x89PNG\r\n\x1a\n", 8) || word(8) != 13 || memcmp(d + 12, "IHDR", 4) || crc(d + 12, 17) != word(29)) return p;
    p.w = word(16); p.h = word(20); if (!p.w || !p.h || p.w > 16384 || p.h > 16384) return p; unsigned long long s = 1469598103934665603ull; auto add = [&](unsigned v) { s = (s ^ v) * 1099511628211ull; }; add(d[24] << 8 | d[25]); add(d[26] << 16 | d[27] << 8 | d[28]); unsigned last = 0; bool pixels = false;
    for (size_t i = 33; i + 12 <= n;) { unsigned l = word(i), t = word(i + 4); if (l > n - i - 12 || crc(d + i + 4, l + 4) != word(i + 8 + l)) return p; if (t != last) add(last = t); pixels |= t == 0x49444154 && l; if (t == 0x49454E44) { p.sort = s; p.ok = pixels; return p; } i += 12 + (size_t)l; }
    return p;
}
struct Sorts { // not safe between threads by itself
    enum { MANY = 16 }; struct One { unsigned long long sort; unsigned v[9]; } s[MANY]; int n = 0;
    bool tell(const Png& p, unsigned* v) const { if (p.ok) for (int i = 0; i < n; i++) if (s[i].sort == p.sort) { memcpy(v, s[i].v, sizeof s[i].v); v[0] = p.w; v[1] = p.h; return true; } return false; }
    void learn(const Png& p, const unsigned* v) { if (!p.ok || n >= MANY || v[0] != p.w || v[1] != p.h || v[2] != 1 || v[3] != 1 || v[4] != 1) return; for (int i = 0; i < n; i++) if (s[i].sort == p.sort) return; s[n].sort = p.sort; memcpy(s[n++].v, v, sizeof s[0].v); } // only plain ones: one picture, one size
};
// The work in hand. Not safe between threads by itself: the caller has a lock
enum State { FREE, WAITS, BUSY, READY, LEFT }; // LEFT: nobody wants it any more, but a worker still has it
struct Slots {
    enum { MANY = 16 }; struct Slot { State state; const void* who; unsigned bytes, seen; unsigned long long turn; double born; } s[MANY] = {}; unsigned long long turn = 0; unsigned bytes = 0, most = 48u << 20, round = 0;
    int find(const void* who) const { for (int i = 0; i < MANY; i++) if (s[i].state != FREE && s[i].state != LEFT && s[i].who == who) return i; return -1; }
    bool fits(unsigned b) const { return b <= most / 3 * 2; }
    int add(const void* who, unsigned b, double now) { if (!fits(b) || bytes + b > most) return -1; for (int i = 0; i < MANY; i++) if (s[i].state == FREE) { s[i] = {WAITS, who, b, round, ++turn, now}; bytes += b; return i; } return -1; }
    int next() { int k = -1; for (int i = 0; i < MANY; i++) if (s[i].state == WAITS && (k < 0 || s[i].turn < s[k].turn)) k = i; if (k >= 0) s[k].state = BUSY; return k; } // the oldest
    bool done(int i) { if (s[i].state == LEFT) return true; s[i].state = READY; return false; } // true: throw it away and call gone()
    bool drop(int i) { if (s[i].state == BUSY || s[i].state == LEFT) { s[i].state = LEFT; return false; } return true; } // true: throw it away and call gone(). Otherwise the worker does
    void gone(int i) { bytes -= s[i].bytes; s[i] = {}; }
    double longest(double now) const { double m = 0; for (auto& x : s) if ((x.state == BUSY || x.state == LEFT) && now - x.born > m) m = now - x.born; return m; } // of what a worker has in hand
};
}
