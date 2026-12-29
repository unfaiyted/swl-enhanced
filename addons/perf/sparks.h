// What t_sparks.h tells the processor beforehand about particle effects. No Windows and nothing of the client, so test/sparks_test.cpp can check it: every place we read must be one the client itself reads next, and must have been asked for one step earlier.
// An effect is a tree of small things all over the memory: effect > emitter > its list of particles > particle > model > parts of the model > textures. The client goes through it one after the other and waits for the memory at nearly each step.
// Here many branches are followed at once, a step at a time: first ask for the place of every one, then read them, which gives the places of the next step. Nothing is written but our own lists, and asking cannot fail. A list that is full only means that the rest is not asked for.
// A pointer is followed only where the client follows it as well in this frame, as far as that can be known beforehand: what it skips may hold anything. Known beforehand are the times (when things begin and end, worked out with the client's own arithmetic) and which effects surely have their turn. Not known is whether a particle will have moved, and only then does the client look at the place, the material and the textures of its parts; those we read for all that are worked out. They belong to things that are alive, and the client has no other check before it reads them either.
// M: how to read a pointer, a byte or half a word, how to ask for a place, and the locks. Addresses are numbers of 32 bits, as in the client.
#pragma once
#ifndef __SSE_MATH__
#error "the times are compared as the client does it, in single precision"
#endif
namespace sparks {
typedef unsigned A; enum { EFFECTS = 16, MODELS = 32, MOST = 128, MOVED = 1024, ROWS = 1024, PARTS = 8, TEXTURES = 16, LONG_LIST = 512 };
template <int N> struct List { A at[N]; int n = 0; void add(A a) { if (a && n < N) at[n++] = a; } A* begin() { return at; } A* end() { return at + n; } };
template <int N> struct Of : List<N> { short of[N]; void add(A a, int e) { if (this->n < N) of[this->n] = (short)e; List<N>::add(a); } }; // with the effect it belongs to
struct Places { A rows, end, moved, movedCount, manager, frame, on; }; // where the client keeps: the first row of its list of effects and the end of it, the list of moved models and how many, the manager of textures, the number of the frame, and whether effects are worked out at all
struct Count { unsigned effects, particles, models, parts; };
template <class M> static float real(A at) { A v = M::word(at); float f; __builtin_memcpy(&f, &v, 4); return f; }
template <class M> static void span(A at, int bytes) { for (int i = 0; i < bytes; i += 64) M::ask(at + i); M::ask(at + bytes - 1); }
// A particle in a list: does the client work it out, or is it over or too far from where it began? Then it is deleted, and what belongs to it with it.
template <class M> static bool stays(A y, float now) { float age = now - real<M>(y + 0x3C), d[3]; for (int i = 0; i < 3; i++) { d[i] = real<M>(y + 0xC + i * 4) - real<M>(y + 0x18 + i * 4); d[i] *= d[i]; } float share = real<M>(y + 0x44) * age, way = d[2] + d[1]; way += d[0]; return !(way > 1e6f) && !(share >= 1); }
template <class M> static bool size(A at) { for (int i = 0; i < 12; i += 4) { if (real<M>(at + i) <= real<M>(at + 12 + i)) return true; } return false; } // a box with something in it; without one the client leaves the textures alone
// Before the client goes through the models that moved, and then looks at every effect once.
template <class M> static void moved(const Places& w) {
    static List<MOVED> m, u, o; m.n = u.n = o.n = 0; A list = M::word(w.moved); int n = (int)M::word(w.movedCount); if (n > MOVED) n = MOVED; if (!list || n < 0) n = 0; A row = M::word(w.rows), end = M::word(w.end); int rows = row && end > row ? (int)((end - row) / 8) : 0; if (rows > ROWS) rows = ROWS;
    for (int i = 0; i < n; i += 16) M::ask(list + i * 4); for (int i = 0; i < rows; i += 8) M::ask(row + i * 8);
    for (int i = 0; i < n; i++) if (A x = M::word(list + i * 4)) { m.add(x); M::ask(x + 0x13C); M::ask(x + 0x170); M::ask(x + 0x1B0); }
    for (int i = 0; i < rows; i++) if (A e = M::word(row + i * 8)) { M::ask(e + 0x100); M::ask(e + 0x134); M::ask(e + 0x1B0); }
    for (A x : m) if (M::byte(x + 0x1B0)) if (A v = M::word(x + 0x13C)) { u.add(v); M::ask(v); M::ask(v + 0x4F); }
    for (A v : u) if (A x = M::word(v)) { o.add(x); M::ask(x + 0x18); } for (A x : o) if (A t = M::word(x + 0x18)) { M::ask(t + 4); M::ask(t + 0x34); }
}
// Before the client works out the effect in row `from`: that one and the next ones that will surely have their turn, as many as have about MODELS models. Surely: seen in this frame or the last, or waiting for over half a second. For others the client looks whether they are in view; those get no hint. time: what the frame adds to the waiting. Returns the first row that is not among them.
template <class M> static int effects(const Places& w, int from, float time, Count& c) {
    A first = M::word(w.rows), last = M::word(w.end); int rows = first && last > first ? (int)((last - first) / 8) : 0; if (from < 0 || from >= rows || !M::byte(w.on)) return from + 1;
    A e[EFFECTS]; int row[EFFECTS], n = 0, next = from; float wait[EFFECTS]; unsigned frame = M::word(w.frame); for (; next < rows && next < from + 64 && n < EFFECTS; next++) if (A x = M::word(first + next * 8)) { float t = real<M>(first + next * 8 + 4) + (next == from ? 0 : time); if (next != from && frame - M::word(x + 0x134) > 1 && !(t > .5f)) continue; row[n] = next; wait[n] = t; e[n++] = x; span<M>(x, 0x60); span<M>(x + 0x220, 0x9D); }
    int models = 0, k = 0; for (; k < n; k++) { unsigned m = M::word(e[k] + 0x238); if (k && models + (int)(m < MOST ? m : MOST) > MODELS) { next = row[k]; break; } models += m < MOST ? (int)m : MOST; } n = k; // as many as the client counted last time
    int live = 0; A data[EFFECTS]; for (int i = 0; i < n; i++) if (!M::byte(e[i] + 0x260) || M::byte(e[i] + 0x261)) { e[live] = e[i]; A d = M::word(e[i] + 0x24C); data[live] = d; if (d) { wait[live] = wait[i]; span<M>(d, 0x50); live++; } } n = live; c.effects += n;
    float now[EFFECTS], step[EFFECTS]; Of<MOST> sprites, emitters, single, lists, particles; List<MOST> model, figure, part, box; for (int i = 0; i < n; i++) { step[i] = real<M>(data[i] + 5) * (wait[i] > .5f ? .5f : wait[i]); now[i] = real<M>(e[i] + 0x250) + step[i]; A s = M::word(e[i] + 0x278), m = M::word(e[i] + 0x280), t = M::word(e[i] + 0x29C); int a = M::half(data[i] + 0x19), b = M::half(data[i] + 0x21), d = M::half(data[i] + 0x49);
        if (s) for (int j = 0; j < a && j < 32; j++) { A x = s + j * 0x220; sprites.add(x, i); span<M>(x, 0x28); M::ask(x + 0xCC); span<M>(x + 0x1AC, 0x64); } if (m) for (int j = 0; j < b && j < 32; j++) { emitters.add(m + j * 0x98, i); span<M>(m + j * 0x98, 0x98); } if (t) for (int j = 0; j < d && j < 32; j++) { single.add(t + j * 12, i); M::ask(t + j * 12); M::ask(t + j * 12 + 8); } }
    for (int i = 0; i < sprites.n; i++) if (A x = sprites.at[i]; !(real<M>(x + 0xC) > now[sprites.of[i]]) && M::word(x + 0xCC)) if (int k = (int)M::word(x + 0x1B0); k > 0) if (A t = M::word(x + 0x1B8)) span<M>(t, (k < 64 ? k : 64) * 4);
    for (int i = 0; i < emitters.n; i++) if (A x = emitters.at[i]; !(real<M>(x + 0xC) > now[emitters.of[i]]) && M::word(x + 0x44)) if (A l = M::word(x + 0x40)) { lists.add(l, emitters.of[i]); M::ask(l); } for (int i = 0; i < single.n; i++) if (A x = single.at[i]; !M::byte(x + 8)) if (A p = M::word(x + 4)) { particles.add(p, single.of[i]); span<M>(p, 0x9C); }
    A at[MOST]; for (int i = 0; i < lists.n; i++) at[i] = lists.at[i]; int open = lists.n; for (int turn = 0; open && turn < LONG_LIST && particles.n < MOST; turn++) { int left = 0; for (int i = 0; i < open; i++) { // all lists side by side, one step each. A list is a ring that begins and ends with its head
            A head = lists.at[i], x = at[i]; int o = lists.of[i]; if (x != head && stays<M>(x, now[o])) if (A p = M::word(x + 8)) { particles.add(p, o); span<M>(p, 0x9C); } A y = M::word(x); if (!y || y == head) continue; M::ask(y); M::ask(y + 0x48); lists.at[left] = head; lists.of[left] = (short)o; at[left++] = y; } open = left; }
    for (int i = 0; i < particles.n; i++) { A p = particles.at[i]; float life = real<M>(p + 0xC); if (M::word(p + 0x94) == 3 || (life != 0 && step[particles.of[i]] + real<M>(p + 0x3C) >= life)) continue; // over: deleted, or left alone until it is
        A m = M::word(p + 0x84); if (m) { figure.add(m); for (int o = 0x88; o <= 0x90; o += 4) if (A a = M::word(p + o)) M::ask(a), M::ask(a + 0x10); } else m = M::word(p + 0x80); if (m) { model.add(m); span<M>(m, 0x2D0); } } c.particles += particles.n; c.models += model.n;
    M::lock(); // the client's own lock of the parts of a model, which it takes for the same
    for (A m : model) { if (A s = M::word(m + 0x254)) M::ask(s); if (A v = M::byte(m + 0x1B0) ? M::word(m + 0x13C) : 0) { box.add(v); M::ask(v); M::ask(v + 0x4F); } }
    for (A m : figure) { if (A k = M::word(m + 0x294)) { M::ask(k); M::ask(k + 0x40); M::ask(k + 0x9F); } if (A a = M::word(m + 0x2AC)) M::ask(a); }
    for (A m : model) if (A s = M::word(m + 0x254)) { int k = (int)M::word(m + 0x258); for (int i = 0; i < k && i < PARTS; i++) if (A x = M::word(s + i * 4)) { part.add(x); span<M>(x, 0xE8); M::ask(x + 0x408); M::ask(x + 0x434); span<M>(x + 0x734, 0xA0); } }
    for (A v : box) if (A o = M::word(v)) M::ask(o + 0x18); c.parts += part.n;
    static List<512> ids, entries; ids.n = entries.n = 0; A man = M::word(w.manager), all = man ? M::word(man) : 0; if (all) { // where the textures of a part keep how near they are. The entries belong to the manager and need its lock as well, in the client's order
        for (A x : part) { if (A t = M::word(x + 0x7CC)) if (M::word(x + 0x7D0)) M::ask(t); if (A t = M::word(x + 0x2C)) M::ask(t + 0x7A4), M::ask(t + 0x7B8); }
        M::lock(all); A table = M::word(all + 0x44), places = M::word(man + 8); if (table && places) { for (A x : part) { A t = M::word(x + 0x7CC), q = M::word(x + 0x2C); int k = (int)M::word(x + 0x7D0); if (!t || !q || !size<M>(q + 0x7A4)) continue; for (int i = 0; i < k && i < TEXTURES; i++) { A id = M::word(t + i * 4); if (id != ~0u) { ids.add(table + id * 4); M::ask(table + id * 4); } } }
            for (A i : ids) if (A t = M::word(i)) { entries.add(t); M::ask(t); M::ask(t + 0x10); } for (A t : entries) if (int p = (int)M::word(t + 4); p >= 0) M::ask(places + p * 20); } M::unlock(all); }
    M::unlock(); return next;
}
}
