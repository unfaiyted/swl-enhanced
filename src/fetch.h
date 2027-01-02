// Clothes, weapons and figures as one more step of the launcher's download, for who has "Full client" ticked: what is ordered when, how long Start is held back for it, and when it comes back. What is missing says extras.h; how the launcher is asked for a file, launcherorder.h.
// No Windows here and no launcher, so test/fetch_test.cpp plays all of it through.
// Start is only held while this says so again and again (holds). Nothing of the launcher is changed for it: if our part stops, in whatever way, nobody says so any more, and Start is as the launcher made it. docs/client/launcher.md, "Clothes, weapons and figures".
#pragma once
#include <stdio.h>
#include <deque>
#include "due.h"
#include "extras.h"
namespace fetch {
using extras::Want; using extras::U; using extras::U64;
enum { ONCE = 8 /* under way at a time; the launcher itself loads five at a time */, STEP = 2 /* ordered in one picture at most */, STILL = 30000, FAILS = 4 /* in a row */, LOST = 90000 /* an order of which nothing was heard is counted as failed */, BEAT = 3000 /* our other thread has to show itself as often */, MARGIN = 2000 /* MB that stay free: the launcher makes its files 1 GB at a time */, QUIET = 300 /* before this nothing is covered: mostly nothing is missing */, TRIES = 15000 /* ms until the next try while the connection is gone, later 30 and 60 s */, WATCH = 1000, GONE_FOR = 1800000 /* then it is over */, GIVES = 3 /* a file that failed in so many starts is left to the game, until it changes */ };
enum State { OFF /* not wanted, or the launcher is not done */, LOOKS /* what is missing? */, GETS, ALL /* nothing is missing any more */, STOPPED };
enum Why { NO_REASON, PAUSED, SWITCHED, ANYWAY, STOOD, FAILED, ROOM, BUSY /* repair or "Apply" */, UNSURE, WHYS };
inline const char* said(Why w) { static const char* const t[WHYS] = {"", "the player paused it", "the player switched it off", "the player wants to play now", "nothing has moved for 30 seconds", "several files in a row did not come", "there is too little room on the disk", "the launcher repairs or loads something itself", "something is not as expected"}; return t[w]; }
enum Is { MISSING, UNDERWAY, THERE, REFUSED, GONE /* it is not in the index any more */ };
// What the launcher does for us. enter: false, not now (one of its own threads is at work there), and nothing else may be asked; errors, bytes: its own counters, which can be asked at any time
struct Hands { virtual ~Hands() {} virtual bool enter() = 0; virtual void leave() = 0; virtual Is look(const Want&) = 0; virtual bool order(const Want&) = 0; virtual U errors() = 0; virtual U64 bytes() = 0; };
struct Now { uint32_t at = 0; bool idle = false /* the launcher is done, and nothing of its own begins */, known = true /* and is still the one we know */; };

class Job {
    struct Out { U i; uint32_t at; }; std::vector<Want> want; std::vector<Out> out; U next = 0; uint32_t since = 0, moved = 0, begun = 0, rated = 0; U errors = 0; U64 bytes = 0, work = 0, did = 0; std::deque<std::pair<uint32_t, U64>> last; /* the last minute: when, and how much was done by then */ int row = 0; bool begins = false, anyway = false; U told = 0, owed = 0; /* told: of this row, by the launcher's counter; owed: what was under way when the small ones were passed over, and may still be counted */ size_t once;
    static U64 effort(const Want& w) { return w.size + 32768ull; } // for the clock and the bar: thousands of files of a few hundred bytes take their time, too
    void came(const Want& w) { have++; got += w.size; did += effort(w); }
    bool enough(uint32_t at) { // several in a row did not come. If that was the small ones at the beginning, the server may lack just those: the rest is still tried
        if (row < FAILS) return false; if (keeps) { lose(at); return true; } U n = next; while (n < want.size() && want[n].group == extras::LOADING) n++; if (!next || want[next - 1].group != extras::LOADING || n >= want.size()) return stop(FAILED), true; next = n; owed = (U)out.size() - std::min((U)out.size(), told); out.clear(); row = told = 0; return false; }
    void stop(Why w) { is = STOPPED; why = w; lost = false; out.clear(); }
    // Only for who waits out a lost connection (keeps). Nothing tells us that it is gone, and the client never asks again for a file it gave up: such a file stays "under way" for good. So when nothing has come for STILL, what was under way is laid aside (old), and one file at a time is tried, rarely, until one comes
    struct Old { U i; int loss; /* which loss it was under way at; 0: a try */ }; std::vector<Old> old; U other = 0; int losses = 0, tries = 0; bool doubt = false; uint32_t lostAt = 0, askAt = 0, seenAt = 0; // other: where the files begin that are not the small ones of the loading screens; further on, how far the tries have come there
    bool tiny(U i) const { return i < want.size() && want[i].group == extras::LOADING; }
    void past() { if (!tiny(next) && next < other) next = other; } // what was tried in between
    void lose(uint32_t now) { losses++; for (auto& o : out) old.push_back({o.i, losses}); out.clear(); row = 0; last.clear();
        if (doubt && tiny(next)) { doubt = false; next = other; moved = now; return; } lost = true; tries = 0; lostAt = askAt = now; } // doubt: after the last loss it was one of the others that came. If the small ones stop again, the server lacks just those
    void watch(uint32_t now, Hands& h) { // late ones and the tries
        if (due::age(now, seenAt) < WATCH) return; seenAt = now; bool any = false, late = false, others = false; for (size_t k = 0; k < old.size();) { const Old o = old[k]; if (h.look(want[o.i]) != THERE) { k++; continue; } came(want[o.i]); any = true; late |= o.loss == losses; others |= !tiny(o.i); old.erase(old.begin() + k); } if (!any) return; moved = now; if (!lost) return;
        if (tries <= 1 && !late) for (auto& o : old) if (o.loss == losses) failed.push_back(want[o.i]); lost = false; last.clear(); doubt = others && tiny(next); } // the first try came at once: then it was not the connection but those files
    void attempt(uint32_t now, Hands& h) { if (tries && due::age(now, askAt) < (TRIES << std::min(tries - 1, 2))) return; past(); U& at = tiny(next) && tries % 2 && other < want.size() ? other : next; for (Is s; at < want.size() && (s = h.look(want[at])) != MISSING; at++) if (s == THERE) came(want[at]);
        if (at >= want.size()) return; askAt = now; tries++; if (h.order(want[at])) old.push_back({at, 0}); at++; }
public:
    bool keeps = false, lost = false; // lost: nothing comes, and it waits
    State is = OFF; Why why = NO_REASON; U files = 0, have = 0; U64 all = 0, got = 0, disk = 0; std::vector<Want> failed; // in bytes over the network; failed: for the list that is kept (Fails)
    void look(uint32_t now) { const bool k = keeps; *this = Job(anyway, once); keeps = k; is = LOOKS; since = moved = now; } explicit Job(bool a = false, size_t o = ONCE) : anyway(a), once(o) {} // the launcher is done: another thread finds out what is missing
    void breaks() { last.clear(); } // it stood for a reason of ours: that says nothing about the speed
    void sign(uint32_t now) { moved = now; }                                                  // it goes on with that
    void found(std::vector<Want> w, uint32_t now) { if (is != LOOKS) return; want = std::move(w); files = (U)want.size(); for (auto& x : want) { all += x.size; disk += x.disk(); work += effort(x); } while (other < want.size() && tiny(other)) other++; is = want.empty() ? ALL : GETS; begins = true; begun = moved = rated = now; }
    void give(Why w) { if (is == LOOKS || is == GETS) stop(w); }                              // no room, or not sure
    void pause() { give(PAUSED); } void off() { if (is != ALL) { is = STOPPED; why = SWITCHED; out.clear(); } } void play() { anyway = true; give(ANYWAY); }
    bool can() const { return is == STOPPED && why != BUSY && why != UNSURE; }                // "Get them now" can be offered
    bool left() const { return is == STOPPED && have < files; } bool chose() const { return anyway; }
    void again() { anyway = false; }                                                           // asked for by the player: after this look() follows
    void step(const Now& n, Hands& h) { // in each picture of the launcher
        if (is == LOOKS || is == GETS) { if (!n.known) return stop(UNSURE); if (!n.idle) return stop(BUSY); if (due::age(n.at, moved) >= STILL) { if (!keeps || is != GETS) return stop(STOOD); if (!lost) lose(n.at); } } if (is != GETS) return;
        { const U e = h.errors(); const U64 b = h.bytes(); if (begins) { begins = false; errors = e; bytes = b; } if (b != bytes) { bytes = b; moved = n.at; } if (e != errors) { U more = e > errors ? e - errors : 0; const U old = std::min(more, owed); owed -= old; more -= old; row += (int)more; told += more; errors = e; } } // it counts what it gave up; which one it was shows shows only by its not coming
        if (!h.enter()) return; struct Leave { Hands& h; ~Leave() { h.leave(); } } leave{h};
        if (keeps) { if (old.size()) watch(n.at, h); if (lost) { if (due::age(n.at, lostAt) >= GONE_FOR) return stop(STOOD); attempt(n.at, h); return; } past(); }
        for (size_t k = 0; k < out.size();) { const Want& w = want[out[k].i]; const Is s = h.look(w); const bool late = s == UNDERWAY && due::age(n.at, out[k].at) >= LOST; if (s == UNDERWAY && !late) { k++; continue; }
            if (s == THERE) { came(w); row = told = 0; moved = n.at; } else { failed.push_back(w); if (s != UNDERWAY) row++; } out.erase(out.begin() + k); }
        if (enough(n.at)) return;
        for (int k = 0; k < STEP && out.size() < once && next < want.size();) { const Want& w = want[next]; const Is s = h.look(w); if (s == THERE) { came(w); next++; moved = n.at; continue; } if (s == GONE || s == REFUSED) { next++; continue; } if (s == MISSING && !h.order(w)) { failed.push_back(w); next++; row++; if (enough(n.at)) return; k++; continue; } out.push_back({next++, n.at}); k++; }
        if (out.empty() && next >= want.size()) { is = ALL; return; }
        if (due::age(n.at, rated) >= 2000) { rated = n.at; last.push_back({n.at, did}); while (last.size() > 2 && due::age(n.at, last[1].first) >= 60000) last.pop_front(); } }
    bool holds(uint32_t now, uint32_t beat) const { return (is == LOOKS || is == GETS) && !anyway && due::age(now, moved) < STILL && due::age(now, beat) < BEAT; } // may Start be held at this moment? beat: when our other thread was last seen
    bool covers(uint32_t now, uint32_t beat) const { return holds(now, beat) && (is == GETS || due::age(now, since) >= QUIET); } // and is there something to show
    int minutes(uint32_t now) const { if (is != GETS || lost || last.size() < 2 || due::age(now, begun) < 5000) return -1; const double rate = (last.back().second - last.front().second) * 1000. / std::max(1, due::age(last.back().first, last.front().first)); if (rate < 1) return -1; const double m = (work - did) / rate / 60; return m < 1 ? 0 : m > 999 ? 999 : (int)(m + .5); } // by the files and the bytes of the last minute. -1: not known yet, 0: less than one
    void line(char* o, size_t n, uint32_t now, int percent) const { // the words where Start is
        if (is == LOOKS) { snprintf(o, n, "Looking which clothes, weapons and figures are missing: %d %%", percent); return; } const int m = minutes(now); char t[32] = ""; if (m >= 0) snprintf(t, sizeof t, m ? ", about %d min" : ", less than a minute", m);
        snprintf(o, n, "Downloading clothes, weapons and figures: %u of %u MB%s", mb(got), mb(all), t); }
    static U mb(U64 b) { return (U)((b + 500000) / 1000000); }
    void rest(char* o, size_t n) const { // the line on the panel: beforehand and while it goes on both sizes, afterwards what is left and why
        if (is == GETS) { snprintf(o, n, "Once only: %u MB to download, %.1f GB on the disk", mb(all), disk / 1e9); return; } if (!left()) { *o = 0; return; }
        static const char* const t[WHYS] = {"", "paused", "off", "goes on next time", "no answer, goes on next time", "some failed, goes on next time", "", "goes on next time", "not now"}; if (why == ROOM) snprintf(o, n, "Clothes and figures need %.1f GB of free disk", disk / 1e9 + MARGIN / 1000.); else snprintf(o, n, "Extra files, %u MB left: %s", mb(all - got), t[why]); }
    int percent() const { return work ? (int)(did * 100 / work) : 0; }
};

// Files that did not come, by start: one that Funcom's server does not have would else hold Start back at each start. As text, a line for each: kind, id, the start of its checksum, how often
struct Fails { struct One { U kind, id; U64 hash; int n; }; std::vector<One> all;
    void read(const char* t) { all.clear(); One o; unsigned long long h; int used; while (sscanf(t, "%u %u %llx %d%n", &o.kind, &o.id, &h, &o.n, &used) == 4 && all.size() < 20000) { o.hash = h; all.push_back(o); t += used; } }
    std::string text() const { std::string s; char l[80]; for (auto& o : all) { snprintf(l, sizeof l, "%u %u %llx %d\n", o.kind, o.id, (unsigned long long)o.hash, o.n); s += l; } return s; }
    One* find(U kind, U id) { for (auto& o : all) if (o.kind == kind && o.id == id) return &o; return 0; }
    void sift(std::vector<Want>& w, const extras::Index& x) { if (all.empty()) return; std::vector<Want> keep; for (auto& a : w) { One* o = find(a.kind, a.id); const extras::Entry* e = x.find(a.kind, a.id); if (!o || !e || o->hash != extras::hashOf(*e) || o->n < GIVES) keep.push_back(a); } w.swap(keep); }
    void add(const std::vector<Want>& w, const extras::Index& x) { for (auto& a : w) { const extras::Entry* e = x.find(a.kind, a.id); if (!e) continue; const U64 h = extras::hashOf(*e); One* o = find(a.kind, a.id); if (!o) { if (all.size() < 20000) all.push_back({a.kind, a.id, h, 1}); } else if (o->hash != h) { o->hash = h; o->n = 1; } else o->n++; } }
};
// "Full client" has brought everything there is in Funcom's packages. Without it tens of thousands of meshes and textures of theirs are missing; what the tick in the options says may be a tick that was never applied
inline bool complete(const extras::Index& x) { U in = 0, no = 0; for (auto* v : {&x.meshes, &x.textures}) for (auto& e : *v) if (e.flags & extras::PACKAGE) { in++; no += e.file == extras::GONE; } return in > 1000 && no <= 50; }
}
