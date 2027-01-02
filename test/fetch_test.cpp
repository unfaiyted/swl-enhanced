// src/fetch.h against a launcher made up here: ./build.sh test. Each way in which Start comes back.
#include "../src/fetch.h"
#include <functional>
#include <map>
using namespace fetch; static int bad, n; static void ck(const char* what, bool ok) { n++; if (!ok) { bad++; printf("FAIL %s\n", what); } }
struct Server : Hands { std::map<U, std::pair<Is, uint32_t>> f; uint32_t now = 0, takes = 200; U err = 0; U64 got = 0; int inside = 0, orders = 0, most = 0, perStep = 0; bool taken = false, dead = false, deaf = false; std::function<bool(U)> wrong = [](U) { return false; }, refuses = [](U) { return false; }; // wrong: the checksum does not fit
    bool enter() override { if (taken) return false; inside++; perStep = 0; return true; } void leave() override { inside--; }
    Is look(const Want& w) override { ck("only asked while inside", inside == 1); auto i = f.find(w.id); return i == f.end() ? MISSING : i->second.first; }
    bool order(const Want& w) override { ck("only ordered while inside", inside == 1); orders++; ck("two in a picture at most", ++perStep <= STEP); if (refuses(w.id)) return false; f[w.id] = {UNDERWAY, now}; int u = 0; for (auto& x : f) u += x.second.first == UNDERWAY; most = u > most ? u : most; return true; }
    U errors() override { return err; } U64 bytes() override { return got; }
    void run() { for (auto& x : f) if (x.second.first == UNDERWAY && now - x.second.second >= takes && !dead) { if (deaf) { if (x.second.second) err++, x.second.second = now + 1000000; continue; } got += 100; x.second.first = wrong(x.first) ? REFUSED : THERE; } } };
static std::vector<Want> some(U k) { std::vector<Want> w; for (U i = 1; i <= k; i++) w.push_back({extras::MESH, i, 1000000, extras::CLOTHES}); return w; }
struct Play { Server s; Job j; uint32_t t; bool idle = true, known = true, beats = true; uint32_t beat; explicit Play(U k = 40, uint32_t at = 1000) : t(at), beat(at) { j.look(t); if (k) j.found(some(k), t); }
    void run(uint32_t ms) { for (const uint32_t e = ms / 16; ticks < e; ticks++) { t += 16; s.now = t; if (beats) beat = t; s.run(); j.step({t, idle, known}, s); } ticks = 0; } uint32_t ticks = 0; bool held() { return j.holds(t, beat); } };
