// The table of who told and the look over all groups (addons/perf/news.h): against a plain set, with trees in which marks are set with and without telling.
#include "../addons/perf/news.h"
#include <stdio.h>
#include <map>
#include <random>
#include <vector>
using namespace news; [[maybe_unused]] static auto g_other = (bool (*)(ahead::Node*, ahead::Node*, ahead::Memory&))ahead::look; static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL news: %s\n", w); } }
int main() {
    std::mt19937 r(4); static Told t; t.clear(); bool same = true, none = true; ck("nothing told", !t.who(16) && !t.who(0));
    for (int round = 0; round < 300; round++) { std::map<uintptr_t, unsigned> m; for (int k = r() % 3000; k--;) { uintptr_t g = 0x10000 + r() % 4000 * 16; int w = r() % WHO; t.add(g, w); m[g] |= bit(w); } same &= t.n == (int)m.size() && !t.full; for (int k = 0; k < 4000; k++) { uintptr_t g = 0x10000 + k * 16; auto i = m.find(g); same &= t.who(g) == (i == m.end() ? 0 : i->second); } t.clear(); for (auto& i : m) none &= !t.who(i.first); }
    ck("as a plain set", same); ck("cleared", none); t.turn = Told::TURNS - 1; t.add(32, MOVED); t.clear(); ck("the count of turns begins anew", t.turn == 1 && !t.who(32)); for (int i = 0; i < Told::FULL; i++) t.add(i * 16 + 16, LAMP); ck("just full", !t.full && t.n == Told::FULL); t.add(16, MOVED); ck("one it has still fits", !t.full && t.who(16) == (bit(LAMP) | bit(MOVED))); t.add(1 << 24, LAMP); ck("one more does not, and it says so", t.full && !t.who(1 << 24)); t.clear(); ck("and is usable again", !t.full && !t.n);
    enum { N = 500 }; static char g[N][0x60]; static ahead::Node node[N], end; for (int i = 0; i < N; i++) { node[i] = {i + 1 < N ? &node[i + 1] : 0, 0, i ? &node[i - 1] : &end, 0, {}, g[i]}; } end = {&node[N - 1], &node[0], &node[0], 0, {}, 0};
    bool right = true; for (int round = 0; round < 2000; round++) { Found w = {}; w.groups = N; t.clear(); int first = -1; memset(g, 0, sizeof g); for (int i = 0; i < N; i++) { int one = 1; memcpy(g[i] + ahead::USERS, &one, 4); if (r() % 20) continue; unsigned who = 0; bool news = false, bad = false; for (int k = r() % 3; k--;) who |= bit(r() % WHO); for (int k = 0; k < WHAT; k++) if (r() % 2) { int no = 0; if (k == BOUNDS) g[i][ahead::CHANGED] = 1; else if (k == SHADOW) g[i][ahead::STALE] = 1; else memcpy(g[i] + ahead::USERS, &no, 4); w.what[k]++; news = true; bool knew = k == SHADOW ? who & (bit(LAMP) | bit(LAMPOFF)) : k == NOBODY ? who & (bit(EMPTY) | bit(MADE)) : who & (bit(MOVED) | bit(KIND) | bit(LEFT) | bit(MADE)); if (!knew) { w.missed[k]++; bad = true; } }
            for (int k = 0; k < WHO; k++) if (who & bit(k)) t.add((uintptr_t)g[i], k); w.news += news; w.idle += who && !news; if (bad && first < 0) first = i; }
        Found f = look(end.left, &end, t); right &= f.groups == w.groups && f.news == w.news && f.idle == w.idle && !memcmp(f.what, w.what, sizeof f.what) && !memcmp(f.missed, w.missed, sizeof f.missed) && f.first == (first < 0 ? 0 : g[first]); }
    ck("what is told and what is not", right); node[7].group = 0; look(end.left, &end, t); ck("a place without a group is passed over", true); end = {&end, &end, 0, 0, {}, 0}; ck("no groups at all", look(end.left, &end, t).groups == 0);
    printf(g_bad ? "news: %d of %d wrong\n" : "news: all %d right\n", g_bad ? g_bad : g_n, g_n); return g_bad != 0;
}
