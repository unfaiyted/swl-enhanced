// The reading behind t_ahead.h: no Windows and nothing of the client but how its lists are laid out, so ./build.sh test can check it.
#pragma once
#include <stdint.h>
#include <string.h>
#include <xmmintrin.h>
namespace ahead {
static inline void hint(uintptr_t p) { _mm_prefetch((const char*)p, _MM_HINT_T0); } // only a hint: cannot fail, not even for an address that is gone
// The groups of equal things to draw: a sorted tree, as the client's library makes it.
struct Node { Node *right, *left, *parent; int colour; unsigned key[2]; char* group; };
enum { USERS = 0xC, CHANGED = 0x55, STALE = 0x56 }; // of a group: how many things are in it, and two marks for "work this out anew"
static Node* next(Node* n) { // in order; after the last comes the end, which is where the tree hangs
    if (Node* r = n->right) { while (r->left) r = r->left; return r; } Node* p = n->parent; while (n == p->right) { n = p; p = p->parent; } return n->right != p ? p : n;
}
enum { MOST = 32768, EARLY = 32 }; // how many are remembered; how many steps beforehand they are fetched
struct Seen { Node* node; char* group; }; struct Memory { int n; Seen at[MOST]; };
static void hint(const Seen& s) { hint((uintptr_t)s.node); hint((uintptr_t)s.group + USERS); hint((uintptr_t)s.group + STALE); }
// Goes through all of them as the client does, but only looks. The order is that of the last time; where something came or went since, a few hints are for the wrong place, which costs nothing but time.
// true: at least one needs something done to it. false: the client's own way through would change nothing.
static bool look(Node* first, Node* end, Memory& m) {
    int i = 0, had = m.n; bool work = false; for (int k = 0; k < EARLY && k < had; k++) hint(m.at[k]);
    for (Node* p = first; p != end; p = next(p), i++) { if (i + EARLY < had) hint(m.at[i + EARLY]); char* g = p->group; if (i < MOST) m.at[i] = {p, g}; if (!g) { work = true; continue; } int users; memcpy(&users, g + USERS, 4); work |= !users || g[CHANGED] || g[STALE]; }
    m.n = i < MOST ? i : MOST; return work;
}
}
