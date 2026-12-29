// addons/perf/unpack.h: which pictures, how many sizes, the pixels of a TGA, and the list of the work in hand
#include "../addons/perf/unpack.h"
#include <stdio.h>
#include <random>
#include <vector>
static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL unpack: %s\n", w); } }
int main() {
    using namespace unpack;
    ck("the list is in order, each once", std::adjacent_find(std::begin(KNOWN), std::end(KNOWN), [](unsigned a, unsigned b) { return a >= b; }) == std::end(KNOWN));
    ck("which", wanted(GROUND, 1) && wanted(TEXTURE, KNOWN[0]) && wanted(TEXTURE, KNOWN[49]) && !wanted(TEXTURE, KNOWN[0] + 1) && !wanted(1010217, KNOWN[0]));
    ck("steps", steps(1, 1) == 1 && steps(256, 256) == 9 && steps(1024, 4) == 11 && steps(100, 60) == 7);
    { Plan p = plan(9, true, 5, 2, 0); ck("in full, nothing left out for this use", p.asked == 9 && p.sizes == 9 && p.small == 5 && !p.first); p = plan(9, true, 0, 2, 0); ck("two left out", p.asked == 7 && p.sizes == 7 && p.first == 2);
      p = plan(9, false, 0, 2, 0); ck("far away", p.asked == 5 && p.sizes == 5 && p.first == 4); p = plan(3, true, 0, 0, 0); ck("a tiny one", p.sizes == 3 && p.small == 3 && !p.first); p = plan(6, true, 0, 4, 0); ck("never fewer than the small version", p.asked == 2 && p.sizes == 5 && p.first == 1); }
    { auto head = [](int type, int w, int h, int bits, int flags) { std::vector<U8> v(18); v[2] = type; v[12] = w; v[13] = w >> 8; v[14] = h; v[15] = h >> 8; v[16] = bits; v[17] = flags; return v; }; auto ok = [&](int type, int w, int h, int bits) { return tga(head(type, w, h, bits, 0).data()).ok; };
      ck("TGA for us", ok(2, 256, 64, 24) && ok(2, 4096, 1, 32) && ok(3, 8, 8, 8)); ck("TGA not for us", !ok(10, 256, 64, 24) && !ok(2, 300, 64, 24) && !ok(2, 0, 64, 24) && !ok(2, 8192, 64, 24) && !ok(2, 64, 64, 16) && !ok(3, 8, 8, 24) && !ok(1, 8, 8, 8)); auto c = head(2, 8, 8, 24, 0); c[1] = 1; ck("a table of colours", !tga(c.data()).ok);
      bool same = true; for (int bits : {8, 24, 32}) for (int flags : {0, 0x10, 0x20, 0x30}) { const int W = 4, H = 2, e = bits / 8; auto v = head(bits == 8 ? 3 : 2, W, H, bits, flags); v[0] = 3; v.resize(18 + 3); for (int i = 0; i < W * H * e; i++) v.push_back(i + 1); Tga t = tga(v.data()); std::vector<U8> o(W * H * wide(t)); pixels(v.data(), t, o.data()); same &= t.ok && t.start == 21;
          for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { const U8* p = &v[21 + ((flags & 0x20 ? y : H - 1 - y) * W + (flags & 0x10 ? W - 1 - x : x)) * e]; const U8* q = &o[(y * W + x) * wide(t)]; same &= e == 1 ? *q == *p : q[0] == p[2] && q[1] == p[1] && q[2] == p[0] && q[3] == (e == 4 ? p[3] : 0xFF); } }
      ck("the pixels, whichever corner comes first", same); }
    { Slots s; int a[3]; ck("too large", s.add(a, s.most, 0) < 0 && !s.bytes); int x = s.add(a, 10, 1), y = s.add(a + 1, 20, 2); ck("found", s.find(a) == x && s.find(a + 1) == y && s.find(a + 2) < 0 && s.bytes == 30); ck("the oldest first", s.next() == x && s.next() == y && s.next() < 0); ck("longest", s.longest(5) == 4);
      ck("dropped while a worker has it", !s.drop(x) && s.find(a) < 0 && s.bytes == 30); int z = s.add(a, 5, 3); ck("the same again beside it", z >= 0 && z != x && s.find(a) == z); ck("the worker throws it away", s.done(x)); s.gone(x); ck("ready", !s.done(y) && s.s[y].state == READY && s.drop(y)); s.gone(y); ck("dropped before its turn", s.drop(z)); s.gone(z); ck("empty", !s.bytes && s.next() < 0); }
    { std::mt19937 r(7); Slots s; std::vector<int> who(40), has(40); bool ok = true; int full = 0; for (int i = 0; i < 200000; i++) { int k = r() % 40; if (r() % 2) { int j = s.find(&who[k]); if (j < 0) { j = s.add(&who[k], r() % (20u << 20), i); if (j < 0) full++; } else if (s.drop(j)) s.gone(j); } else if (r() % 2) s.next(); else for (int j = 0; j < Slots::MANY; j++) if ((s.s[j].state == BUSY || s.s[j].state == LEFT) && r() % 2) { if (s.done(j)) s.gone(j); }
          unsigned b = 0; for (auto& x : s.s) if (x.state != FREE) b += x.bytes; ok &= b == s.bytes && b <= s.most; } ck("the sum is right and never over the limit", ok && full > 1000); }
    printf(g_bad ? "unpack: %d of %d wrong\n" : "unpack: all %d right\n", g_bad ? g_bad : g_n, g_n); return g_bad != 0;
}
