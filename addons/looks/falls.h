// When may somebody fall over who is dead already? Only the rules, without Windows and without the client, so test/looks_test.cpp can check them. What the client does and where: docs/client/deaths.md
// The client itself keeps the result of a blow of yours (the number, the flinch, the health) until the blow lands in its animation. Only dying does not wait for that. Here the fall waits for the same moment, and never longer than `most`.
#pragma once
namespace falls {
struct Id { unsigned kind, number; bool operator==(const Id& o) const { return kind == o.kind && number == o.number; } };
struct Blow { Id at; unsigned command; bool hurts; };                // a result that a command of yours still holds back
struct Swing { Id at; bool aims, landed; };                          // an ability of yours that is running. aims: it has a target
struct Body { Id id; bool dead, person, boss, scripted; };           // person: a player. scripted: a finishing move goes on with them
enum Why { LANDED, CAP, LOST, NOT_YOURS, HAD_LANDED, EARLIER, NO_HURT, PERSON, BOSS, SCRIPTED, FULL, WHYS };
static const char* const WORDS[WHYS] = {"your blow landed", "the longest wait was over", "you were gone", "not by a blow of yours", "your blow had landed already", "your blow was known long before, so somebody else did it", "your blow did no damage", "a player", "a boss", "a finishing move", "too many at once"};
struct Fall { Why why; double wait, known; bool held; };             // wait: ms after the death. known: how long before the death your blow was known. held: there was a fall to hold back
static const double CLOSE = 250, ASK = 100, STALE = 200, SEEN = 1000; // ms. CLOSE: a blow known longer than this before the death did not kill. ASK: the news of the blow may come a little after the death. STALE: nothing heard of you. SEEN: must have been seen alive this shortly before
struct Falls {
    enum { BODIES = 512, BLOWS = 48, SWINGS = 16 };
    double most = 600;
    unsigned kills = 0, held = 0, by[WHYS] = {}; double sum = 0, longest = 0; // held, sum, longest: falls that waited for a blow of yours, not the short look for news of one
    // Once a frame, from your own character: all it still holds back
    void you(const Blow* b, int n, const Swing* s, int m, double now) {
        round++; last = now; swings = open = 0; for (int i = 0; i < m && swings < SWINGS; i++) { swing[swings++] = s[i]; open += !s[i].landed; }
        for (int i = 0; i < n; i++) { Known* k = 0; for (auto& x : known) if (x.first >= 0 && x.b.command == b[i].command && x.b.at == b[i].at) { k = &x; break; }
            if (!k) { k = known; for (auto& x : known) { if (x.first < 0) { k = &x; break; } if (x.seen < k->seen) k = &x; } if (k->first >= 0 && k->round == round) continue; k->b = b[i]; k->first = now; } // all taken: the oldest goes
            else k->b.hurts |= b[i].hurts; k->round = round; k->seen = now; }
        for (auto& x : known) if (x.first >= 0 && now - x.seen > 2000) x.first = -1;
    }
    // Once a frame for everybody, before their animations are put on. True: hold them back once more. `there`: some are waiting to be put on
    bool look(const Body& b, bool there, double now, Fall* done, bool* fell) {
        *fell = false; Slot* s = slot(b.id, now); if (!s) { if (b.dead) by[FULL]++; return false; } s->seen = now;
        if (!b.dead) { s->state = ALIVE; s->alive = now; return false; } if (s->state == DONE) return false;
        auto end = [&](Why w, double k) { s->state = DONE; by[w]++; *done = {w, now - s->died, k, s->held}; *fell = true; if (s->held && w <= LOST) { held++; sum += now - s->died; if (now - s->died > longest) longest = now - s->died; } return false; };
        if (s->state == ALIVE) { if (now - s->alive > SEEN) { s->state = DONE; return false; } // was dead when they came into view
            s->state = ASKS; s->died = now; s->known = 0; s->held = false; s->since = round; kills++; if (b.person) return end(PERSON, 0); if (b.boss) return end(BOSS, 0); }
        if (b.scripted) return end(SCRIPTED, 0);
        if (now - last > STALE) return end(LOST, 0);
        if (s->state == ASKS) {
            Known *k = 0, *old = 0; for (auto& x : known) if (x.first >= 0 && x.b.at == b.id) { Known*& to = x.round == round ? k : old; if (!to || x.first > to->first) to = &x; } // the latest of them is the one that killed
            if (k && !k->b.hurts) return end(NO_HURT, s->died - k->first); if (k && s->died - k->first > CLOSE) return end(EARLIER, s->died - k->first);
            if (k) { s->state = WAITS; s->command = k->b.command; s->known = s->died - k->first; }
            else if (old && s->died - old->first <= CLOSE) return end(HAD_LANDED, s->died - old->first);
            else { bool aimed = false, landed = false; for (int i = 0; i < swings; i++) if (swing[i].aims && swing[i].at == b.id) (swing[i].landed ? landed : aimed) = true;
                if (!(aimed && now - s->died < ASK) && !(open && round == s->since)) return end(landed && !aimed ? HAD_LANDED : NOT_YOURS, 0); } } // nothing on its way to them: at once. Something on its way to anybody: until you were asked once more, a frame at most
        if (s->state == WAITS) { bool still = false; for (auto& x : known) still |= x.first >= 0 && x.round == round && x.b.command == s->command && x.b.at == b.id; if (!still) return end(LANDED, s->known); }
        if (now - s->died >= most) return end(CAP, s->known);
        if (there) s->held = true; return there;
    }
    int waiting() const { int n = 0; for (auto& s : body) n += s.state == ASKS || s.state == WAITS; return n; }
private:
    enum State { EMPTY, ALIVE, ASKS, WAITS, DONE };
    struct Slot { Id id; State state = EMPTY; double alive = 0, died = 0, seen = 0, known = 0; unsigned command = 0, since = 0; bool held = false; } body[BODIES];
    struct Known { Blow b; double first = -1, seen = 0; unsigned round = 0; } known[BLOWS]; Swing swing[SWINGS]; int swings = 0, open = 0; unsigned round = 0; double last = -1e9;
    Slot* slot(Id id, double now) { // by their number; a place that nobody asked for in five seconds is free again
        unsigned h = id.number * 2654435761u >> 20; Slot* free = 0; for (int i = 0; i < 16; i++) { Slot& s = body[(h + i) % BODIES]; if (s.state != EMPTY && s.id == id) return &s; if (!free && (s.state == EMPTY || now - s.seen > 5000)) free = &s; }
        if (free) { *free = Slot(); free->id = id; free->state = ALIVE; free->alive = -1e9; } return free; }
};
}
