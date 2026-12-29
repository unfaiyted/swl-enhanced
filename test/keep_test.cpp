// What stays in the client's store (addons/perf/store.h) and which textures are kept (addons/perf/texkeep.h), the latter against a plain list.
#include "../addons/perf/store.h"
#include "../addons/perf/texkeep.h"
#include <stdio.h>
#include <random>
static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL keep: %s\n", w); } }
int main() {
    { using namespace store; std::vector<char> k; unsigned full; auto go = [&](std::vector<Thing> t, unsigned now, unsigned long long most) { return choose(t, now, most, k, full); };
      ck("nothing", go({}, 5, 1000) == 0 && k.empty() && !full);
      ck("the latest stay", go({{90, 1800, 400, false}, {80, 1800, 400, false}, {70, 1800, 400, false}}, 100, 900) == 800 && k == std::vector<char>({1, 1, 0}) && full == 1);
      ck("too old goes, on the second", go({{100, 1800, 400, false}, {99, 1800, 400, false}}, 1900, 9000) == 400 && k == std::vector<char>({1, 0}) && !full);
      ck("a long life", go({{0, 65535, 400, false}}, 65535, 9000) == 400 && go({{0, 65535, 400, false}}, 65536, 9000) == 0); ck("no life at all, but used just now", go({{7, 0, 400, false}}, 7, 9000) == 400);
      ck("what failed goes", go({{90, 1800, 400, true}, {80, 1800, 400, false}}, 100, 9000) == 400 && k == std::vector<char>({0, 1})); ck("nothing allowed", go({{90, 1800, 0, false}}, 100, 0) == 0 && !k[0]);
      ck("nothing older takes the place of what is too large", go({{90, 1800, 900, false}, {80, 1800, 300, false}}, 100, 800) == 0 && full == 2); ck("a size of 0 counts", go({{90, 1800, 0, false}}, 100, 9000) == LEAST);
      std::vector<Thing> many(MOST + 100, {90, 1800, 0, false}); go(many, 100, ~0ull); ck("not too many", k[MOST - 1] && !k[MOST] && full == 100); ck("no overflow", go({{90, 1800, 0xFFFFFFFF, false}, {90, 1800, 0xFFFFFFFF, false}}, 100, ~0ull) == 0x1FFFFFFFEull);
      Limit l; l.now = 256; ck("limit: stays while there is room", l.look(640, -1, 200, 256) == 256 && l.look(300, 50, 200, 256) == 256);
      ck("limit: one step down, and the next when more is lost", l.look(255, 50, 200, 256) == 150 && l.look(255, 50, 150, 256) == 150 && l.look(240, 50, 150, 256) == 150 && l.look(239, 50, 150, 256) == 112 && l.look(300, 50, 112, 256) == 112);
      ck("limit: no step while the client has enough free inside", l.look(200, 97, 112, 256) == 112 && l.look(200, 192, 112, 256) == 112 && l.look(200, 96, 112, 256) == 84); ck("limit: up while plenty is free inside", l.look(200, 193, 84, 256) == 116);
      ck("limit: up again in steps", l.look(383, 50, 112, 256) == 116 && l.look(384, -1, 112, 256) == 148); ck("limit: after room the next step comes at once", l.look(250, -1, 100, 256) == 75 && l.look(250, -1, 75, 256) == 75);
      for (int i = 0; i < 9; i++) l.look(500, -1, 0, 256); ck("limit: no further than wished", l.now == 256 && l.look(500, -1, 0, 768) == 288 && l.look(500, -1, 0, 128) == 128); ck("limit: very short, nothing", l.look(127, 500, 128, 128) == 0 && l.look(300, 50, 0, 128) == 0 && l.look(400, -1, 0, 128) == 32);
      for (int i = 0; i < 9; i++) l.look(500, -1, 0, 128); l.moved(704, -1, 128); l.moved(500, 204, 128); ck("limit: another zone, room enough", l.look(500, -1, 128, 128) == 128); l.moved(300, 50, 100); ck("limit: another zone, down to a quarter for a while", l.look(300, 300, 25, 128) == 25 && l.look(500, 300, 25, 128) == 25 && l.look(300, 300, 25, 128) == 25 && l.look(300, 300, 25, 128) == 25 && l.look(300, 300, 25, 128) == 57);
      Room r; ck("room", r.look(500) && r.look(256) && !r.look(255) && !r.look(383) && r.look(384) && r.look(300)); }
    { using namespace texkeep; std::mt19937 r(5); struct Plain { Key k; Part p[2]; }; std::vector<Plain> want; Store s; int held[2] = {}, given = 0; bool same = true, limit = true, once = true; std::vector<char> alive(200001); // want: the latest last
      for (int i = 1; i <= 200000; i++) { Key k = {}; k.v[5] = r() % 60; k.v[8] = r() % 2; int w = r() % 2; std::vector<Part> out[2]; auto at = want.end(); for (auto j = want.begin(); j != want.end(); ++j) if (j->k == k) at = j;
          if (r() % 3) { Part p = {(void*)(size_t)i, (unsigned)(r() % 1000)}; alive[i] = 1; held[w]++; s.put(k, w, p, out); Plain q = {k, {}}; if (at != want.end()) { q = *at; want.erase(at); } q.p[w] = p; want.push_back(q); unsigned long long most = r() % 50 ? 20000 : r() % 3000; s.trim(most, out); limit &= s.bytes <= most;
              auto sum = [&] { unsigned long long b = 0; for (auto& x : want) b += x.p[0].bytes + x.p[1].bytes; return b; }; while (!want.empty() && sum() > most) want.erase(want.begin()); same &= sum() == s.bytes; }
          else { void* p = s.take(k, w); void* q = at == want.end() ? 0 : at->p[w].p; same &= p == q; if (q) { Plain x = *at; want.erase(at); x.p[w] = {}; if (x.p[!w].p) want.push_back(x); } if (p) { once &= alive[(size_t)p] == 1; alive[(size_t)p] = 0; given++; held[w]--; } }
          for (int v = 0; v < 2; v++) for (auto& p : out[v]) { once &= alive[(size_t)p.p] == 1; alive[(size_t)p.p] = 0; held[v]--; } same &= s.all.size() == want.size() && s.at.size() == want.size(); }
      std::vector<Part> out[2]; int left = held[0] + held[1]; s.clear(out); ck("as the plain list", same); ck("never over the limit", limit); ck("each is given back once", once && given > 1000 && (int)(out[0].size() + out[1].size()) == left && s.all.empty() && s.at.empty() && !s.bytes);
      s.put({}, SMALL, {(void*)1, 0}, out); out[0].clear(); s.clear(out); ck("one of no size goes too", out[0].size() == 1 && s.all.empty()); Costs c; Key k = {}; ck("not seen", c.of(k) < 0); c.learn(k, 3); ck("seen", c.of(k) == 3); for (int i = 0; i < Costs::MOST + 5; i++) { k.v[0] = i; c.learn(k, 1); } ck("not endless", c.ms.size() <= Costs::MOST); }
    printf(g_bad ? "keep: %d of %d wrong\n" : "keep: all %d right\n", g_bad ? g_bad : g_n, g_n); return g_bad != 0;
}