int main() {
    { Play p; ck("held while it loads", p.held()); p.run(700); ck("still", p.held() && p.j.have); p.run(60000); ck("all there: Start is back", p.j.is == ALL && !p.held() && p.j.have == 40 && p.j.got == p.j.all); ck("never more than eight at a time", p.s.most <= ONCE && p.s.orders == 40); }
    { Play p(0); ck("while it looks nothing is covered at once", p.held() && !p.j.covers(p.t, p.beat)); p.j.found({}, p.t); ck("nothing missing: no step at all", !p.held() && p.j.is == ALL); }
    { Play p(0); p.run(1000); ck("a long look is shown", p.j.covers(p.t, p.beat)); p.run(28000); ck("a look that stands", p.held()); p.run(3000); ck("is given up", !p.held() && p.j.why == STOOD); p.j.found(some(3), p.t); ck("what it finds later changes nothing", !p.held()); }
    { Play p(0); for (int i = 0; i < 6; i++) { p.run(20000); p.j.sign(p.t); } ck("a look that goes on may take long", p.held()); }
    { Play p; p.run(700); p.s.dead = true; p.run(29000); ck("nothing moves for 29 s", p.held()); p.run(2000); ck("for 30 s: Start is back", !p.held() && p.j.why == STOOD); const int o = p.s.orders; p.s.dead = false; p.run(5000); ck("and nothing more is ordered", p.s.orders == o && !p.held()); }
    { Play p; p.s.takes = 100000; for (int i = 0; i < 80; i++) { p.run(1000); p.s.got += 5000; } ck("a slow line that moves is waited for", p.held()); }
    { Play p; p.s.deaf = true; p.run(3000); ck("no connection: the launcher counts errors, Start is back soon", !p.held() && p.j.why == FAILED); }
    { Play p; p.s.wrong = [](U) { return true; }; p.run(3000); ck("wrong checksums in a row", !p.held() && p.j.why == FAILED && p.j.failed.size() >= FAILS); }
    { Play p; p.s.wrong = [](U i) { return i % 5 == 0; }; p.run(60000); ck("single wrong ones: the others come, and it ends", p.j.is == ALL && p.j.have == 32 && p.j.failed.size() == 8 && !p.held()); }
    { Play p; p.s.refuses = [](U) { return true; }; p.run(200); ck("the launcher takes no orders", !p.held() && p.j.why == FAILED); }
    auto small = [](U k, U more) { auto w = some(k + more); for (U i = 0; i < k; i++) w[i].group = extras::LOADING, w[i].size = 500; return w; };
    { Play p(0); p.j.found(small(100, 30), p.t); p.s.wrong = [](U i) { return i <= 100; }; p.run(60000); ck("the server lacks the small ones: after a few of them the clothes come", p.j.is == ALL && p.j.have == 30 && p.s.orders <= 30 + 12 && p.j.failed.size() >= FAILS); }
    { Play p(0); p.j.found(small(100, 30), p.t); p.s.deaf = true; p.run(6000); ck("no connection at all: Start is back soon", !p.held() && p.j.why == FAILED && p.s.orders <= 2 * ONCE); }
    { Play p(0); p.j.found(small(100, 0), p.t); p.s.wrong = [](U) { return true; }; p.run(3000); ck("nothing but small ones, and they do not come", !p.held() && p.j.why == FAILED); }
    { Play p(0); p.j.found(small(4000, 40), p.t); p.run(50000); const int m = p.j.minutes(p.t), q = p.j.percent(); ck("the small ones move the bar, and the time is no nonsense", m >= 0 && m <= 3 && q > 10 && p.held()); p.run(300000); ck("and all come", p.j.is == ALL && p.j.have == 4040 && p.j.percent() == 100); }
    { Play p; p.run(700); p.j.give(ROOM); ck("no room", !p.held()); char o[200]; p.j.rest(o, sizeof o); ck("and it says how much", strstr(o, "GB of free disk")); }
    { Play p; p.run(700); p.j.pause(); ck("paused", !p.held() && p.j.can() && p.j.left()); const int o = p.s.orders; p.run(3000); ck("nothing is ordered then", p.s.orders == o); p.j.again(); p.j.look(p.t); p.j.found(some(40), p.t); ck("on again by hand", p.held()); p.run(60000); ck("and what has come is not ordered twice", p.j.is == ALL && p.s.orders == 40); }
    { Play p; p.run(700); p.j.off(); ck("switched off", !p.held() && p.j.why == SWITCHED); }
    { Play p; p.run(700); p.j.play(); ck("play now anyway", !p.held()); p.j.look(p.t); p.j.found(some(40), p.t); p.run(500); ck("not held again in this run", !p.held() && p.j.chose()); }
    { Play p; p.run(700); p.idle = false; p.run(16); ck("repair or Apply", !p.held() && p.j.why == BUSY && !p.j.can()); p.idle = true; p.run(1000); ck("nothing goes on by itself", !p.held()); p.j.look(p.t); ck("after that it looks anew", p.held()); }
    { Play p; p.run(700); p.known = false; p.run(16); ck("not sure of something", !p.held() && p.j.why == UNSURE && !p.j.can()); }
    { Play p(4000); p.run(700); p.beats = false; p.run(2900); ck("our other thread is late", p.held()); p.run(200); ck("or dead: Start is back", !p.held()); }
    { Play p; p.run(700); const uint32_t t = p.t; ck("our pictures stop too: the time alone is enough", p.j.holds(t + STILL - 1000, t + STILL - 1000) && !p.j.holds(t + STILL + 1, t + STILL + 1)); }
    { Play p; p.s.taken = true; p.run(20000); ck("the launcher is busy in there: nothing is asked", p.s.orders == 0 && p.held()); p.run(11000); ck("for too long", !p.held()); }
    { Play p(40, 0xFFFFF000u); p.run(60000); ck("while the clock begins at 0 again", p.j.is == ALL); } { Play p(40, 0x7FFFF000u); p.run(60000); ck("on day 25", p.j.is == ALL); }
    { Play p(400); char o[200]; p.j.line(o, sizeof o, p.t, 0); ck("the words", !strcmp(o, "Downloading clothes, weapons and figures: 0 of 400 MB")); p.run(8000); p.j.line(o, sizeof o, p.t, 0); ck("with the time", strstr(o, "less than a minute")); p.j.rest(o, sizeof o); ck("both sizes", !strcmp(o, "Once only: 400 MB to download, 0.8 GB on the disk")); }
    { extras::Index x; extras::Entry e = {}; e.kind = extras::MESH; e.id = 1; e.hash[0] = 7; x.meshes.push_back(e); Fails f; auto w = some(1); for (int i = 0; i < GIVES; i++) { auto v = w; f.sift(v, x); ck("a file that failed is tried again", v.size() == 1); f.add(w, x); Fails g; g.read(f.text().c_str()); ck("kept as it is", g.text() == f.text()); f = g; } auto v = w; f.sift(v, x); ck("after three starts no more", v.empty()); x.meshes[0].hash[0] = 8; v = w; f.sift(v, x); ck("until it is another one", v.size() == 1); f.add(w, x); ck("and it counts anew", f.all[0].n == 1); f.read("rubbish 1 2"); ck("rubbish is nothing", f.all.empty()); }
    { extras::Index x; for (U i = 0; i < 3000; i++) { extras::Entry e = {}; e.kind = extras::MESH; e.id = i; e.flags = extras::PACKAGE; e.file = 1; x.meshes.push_back(e); } ck("the full client", complete(x)); for (U i = 0; i < 60; i++) x.meshes[i].file = extras::GONE; ck("not the full one", !complete(x)); ck("nothing known", !complete(extras::Index())); }
    printf(bad ? "FAIL fetch_test: %d of %d\n" : "PASS fetch_test: %d of %d wrong\n", bad, n); return bad != 0;
}
