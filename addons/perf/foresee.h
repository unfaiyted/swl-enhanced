// The memory behind `foresee` (t_disk.h): which pieces of the game's large files a place needs, how a place is known again by the first few of them, and in which order they are read. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <algorithm>
#include <unordered_map>
#include <vector>
namespace foresee {
typedef uint32_t U; typedef uint64_t U64;
enum { FILES = 256, MOST = 40000, AGES = 8, EARLY = 0x100, AGE = 0xFF, SIGNS = 2000, ENOUGH = 12, WITHIN = 3000, GAP = 128 << 10, RUN = 1 << 20, LONGEST = 64 << 20, MAGIC = 0x31464C53 };
struct Piece { U file, at, len, note; }; // note: in how many visits in a row it was not wanted (AGE), and whether it was wanted while the place loaded (EARLY)
static U64 key(U file, U at) { return (U64)file << 32 | at; } static U64 key(const Piece& p) { return key(p.file, p.at); }
static bool sane(const Piece& p) { return p.file < FILES && p.len && p.len <= LONGEST && p.at <= 0xFFFFFFFF - p.len; }
typedef std::vector<Piece> List; typedef std::unordered_map<U64, Piece> Visit;
// What was known of a place, and what this visit wanted. What nobody wanted in AGES visits is forgotten. If it is too much, what the loading wanted stays, then what was wanted last.
static List merge(const List& old, const Visit& now) {
    List o; Visit left = now; for (auto p : old) { if (!sane(p)) continue; auto i = left.find(key(p)); if (i == left.end()) { if ((p.note & AGE) < AGES) { p.note++; o.push_back(p); } continue; } p.len = i->second.len; p.note = (p.note | i->second.note) & EARLY; o.push_back(p); left.erase(i); }
    for (auto& i : left) if (sane(i.second)) { Piece p = i.second; p.note &= EARLY; o.push_back(p); }
    auto rank = [](const Piece& p) { return (p.note & EARLY ? 0 : 1000) + (p.note & AGE); }; std::sort(o.begin(), o.end(), [&](const Piece& a, const Piece& b) { int x = rank(a), y = rank(b); return x != y ? x < y : key(a) < key(b); }); if (o.size() > MOST) o.resize(MOST); return o;
}
// As a file: magic, how many, a sum over them, the pieces. Anything odd is as if there were none.
static U sum(const List& l) { U h = 2166136261u; for (auto& p : l) for (U v : {p.file, p.at, p.len, p.note}) h = (h ^ v) * 16777619u; return h; }
static std::vector<char> pack(const List& l) { U head[3] = {MAGIC, (U)l.size(), sum(l)}; std::vector<char> o(sizeof head + l.size() * sizeof(Piece)); memcpy(o.data(), head, sizeof head); if (!l.empty()) memcpy(o.data() + sizeof head, l.data(), l.size() * sizeof(Piece)); return o; }
static List unpack(const char* d, size_t n) { U head[3]; List l; if (n < sizeof head) return l; memcpy(head, d, sizeof head); if (head[0] != MAGIC || head[1] > MOST || n != sizeof head + head[1] * sizeof(Piece)) return l; l.resize(head[1]); if (head[1]) memcpy(l.data(), d + sizeof head, n - sizeof head); if (sum(l) != head[2]) return List(); for (auto& p : l) if (!sane(p)) return List(); return l; }
// Signs: pieces that only one place wants while it loads. ENOUGH different ones within WITHIN ms, and that place is being loaded.
struct Signs {
    struct Sign { U64 key; int zone; }; std::vector<Sign> all; std::unordered_map<int, U> hits; U from = 0; bool any = false;
    void begin() { all.clear(); still(); } void still() { hits.clear(); any = false; }
    static bool taken(U64 k) { return !((k * 0x9E3779B97F4A7C15ull) >> 62); } // one in four, and the same ones for every place: enough to know it by, and a quarter of the memory
    void add(int zone, const List& l) { for (auto& p : l) if (p.note & EARLY && taken(key(p))) all.push_back({key(p), zone}); }
    void ready() { std::sort(all.begin(), all.end(), [](const Sign& a, const Sign& b) { return a.key != b.key ? a.key < b.key : a.zone < b.zone; }); std::vector<Sign> o; std::unordered_map<int, U> n; for (size_t i = 0, k; i < all.size(); i = k) { for (k = i + 1; k < all.size() && all[k].key == all[i].key; k++) {} if (k == i + 1 && n[all[i].zone]++ < SIGNS) o.push_back(all[i]); } o.shrink_to_fit(); all.swap(o); }
    int seen(U64 k, U ms) { // a piece that was not wanted before in this visit. The place, or 0
        auto i = std::lower_bound(all.begin(), all.end(), k, [](const Sign& s, U64 k) { return s.key < k; }); if (i == all.end() || i->key != k) return 0; if (!any || ms - from > WITHIN) { hits.clear(); from = ms; any = true; }
        U n = ++hits[i->zone]; if (n < ENOUGH) return 0; for (auto& h : hits) if (h.first != i->zone && h.second * 2 >= n) return 0; return i->zone; }
};
// The way through the disk: what the loading wants first, then the rest, each from the front of the files to their end, with small gaps read as well.
struct Run { U file, at, len, first, n; }; // first, n: its pieces in the list, which is put into the same order
static std::vector<Run> plan(List& l, U64 most) {
    auto late = [](const Piece& p) { return !(p.note & EARLY); }; std::sort(l.begin(), l.end(), [&](const Piece& a, const Piece& b) { return late(a) != late(b) ? late(b) : key(a) < key(b); }); std::vector<Run> o; U64 sum = 0;
    for (U i = 0; i < l.size(); i++) { auto& p = l[i]; if (!o.empty()) { Run& r = o.back(); U64 end = (U64)r.at + r.len, to = std::max<U64>(end, (U64)p.at + p.len); if (r.file == p.file && late(l[r.first]) == late(p) && p.at >= r.at && p.at <= end + GAP && to - r.at <= RUN) { if (sum + (to - end) > most) break; sum += to - end; r.len = (U)(to - r.at); r.n++; continue; } } if (sum + p.len > most) break; o.push_back({p.file, p.at, p.len, i, 1}); sum += p.len; }
    return o;
}
}
