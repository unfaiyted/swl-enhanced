// What of the client's textures is kept after it let them go, and in what order they go in the end. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
#include <string.h>
#include <list>
#include <unordered_map>
#include <vector>
namespace texkeep {
struct Key { unsigned v[9]; bool operator==(const Key& o) const { return !memcmp(v, o.v, sizeof v); } }; // the number of the file (6), how it is used (2), how many of the largest sizes the settings leave out
struct Hash { size_t operator()(const Key& k) const { unsigned h = 2166136261u; for (unsigned x : k.v) h = (h ^ x) * 16777619u ^ x >> 15; return h; } };
struct Part { void* p = 0; unsigned bytes = 0; };
// Two parts of one texture, as the client lets go of them one by one: 0 the texture itself with its small version, 1 its full version
enum { SMALL, FULL };
struct Store { // the store owns what is in it. What has to go is added to `out`, for the caller to let go of
    struct Item { Key k; Part part[2]; }; std::list<Item> all; std::unordered_map<Key, std::list<Item>::iterator, Hash> at; unsigned long long bytes = 0; // the latest first
    void put(const Key& k, int which, Part p, std::vector<Part> (&out)[2]) {
        auto i = at.find(k); if (i == at.end()) { all.push_front({k, {}}); at[k] = all.begin(); } else all.splice(all.begin(), all, i->second);
        Part& has = all.front().part[which]; if (has.p) { bytes -= has.bytes; out[which].push_back(has); } has = p; bytes += p.bytes;
    }
    void* take(const Key& k, int which) { // it belongs to the caller from now on
        auto i = at.find(k); if (i == at.end()) return 0; auto it = i->second; Part p = it->part[which]; if (!p.p) return 0; it->part[which] = {}; bytes -= p.bytes;
        if (it->part[!which].p) all.splice(all.begin(), all, it); else { all.erase(it); at.erase(i); } return p.p;
    }
    void trim(unsigned long long most, std::vector<Part> (&out)[2]) { // the oldest go first, until no more than this is left
        while (!all.empty() && bytes > most) { Item& o = all.back(); for (int w = 0; w < 2; w++) if (o.part[w].p) { bytes -= o.part[w].bytes; out[w].push_back(o.part[w]); } at.erase(o.k); all.pop_back(); }
    }
    void clear(std::vector<Part> (&out)[2]) { trim(0, out); while (!all.empty()) { for (int w = 0; w < 2; w++) if (all.back().part[w].p) out[w].push_back(all.back().part[w]); all.pop_back(); } at.clear(); bytes = 0; } // also those of no size
};
struct Costs { // how long each texture took the client, so a hit can say what it spared, and a miss whether it could have been one
    enum { MOST = 8192 }; std::unordered_map<Key, float, Hash> ms;
    void learn(const Key& k, double t) { if (ms.size() >= MOST && !ms.count(k)) ms.clear(); ms[k] = (float)t; }
    double of(const Key& k) const { auto i = ms.find(k); return i == ms.end() ? -1 : i->second; }
};
}
