// A pixel shader for models that is missing in the client's file, made from one that is there and differs only in the place of the second gloss texture (SPECULAR2STAGE). No Windows and nothing of the client, so ./build.sh test can check it.
// Why there are so many: the file was made with another place for this texture than the client asks for. That texture is read once, so in the finished shader the place is a number in one reading, in the lists of textures and samplers (sorted by place, once in the code and once in the description), and in the name "Maps[n]" there.
// On this computer all that the client had made itself and that this can make were the same to the byte (docs/client/shaders.md). Whatever is not exactly as expected is refused, then the client makes it as always.
#pragma once
#include "shipped.h"
namespace shipped {
struct Second { // the places of the options in a key, from the list in the file
    struct Bits { U at = 0, n = 0; bool ok = false; U get(const U8* k) const { U v = 0; for (U i = 0; i < n; i++) v |= (U)(k[(at + i) / 8] >> (at + i) % 8 & 1) << i; return v; } void put(U8* k, U v) const { for (U i = 0; i < n; i++) { U8 b = (U8)(1 << (at + i) % 8); if (v >> i & 1) k[(at + i) / 8] |= b; else k[(at + i) / 8] &= (U8)~b; } } };
    Bits place, on, gloss, normal; std::vector<Bits> others; bool ok = false; // place: of the second gloss texture; on: there is one; gloss: the first has a texture of its own, so the one with the normals is not read here; others: the places of all other textures
    void look(const std::vector<Option>& options) {
        *this = {}; for (auto& o : options) { Bits b; b.at = 32 + o.at; b.n = o.n; b.ok = o.n && b.at + b.n <= KEY * 8; if (!b.ok) { *this = {}; return; } size_t l = o.name.size(); if (o.name == "SPECULAR2STAGE") place = b; else if (o.name == "SPECULAR2") on = b; else if (o.name == "SPECULAR") gloss = b; else if (o.name == "NORMALSTAGE") normal = b; else if (l > 5 && !o.name.compare(l - 5, 5, "STAGE")) others.push_back(b); }
        ok = place.ok && place.n == 4 && on.ok && gloss.ok && normal.ok && !others.empty();
    }
    // The key it may be made from, if `from` is the place there. False: not with this one
    bool key(const U8* want, U from, U8* out) const {
        if (!ok || !on.get(want)) return false; U to = place.get(want); if (from == to || from > 8 || to > 9 || (normal.get(want) == from && !gloss.get(want))) return false; for (auto& b : others) if (b.get(want) == from) return false; // from 9 on the shader has textures of its own; 10 is a letter longer
        memcpy(out, want, KEY); place.put(out, from); return true;
    }
};
// The place `from` becomes `to`, in the shader itself (its length stays). False: not as expected, then p is of no use any more
inline bool move(U8* p, U n, U from, U to) {
    if (from == to || from > 9 || to > 9 || !whole(p, n, PS)) return false; U parts = get(p + 28), code = 0, words = 0, desc = 0, size = 0; // whole(): the parts lie inside
    for (U i = 0; i < parts; i++) { U at = get(p + 32 + i * 4), l = get(p + at + 4); if (!memcmp(p + at, "SHEX", 4) || !memcmp(p + at, "SHDR", 4)) { if (code || l % 4) return false; code = at + 8; words = l / 4; } if (!memcmp(p + at, "RDEF", 4)) { if (desc) return false; desc = at + 8; size = l; } }
    if (!code || !desc || size < 28 || (code < desc + size && desc < code + words * 4)) return false; std::vector<U> w(words); memcpy(w.data(), p + code, words * 4); if (words < 2 || w[1] != words) return false;
    // the code: two lists, then the instructions
    struct List { U at = 0, n = 0; }; List lists[2]; const U LONG[2] = {3, 4}; U read[2] = {}; // samplers, textures
    for (U i = 2; i < words;) { U op = w[i] & 0x7FF, l = op == 0x35 ? (i + 1 < words ? w[i + 1] : 0) : w[i] >> 24 & 0x7F; if (!l || l > words - i) return false;
        if (op == 0x5A || op == 0x58) { int k = op == 0x58; auto& t = lists[k]; if (l != LONG[k] || (w[i + 1] & 0x7FFFF000) != (k ? 0x00107000u : 0x00106000u) || (t.n && t.at + t.n * l != i)) return false; if (!t.n) t.at = i; else if (w[i + 2] <= w[i + 2 - l]) return false; if (w[i + 2] == to) return false; t.n++; }
        else if (op != 0x35) for (U j = i + 1; j + 1 < i + l; j++) { U kind = w[j] & 0x7FFFF000; if ((kind != 0x00107000 && kind != 0x00106000) || w[j + 1] != from) continue; if (op < 0x45 || op > 0x4A) return false; w[j + 1] = to; read[kind == 0x00107000]++; j++; } // only an instruction that reads a texture
        i += l; }
    if (read[0] != 1 || read[1] != 1) return false;
    for (int k = 0; k < 2; k++) { auto& t = lists[k]; U l = LONG[k]; std::vector<std::vector<U>> v; bool had = false; for (U i = 0; i < t.n; i++) { auto b = w.begin() + t.at + i * l; std::vector<U> e(b, b + l); if (e[2] == from) { e[2] = to; had = true; } v.push_back(e); } if (!had) return false; std::sort(v.begin(), v.end(), [](const std::vector<U>& a, const std::vector<U>& b) { return a[2] < b[2]; }); for (U i = 0; i < t.n; i++) std::copy(v[i].begin(), v[i].end(), w.begin() + t.at + i * l); }
    // the description: the same lists with names. The names stand one behind the other in the order of their first use
    U8* d = p + desc; U count = get(d + 8), at = get(d + 12); if (!count || count > 64 || at > size || count * 32 > size - at) return false; struct Use { U v[8]; std::string name; }; std::vector<Use> u(count); std::vector<std::string> names; U first = 0, next = 0; char was[16], now[16]; snprintf(was, sizeof was, "Maps[%u]", from); snprintf(now, sizeof now, "Maps[%u]", to);
    for (U i = 0; i < count; i++) { auto& e = u[i]; memcpy(e.v, d + at + i * 32, 32); U o = e.v[0]; if (o >= size) return false; if (!memchr(d + o, 0, size - o)) return false; e.name = (const char*)d + o; if (std::find(names.begin(), names.end(), e.name) == names.end()) { if (names.empty()) first = next = o; if (o != next) return false; next = o + (U)e.name.size() + 1; names.push_back(e.name); } }
    if (std::find(names.begin(), names.end(), now) != names.end() || (at < next && first < at + count * 32)) return false; U moved[2] = {}, a = 0; // v[1]: 3 a sampler, 2 a texture; v[5]: its place
    for (auto& e : u) if (e.v[1] == 2 || e.v[1] == 3) { if ((e.name == was) != (e.v[5] == from) || e.v[5] == to || e.v[6] != 1) return false; if (e.v[5] == from) { e.v[5] = to; e.name = now; moved[e.v[1] == 2]++; } } else if (e.name == was) return false;
    if (moved[0] != 1 || moved[1] != 1) return false; for (U kind : {3u, 2u}) { U b = a; while (b < count && u[b].v[1] == kind) b++; std::sort(u.begin() + a, u.begin() + b, [](const Use& x, const Use& y) { return x.v[5] < y.v[5]; }); a = b; } for (U i = a; i < count; i++) if (u[i].v[1] == 2 || u[i].v[1] == 3) return false;
    names.clear(); std::vector<U> places; U o = first; for (auto& e : u) { size_t i = std::find(names.begin(), names.end(), e.name) - names.begin(); if (i == names.size()) { if (e.name.size() + 1 > next - o) return false; places.push_back(o); names.push_back(e.name); memcpy(d + o, e.name.c_str(), e.name.size() + 1); o += (U)e.name.size() + 1; } e.v[0] = places[i]; } if (o != next) return false;
    for (U i = 0; i < count; i++) memcpy(d + at + i * 32, u[i].v, 32); memcpy(p + code, w.data(), words * 4); U s[4]; check(p, n, s); memcpy(p + 4, s, 16); return true;
}
}
