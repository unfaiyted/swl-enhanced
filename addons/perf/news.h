// The counting behind t_news.h: which groups have told that they have news, and whether that is all that the client then finds. No Windows and nothing of the client but how its lists are laid out, so ./build.sh test can check it.
#pragma once
#include <algorithm>
#include "ahead.h"
namespace news {
enum Who { MOVED, KIND, LEFT, LAMP, LAMPOFF, MADE, EMPTY, WHO }; // who told: the places in the client, see t_news.h
enum What { BOUNDS, SHADOW, NOBODY, WHAT };                      // what the client looks for in a group: the two marks, and that nothing is in it any more
static unsigned bit(int who) { return 1u << who; }
static const unsigned TELLS[WHAT] = {bit(MOVED) | bit(KIND) | bit(LEFT) | bit(MADE), bit(LAMP) | bit(LAMPOFF), bit(EMPTY) | bit(MADE)}; // which of them would explain it. A new group has the first mark from birth, and nothing in it yet
// The groups that told since the last look. Only compared, never read: one may be gone. Emptied by counting up `turn`, so that costs nothing.
struct Told {
    enum { SLOTS = 16384, FULL = SLOTS * 3 / 4, TURNS = 1 << 24 }; struct Slot { uintptr_t group; unsigned turn : 24, who : 8; }; static_assert(WHO <= 8, "a bit for each");
    Slot at[SLOTS]; uintptr_t all[FULL]; unsigned turn; int n; bool full; // all: each once, as they came. full: more told than fit, so nothing can be said this time
    void clear() { n = 0; full = false; if (++turn >= TURNS) { memset(at, 0, sizeof at); turn = 1; } }
    Slot* place(uintptr_t g) { unsigned i = (unsigned)(g >> 4) * 2654435761u >> 18; while (at[i].turn == turn && at[i].group != g) i = (i + 1) % SLOTS; return &at[i]; }
    void add(uintptr_t g, int who) { Slot* s = place(g); if (s->turn != turn) { if (n >= FULL) { full = true; return; } s->group = g; s->turn = turn; s->who = 0; all[n++] = g; } s->who |= bit(who); }
    unsigned who(uintptr_t g) { Slot* s = place(g); return s->turn == turn ? s->who : 0; }
};
struct Found { int groups, news, what[WHAT], missed[WHAT], idle; char* first; }; // news: groups with any of it. missed: of these, nobody told. idle: told, but there is nothing to do any more. first: one that was missed
// Those that told, in the order in which the client would come to them: by their own key, the second half first. That is also the order of its tree. Reads them, so they must be alive. How many
[[maybe_unused]] static int sorted(const Told& t, char** out) {
    for (int i = 0; i < t.n; i++) out[i] = (char*)t.all[i]; auto key = [](const char* g) { unsigned k[2]; memcpy(k, g, 8); return (unsigned long long)k[1] << 32 | k[0]; }; std::sort(out, out + t.n, [&](const char* a, const char* b) { return key(a) < key(b); }); return t.n;
}
// The place of a group in the tree, by its key; 0 if it is not there. `end`: where the tree hangs
[[maybe_unused]] static ahead::Node* where(ahead::Node* end, const char* g) {
    unsigned k[2]; memcpy(k, g, 8); ahead::Node* hit = 0; for (ahead::Node* p = end->parent; p;) if (p->key[1] < k[1] || (p->key[1] == k[1] && p->key[0] < k[0])) p = p->right; else { hit = p; p = p->left; } return hit && hit->group == g ? hit : 0;
}
// As the client goes through them, but only looks. Whoever calls holds the lock under which groups tell.
static Found look(ahead::Node* first, ahead::Node* end, Told& t) {
    Found f = {}; int known = 0; for (ahead::Node* p = first; p != end; p = ahead::next(p)) {
        f.groups++; char* g = p->group; if (!g) continue; int users; memcpy(&users, g + ahead::USERS, 4); bool is[WHAT] = {g[ahead::CHANGED] != 0, g[ahead::STALE] != 0, users == 0}; if (!is[0] && !is[1] && !is[2]) continue;
        f.news++; unsigned who = t.who((uintptr_t)g); known += who != 0; bool bad = false; for (int i = 0; i < WHAT; i++) if (is[i]) { f.what[i]++; if (!(who & TELLS[i])) { f.missed[i]++; bad = true; } } if (bad && !f.first) f.first = g; }
    f.idle = t.n - known; return f;
}
}
