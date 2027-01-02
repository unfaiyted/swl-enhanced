// Clothes, weapons and figures as one more step of the launcher's download, for who has "Full client" ticked: what is ordered when, how long Start is held back for it, and when it comes back. What is missing says extras.h; how the launcher is asked for a file, launcherorder.h.
// No Windows here and no launcher, so test/fetch_test.cpp plays all of it through.
// Start is only held while this says so again and again (holds). Nothing of the launcher is changed for it: if our part stops, in whatever way, nobody says so any more, and Start is as the launcher made it. docs/client/launcher.md, "Clothes, weapons and figures".
#pragma once
#include <stdio.h>
#include <time.h>
#include <unordered_set>
#include "due.h"
#include "extras.h"
namespace fetch {
using extras::Want; using extras::U; using extras::U64;
enum { ONCE = 5 /* under way at a time: the launcher loads no more at once (Hands::most), so others would only wait, and they stay with it when the connection is lost */, HOLD = 300000 /* Start is held for so long in one run at most, all in all */, STEP = 2 /* ordered in one picture at most */, STILL = 30000, FAILS = 4 /* in a row, and it ends for this run */, FEWER = 2 /* in a row: from here on half as many at a time */, LOOK = 20 /* so many answers are looked at together */, SLOW = 4 /* times as long as at the beginning: half as many at a time, and when it is one only, the end for this run */, LOST = 90000 /* an order of which nothing was heard is counted as failed */, BEAT = 3000 /* our other thread has to show itself as often */, MARGIN = 2000 /* MB that stay free: the launcher makes its files 1 GB at a time */, QUIET = 300 /* before this nothing is covered: mostly nothing is missing */, TRIES = 15000 /* ms until the next try while the connection is gone, later 30 and 60 s (keeps) */, WATCH = 1000, GONE_FOR = 1800000 /* then it is over */, GIVES = 3 /* a file that failed in so many starts is left to the game, until it changes. Before that it is asked for again after a day, then after a week */ };
enum State { OFF /* not wanted, or the launcher is not done */, LOOKS /* what is missing? */, GETS, ALL /* nothing is missing any more */, STOPPED };
enum Why { NO_REASON, PAUSED, SWITCHED, ANYWAY, STOOD, FAILED, ROOM, BUSY /* repair or "Apply" */, UNSURE, SLOWED, WHYS };
inline const char* said(Why w) { static const char* const t[WHYS] = {"", "the player paused it", "the player switched it off", "the player wants to play now", "nothing has moved for 30 seconds", "several files in a row did not come", "there is too little room on the disk", "the launcher repairs or loads something itself", "something is not as expected", "the answers take much longer than at the beginning, so the server is left in peace"}; return t[w]; }
enum Tick { UNTICKED, TICKED, UNREAD /* it could not be read: as if it were not ticked */ }; // "Full client" in the launcher's options
enum Is { MISSING, UNDERWAY, THERE, REFUSED, GONE /* it is not in the index any more */ };
// What the launcher does for us. enter: false, not now (one of its own threads is at work there), and nothing else may be asked; errors, bytes: its own counters, which can be asked at any time
struct Hands { virtual ~Hands() {} virtual bool enter() = 0; virtual void leave() = 0; virtual Is look(const Want&) = 0; virtual bool order(const Want&) = 0; virtual U errors() = 0; virtual U64 bytes() = 0; virtual U most() { return 99; } /* how many it loads at once */ };
struct Pace { U files = 0, worst = 0, most = 0; U64 bytes = 0, ms = 0; }; // since somebody last looked
struct Now { uint32_t at = 0; bool idle = false /* the launcher is done, and nothing of its own begins */, known = true /* and is still the one we know */; };

class Job {
    struct Out { U i; uint32_t at; }; std::vector<Want> want; std::vector<Out> out; U next = 0; uint32_t since = 0, moved = 0, begun = 0, rated = 0; U errors = 0; U64 bytes = 0, work = 0, did = 0; struct Mark { uint32_t at; U64 did; }; std::vector<Mark> marks; std::vector<Out> left; /* still with the launcher when we gave up */ uint32_t spent = 0, last = 0, asked = 0; bool holding = false, beside = false, cut = false; double rate = 0; int row = 0; bool begins = false, anyway = false; U told = 0; /* of this row, by the launcher's counter */ size_t once;
    static U64 effort(const Want& w) { return w.size + 300000ull; } // for the clock and the bar: it is the files that count, not the MB. Measured on a Steam Deck, 129 requests: 0.3 s until the server answers, whatever the size, and then 0.1 s for 106 KB
    // So as not to be a burden for the server. Each file is asked for once in a run. Failures in a row, or answers that get slow: fewer at a time, then none
    std::unordered_set<U64> once_; size_t limit; double usual = 0, sum = 0; int seen = 0; bool eased = false;
    void fewer() { limit = limit > 1 ? limit / 2 : 1; } void rough() { if (row >= FEWER && !eased) eased = true, fewer(); } void smooth() { row = told = 0; eased = false; }
    void answer(const Want& w, U ms) { const U load = w.size / 50; /* ms that 50 KB a second would take, so a slow line with large files does not count as a slow server */ sum += ms > load ? ms - load : 0; if (++seen < LOOK) return; const double a = sum / seen; sum = seen = 0; if (!usual) { usual = std::max(a, 250.); return; } if (a <= usual * SLOW) return; if (limit <= 1) return stop(SLOWED); fewer(); }
    void past(const Want& w) { did += effort(w); } void failing(const Want& w) { failed.push_back(w); past(w); } void came(const Want& w) { have++; got += w.size; past(w); }
    bool wants() const { return (is == LOOKS || is == GETS) && !anyway && !beside; }
    uint32_t used(uint32_t now) const { return spent + (holding && last ? due::age(now, last) : 0); }
    int reckon(uint32_t now, U64 todo) const { if (is != GETS || lost || rate < 1 || due::age(now, begun) < 5000) return -1; const double m = todo / rate / 60; return m < 1 ? 0 : m > 999 ? 999 : (int)(m + .5); }
    void waiting(const Now& n, Hands& h) { // no connection, and we gave up. Nothing new is asked for: where there is no connection, a new download can make the launcher's window stand still (docs/client/launcher.md, "How fast"). But if one of those it still has comes, the connection is back
        if (!n.idle || !n.known) return left.clear(); if (due::age(n.at, asked) < 1000 || !h.enter()) return; asked = n.at; bool back = false; for (size_t k = 0; k < left.size();) { const Want& w = want[left[k].i]; const Is s = h.look(w); if (s == UNDERWAY) { k++; continue; } if (s == THERE) came(w), back = true; else failing(w); left.erase(left.begin() + k); } h.leave();
        if (!back) return; is = GETS; why = NO_REASON; beside = begins = true; out.swap(left); left.clear(); for (auto& o : out) o.at = n.at; smooth(); marks.clear(); rate = 0; begun = moved = rated = n.at; }
    // Only for who waits out a lost connection (keeps): the game, on the list of characters. Nothing tells us there that it is gone, and the client never asks again for a file it gave up: such a file stays "under way" for good. So when nothing has come for STILL, what was under way is laid aside (old), and one file at a time is tried, rarely, until one comes
    struct Old { U i; int loss; /* which loss it was under way at; 0: a try */ }; std::vector<Old> old; int losses = 0, tries = 0; uint32_t lostAt = 0, askAt = 0, seenAt = 0;
    bool first(const Want& w) { return once_.insert((U64)w.kind << 32 | w.id).second; } // not asked for in this run yet
    void lose(uint32_t now) { losses++; for (auto& o : out) old.push_back({o.i, losses}); out.clear(); smooth(); marks.clear(); rate = 0; lost = true; tries = 0; lostAt = askAt = now; }
    void watch(uint32_t now, Hands& h) { // late ones and the tries
        if (due::age(now, seenAt) < WATCH) return; seenAt = now; bool any = false, late = false; for (size_t k = 0; k < old.size();) { const Old o = old[k]; if (h.look(want[o.i]) != THERE) { k++; continue; } came(want[o.i]); any = true; late |= o.loss == losses; old.erase(old.begin() + k); } if (!any) return; moved = now; if (!lost) return;
        if (tries <= 1 && !late) for (auto& o : old) if (o.loss == losses) failed.push_back(want[o.i]); lost = false; marks.clear(); rate = 0; } // the first try came at once: then it was not the connection but those files
    void attempt(uint32_t now, Hands& h) { if (tries && due::age(now, askAt) < (TRIES << std::min(tries - 1, 2))) return; for (; next < want.size(); next++) { const Want& w = want[next]; const Is s = h.look(w); if (s == THERE) came(w); else if (s == UNDERWAY) old.push_back({next, 0}); else if (s == MISSING && first(w)) break; else past(w); }
        if (next >= want.size()) return; askAt = now; tries++; if (h.order(want[next])) old.push_back({next, 0}); else failing(want[next]); next++; }
    bool enough(uint32_t now) { if (row < FAILS) return false; if (keeps) { lose(now); return true; } cut = told > 0; stop(FAILED); return true; } // several in a row did not come
    void stop(Why w) { is = STOPPED; why = w; lost = false; left.clear(); if (w == STOOD || w == FAILED) left.swap(out); out.clear(); }
public:
    bool keeps = false, lost = false; // lost: nothing comes, and it waits
    static inline uint32_t hold = HOLD; // a test's is shorter
    State is = OFF; Why why = NO_REASON; U files = 0, have = 0; Pace pace; U64 all = 0, got = 0, disk = 0; std::vector<Want> failed; // in bytes over the network; failed: for the list that is kept (Fails)
    void look(uint32_t now) { Job j(anyway, once); j.spent = used(now); j.keeps = keeps; if (why != BUSY) j.once_.swap(once_); /* after a repair they may be gone again */ if (limit) j.limit = limit; *this = std::move(j); is = LOOKS; since = moved = now; holding = wants() && spent < hold; last = due::stamp(now); } explicit Job(bool a = false, size_t o = ONCE) : anyway(a), once(o), limit(o) {} // the launcher is done: another thread finds out what is missing
    void breaks(uint32_t now) { marks.clear(); rate = 0; for (auto& o : out) o.at = now; } // it stood for a reason of ours: that says nothing about the speed, nor about the server
    void sign(uint32_t now) { moved = now; }                                                  // it goes on with that
    void found(std::vector<Want> w, uint32_t now) { if (is != LOOKS) return; want = std::move(w); files = (U)want.size(); for (auto& x : want) { all += x.size; disk += x.disk(); work += effort(x); } is = want.empty() ? ALL : GETS; begins = true; begun = moved = rated = now; }
    void give(Why w) { if (is == LOOKS || is == GETS) stop(w); }                              // no room, or not sure
    void pause() { give(PAUSED); } void off() { if (is != ALL) { stop(SWITCHED); } } void play() { anyway = true; give(ANYWAY); }
    bool can() const { return is == STOPPED && why != BUSY && why != UNSURE; }                // "Get them now" can be offered
    bool some() const { return is == STOPPED && have < files; } bool waits() const { return is == STOPPED && !left.empty(); } bool resumed() const { return beside; } bool chose() const { return anyway; }
    void drop() { left.clear(); out.clear(); is = OFF; why = NO_REASON; holding = false; } // as if nothing of this were there: "Full client" is not ticked any more
    void again() { anyway = false; }                                                           // asked for by the player: after this look() follows
    void step(const Now& n, Hands& h) { // in each picture of the launcher
        spent = used(n.at); last = due::stamp(n.at); struct Held { Job& j; ~Held() { j.holding = j.wants() && j.spent < hold; } } held{*this}; if (waits()) return waiting(n, h);
        if (is == LOOKS || is == GETS) { if (!n.known) return stop(UNSURE); if (!n.idle) return stop(BUSY); if (due::age(n.at, moved) >= STILL) { if (!keeps || is != GETS) return stop(STOOD); if (!lost) lose(n.at); } } if (is != GETS) return;
        { const U e = h.errors(); const U64 b = h.bytes(); if (begins) { begins = false; errors = e; bytes = b; } if (b != bytes) { bytes = b; moved = n.at; } if (e != errors) { const U more = e > errors ? e - errors : 0; row += (int)more; told += more; errors = e; rough(); } } // it counts what it gave up; which one it was shows only by its not coming
        if (!h.enter()) return; struct Leave { Hands& h; ~Leave() { h.leave(); } } leave{h};
        if (keeps) { if (!old.empty()) watch(n.at, h); if (lost) { if (due::age(n.at, lostAt) >= GONE_FOR) return stop(STOOD); return attempt(n.at, h); } }
        for (size_t k = 0; k < out.size();) { const Want& w = want[out[k].i]; const Is s = h.look(w); const bool late = s == UNDERWAY && due::age(n.at, out[k].at) >= LOST; if (s == UNDERWAY && !late) { k++; continue; }
            if (s == THERE) { const U ms = due::age(n.at, out[k].at); pace.files++; pace.bytes += w.size; pace.ms += ms; pace.worst = std::max(pace.worst, ms); came(w); smooth(); moved = n.at; out.erase(out.begin() + k); answer(w, ms); if (is != GETS) return; continue; } failing(w); if (s != UNDERWAY) row++, rough(); out.erase(out.begin() + k); }
        if (enough(n.at)) return;
        const size_t most = std::min<size_t>(limit, std::max<U>(1, h.most())); for (int k = 0; k < STEP && out.size() < most && next < want.size();) { const Want& w = want[next]; const Is s = h.look(w); if (s == THERE) { came(w); next++; moved = n.at; continue; } if (s == GONE || s == REFUSED) { past(w); next++; continue; } if (s == MISSING && !first(w)) { past(w); next++; continue; } if (s == MISSING && !h.order(w)) { failing(w); next++; row++; if (enough(n.at)) return; k++; continue; } out.push_back({next++, n.at}); k++; } pace.most = std::max(pace.most, (U)out.size());
        if (out.empty() && next >= want.size()) { is = ALL; return; }
        if (due::age(n.at, rated) >= 2000) { rated = n.at; marks.push_back({n.at, did}); if (marks.size() > 31) marks.erase(marks.begin()); const Mark& m = marks[0]; if (marks.size() > 1) rate = (did - m.did) * 1000. / due::age(n.at, m.at); } } // over the last minute
    bool holds(uint32_t now, uint32_t beat) const { return wants() && used(now) < hold && due::age(now, moved) < STILL && due::age(now, beat) < BEAT; } // may Start be held at this moment? beat: when our other thread was last seen
    bool covers(uint32_t now, uint32_t beat) const { return holds(now, beat) && (is == GETS || due::age(now, since) >= QUIET); } // and is there something to show
    int minutes(uint32_t now) const { return reckon(now, work - did); } // -1: not known yet, 0: less than one
    void line(char* o, size_t n, uint32_t now, int percent) const { // the words where Start is
        if (is == LOOKS) { snprintf(o, n, "Looking which clothes, weapons and figures are missing: %d %%", percent); return; } const int m = minutes(now), cap = (int)((hold - std::min(hold, used(now)) + 59999) / 60000); char t[48] = "", a[16], b[16]; if (m > cap) snprintf(t, sizeof t, ", Start comes back in %d min", std::max(1, cap)); else if (m >= 0) snprintf(t, sizeof t, m ? ", about %d min" : ", less than a minute", m);
        snprintf(o, n, "Clothes, weapons and figures: %s of %s files%s", many(a, have), many(b, files), t); }
    static const char* many(char (&o)[16], U v) { if (v < 1000) snprintf(o, sizeof o, "%u", v); else if (v < 1000000) snprintf(o, sizeof o, "%u,%03u", v / 1000, v % 1000); else snprintf(o, sizeof o, "%u,%03u,%03u", v / 1000000, v / 1000 % 1000, v % 1000); return o; }
    static U mb(U64 b) { return (U)((b + 500000) / 1000000); }
    void rest(char* o, size_t n, uint32_t now = 0, bool held = true) const { // the line on the panel: beforehand and while it goes on both sizes, afterwards what is left and why
        if (is == GETS && !held) { char t[32] = "", a[16]; const int m = minutes(now); if (m >= 0) snprintf(t, sizeof t, m ? ", about %d min" : ", less than a minute", m); snprintf(o, n, "You can play now. The rest loads while this is open: %s files%s", many(a, files - have - (U)std::min<size_t>(failed.size(), files - have)), t); return; }
        if (is == GETS) { snprintf(o, n, "Once only: %u MB to download, %.1f GB on the disk", mb(all), disk / 1e9); return; } if (!some()) { *o = 0; return; }
        static const char* const t[WHYS] = {"", "paused", "off", "goes on next time", "", "", "", "goes on next time", "not now", ""}; if (why == ROOM) snprintf(o, n, "Clothes and figures need %.1f GB of free disk", disk / 1e9 + MARGIN / 1000.); else if (why == STOOD || (why == FAILED && cut)) snprintf(o, n, "Connection lost. The rest comes next time."); else if (why == FAILED) snprintf(o, n, "Some files did not come. The rest comes next time."); else if (why == SLOWED) snprintf(o, n, "The server is busy. The rest comes next time."); else snprintf(o, n, "Extra files, %u MB left: %s", mb(all - got), t[why]); }
    int percent() const { return std::max(work ? (int)(did * 100 / work) : 0, (int)(std::min(spent, hold) / (hold / 100))); } // how far it is until Start comes back
};

// Files that did not come, by start: one that Funcom's server does not have would else hold Start back at each start. As text, a line for each: kind, id, the start of its checksum, how often, when last
struct Fails { struct One { U kind, id; U64 hash; int n; U64 at; /* seconds since 1970 */ }; std::vector<One> all;
    void read(const char* t) { all.clear(); One o; unsigned long long h; int used; while (all.size() < 20000) { char l[96]; const size_t n = strcspn(t, "\n"); if (!n || n >= sizeof l) return; memcpy(l, t, n); l[n] = 0; unsigned long long at = 0; if (sscanf(l, "%u %u %llx %d%n", &o.kind, &o.id, &h, &o.n, &used) != 4) return; sscanf(l + used, "%llu", &at); o.at = at; o.hash = h; all.push_back(o); t += n; if (*t) t++; } }
    std::string text() const { std::string s; char l[96]; for (auto& o : all) { snprintf(l, sizeof l, "%u %u %llx %d %llu\n", o.kind, o.id, (unsigned long long)o.hash, o.n, (unsigned long long)o.at); s += l; } return s; }
    One* find(U kind, U id) { for (auto& o : all) if (o.kind == kind && o.id == id) return &o; return 0; }
    static bool again(const One& o, U64 now) { return o.n < GIVES && (now < o.at /* the clock was set back */ || now - o.at >= (o.n <= 1 ? 86400u : 7 * 86400u)); }
    void sift(std::vector<Want>& w, const extras::Index& x, U64 now = time(0)) { if (all.empty()) return; std::vector<Want> keep; for (auto& a : w) { One* o = find(a.kind, a.id); const extras::Entry* e = x.find(a.kind, a.id); if (!o || !e || o->hash != extras::hashOf(*e) || again(*o, now)) keep.push_back(a); } w.swap(keep); }
    void add(const std::vector<Want>& w, const extras::Index& x, U64 now = time(0)) { for (auto& a : w) { const extras::Entry* e = x.find(a.kind, a.id); if (!e) continue; const U64 h = extras::hashOf(*e); One* o = find(a.kind, a.id); if (!o) { if (all.size() < 20000) all.push_back({a.kind, a.id, h, 1, now}); } else { o->n = o->hash == h ? o->n + 1 : 1; o->hash = h; o->at = now; } } }
};
// "Full client" has brought everything there is in Funcom's packages (and that it is ticked says order::Launcher::ticked; both are needed). Without it tens of thousands of meshes and textures of theirs are missing; what the tick in the options says may be a tick that was never applied
inline bool complete(const extras::Index& x) { U in = 0, no = 0; for (auto* v : {&x.meshes, &x.textures}) for (auto& e : *v) if (e.flags & extras::PACKAGE) { in++; no += e.file == extras::GONE; } return in > 1000 && no <= 50; }
}
