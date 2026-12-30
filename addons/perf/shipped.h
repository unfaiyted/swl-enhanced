// The file of ready-made shaders that comes with the client: how it is laid out, whether a shader in it is whole, and the check value the client works out for a source. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <string.h>
#include <stddef.h>
#include <stdio.h>
#include <string>
#include <vector>
#include <algorithm>
namespace shipped {
typedef unsigned char U8; typedef unsigned U; typedef unsigned long long U64;
enum { KEY = 32, MOST = 0x8000, VERSION = 0x21 }; // MOST: the client takes a longer one for a broken file
enum Kind { PS = 1, VS, GS, CS, DS, HS }; // as the client numbers them
static const int ORDER[6] = {VS, HS, DS, GS, PS, CS}; // in the file
// The stages whose source was changed after the file was made: the client refuses these, though they are right. file: the check value in the file; now: that of the source as it is installed; layout: the names and places of all options, for all three the same
struct Known { int kind; const char* source; U file, now; }; static const char NAME[] = "ModelColorPass"; enum : U { LAYOUT = 0xA8654CDB };
static const Known KNOWN[] = {{VS, "colp_model.vsh", 0xFD8FD00B, 0xF10A3A05}, {HS, "colp_model.hsh", 0x6322399E, 0x6FA7D390}, {DS, "colp_model.dsh", 0x91F9160E, 0x9D7CFC00}};
inline U get(const U8* p) { U v; memcpy(&v, p, 4); return v; }
inline U fnv(const void* p, size_t n, U h = 0x811C9DC5) { for (auto b = (const U8*)p; n--; b++) h = h * 0x1000193 ^ *b; return h; }
// Does this name of a source, or of what it includes, stay in the folder of the shaders? Subfolders are fine. Each part must be a plain name: nothing empty (so no slash in front either), no drive or stream, no dot or space at its end, which Windows would take off (so ".. " is a way up, too)
inline bool below(const std::string& name) {
    if (name.empty() || name.size() > 100) return false; for (size_t i = 0; i <= name.size();) { size_t e = name.find_first_of("/\\", i); if (e == name.npos) e = name.size(); if (e == i || name[e - 1] == '.' || name[e - 1] == ' ') return false; i = e + 1; } for (char c : name) if ((unsigned char)c < 32 || strchr(":*?\"<>|", c)) return false; return true;
}
// As the client does it: over the pieces between line ends and tabs, then the same of every file it includes
template <class Read> bool source(const std::string& name, Read read, U& out, int deep = 0) { // read(name, text): false if there is no such file
    std::string t; if (deep > 8 || !read(name, t)) return false; if (size_t z = t.find('\0'); z != t.npos) t.resize(z); U h = 0xDEADF00D; auto cut = [](char c) { return c == '\r' || c == '\n' || c == '\t'; };
    for (size_t i = 0; i < t.size();) { if (cut(t[i])) { i++; continue; } size_t e = i; while (e < t.size() && !cut(t[e])) e++; U two[2] = {h, fnv(t.data() + i, e - i)}; h = fnv(two, 8); i = e; }
    for (size_t at = 0; (at = t.find("#include", at)) != t.npos;) { size_t a = t.find('"', at), b = a == t.npos ? a : t.find('"', a + 1); if (b == t.npos) return false; U v; if (!source(t.substr(a + 1, b - a - 1), read, v, deep + 1)) return false; h ^= v; at = b; } out = h; return true;
}
// The check value inside a compiled shader: MD5 with its own way of ending
inline void md5(U* s, const U8* p) {
    static const U K[64] = {0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
        0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391};
    static const U8 R[4][4] = {{7, 12, 17, 22}, {5, 9, 14, 20}, {4, 11, 16, 23}, {6, 10, 15, 21}}; U a = s[0], b = s[1], c = s[2], d = s[3];
    for (int i = 0; i < 64; i++) { U f; int g; switch (i / 16) { case 0: f = (b & c) | (~b & d); g = i; break; case 1: f = (d & b) | (~d & c); g = (5 * i + 1) & 15; break; case 2: f = b ^ c ^ d; g = (3 * i + 5) & 15; break; default: f = c ^ (b | ~d); g = 7 * i & 15; } f += a + K[i] + get(p + g * 4); int r = R[i / 16][i % 4]; a = d; d = c; c = b; b += f << r | f >> (32 - r); }
    s[0] += a; s[1] += b; s[2] += c; s[3] += d;
}
inline void check(const U8* code, U n, U out[4]) { // over everything behind the value itself
    const U8* p = code + 20; n -= 20; U s[4] = {0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476}, bits = n * 8, last = bits >> 2 | 1, left = n & 63; for (U i = 0; i + 64 <= n; i += 64) md5(s, p + i); p += n - left; U8 b[64] = {};
    if (left >= 56) { memcpy(b, p, left); b[left] = 0x80; md5(s, b); memset(b, 0, 64); } else { memcpy(b + 4, p, left); b[4 + left] = 0x80; } memcpy(b, &bits, 4); memcpy(b + 60, &last, 4); md5(s, b); memcpy(out, s, 16);
}
inline bool whole(const U8* p, U n, int kind) { // a compiled shader of this kind for shader model 5.0, complete and unchanged
    if (n < 44 || n > MOST || memcmp(p, "DXBC", 4) || get(p + 20) != 1 || get(p + 24) != n) return false; U parts = get(p + 28); if (!parts || parts > 32 || 32 + parts * 4 > n) return false; bool code = false; static const int TYPE[7] = {-1, 0, 1, 2, 5, 4, 3}; if (kind < 1 || kind > 6) return false;
    for (U i = 0; i < parts; i++) { U at = get(p + 32 + i * 4); if (at > n - 8 || get(p + at + 4) > n - 8 - at) return false; if (!memcmp(p + at, "SHEX", 4) || !memcmp(p + at, "SHDR", 4)) { if (get(p + at + 4) < 8) return false; U v = get(p + at + 8); code = (v & 0xFF) == 0x50 && (int)(v >> 16) == TYPE[kind]; } }
    U s[4]; if (!code) return false; check(p, n, s); return !memcmp(s, p + 4, 16);
}
// Where everything is. A shader in the file is its key, its length and its code; `at` is where the key begins
struct Item { U64 h; U at, len : 31, fits : 1; bool operator<(const Item& o) const { return h < o.h; } }; // fits: the client takes its group from the file, so if it is missing, it was given back (shaderroom)
struct Option { std::string name; U8 at, n; }; // its first bit in the key and how many
struct Stage { std::string name; int kind; U file, layout, first, end, count; std::vector<Option> options; std::string source; U now = 0; bool dx9 = false; }; // first, end: where its shaders lie in the file. source, now, dx9: from the client, the name of its source, the check value as that is installed, and a byte of the object
inline U64 id(const char* name, int kind, const void* key) { U64 h = 0xCBF29CE484222325ull ^ kind; auto more = [&](const U8* p, size_t n) { while (n--) h = (h ^ *p++) * 0x100000001B3ull; }; more((const U8*)name, strlen(name)); more((const U8*)key, KEY); return h ^ h >> 29; }
struct Index { std::vector<Stage> stages; std::vector<Item> items; bool whole = false; std::vector<Option> shared; // shared: the options all stages have
    const Stage* stage(const std::string& name, int kind) const { for (auto& s : stages) if (s.name == name && s.kind == kind) return &s; return 0; }
    Item* find(U64 h) { auto i = std::lower_bound(items.begin(), items.end(), h, [](const Item& a, U64 b) { return a.h < b; }); return i != items.end() && i->h == h && (i + 1 == items.end() || (i + 1)->h != h) ? &*i : 0; } // two alike: neither
};
// file.read(at, to, n): false if it cannot; file.size(). all: every stage, otherwise it stops after the known ones, which come first. False: not as expected, nothing in out may be used
template <class File> bool index(File& file, Index& out, bool all, const volatile long* stop = 0) {
    out = {}; U at = 0, size = file.size(); U8 b[300]; bool ok = true; auto take = [&](void* p, U n) { ok = ok && n <= size && at <= size - n && file.read(at, p, n); at += n; if (!ok) memset(p, 0, n); return ok; }; auto word = [&] { U v = 0; take(&v, 4); return v; };
    std::vector<Option> had; auto options = [&](U h) { had.clear(); unsigned short n = 0; take(&n, 2); if (n > 400) ok = false; for (int i = 0; ok && i < n; i++) { U l = word(); if (l > 200) { ok = false; break; } take(b, l + 2); had.push_back({std::string((char*)b, l), b[l], b[l + 1]}); h = fnv(b, l + 2, h * 31 + l); } return h; };
    word(); if (word() != get((const U8*)"SHCA") || word() != VERSION) return false; U global = options(0x811C9DC5), objects = word(); if (!ok || objects > 400) return false; out.shared = had;
    for (U o = 0; o < objects; o++) { U l = word(); if (!ok || l > 200 || !take(b, l)) return false; std::string name((char*)b, l);
        for (int kind : ORDER) { U file_ = word(); if (!ok) return false; if (!file_) continue; Stage s = {name, kind, file_, options(global), 0, 0, 0, {}}; s.options = had; s.count = word(); s.first = at; if (!ok || s.count > 200000) return false;
            for (U i = 0; i < s.count; i++) { U from = at; U8 e[KEY + 4]; if (!take(e, sizeof e) || (stop && *stop)) return false; U len = get(e + KEY); if (len > MOST || len > size - at) return false; at += len; out.items.push_back({id(name.c_str(), kind, e), from, len, 0}); }
            s.end = at; out.stages.push_back(s); if (!all && name == NAME && kind == DS) { std::sort(out.items.begin(), out.items.end()); return true; } } }
    out.whole = at == size; if (!all || !out.whole) return false; std::sort(out.items.begin(), out.items.end()); return true;
}
inline bool known(const Index& x) { // are the refused ones there, exactly as we know them?
    for (auto& k : KNOWN) { bool is = false; for (auto& s : x.stages) if (s.name == NAME && s.kind == k.kind) is = s.file == k.file && s.layout == LAYOUT && s.count; if (!is) return false; } return true;
}
}
