// Who of the other players is hidden in a crowd, without Windows, so test/perf_test.cpp can check it.
#pragma once
#include <algorithm>
namespace crowd {
struct Who { float away; bool keep, hidden; int id; }; // away: distance squared. keep: must be seen, whatever the distance. hidden: is it now. id: the caller's
// Shown are all who must be, all within `close` metres, and then the nearest until `most` are seen. Whoever is seen already counts as a fifth nearer than he is, so that nobody flickers at the border. Sets `hidden`, returns how many are.
static inline int choose(Who* w, int n, int most, float close) {
    int seen = 0, out = 0; auto rank = [](const Who& a) { return a.hidden ? a.away : a.away * .64f; };
    std::sort(w, w + n, [&](const Who& a, const Who& b) { bool x = a.keep, y = b.keep; return x != y ? x : rank(a) != rank(b) ? rank(a) < rank(b) : a.id < b.id; }); // those who must be seen take their places first
    for (int i = 0; i < n; i++) { bool show = w[i].keep || w[i].away <= close * close || !(w[i].away >= 0); if (show) seen++; w[i].hidden = !show; }
    for (int i = 0; i < n; i++) if (w[i].hidden) { if (seen < most) { w[i].hidden = false; seen++; } else out++; }
    return out;
}
}
