// All shaders `instance` could ever want (t_ready.h): one for each single form that the client's file has, about 28,700. Which those are, what tells that two of them are the same, and the file they are kept in. No Windows and nothing of the client, so ./build.sh test can check it.
//  - Half of them come out alike, because a source does not look at every option. The proof is the text after the preprocessor, with target and flags: that is all the compiler gets to see. Its MD5 is the name under which the finished shader is kept, once.
//  - The file: a row for each variant. Where its shader is new, that follows packed; otherwise the row says in which row it is. They are much alike, so most are packed as what differs from another one (`base`), which stands for itself.
//  - A finished shader never gets old; which variant it belongs to does, when a source or the client's list of options changes. So a row says for what it was made.
#pragma once
#include <map>
#include "ready.h"
#include "second.h"
namespace every {
using namespace shipped;
struct Text { U v[4]; bool operator<(const Text& o) const { return memcmp(v, o.v, 16) < 0; } bool operator==(const Text& o) const { return !memcmp(v, o.v, 16); } };
inline Text named(const char* target, U flags, const char* text, size_t n) { std::string s(20, 0); char b[40]; snprintf(b, sizeof b, "%s %X\n", target, flags); s += b; s.append(text, n); Text t; check((const U8*)s.data(), (U)s.size(), t.v); return t; } // check() leaves out the first 20 bytes
// ---------- which ----------
static const struct { const char* name; int kind; } GROUPS[] = {{"DepthPrePass", VS}, {"ModelDepthPass", VS}, {"ModelDepthPass", PS}, {"ModelColorPass", VS}, {"ModelColorPass", PS}}; // the quick ones first
enum : U { SHARP = 0x01FFFF00 };
struct Way { const Stage* s = 0; const U8* count = 0; U sharp = 0; Second second; const Option* gloss = 0; // for one group. count: which options count for it, from the client. sharp: the player's anti-aliasing, only what counts here
    Way(const Stage& s, const U8* count, U now) : s(&s), count(count), sharp(now & SHARP & get(count)) { if (s.kind == PS) { second.look(s.options); gloss = made::option(s.options, "SPECULARSTAGE"); } }
    // The variant of a shader in the file, as the client will ask for it: with the second gloss texture right behind the first, where the file has another place (second.h). False: there is none, or this one has a debug mode or somebody else's anti-aliasing
    bool from(const U8* key, U8* out) const { U8 k[KEY]; if (get(key) & SHARP || made::bits(key, made::DEBUG, made::DEBUGS)) return false; memcpy(k, key, KEY); if (second.ok && gloss && second.on.get(k) && second.gloss.get(k)) { U p = made::bits(k, made::SHARED + gloss->at, gloss->n); if (p < 15) second.place.put(k, p + 1); } U w = get(k) | sharp; memcpy(k, &w, 4); return made::many(s->name, s->options, k, count, out); }
    U mark() const { U h = fnv(s->name.data(), s->name.size()); U v[4] = {(U)s->kind, s->layout, s->now, s->dx9}; return fnv(count, KEY, fnv(v, sizeof v, h)); } // what all of this group depends on
};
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
struct Row { U magic, sum, mark; U8 key[KEY]; Text text; U len, size, at; }; // size: so many bytes follow; at: the row its base is in, or 0. size 0: `at` is the row that has the shader. sum: over what comes behind it in the row. The shader has its own check value inside
static_assert(sizeof(Row) == 72, "laid out without gaps"); enum : U { ROW = 0x31565753, FULL = 96u << 20 }; static const char HEAD[17] = "swlpad variants1"; enum { FIRST = 16 };
inline U sum(const Row& r) { return fnv(&r.mark, sizeof r - 8); }
inline Row row(U mark, const U8* key, const Text& text, U len, U size, U at) { Row r = {ROW, 0, mark, {}, text, len, size, at}; memcpy(r.key, key, KEY); r.sum = sum(r); return r; }
inline bool good(const Row& r, U at) { return r.magic == ROW && r.sum == sum(r) && r.len && r.len <= MOST && r.size <= MOST + MOST / 128 + 16 && r.at < at && (r.size || r.at); }
// each(row, where). Returns the end of the last whole one, 0 if this is no such file: then it is begun anew
template <class File, class F> U scan(File& f, F each) {
    const U size = f.size(); std::string b; U from = 0; char h[FIRST]; if (size < FIRST || !f.read(0, h, FIRST) || memcmp(h, HEAD, FIRST)) return 0; U at = FIRST;
    while (at <= size && size - at >= sizeof(Row)) { if (at < from || at + sizeof(Row) > from + b.size()) { b.resize(std::min<U>(1 << 16, size - at)); from = at; if (!f.read(at, &b[0], (U)b.size())) break; } Row r; memcpy(&r, &b[at - from], sizeof r); if (!good(r, at) || r.size > size - at - sizeof r) break; each(r, at); at += sizeof r + r.size; } return at;
}
// The shader of the row at `at`, if that is the one for this key. False: not as expected
template <class File> bool fetch(File& f, U at, const U8* key, int kind, std::string& out) {
    Row r; auto load = [&](U at, Row& r, std::string& packed) { if (!f.read(at, &r, sizeof r) || !good(r, at)) return false; packed.resize(r.size); return !r.size || f.read(at + sizeof r, &packed[0], r.size); }; std::string p, q, base;
    if (!load(at, r, p) || memcmp(r.key, key, KEY)) return false; if (!r.size) { Row o; if (!load(r.at, o, p) || !o.size || !(o.text == r.text) || o.len != r.len) return false; r = o; }
    if (r.at) { Row o; if (!load(r.at, o, q) || !o.size || o.at || !unpack("", (const U8*)q.data(), o.size, o.len, base)) return false; } return unpack(base, (const U8*)p.data(), r.size, r.len, out) && whole((const U8*)out.data(), r.len, kind);
}
}
