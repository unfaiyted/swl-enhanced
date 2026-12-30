// Shaders made beforehand (t_ready.h): the file we keep them in, the options in a key, and which others a known one will need. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <map>
#include "shipped.h"
#include "keys.h"
namespace made {
using namespace shipped;
// ---------- the options in a key: each has its place, counted in bits. Those of the stage lie behind the 32 bits that all shaders share ----------
enum { SHARED = 32 };
inline U bits(const U8* key, U at, U n) { U v = 0; for (U i = 0; i < n && i < 32 && at + i < KEY * 8; i++) v |= (U)(key[(at + i) / 8] >> (at + i) % 8 & 1) << i; return v; }
inline void put(U8* key, U at, U n, U v) { for (U i = 0; i < n && i < 32 && at + i < KEY * 8; i++) { U8 b = (U8)(1 << (at + i) % 8); if (v >> i & 1) key[(at + i) / 8] |= b; else key[(at + i) / 8] &= (U8)~b; } }
inline const Option* option(const std::vector<Option>& o, const char* name) { for (auto& x : o) if (x.name == name) return &x; return 0; }
// What the compiler is told, "NAME=1\n" for each, as the client does it (0xDBE980, 0xE21340): only the options that count for this stage, those also if they are 0. count: the client's mask, laid out as a key. An option too many is no matter of taste: a source may give it another value if it is not told (VERTEXCOLOR in dpp.inc). dx9: a byte of the client's object
inline std::string told(const std::vector<Option>& shared, const std::vector<Option>& own, const U8* key, const U8* count, int kind, bool dx9) {
    static const char* const STAGE[7] = {"", "ps", "vs", "gs", "cs", "ds", "hs"}; std::string s; char b[24]; auto add = [&](const std::string& n, U v) { snprintf(b, sizeof b, "=%u\n", v); s += n + b; };
    for (auto& o : own) if (bits(count, SHARED + o.at, o.n)) add(o.name, bits(key, SHARED + o.at, o.n)); for (auto& o : shared) if (bits(count, o.at, o.n)) add(o.name, bits(key, o.at, o.n)); add("DX10", 1); add("DX9_COMPATIBILITY", dx9); add(std::string(STAGE[kind]) + "_5_0", 1); return s;
}
// Does the file know all options that count for this stage? If not, the client has others than the file, and we would tell the compiler too little
inline bool covers(const std::vector<Option>& shared, const std::vector<Option>& own, const U8* count) { U8 m[KEY]; memcpy(m, count, KEY); for (auto& o : own) put(m, SHARED + o.at, o.n, 0); for (auto& o : shared) put(m, o.at, o.n, 0); for (U8 b : m) if (b) return false; return true; }
enum { DEBUG = 1, DEBUGS = 6 }; // the shared bits of a debug mode: the client tells one more word then, so none of these
// `instance` draws equal things with one call, and needs each shader once more with this option. Never for those it leaves single (Kind::own in t_instance.h)
static const char* const MANY[] = {"ModelColorPass", "ModelDepthPass", "DepthPrePass"};
inline bool joins(const std::string& object) { for (auto m : MANY) if (object == m) return true; return false; }
inline bool many(const std::string& object, const std::vector<Option>& own, const U8* key, const U8* count, U8* out) { // false: there is none for this
    auto o = option(own, "USE_INSTANCING"); if (!joins(object) || !o || !bits(count, SHARED + o->at, o->n) || bits(key, SHARED + o->at, o->n)) return false; for (auto n : {"USE_TESSELLATION", "SKIN", "DITHER", "VERTEX_MORPH", "DISSOLVING_MODEL"}) if (auto x = option(own, n); x && bits(key, SHARED + x->at, x->n)) return false;
    memcpy(out, key, KEY); put(out, SHARED + o->at, o->n, 1); return true;
}
// ---------- the list that comes with us (keys.h, made by tools/shaderkeys): each key as what differs from the one before, in base64 ----------
inline bool unpack(const Keys& k, std::vector<U8>& out) { // KEY bytes for each. False: damaged, then nothing of it is used
    std::vector<U8> b; U have = 0, n = 0; for (const char* p = k.text; *p && *p != '='; p++) { char c = *p; int v = c >= 'A' && c <= 'Z' ? c - 'A' : c >= 'a' && c <= 'z' ? c - 'a' + 26 : c >= '0' && c <= '9' ? c - '0' + 52 : c == '+' ? 62 : c == '/' ? 63 : -1; if (v < 0) return false; have = have << 6 | (U)v; n += 6; if (n >= 8) { n -= 8; b.push_back((U8)(have >> n)); have &= (1u << n) - 1; } }
    U8 key[KEY] = {}; size_t at = 0; out.clear(); for (U i = 0; i < k.count; i++) { if (at >= b.size()) return false; size_t d = b[at++]; if (d > KEY || b.size() - at < d * 2) return false; for (; d--; at += 2) if (b[at] < KEY) key[b[at]] ^= b[at + 1]; else return false; out.insert(out.end(), key, key + KEY); } return at == b.size() && fnv(out.data(), out.size()) == k.sum;
}
// ---------- our file: one record after the other, each written in one go. From KEY on a record is laid out as in the client's files, so the same reader reads both ----------
struct Record { U magic, sum, source, layout; int kind; char name[31]; U8 count[4]; char zero; U8 key[KEY]; U len; }; // behind it len bytes of code. len 0: only a note that this one is used. source, layout: what it was made from. count: which options the compiler was told of (counting), 0 in files from before 2026-12-30. sum: over what stands behind it, up to the code; the code has its own
static_assert(sizeof(Record) == 92 && offsetof(Record, len) == offsetof(Record, key) + KEY, "laid out without gaps"); enum : U { RECORD = 0x31525753, FULL = 1u << 30 }; // FULL: only against a file that runs away. No list comes near it
// Our own way of making a shader (told() above, work.h, quick.h, the flags in tend()). If a version of ours ever makes another one for the same key, or an earlier one was found to be wrong, this goes up by one: then all that were made before are made anew, in both files. 1 is not written anywhere, as the first files did not know of it.
enum : U { RECIPE = 1 };
// Which options the compiler is told of, as one number, never 0. With another one another shader may come out for the same key
inline U counting(const std::vector<Option>& shared, const std::vector<Option>& own, const U8* count, U recipe = RECIPE) { std::string s; for (auto& o : own) if (bits(count, SHARED + o.at, o.n)) s += o.name + "\n"; s += "\n"; for (auto& o : shared) if (bits(count, o.at, o.n)) s += o.name + "\n"; if (recipe > 1) s += "recipe " + std::to_string(recipe) + "\n"; return fnv(s.data(), s.size()) | 1; }
// Records without that number were all made with the shaders.xml of the end of 2026. These are its numbers: with any other nobody knows what they were made with, and they are made anew
static const struct { const char* name; int kind; U count; } FIRST_COUNTS[] = {{"DepthPrePass", VS, 0xA2D754A7}, {"ModelDepthPass", VS, 0xB8A76833}, {"ModelDepthPass", PS, 0xFEAF58A1}, {"ModelColorPass", VS, 0x1252FF41}, {"ModelColorPass", PS, 0x2FB5DEFD}};
inline bool madeWith(const char* name, int kind, U count, U now) { if (count) return count == now; for (auto& f : FIRST_COUNTS) if (f.kind == kind && !strcmp(f.name, name)) return f.count == now; return false; } // count: in the record. now: what the client counts today
inline U sum(const Record& r) { return fnv((const char*)&r + 8, sizeof r - 8); }
inline bool record(Record& r, const std::string& name, int kind, const U8* key, U source, U layout, U len, U count) { r = {}; if (name.size() >= sizeof r.name || len > MOST) return false; r.magic = RECORD; r.source = source; r.layout = layout; r.kind = kind; memcpy(r.name, name.data(), name.size()); memcpy(r.key, key, KEY); r.len = len; memcpy(r.count, &count, 4); r.sum = sum(r); return true; }
inline bool whole(const Record& r, U left) { return r.magic == RECORD && r.sum == sum(r) && !r.name[sizeof r.name - 1] && !r.zero && r.len <= MOST && r.kind >= 1 && r.kind <= 6 && left >= sizeof r && r.len <= left - sizeof r; }
// Where the next record begins that is whole, from `at` on; `size` if there is none. Head: Record, or Row in variants.h. sure: false if the file could not be read, then nothing is known about the rest
template <class Head, class File, class Good> U seek(File& f, U at, U magic, Good good, bool& sure) {
    const U size = f.size(); std::string b; while (at < size && size - at >= sizeof(Head)) { b.resize(std::min<U>(1 << 16, size - at)); if (!f.read(at, &b[0], (U)b.size())) { sure = false; return size; } U n = (U)(b.size() - sizeof(Head) + 1);
        for (U i = 0; i < n; i++) { if (shipped::get((const U8*)&b[i]) != magic) continue; Head h; memcpy(&h, &b[i], sizeof h); if (good(h, at + i)) return at + i; } at += n; } return size;
}
// each(record, where it begins). Returns the end of the last whole one: what follows was cut off by a crash and may be written over. One that is damaged in between is skipped, the others stay. If the file cannot be read, sure is false and the end is that of the file: so nothing is cut or written over
template <class File, class F> U scan(File& f, F each, bool* sure = 0) {
    U at = 0, end = 0; const U size = f.size(); bool read = true; auto good = [&](const Record& r, U at) { return whole(r, size - at); };
    while (at < size && size - at >= sizeof(Record)) { Record r; if (!f.read(at, &r, sizeof r)) { read = false; break; } if (!good(r, at)) { at = seek<Record>(f, at + 1, RECORD, good, read); if (!read) break; continue; } each(r, at); end = at += (U)sizeof r + r.len; }
    if (sure) *sure = read; return read ? end : size;
}
// What of the file is still needed, for tidying up: of all records for one key only one. rank 2: can be used now; 1: has a shader, made from another source or with other options; 0: only a note. The best counts, of equal ones the last. In the order in which the keys came first, as that says what was used when
enum : U { ROWS = 1000000 }; // more are not looked at for tidying up: what is remembered of each lies in the game's memory
struct Wanted {
    struct One { U first, at, size; int rank; }; std::map<U64, One> all; U n = 0, most = ROWS;
    void add(const Record& r, U at, bool usable) { if (n >= most) { n = ~0u; all.clear(); return; } One o = {n++, at, (U)sizeof r + r.len, usable ? 2 : r.len ? 1 : 0}; auto i = all.emplace(id(r.name, r.kind, r.key) ^ r.layout * 0x9E3779B97F4A7C15ull, o); /* with another layout the same bytes are another key */ if (i.second) return; auto& was = i.first->second; if (o.rank >= was.rank) { o.first = was.first; was = o; } }
    bool known() const { return n != ~0u; }
    U bytes() const { U b = 0; for (auto& x : all) b += x.second.size; return b; }
    std::vector<One> pieces() const { std::vector<One> v; for (auto& x : all) v.push_back(x.second); std::sort(v.begin(), v.end(), [](const One& a, const One& b) { return a.first < b.first; }); return v; }
};
enum : U { SMALL = 1 << 16 }; inline bool untidy(U needed, U size) { return needed < size && size - needed > size / 10 && size - needed > SMALL; } // worth a new file: more than a tenth is of no use any more
template <class File, class Out> bool copy(File& f, const Wanted& w, Out out) { std::string b; for (auto& x : w.pieces()) { b.resize(x.size); if (!f.read(x.at, &b[0], x.size) ) return false; Record r; memcpy(&r, b.data(), sizeof r); if (!whole(r, x.size) || sizeof r + r.len != x.size || !out(b.data(), x.size)) return false; } return true; } // looked at again: it may be another file by now
}
