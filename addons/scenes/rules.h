// What the developer's addon "scenes" decides, without the client, so test/scenes_test.cpp can check it: docs/cutscenes.md
#pragma once
#include <string.h>
#include <vector>
namespace scenes {
typedef unsigned U;
// ---- files of a scene ----
struct File { U type, inst; bool operator==(const File& o) const { return type == o.type && inst == o.inst; } };
inline const char* kind(U type) { switch (type) { case 1010001: return "mesh"; case 1010002: return "skeleton"; case 1010003: return "animation"; case 1010004: return "texture"; case 1010030: case 1010516: return "model"; case 1010207: return "effect"; case 1000622: return "package"; case 1000636: case 1010042: case 1010008: return "picture"; } return "file"; }
// What the client orders and when it is there, by our clock in ms. The newest orders win; nothing grows
struct Orders {
    struct One { File f; double asked, came; bool failed; }; enum { SETS = 1024, WAYS = 4 }; One t[SETS][WAYS];
    void clear() { memset(t, 0, sizeof t); } static U at(const File& f) { return ((f.inst * 2654435761u) ^ (f.type * 40503u)) >> 22; }
    void ask(const File& f, double now) { One* s = t[at(f)]; One* o = 0; for (int i = 0; i < WAYS; i++) if (s[i].f == f) o = &s[i]; if (o && !o->came) return; /* still under way: the first one counts */ if (!o) { o = s; for (int i = 1; i < WAYS; i++) if (s[i].asked < o->asked) o = &s[i]; } *o = {f, now, 0, false}; }
    bool come(const File& f, double now, bool failed) { One* s = t[at(f)]; for (int i = 0; i < WAYS; i++) if (s[i].f == f && !s[i].came) { s[i].came = now; s[i].failed = failed; return true; } return false; }
    template <class F> void each(double from, double to, F f) const { for (auto& s : t) for (auto& o : s) if (o.f.type && o.asked >= from && o.asked <= to) f(o); }
};
// What a scene needed and did not have when it went on
struct Missing {
    struct One { File f; float after; }; std::vector<One> v; // after: seconds later, below 0: not yet
    void begin(const std::vector<File>& need, const std::vector<File>& have) { for (auto& n : need) { bool is = false; for (auto& h : have) is |= h == n; for (auto& o : v) is |= o.f == n; if (!is && v.size() < 512) v.push_back({n, -1}); } }
    int look(const std::vector<File>& have, float since) { int left = 0; for (auto& o : v) { if (o.after >= 0) continue; for (auto& h : have) if (h == o.f) { o.after = since; break; } left += o.after < 0; } return left; }
};
// ---- the longer wait ----
struct Wait { // for each run of a scene once. The client ends the wait by itself as soon as everything is there
    enum { KEEP = 8, SETTLE = 160 }; U had[KEEP] = {}; int n = 0; U settling = 0; double from = 0, last = 0; // SETTLE: 5 rounds at a little over 30 fps, as no computer hits 30 exactly
    float more(U handle, bool may, float seconds) { if (!may) return 0; for (U h : had) if (h == handle) return 0; had[n++ % KEEP] = handle; return seconds; }
    void held(U handle, double now) { settling = handle; from = last = now; } // in each round in which files are waited for: the last one is where the client begins to count
    bool hold(U handle, int frames, bool may, double now) { // the client lets 5 rounds pass for things to settle: 167 ms at 30 fps, 42 at 120. True: one round more. The last of them lasts until the next one begins, so it counts, too. At 30 fps and below that is never more than the client's own 5
        if (settling != handle) return false; double step = now - last; last = now; if (step > 34) step = 34; return may && frames == 1 && now - from + step < SETTLE; }
};
}
