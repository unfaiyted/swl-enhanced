// The way through the client's tree of groups (addons/perf/ahead.h): against a plain walk in order, with trees that change between two ways through.
#include "../addons/perf/ahead.h"
#include <stdio.h>
#include <map>
#include <vector>
#include <random>
using namespace ahead; static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL ahead: %s\n", w); } }
struct Group { char b[0x57]; }; static Node g_end; static std::map<unsigned, Node*> g_all; // ordered by key: what must come out
static Node* tree(std::vector<Node*>& v, int a, int z, Node* up, std::mt19937& r) { if (a >= z) return 0; int m = a + (int)(r() % (unsigned)(z - a)); Node* n = v[m]; n->parent = up; n->left = tree(v, a, m, n, r); n->right = tree(v, m + 1, z, n, r); return n; } // of any shape
static void hang(std::mt19937& r) { std::vector<Node*> v; for (auto& p : g_all) v.push_back(p.second); g_end = {&g_end, &g_end, 0, 0, {}, 0}; if (v.empty()) return; g_end.parent = tree(v, 0, (int)v.size(), &g_end, r); g_end.left = v[0]; g_end.right = v.back(); }
static void add(unsigned k) { if (g_all.count(k)) return; auto g = new Group(); int one = 1; memcpy(g->b + USERS, &one, 4); g_all[k] = new Node{0, 0, 0, 0, {k, 0}, g->b}; }
static void drop(std::map<unsigned, Node*>::iterator i) { delete (Group*)i->second->group; delete i->second; g_all.erase(i); }
static bool order() { Node* p = g_end.left; for (auto& a : g_all) { if (p != a.second) return false; p = next(p); } return p == &g_end; }
static bool kept(const Memory& m) { if (m.n != (int)(g_all.size() < MOST ? g_all.size() : MOST)) return false; int i = 0; for (auto& a : g_all) { if (i == m.n) break; if (m.at[i].node != a.second || m.at[i].group != a.second->group) return false; i++; } return true; }
int main() {
    std::mt19937 r(3); static Memory m; hang(r); ck("nothing there", order() && !look(g_end.left, &g_end, m) && m.n == 0); add(5); hang(r); ck("a single one", order() && !look(g_end.left, &g_end, m) && m.n == 1);
    bool same = true, quiet = true, list = true, found = true; for (int round = 0; round < 400; round++) { // some come, some go, and what is remembered of those that are gone must do no harm
        for (int k = r() % 60; k--;) add(r() % 100000); for (int k = r() % 40; k-- && !g_all.empty();) { auto i = g_all.lower_bound(r() % 100000); if (i != g_all.end()) drop(i); } if (round == 200) while (g_all.size() > 3) drop(g_all.begin());
        hang(r); same &= order(); quiet &= !look(g_end.left, &g_end, m); list &= kept(m); if (g_all.empty()) continue; auto i = g_all.begin(); std::advance(i, r() % g_all.size()); char* g = i->second->group; // one that needs something, anywhere
        for (int what = 0; what < 4; what++) { char was[sizeof(Group)]; memcpy(was, g, sizeof was); char* keep = g; if (what == 0) memset(g + USERS, 0, 4); else if (what == 1) g[CHANGED] = 1; else if (what == 2) g[STALE] = (char)0x80; else i->second->group = 0; found &= look(g_end.left, &g_end, m); if (what == 3) i->second->group = keep; memcpy(keep, was, sizeof was); }
    } ck("in order", same); ck("nothing to do: said so", quiet); ck("remembered as it is", list); ck("each reason to do something is seen", found);
    for (unsigned k = 0; k < MOST + 500; k++) add(200000 + k); hang(r); ck("more than can be remembered", order() && !look(g_end.left, &g_end, m) && !look(g_end.left, &g_end, m) && kept(m)); auto last = g_all.rbegin()->second->group; last[STALE] = 1; ck("also beyond that", look(g_end.left, &g_end, m)); last[STALE] = 0;
    while (!g_all.empty()) drop(g_all.begin()); hang(r); ck("all gone", !look(g_end.left, &g_end, m) && m.n == 0); printf(g_bad ? "ahead: %d of %d wrong\n" : "ahead: all %d right\n", g_bad ? g_bad : g_n, g_n); return g_bad != 0;
}
