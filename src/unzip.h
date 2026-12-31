// Unpacking: deflate, and the zip of a release. No Windows calls. Everything read is checked against the end of what is there; whatever does not fit throws.
#pragma once
#include <stdint.h>
#include <string.h>
#include <algorithm>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>
typedef std::vector<uint8_t> Bytes;
struct Broken : std::runtime_error { using std::runtime_error::runtime_error; };
namespace unzip {
struct Source { const uint8_t* p; size_t n, at = 0; uint32_t bits = 0; int have = 0;
    int bit(int k) { while (have < k) { if (at >= n) throw Broken("cut off"); bits |= (uint32_t)p[at++] << have; have += 8; } const int v = (int)(bits & ((1u << k) - 1)); bits >>= k; have -= k; return v; } };
struct Code { uint16_t count[16] = {}, symbol[288] = {}; // canonical codes, one bit at a time: slow and simple, a release is 3 MB
    void make(const uint8_t* len, int n) { memset(count, 0, sizeof count); for (int i = 0; i < n; i++) count[len[i]]++; int left = 1; for (int l = 1; l < 16; l++) { left = left * 2 - count[l]; if (left < 0) throw Broken("a table with too many codes"); } uint16_t at[16] = {}; for (int l = 1; l < 15; l++) at[l + 1] = at[l] + count[l]; for (int i = 0; i < n; i++) if (len[i]) symbol[at[len[i]]++] = (uint16_t)i; }
    int read(Source& s) const { int code = 0, first = 0, index = 0; for (int l = 1; l < 16; l++) { code |= s.bit(1); const int c = count[l]; if (code - c < first) return symbol[index + (code - first)]; index += c; first = (first + c) << 1; code <<= 1; } throw Broken("a code that does not exist"); } };
inline Bytes inflate(const uint8_t* p, size_t n, size_t most) {
    static const uint16_t base[] = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258}, more[] = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0};
    static const uint16_t away[] = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577}, awayMore[] = {0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13};
    Source s{p, n}; Bytes o; bool last; do { last = s.bit(1); const int kind = s.bit(2);
        if (kind == 0) { s.bits = 0; s.have = 0; if (s.n - s.at < 4) throw Broken("cut off"); const size_t l = p[s.at] | p[s.at + 1] << 8, x = p[s.at + 2] | p[s.at + 3] << 8; s.at += 4; if (l != (~x & 0xFFFF)) throw Broken("a length that does not fit"); if (s.n - s.at < l) throw Broken("cut off"); if (o.size() + l > most) throw Broken("larger than it says"); o.insert(o.end(), p + s.at, p + s.at + l); s.at += l; continue; }
        if (kind == 3) throw Broken("an unknown kind of block"); Code a, d; uint8_t len[320] = {};
        if (kind == 1) { int i = 0; for (; i < 144; i++) len[i] = 8; for (; i < 256; i++) len[i] = 9; for (; i < 280; i++) len[i] = 7; for (; i < 288; i++) len[i] = 8; a.make(len, 288); for (i = 0; i < 30; i++) len[i] = 5; d.make(len, 30); }
        else { static const uint8_t order[] = {16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15}; const int na = s.bit(5) + 257, nd = s.bit(5) + 1, nc = s.bit(4) + 4; if (na > 286 || nd > 30) throw Broken("a table that is too long"); for (int i = 0; i < nc; i++) len[order[i]] = (uint8_t)s.bit(3); Code c; c.make(len, 19); memset(len, 0, sizeof len);
            for (int i = 0; i < na + nd;) { const int y = c.read(s); if (y < 16) { len[i++] = (uint8_t)y; continue; } int v = 0, k; if (y == 16) { if (!i) throw Broken("a repeat of nothing"); v = len[i - 1]; k = 3 + s.bit(2); } else k = y == 17 ? 3 + s.bit(3) : 11 + s.bit(7); if (i + k > na + nd) throw Broken("a table that is too long"); while (k--) len[i++] = (uint8_t)v; }
            if (!len[256]) throw Broken("no end"); uint8_t two[30] = {}; memcpy(two, len + na, nd); a.make(len, na); d.make(two, nd); }
        for (;;) { int y = a.read(s); if (y < 256) { if (o.size() >= most) throw Broken("larger than it says"); o.push_back((uint8_t)y); continue; } if (y == 256) break; y -= 257; if (y > 28) throw Broken("an unknown length"); const size_t l = base[y] + s.bit(more[y]); const int z = d.read(s); if (z > 29) throw Broken("an unknown distance"); const size_t b = away[z] + s.bit(awayMore[z]); if (b > o.size()) throw Broken("a copy from before the beginning"); if (o.size() + l > most) throw Broken("larger than it says"); const size_t from = o.size() - b; for (size_t i = 0; i < l; i++) o.push_back(o[from + i]); }
    } while (!last); return o;
}
inline uint32_t crc(const Bytes& d) { uint32_t c = ~0u; for (uint8_t x : d) { c ^= x; for (int i = 0; i < 8; i++) c = c >> 1 ^ (c & 1 ? 0xEDB88320u : 0); } return ~c; }
// May a file of this name be made? Only plain names below the folder it is unpacked into: no way up, no drive, no letters that mean something to Windows, and none of its devices
inline bool safe(const std::string& name) {
    if (name.empty() || name.size() > 200) return false; size_t from = 0; for (;;) { const size_t e = name.find('/', from); const std::string p = name.substr(from, e == std::string::npos ? e : e - from); if (p.empty() || p[0] == '.' || p.back() == '.' || p.back() == ' ') return false;
        for (char c : p) if (!((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || (c && strchr("._- ", c)))) return false; std::string s = p.substr(0, p.find('.')); while (!s.empty() && s.back() == ' ') s.pop_back(); /* "nul .txt" is one, too */ for (char& c : s) c |= 32; for (const char* d : {"con", "prn", "aux", "nul"}) if (s == d) return false; if (s.size() == 4 && (!s.compare(0, 3, "com") || !s.compare(0, 3, "lpt")) && s[3] >= '0' && s[3] <= '9') return false;
        if (e == std::string::npos) return true; from = e + 1; }
}
// All files of a zip whose names begin with <top>/, under their names after that. One that has any other name in it is refused as a whole
inline std::map<std::string, Bytes> files(const Bytes& z, const std::string& top) {
    auto u2 = [&](size_t o) { return (uint32_t)(z.at(o) | z.at(o + 1) << 8); }; auto u4 = [&](size_t o) { return u2(o) | u2(o + 2) << 16; }; if (z.size() < 22) throw Broken("no zip"); size_t e = z.size() - 22; for (const size_t stop = e > 65535 ? e - 65535 : 0; u4(e) != 0x06054b50; e--) if (e == stop) throw Broken("no zip");
    std::map<std::string, Bytes> r; const uint32_t n = u2(e + 10); size_t o = u4(e + 16); uint64_t all = 0; if (n > 2000) throw Broken("too many files");
    for (uint32_t i = 0; i < n; i++) { if (u4(o) != 0x02014b50) throw Broken("a damaged list of files"); const uint32_t flags = u2(o + 8), kind = u2(o + 10), sum = u4(o + 16), packed = u4(o + 20), size = u4(o + 24), l = u2(o + 28), mode = u4(o + 38) >> 16, at = u4(o + 42); if (o + 46 + l > z.size()) throw Broken("cut off"); std::string name(z.begin() + o + 46, z.begin() + o + 46 + l); o += 46 + l + u2(o + 30) + u2(o + 32);
        if (name.compare(0, top.size() + 1, top + "/")) throw Broken("a file outside its folder: refused"); name = name.substr(top.size() + 1); if (name.empty()) continue; const bool folder = name.back() == '/'; if (folder) name.pop_back(); if (!safe(name)) throw Broken("a file name that is not allowed: refused"); if (folder) continue; if ((mode & 0xF000) == 0xA000 || flags & 1) throw Broken("a link or a locked file: refused");
        for (auto& f : r) { std::string a = f.first, b = name; for (char& c : a) c |= 32; for (char& c : b) c |= 32; if (a == b) throw Broken("the same file twice: refused"); }
        if ((all += size) > 200u << 20) throw Broken("too large"); if (u4(at) != 0x04034b50) throw Broken("a damaged file"); const size_t d = (size_t)at + 30 + u2(at + 26) + u2(at + 28); if (d > z.size() || z.size() - d < packed) throw Broken("cut off");
        Bytes b; if (kind == 0) { if (packed != size) throw Broken("a damaged file"); b.assign(z.begin() + d, z.begin() + d + size); } else if (kind == 8) b = inflate(&z[0] + d, packed, size); else throw Broken("an unknown way of packing"); if (b.size() != size || crc(b) != sum) throw Broken("a damaged file"); r[name] = b; }
    return r;
}
}
