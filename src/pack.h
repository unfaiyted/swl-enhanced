// Writing a zip: deflate with the fixed codes, for texts of a few MB. No Windows calls. The other way round is unzip.h. Test: test/sieve_test.cpp
#pragma once
#include <stdint.h>
#include <string>
#include <vector>
namespace pack {
typedef std::string S;
struct Bits { S o; uint32_t b = 0; int n = 0; void put(uint32_t v, int k) { b |= v << n; n += k; while (n >= 8) { o += (char)b; b >>= 8; n -= 8; } } void code(uint32_t v, int k) { uint32_t r = 0; for (int i = 0; i < k; i++) r |= (v >> i & 1) << (k - 1 - i); put(r, k); } void end() { if (n) put(0, 8 - n); } };
inline S deflate(const S& d) {
    static const uint16_t base[] = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258}, away[] = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577}; static const uint8_t more[] = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0};
    Bits w; w.put(3, 2 + 1); /* the last block, fixed codes */ const size_t n = d.size(); std::vector<int> head(1 << 15, -1), prev(1 << 15, -1); auto at = [&](size_t i) { return (uint8_t)d[i]; }; auto key = [&](size_t i) { return ((at(i) << 10) ^ (at(i + 1) << 5) ^ at(i + 2)) & 0x7FFF; }; auto keep = [&](size_t i) { if (i + 2 < n) { const int k = key(i); prev[i & 0x7FFF] = head[k]; head[k] = (int)i; } };
    auto sym = [&](int y) { if (y < 144) w.code(0x30 + y, 8); else if (y < 256) w.code(0x190 + y - 144, 9); else if (y < 280) w.code(y - 256, 7); else w.code(0xC0 + y - 280, 8); };
    for (size_t i = 0; i < n;) { size_t best = 0, from = 0; if (i + 2 < n) { int c = head[key(i)]; for (int tries = 0; c >= 0 && i - c <= 32768 && tries < 48; tries++) { size_t l = 0; while (l < 258 && i + l < n && d[c + l] == d[i + l]) l++; if (l > best) { best = l; from = i - c; if (l == 258) break; } const int p = prev[c & 0x7FFF]; if (p >= c) break; c = p; } }
        if (best < 3) { sym(at(i)); keep(i++); continue; } int k = 28; while (base[k] > best) k--; sym(257 + k); w.put((uint32_t)(best - base[k]), more[k]); int a = 29; while (away[a] > from) a--; w.code(a, 5); w.put((uint32_t)(from - away[a]), a < 2 ? 0 : a / 2 - 1); for (; best; best--) keep(i++); }
    sym(256); w.end(); return w.o; }
inline uint32_t crc(const S& d) { static uint32_t t[256]; if (!t[1]) for (uint32_t i = 0; i < 256; i++) { uint32_t c = i; for (int k = 0; k < 8; k++) c = c >> 1 ^ (c & 1 ? 0xEDB88320u : 0); t[i] = c; } uint32_t c = ~0u; for (char x : d) c = t[(c ^ (uint8_t)x) & 255] ^ c >> 8; return ~c; }
struct File { S name, data; };
inline S zip(const std::vector<File>& files, const S& top, uint32_t when) { // when: date and time as DOS had them
    S o, list; auto u2 = [](S& s, uint32_t v) { s += (char)v; s += (char)(v >> 8); }; auto u4 = [&](S& s, uint32_t v) { u2(s, v & 0xFFFF); u2(s, v >> 16); }; for (const File& f : files) { const S name = top + "/" + f.name, d = deflate(f.data); const bool small = d.size() < f.data.size(); const S& body = small ? d : f.data; const uint32_t at = (uint32_t)o.size();
        auto facts = [&](S& s) { u2(s, 20); u2(s, 0); u2(s, small ? 8 : 0); u4(s, when); u4(s, crc(f.data)); u4(s, (uint32_t)body.size()); u4(s, (uint32_t)f.data.size()); u2(s, (uint32_t)name.size()); u2(s, 0); }; u4(o, 0x04034b50); facts(o); o += name; o += body; u4(list, 0x02014b50); u2(list, 20); facts(list); u2(list, 0); u2(list, 0); u2(list, 0); u4(list, 0); u4(list, at); list += name; }
    const uint32_t at = (uint32_t)o.size(); o += list; u4(o, 0x06054b50); u2(o, 0); u2(o, 0); u2(o, (uint32_t)files.size()); u2(o, (uint32_t)files.size()); u4(o, (uint32_t)list.size()); u4(o, at); u2(o, 0); return o; }
}
