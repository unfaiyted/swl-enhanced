// Shaders nobody has met yet but somebody will (t_ready.h), worked out from those in the client's file. Which those are, what tells that two of them are the same, and the file they are kept in. No Windows and nothing of the client, so ./build.sh test can check it.
//  - About 4,300 single forms of the materials of the game (materials.h) that the file does not have in any light. Without single forms the drawing stands still. On a first visit to New Dawn 31 of the 47 that were missing were of this kind, but the rules were made with that zone in view; on the next one, the Blue Mountain, none of 3.
//  - About 10,400 single forms in the file, but lit by the light that is stored in the corners (VERTEX_LIGHTING 1), where the file does not have that. All 3 of the Blue Mountain, 13 of 16 of Kaidan, none of New Dawn. The likelier half comes before the next, the other half after its first fifth.
//  - About 28,700 for `instance`: one for each single form in the file. All 27 of the Blue Mountain, 109 of 113 of Kaidan. The drawing does not wait for these.
//  - Last the materials in scenes that are seldom, and for `instance`. With less than 2 GB free on the disk only the materials and the first half of the lit ones are made.
//  - What is most like what this computer has used comes first (Likely).
//  - Half of them come out alike, because a source does not look at every option. The proof is the text after the preprocessor, with target and flags: that is all the compiler gets to see. Its MD5 is the name under which the finished shader is kept, once.
//  - The file: a row for each variant. Where its shader is new, that follows packed; otherwise the row says in which row it is. They are much alike, so most are packed as what differs from another one (`base`), which stands for itself.
//  - A finished shader never gets old; which variant it belongs to does, when a source or the client's list of options changes. So a row says for what it was made.
#pragma once
#include <map>
#include <math.h>
#include "ready.h"
#include "materials.h"
#include "second.h"
namespace every {
using namespace shipped;
struct Text { U v[4]; bool operator<(const Text& o) const { return memcmp(v, o.v, 16) < 0; } bool operator==(const Text& o) const { return !memcmp(v, o.v, 16); } };
inline Text named(const char* target, U flags, const char* text, size_t n) { std::string s(20, 0); char b[40]; snprintf(b, sizeof b, "%s %X\n", target, flags); s += b; s.append(text, n); Text t; check((const U8*)s.data(), (U)s.size(), t.v); return t; } // check() leaves out the first 20 bytes
// ---------- which ----------
static const struct { const char* name; int kind; } GROUPS[] = {{"DepthPrePass", VS}, {"ModelDepthPass", VS}, {"ModelDepthPass", PS}, {"ModelColorPass", VS}, {"ModelColorPass", PS}}; // the quick ones first
enum : U { SHARP = 0x01FFFF00 };
struct Mask { U8 b[KEY] = {}; Mask(const U8* m) { memcpy(b, m, KEY); } operator const U8*() const { return b; } };
struct Place { U at = 0, n = 0; Place(const Option* o = 0) { if (o) { at = made::SHARED + o->at; n = o->n; } } explicit operator bool() const { return n != 0; } }; // of an option in a key
struct Way { Stage s; Mask count; U sharp = 0; Second second; Place gloss, light; // for one group. It holds all of it itself and points nowhere: what it was made from may move or change. count: which options count for it, from the client. sharp: the player's anti-aliasing, only what counts here
    Way(const Stage& s, const U8* count, U now) : s(s), count(count), sharp(now & SHARP & get(count)) { if (s.kind == PS) { second.look(s.options); gloss = made::option(s.options, "SPECULARSTAGE"); } light = made::option(s.options, "VERTEX_LIGHTING"); if (light && (s.name != NAME || !made::bits(count, light.at, light.n))) light = {}; }
    // A shader in the file as the client will ask for it: with the second gloss texture right behind the first, where the file has another place (second.h). False: this one has a debug mode or somebody else's anti-aliasing
    bool base(const U8* key, U8* k) const { if (get(key) & SHARP || made::bits(key, made::DEBUG, made::DEBUGS)) return false; memcpy(k, key, KEY); if (second.ok && gloss && second.on.get(k) && second.gloss.get(k)) { U p = made::bits(k, gloss.at, gloss.n); if (p < 15) second.place.put(k, p + 1); } U w = get(k) | sharp; memcpy(k, &w, 4); return true; }
    bool from(const U8* key, U8* out) const { U8 k[KEY]; return base(key, k) && made::many(s.name, s.options, k, count, out); } // for many at once
    bool lit(const U8* key, U8* out) const { if (!light || !base(key, out) || made::bits(out, light.at, light.n) == 1) return false; made::put(out, light.at, light.n, 1); return true; } // whether the file has that one is for others to say
    U mark(U recipe = made::RECIPE) const { U h = fnv(s.name.data(), s.name.size()); U v[4] = {(U)s.kind, s.layout, s.now, s.dx9}; h = fnv(count, KEY, fnv(v, sizeof v, h)); return recipe > 1 ? fnv(&recipe, sizeof recipe, h) : h; } // what all of this group depends on
};
// ---------- what the materials of the game ask for, whether anybody has met it or not ----------
// MATERIALS (materials.h) has which options a material sets; here is what the scene adds. On first visits to new zones the shaders that made the drawing wait were of this kind: a material that the client's file does not have in any light. The first table is short and has most of them; the second is long and has a few more
struct Scene { const char* name; int kind; const char *when, *set; int uv; }; // when: only for materials with that. uv: so many sets of coordinates more than the material uses, as the model has them
static const Scene SCENES[] = {
    {"ModelColorPass", PS, "ALPHABLENDED=0", "", 0}, {"ModelColorPass", PS, "ALPHABLENDED=1", "VERTEX_LIGHTING=1", 0},
    {"ModelColorPass", VS, "", "", 0}, {"ModelColorPass", VS, "", "SKIN=1", 0}, {"ModelColorPass", VS, "", "USE_FAOGEN=1", 0}, {"ModelColorPass", VS, "", "ALPHABLENDED=1 VERTEX_LIGHTING=1", 0},
    {"ModelDepthPass", PS, "", "DEPTH_PASS=1 MRT_FNORMAL=1 WRITE_NORMAL=1", 0}, {"ModelDepthPass", PS, "", "MRT_FNORMAL=1 WRITE_NORMAL=1", 0},
    {"ModelDepthPass", VS, "", "DEPTH_PASS=1 MRT_FNORMAL=1 WRITE_NORMAL=1", 0}, {"ModelDepthPass", VS, "", "MRT_FNORMAL=1 WRITE_NORMAL=1 SKIN=1", 0},
};
static const Scene FAR_SCENES[] = { // the same for `instance`; light from the corners, a rim of light, moved towards the camera, fading in and out
    {"ModelColorPass", VS, "", "USE_INSTANCING=1", 0}, {"ModelColorPass", VS, "", "USE_INSTANCING=1 USE_FAOGEN=1", 0}, {"ModelColorPass", PS, "ALPHABLENDED=0", "USE_INSTANCING=1", 0}, {"ModelDepthPass", VS, "", "USE_INSTANCING=1 DEPTH_PASS=1 MRT_FNORMAL=1 WRITE_NORMAL=1", 0}, {"ModelDepthPass", PS, "", "USE_INSTANCING=1 DEPTH_PASS=1 MRT_FNORMAL=1 WRITE_NORMAL=1", 0},
    {"ModelColorPass", VS, "", "VERTEX_LIGHTING=1", 0}, {"ModelColorPass", PS, "ALPHABLENDED=0", "VERTEX_LIGHTING=1", 0},
    {"ModelColorPass", VS, "", "ALPHABLENDED=1 VERTEX_LIGHTING=1 ZSHIFT=1", 0}, {"ModelColorPass", VS, "", "ZSHIFT=1", 0}, {"ModelColorPass", VS, "", "SKIN=1 ZSHIFT=1", 0}, {"ModelColorPass", VS, "", "SKIN=1 VERTEX_LIGHTING=1", 0}, {"ModelColorPass", VS, "", "", 1}, {"ModelColorPass", VS, "", "ALPHABLENDED=1 VERTEX_LIGHTING=1", 1},
    {"ModelDepthPass", PS, "", "DEPTH_PASS=1 MRT_FNORMAL=1 WRITE_NORMAL=1 DITHER=1", 0}, {"ModelDepthPass", PS, "", "MRT_FNORMAL=1 WRITE_NORMAL=1 DITHER=1", 0}, {"ModelDepthPass", VS, "", "DEPTH_PASS=1 MRT_FNORMAL=1 WRITE_NORMAL=1 ZSHIFT=1", 0}, {"ModelDepthPass", VS, "", "MRT_FNORMAL=1 WRITE_NORMAL=1 SKIN=1 ZSHIFT=1", 0},
    {"ModelColorPass", PS, "ALPHABLENDED=1", "VERTEX_LIGHTING=1 ZSHIFT=1", 0}, {"ModelColorPass", PS, "ALPHABLENDED=0", "RIMLIGHT=1", 0}, {"ModelColorPass", PS, "ALPHABLENDED=0", "ZSHIFT=1", 0}, {"ModelColorPass", PS, "ALPHABLENDED=0", "ALPHABLENDED=1 VERTEX_LIGHTING=1", 0}, {"ModelColorPass", PS, "ALPHABLENDED=0", "ALPHABLENDED=1 VERTEX_LIGHTING=1 ZSHIFT=1", 0},
};
// A scene for one group, with the places of its options looked up. ok: the client has them all
struct Adds { struct Set { int at, n; U v; }; bool ok = false, many = false; std::vector<Set> when, put; Mask count; int uv = 0, more = 0; U sharp = 0;
    Adds(const Scene& c, const Way& w) : count(w.count), more(c.uv), sharp(w.sharp) { auto read = [&](const char* t, std::vector<Set>& to) { std::string all = t; for (size_t i = 0; i < all.size();) { size_t e = all.find('=', i), z = std::min(all.find(' ', i), all.size()); if (e >= z) return false; auto o = made::option(w.s.options, all.substr(i, e - i).c_str()); if (!o) return false; if (o->name == "USE_INSTANCING") many = true; to.push_back({made::SHARED + o->at, o->n, (U)atoi(all.c_str() + e + 1)}); i = z + 1; } return true; };
        ok = c.name == w.s.name && c.kind == w.s.kind && read(c.when, when) && read(c.set, put); if (more) { auto o = made::option(w.s.options, "NUM_UVS"); if (!o) ok = false; else uv = made::SHARED + o->at; } }
    bool of(const U8* key, U8* out) const { for (auto& x : when) if (made::bits(key, x.at, x.n) != x.v) return false; memcpy(out, key, KEY); for (auto& x : put) made::put(out, x.at, x.n, x.v); if (more) { U n = made::bits(out, uv, 3) + more; if (n > 4) return false; made::put(out, uv, 3, n); } for (int i = 0; i < KEY; i++) out[i] &= count[i]; U w = get(out) | sharp; memcpy(out, &w, 4); return true; } // an option that does not count is not in the client's key either
};
// ---------- in which order ----------
// How usual are the settings of a key among those this computer has used? Tried on the visit above with what was known before: the first tenth held a third of the shaders for pixels and most of those for corners that were wanted, the first half three quarters and more
struct Likely { const Stage* s; std::vector<std::map<U, U>> n; U all = 0; Likely(const Stage& s) : s(&s), n(s.options.size()) {}
    static bool skip(const Option& o) { return o.name == "USE_INSTANCING"; }
    void add(const U8* k) { all++; for (size_t i = 0; i < n.size(); i++) n[i][made::bits(k, made::SHARED + s->options[i].at, s->options[i].n)]++; }
    float odds(const U8* k) const { float f = 0; if (all) for (size_t i = 0; i < n.size(); i++) if (!skip(s->options[i])) { auto x = n[i].find(made::bits(k, made::SHARED + s->options[i].at, s->options[i].n)); f += logf(((x == n[i].end() ? 0 : x->second) + .5f) / (all + 1)); } return f; } };
struct One { U8 key[KEY]; U at, scene; float odds; }; enum { BANDS = 5 }; static const float BAND[BANDS] = {.05f, .1f, .2f, .5f, 1};
// Into bands, the likeliest first; within a band by key, as neighbours are much alike and pack well. The same key only once. from: where each band begins
inline void order(std::vector<One>& v, size_t from[BANDS + 1]) {
    auto key = [](const One& a, const One& b) { return memcmp(a.key, b.key, KEY); }; std::sort(v.begin(), v.end(), [&](const One& a, const One& b) { return key(a, b) < 0; }); v.erase(std::unique(v.begin(), v.end(), [&](const One& a, const One& b) { return !key(a, b); }), v.end()); std::stable_sort(v.begin(), v.end(), [](const One& a, const One& b) { return a.odds > b.odds; });
    from[0] = 0; for (int i = 0; i < BANDS; i++) { from[i + 1] = i + 1 == BANDS ? v.size() : (size_t)(v.size() * BAND[i]); std::sort(v.begin() + from[i], v.begin() + from[i + 1], [&](const One& a, const One& b) { return key(a, b) < 0; }); }
}
// ---------- packing: LZ77 as LZ4 does it, bytes only. What stands before the text, `base`, is known to both sides ----------
enum { LEAST = 4 };
inline std::string pack(const std::string& base, const std::string& raw) {
    std::string t = base + raw, o; if (raw.empty()) return o; const U n = (U)t.size(), from = (U)base.size(); auto p = (const U8*)t.data(); std::vector<int> head(1 << 13, -1), last(n, -1); auto hash = [&](U i) { return get(p + i) * 2654435761u >> 19; }; auto put = [&](U i) { if (i + LEAST <= n) { U h = hash(i); last[i] = head[h]; head[h] = (int)i; } };
    auto more = [&](U v) { for (v -= 15; v >= 255; v -= 255) o += (char)255; o += (char)v; }; auto best = [&](U i, U& at) { U len = 0; if (i + LEAST > n) return len; int c = head[hash(i)]; for (int tries = 96; c >= 0 && tries--; c = last[c]) { if (len && (i + len >= n || p[c + len] != p[i + len])) continue; U l = 0; while (i + l < n && p[c + l] == p[i + l]) l++; if (l > len) { len = l; at = (U)c; } } return len < LEAST ? 0 : len; };
    for (U i = 0; i < from; i++) put(i); U lit = from;
    for (U i = from; i <= n;) { U at = 0, len = i < n ? best(i, at) : 0; if (i < n && !len) { put(i++); continue; } if (len) { put(i); U next = 0, l = best(i + 1, next); if (l > len + 1) { i++; continue; } } // one byte later it is worth more
        U a = i - lit, b = len ? len - LEAST : 0; o += (char)((a < 15 ? a : 15) << 4 | (b < 15 ? b : 15)); if (a >= 15) more(a); o.append(t, lit, a); if (!len) break; U back = i - at; o += (char)back; o += (char)(back >> 8); if (b >= 15) more(b); for (U k = 1; k < len; k++) put(i + k); i += len; lit = i; if (i == n) break; }
    return o;
}
inline bool unpack(const std::string& base, const U8* p, U n, U len, std::string& out) { // exactly len bytes, or false
    if (len > MOST || base.size() > MOST) return false; std::string t = base; const size_t end = base.size() + len; t.reserve(end); U i = 0; auto more = [&](U& v) { U8 b; do { if (i >= n || v > end) return false; b = p[i++]; v += b; } while (b == 255); return true; };
    while (t.size() < end) { if (i >= n) return false; U c = p[i++], a = c >> 4, b = c & 15; if (a == 15 && !more(a)) return false; if (a > n - i || a > end - t.size()) return false; t.append((const char*)p + i, a); i += a; if (t.size() == end && i == n) break; if (n - i < 2) return false; U back = p[i] | p[i + 1] << 8; i += 2; if (b == 15 && !more(b)) return false; b += LEAST; if (!back || back > t.size() || b > end - t.size()) return false; for (size_t at = t.size() - back; b--; at++) t += t[at]; }
    if (i != n) return false; out.assign(t, base.size(), len); return true;
}
// ---------- the file ----------
struct Row { U magic, sum, mark; U8 key[KEY]; Text text; U len, size, at; }; // len 0: the compiler refuses it, so it is not tried again until its source changes. size: so many bytes follow; at: the row its base is in, or 0. size 0: `at` is the row that has the shader. sum: over what comes behind it in the row. The shader has its own check value inside
static_assert(sizeof(Row) == 72, "laid out without gaps"); enum : U { ROW = 0x31565753, FULL = 1u << 30 }; /* FULL: only against a file that runs away. All lists together are far below it */ static const char HEAD[17] = "swlpad variants1"; enum { FIRST = 16 };
inline U sum(const Row& r) { return fnv(&r.mark, sizeof r - 8); }
inline Row row(U mark, const U8* key, const Text& text, U len, U size, U at) { Row r = {ROW, 0, mark, {}, text, len, size, at}; memcpy(r.key, key, KEY); r.sum = sum(r); return r; }
inline bool good(const Row& r, U at) { return r.magic == ROW && r.sum == sum(r) && r.len <= MOST && r.size <= MOST + MOST / 128 + 16 && r.at < at && (r.len ? r.size || r.at : !r.size && !r.at); }
// each(row, where). Returns the end of the last whole one, 0 if there is none: then it is begun anew. What is damaged is skipped, and with it the rows that need it; a file that cannot be read keeps all it has (sure: false), as in ready.h
template <class File, class F> U scan(File& f, F each, bool* sure = 0) {
    const U size = f.size(); std::string b; U from = 0, at = FIRST, end = 0; bool read = true; std::vector<std::pair<U, U>> gaps; std::vector<U> lost; auto whole = [&](const Row& r, U at) { return good(r, at) && r.size <= size - at - sizeof r; };
    auto gone = [&](U at) { if (gaps.empty() && lost.empty()) return false; for (auto& g : gaps) if (at >= g.first && at < g.second) return true; return std::binary_search(lost.begin(), lost.end(), at); };
    char h[FIRST]; if (size >= FIRST) { read = f.read(0, h, FIRST); if (read && !memcmp(h, HEAD, FIRST)) end = FIRST; }
    while (read && at < size && size - at >= sizeof(Row)) { if (at < from || at + sizeof(Row) > from + b.size()) { b.resize(std::min<U>(1 << 16, size - at)); from = at; if (!f.read(at, &b[0], (U)b.size())) { read = false; break; } } Row r; memcpy(&r, &b[at - from], sizeof r);
        if (!whole(r, at)) { U to = made::seek<Row>(f, at + 1, ROW, whole, read); if (!read) break; gaps.push_back({at, to}); at = to; continue; } if (r.at && gone(r.at)) lost.push_back(at); else each(r, at); end = at += (U)sizeof r + r.size; }
    if (sure) *sure = read; return read ? end : size;
}
// The same for this file: the last row for each key of a group that is there today (current), and what these rows need. Each gets its new place
struct Moved { U at, to, size; };
template <class File, class Current> bool needed(File& f, Current current, std::vector<Moved>& keep, U& total, U most = made::ROWS) {
    struct Seen { U64 h; U at, from, size : 31, use : 1; }; /* 24 bytes: there can be 66,000 */ std::vector<Seen> v; bool sure = false, many = false; scan(f, [&](const Row& r, U at) { if (v.size() >= most) { many = true; return; } U64 h = r.mark; for (int i = 0; i < KEY; i++) h = (h ^ r.key[i]) * 0x100000001B3ull; v.push_back({h, at, r.at, r.size, current(r.mark) ? 1u : 0u}); }, &sure); if (!sure || many) return false;
    std::vector<U> by(v.size()); for (U i = 0; i < by.size(); i++) by[i] = i; std::stable_sort(by.begin(), by.end(), [&](U a, U b) { return v[a].h < v[b].h; }); for (size_t i = 0; i + 1 < by.size(); i++) if (v[by[i]].h == v[by[i + 1]].h) v[by[i]].use = 0; std::vector<U>().swap(by); // one with the same number that is another key: made again
    auto where = [&](U at) { return std::lower_bound(v.begin(), v.end(), at, [](const Seen& a, U at) { return a.at < at; }); }; for (size_t i = v.size(); i--;) if (v[i].use && v[i].from) { auto b = where(v[i].from); if (b == v.end() || b->at != v[i].from) v[i].use = 0; else b->use = 1; } // what a row needs stands before it
    keep.clear(); total = FIRST; for (auto& x : v) if (x.use) { keep.push_back({x.at, total, x.size}); total += (U)sizeof(Row) + x.size; } return true;
}
template <class File, class Out> bool copy(File& f, const std::vector<Moved>& keep, Out out) {
    if (!out(HEAD, (U)FIRST)) return false; std::string b; for (auto& x : keep) { b.resize(sizeof(Row) + x.size); if (!f.read(x.at, &b[0], (U)b.size())) return false; Row r; memcpy(&r, b.data(), sizeof r); if (!good(r, x.at)) return false;
        if (r.at) { auto i = std::lower_bound(keep.begin(), keep.end(), r.at, [](const Moved& a, U at) { return a.at < at; }); if (i == keep.end() || i->at != r.at) return false; r.at = i->to; r.sum = sum(r); memcpy(&b[0], &r, sizeof r); } if (!out(b.data(), (U)b.size())) return false; } return true;
}
// Of what a row needs, which one is broken? Asked when fetch() refused it. 0: none, or it cannot be read
template <class File> bool fetch(File& f, U at, const U8* key, int kind, std::string& out);
template <class File> struct Watched { File& f; bool failed = false; bool read(U at, void* p, U n) { bool ok = f.read(at, p, n); failed |= !ok; return ok; } }; // could all of it be read?
template <class File> U broken(File& file, U at, int kind) {
    Watched<File> f = {file}; Row r; std::string s; U is = [&] { if (!f.read(at, &r, sizeof r)) return 0u; if (!good(r, at) || !r.len) return at; if (!r.size) { at = r.at; if (!f.read(at, &r, sizeof r)) return 0u; if (!good(r, at) || !r.size) return at; }
        if (r.at) { Row b; if (!f.read(r.at, &b, sizeof b)) return 0u; if (!good(b, r.at) || !b.size || b.at || !fetch(f, r.at, b.key, kind, s)) return r.at; } return fetch(f, at, r.key, kind, s) ? 0u : at; }(); return f.failed ? 0 : is;
}
// The shader of the row at `at`, if that is the one for this key. False: not as expected
template <class File> bool fetch(File& f, U at, const U8* key, int kind, std::string& out) {
    Row r; auto load = [&](U at, Row& r, std::string& packed) { if (!f.read(at, &r, sizeof r) || !good(r, at)) return false; packed.resize(r.size); return !r.size || f.read(at + sizeof r, &packed[0], r.size); }; std::string p, q, base;
    if (!load(at, r, p) || memcmp(r.key, key, KEY)) return false; if (!r.size) { Row o; if (!load(r.at, o, p) || !o.size || !(o.text == r.text) || o.len != r.len) return false; r = o; }
    if (r.at) { Row o; if (!load(r.at, o, q) || !o.size || o.at || !unpack("", (const U8*)q.data(), o.size, o.len, base)) return false; } return unpack(base, (const U8*)p.data(), r.size, r.len, out) && whole((const U8*)out.data(), r.len, kind);
}
}
