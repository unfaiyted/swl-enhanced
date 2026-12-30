// nofreeze: a shader that is on none of our lists, wanted while somebody plays, no longer stops the picture for as long as it takes to make. The client draws with another one for that moment, the right one is made by the second process of `ready` meanwhile, and put in its place between two frames.
//  - Why not leave out the drawing until it is there: the client first draws depth, normals and shadows of all things and their colour last. Without the colour a thing is not missing, it is a black hole in the picture with a shadow; and if it is one that warns, the warning is gone. Here nothing is ever left out.
//  - Which other one: see standin.h. The very same shader, which lies in one of the three files (the client's, shaders.bin, variants.bin) under another key: then nothing can be seen. Or, only for the colour of solid things that do not glow, one without some of the finer things, as gloss or a second layer. If there is neither, the client makes it as always.
//  - Vertex shaders and those for depth only the very same: with others the colour would not lie on the depth.
//  - Only on the thread that draws, only while there is a world, only for single things (`instance` draws them singly by itself until its shader is there), only while `ready` can make shaders.
//  - The entry of the client then holds code that belongs to another key. So it must never get into a file under this key: we go on behind the place where the client would note it for saving, as with all we hand in, and `ready` does not copy it either (g_hurry.holds).
//  - Put in its place: on the thread that draws, between two frames, after the client itself has found the entry again by its key, under the entry's lock, only if our code is still in it. The Direct3D object of before is kept for 300 frames: the client compares what is set by address, and a new one must not get the address of the old.
//  - LIMIT: after that long without the right one the entry is emptied, and the client makes the shader itself, as without all this. The same at once when it cannot be made, and when nofreeze or `ready` is switched off.
//  - Every right one is compared with the one that was said to be the same. If ever one is not, nothing is taken any more.
#pragma once
#include "standin.h"
#include "t_ready.h"
namespace tweak { namespace nofreeze {
using namespace forge; enum { JOB = 6, MANY = 32, LIMIT = 2000, PARK = 300 }; enum { NONE_, WAITING, RIPE, EMPTIES, SWAPPED, EMPTIED, GONE };
struct Stand { volatile LONG state; U8 *map, *entry, *code; U len, sum[4]; int kind, stage, cost, zone; U8 key[32]; U64 h; DWORD at; LONGLONG from; bool urged, known; std::vector<U8> ripe; };
static Stand g_stand[MANY]; static volatile LONG g_waiting; // under g_slot.lock
struct Way { U64 h; U at; bool operator<(const Way& o) const { return h < o.h; } }; // 12 bytes would do, but this is quicker to search. The two lowest bits of h: which file
enum { SHIPPED_, STORE, PACKED }; static std::vector<Way> g_ways; static std::map<int, ::stand::Rules> g_rules; static volatile LONG g_built, g_on, g_trust; static DWORD g_beat; static int g_cost, g_limit = LIMIT; // built, ways, rules: changed only by the maker, under g_slot.lock. beat: the maker lives. limit: less in the test
static std::set<U64> g_never; static CRITICAL_SECTION g_desk; static bool g_have_; // never: given up, the client makes them. desk: whoever goes through the list from outside the drawing
struct Parked { IUnknown* o; LONG frame; }; static Parked g_parked[MANY * 2];
static struct { volatile LONG same, less, none, right, alike, wrong, gave, gone, n; double ms, most, look, looks; } g_sum_;
static U64 mixed(int stage, U64 id) { return (id ^ (U64)(stage + 1) * 0x9E3779B97F4A7C15ull) & ~3ull; }
static DWORD g_makerId; // that file is the maker's
static double msSince(LONGLONG t) { LARGE_INTEGER q, b; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&b); return (b.QuadPart - t) * 1e3 / q.QuadPart; }
static const Way* way(U64 h) { auto i = std::lower_bound(g_ways.begin(), g_ways.end(), Way{h, 0}); return i != g_ways.end() && (i->h & ~3ull) == h ? &*i : 0; }
// ---------- on the thread that draws, under g_slot.lock ----------
static bool aside(const char* name, int kind, U8* e, ::shipped::Item& item, File*& from, U64& like) {
    if (!g_on || !g_trust || !g_built || !g_more || g_calm == FREE || GetCurrentThreadId() != g_render || shaderroom::background() || GetTickCount() - g_beat > 1000 || (kind != ::shipped::PS && kind != ::shipped::VS)) return false; int s = stageOf(name, kind); auto r = g_rules.find(s); if (r == g_rules.end() || ::made::bits(e, ::made::DEBUG, ::made::DEBUGS) || ::stand::Rules::get(e, r->second.many) || !asBefore(name, kind, at<U8*>(e, 0x20))) return false;
    U64 h = ::shipped::id(name, kind, e); if (g_never.count(h)) return false; bool room = false; for (auto& x : g_stand) if (x.state == NONE_) room = true; else if (x.h == h && x.entry == e) return false; if (!room) return false;
    LARGE_INTEGER a; QueryPerformanceCounter(&a); const Way* w = 0; r->second.each(e, [&](U64 id, int cost) { w = way(mixed(s, id)); if (w) { like = id; g_cost = cost; } return w != 0; }); double ms = msSince(a.QuadPart); g_sum_.look += ms; if (ms > g_sum_.looks) g_sum_.looks = ms; if (!w) { g_sum_.none++; return false; }
    int file = (int)(w->h & 3); item = {w->h, w->at, 0, 1}; from = file == STORE ? &g_store : file == PACKED ? &g_every.file : 0; return true;
}
static bool bring(File& f) { // on the reader's thread. What lies at that place says itself what it is
    auto& s = g_slot; U8 its[32]; U was, to; std::string c; const ::stand::Rules* r = 0; bool packed = (s.item.h & 3) == PACKED;
    if (packed) { ::every::Row o; if (!f.read(s.item.at, &o, sizeof o) || !::every::good(o, s.item.at)) return false; memcpy(its, o.key, 32); } else if (!f.read(s.item.at, its, 32)) return false;
    for (auto& x : g_rules) if (x.second.kind == s.kind && mixed(x.first, s.like) == (s.item.h & ~3ull)) r = &x.second; if (!r || r->id(its) != s.like || !r->place(s.key, its, was, to)) return false;
    if (packed) { if (!::every::fetch(f, s.item.at, its, s.kind, c) || c.size() > ::shipped::MOST) return false; memcpy(s.b + 36, c.data(), c.size()); s.item.len = (U)c.size(); }
    else { U n; if (!f.read(s.item.at + 32, &n, 4) || n > ::shipped::MOST || !f.read(s.item.at + 36, s.b + 36, n) || !::shipped::whole(s.b + 36, n, s.kind)) return false; s.item.len = n; }
    return was == to || ::shipped::move(s.b + 36, s.item.len, was, to);
}
static void stood(const char* name, int kind, U8* e) { // its code lies in the entry
    for (auto& x : g_stand) if (x.state == NONE_) { LARGE_INTEGER a; QueryPerformanceCounter(&a); x.map = at<U8*>(e, 0x20); x.entry = e; x.code = at<U8*>(e, 0x28); x.len = at<U>(e, 0x2C); memcpy(x.sum, g_slot.b + 36 + 4, 16); x.kind = kind; x.stage = stageOf(name, kind); x.cost = g_cost; x.zone = g_zone; memcpy(x.key, e, 32); x.h = ::shipped::id(name, kind, e); x.at = GetTickCount(); x.from = a.QuadPart; x.urged = x.known = false; x.state = WAITING; (g_cost ? g_sum_.less : g_sum_.same)++; InterlockedIncrement(&g_waiting); SetEvent(g_wake); return; }
}
static bool holds(U64 h) { for (auto& x : g_stand) if (x.state != NONE_ && x.h == h) return true; return false; }
static bool urgent_() { return g_waiting > 0; }
// ---------- between two frames ----------
static void work() {
    if (!TryEnterCriticalSection(&g_slot.lock)) return; LONG now = frame::g_count; for (auto& p : g_parked) if (p.o && now - p.frame > PARK) { p.o->Release(); p.o = 0; } U8** list = at<U8**>(g_shaders, 4); U n = at<U>(g_shaders, 8); typedef U8*(__stdcall * Find)(U8*, const U8*); typedef void(__cdecl * Free)(void*); int put_ = 0;
    for (auto& x : g_stand) { bool ripe = x.state == RIPE; if ((!ripe && x.state != EMPTIES) || (ripe && put_ >= 2)) continue; Parked* p = 0; for (auto& o : g_parked) if (!o.o) p = &o; if (!p) break; bool is = false; for (U k = 0; k < n && !is; k++) for (int s = 0; s < 6; s++) is |= at<U8*>(list[k], s * 4) == x.map; auto e = x.entry;
        if (!is || ((Find)g_find)(x.map, x.key) != e) { x.state = GONE; continue; } auto lock = &at<CRITICAL_SECTION>(e, 0x30); if (!TryEnterCriticalSection(lock)) continue; // the next frame
        if (at<U8*>(e, 0x28) != x.code || at<U>(e, 0x2C) != x.len) x.state = GONE; else if (!at<U8>(e, 0x58)) { if (auto o = at<IUnknown*>(e, 0x24)) { *p = {o, now}; at<void*>(e, 0x24) = 0; } // what the client held is ours now
            if (ripe) { put_++; shipping::put(e, x.ripe.data(), (U)x.ripe.size()); } else { at<U8*>(e, 0x28) = 0; at<U>(e, 0x2C) = 0; ((Free)g_give)(x.code); } x.state = ripe ? SWAPPED : EMPTIED; }
        LeaveCriticalSection(lock); }
    LeaveCriticalSection(&g_slot.lock); SetEvent(g_wake);
}
// ---------- on the maker ----------
static bool usable(const ::shipped::Stage& s) { for (auto& g : ::stand::SOURCES) if (s.name == g.name && s.kind == g.kind) return s.now == g.now; return false; } // the sources the rules were read from
static void build() { // where every shader of these groups lies, by what it means. Some seconds at most, once
    std::map<int, ::stand::Rules> rules; for (size_t i = 0; i < stages().size(); i++) if (usable(stages()[i]) && g_same[i]) { ::stand::Rules r; r.look(stages()[i], g_index.shared, g_mask[i].b); if (r.ok) rules[(int)i] = r; }
    std::vector<Way> v, bad; auto add = [&](int s, const U8* key, U at, int file) { auto& r = rules.at(s); if (::made::bits(key, ::made::DEBUG, ::made::DEBUGS) || ::stand::Rules::get(key, r.many)) return; (r.moves(key) ? v : bad).push_back({mixed(s, r.id(key)) | file, at}); }; auto tidy = [](std::vector<Way>& v) { std::sort(v.begin(), v.end()); v.erase(std::unique(v.begin(), v.end(), [](const Way& a, const Way& b) { return a.h >> 2 == b.h >> 2; }), v.end()); };
    { File f; if (!f.open(g_file)) return; std::string b; U from = 0; for (auto& r : rules) { auto& s = stages()[r.first]; if (s.now != s.file && !(g_uses & SHIPPED && ours(s.name.c_str(), s.kind))) continue; for (U at = s.first; at < s.end;) { if (g_stop || !g_on) return; if (at < from || at + 36 > from + b.size()) { b.resize(std::min<U>(1 << 18, f.n - at)); from = at; if (b.size() < 36 || !f.read(at, &b[0], (U)b.size())) return; } auto k = (const U8*)&b[at - from]; add(r.first, k, at, SHIPPED_); at += 36 + ::shipped::get(k + 32); } tidy(v); tidy(bad); } }
    for (auto& i : g_have) { U8 k[32]; if (g_stop || !g_on) return; if (g_store.read(i.second.at, k, 32)) for (auto& r : rules) if (::shipped::id(stages()[r.first].name.c_str(), stages()[r.first].kind, k) == i.first) add(r.first, k, i.second.at, STORE); }
    if (g_every.file.h != INVALID_HANDLE_VALUE) { std::map<U, int> marks; for (auto& r : rules) if (auto w = g_every.ways.find(r.first); w != g_every.ways.end()) marks[::every::Way(stages()[r.first], g_mask[r.first].b, 0).mark()] = r.first; ::every::scan(g_every.file, [&](const ::every::Row& r, U at) { auto m = marks.find(r.mark); if (m != marks.end() && r.len) add(m->second, r.key, at, PACKED); }); }
    tidy(v); tidy(bad); { std::vector<Way> rest; for (auto& b : bad) { auto i = std::lower_bound(v.begin(), v.end(), Way{b.h & ~3ull, 0}); if (i == v.end() || i->h >> 2 != b.h >> 2) rest.push_back(b); } v.insert(v.end(), rest.begin(), rest.end()); std::sort(v.begin(), v.end()); } v.shrink_to_fit();
    EnterCriticalSection(&g_slot.lock); g_ways.swap(v); g_rules.swap(rules); g_built = 1; LeaveCriticalSection(&g_slot.lock);
}
static void made(int stage, const U8* key, U at, bool packed) { // a new one of ours
    EnterCriticalSection(&g_slot.lock); auto r = g_rules.find(stage); if (g_built && r != g_rules.end() && !::made::bits(key, ::made::DEBUG, ::made::DEBUGS) && !::stand::Rules::get(key, r->second.many)) { U64 h = mixed(stage, r->second.id(key)); if (!way(h)) { Way w = {h | (packed ? PACKED : STORE), at}; if (g_ways.size() == g_ways.capacity()) g_ways.reserve(g_ways.size() + 4096); g_ways.insert(std::lower_bound(g_ways.begin(), g_ways.end(), w), w); } } LeaveCriticalSection(&g_slot.lock);
}
static bool urge(Stand& x) { // to the front of the queue. False: it cannot be made
    if (g_have.count(x.h) || has(x.h)) return true; if (auto i = g_tries.find(x.h); i != g_tries.end() && i->second >= TRIES) return false; x.known = g_asked.count(x.h) != 0;
    if (x.known) { for (auto& q : g_queue) for (auto i = q.begin(); i != q.end(); ++i) if (i->h == x.h) { Task t = *i; q.erase(i); t.turn = USED; g_queue[USED].push_front(t); return true; } return true; } // it is being made in this moment
    std::deque<Task> one; if (!consider(x.stage, x.key, USED, {}, one) || one.empty()) return false; g_queue[USED].push_front(one.front()); return true;
}
static bool right(Stand& x, std::vector<U8>& code) { // is it there?
    ::shipped::Item item; auto i = g_have.find(x.h); if (i != g_have.end()) { code.resize(i->second.len); return g_store.read(i->second.at + 36, code.data(), (U)code.size()) && ::shipped::whole(code.data(), (U)code.size(), x.kind); }
    std::string c; if (!varied(stages()[x.stage].name.c_str(), x.kind, x.key, item) || !::every::fetch(g_every.file, item.at, x.key, x.kind, c)) return false; code.assign(c.begin(), c.end()); return true;
}
static void done(Stand& x) { EnterCriticalSection(&g_slot.lock); x.ripe.clear(); x.state = NONE_; InterlockedDecrement(&g_waiting); LeaveCriticalSection(&g_slot.lock); }
static void empty_(Stand& x) { EnterCriticalSection(&g_slot.lock); g_never.insert(x.h); x.state = EMPTIES; LeaveCriticalSection(&g_slot.lock); }
static void noted(Stand& x) { // the right one is there. What had not been known goes into missed.txt all the same
    double ms = msSince(x.from); if (x.cost) { g_sum_.n++; g_sum_.ms += ms; if (ms > g_sum_.most) g_sum_.most = ms; } if (GetCurrentThreadId() == g_makerId) { Note o = {}; o.kind = x.kind; memcpy(o.key, x.key, 32); o.zone = x.zone; o.play = true; o.us = (LONG)(ms * 1000); lack(o, x.stage, x.known, true); }
}
static void results() { // what the drawing thread has done of it
    for (auto& x : g_stand) if (x.state == SWAPPED) { noted(x); g_sum_.right++; done(x); } else if (x.state == EMPTIED) { g_sum_.gave++; done(x); } else if (x.state == GONE) { g_sum_.gone++; done(x); }
}
static void tick(bool can) {
    EnterCriticalSection(&g_desk); if (!g_on) { LeaveCriticalSection(&g_desk); return; } g_makerId = GetCurrentThreadId(); if (can && !g_built) build(); if (can) g_beat = GetTickCount(); results(); bool job = false;
    for (auto& x : g_stand) { if (x.state == RIPE || x.state == EMPTIES) job = true; if (x.state != WAITING) continue; bool ok = can; if (ok && !x.urged) { ok = urge(x); x.urged = true; } std::vector<U8> code;
        if (ok && (g_have.count(x.h) || has(x.h)) && right(x, code)) { bool is = code.size() == x.len && !memcmp(code.data() + 4, x.sum, 16); if (is) { noted(x); g_sum_.alike++; done(x); continue; }
            if (!x.cost) { g_sum_.wrong++; g_trust = 0; if (g_say) g_say("nofreeze: a shader that should have been the same as another is not. Nothing is taken in its place any more"); if (x.kind != ::shipped::PS) { done(x); continue; } } // the layouts of the corners belong to a vertex shader, so that one stays
            EnterCriticalSection(&g_slot.lock); x.ripe.swap(code); x.state = RIPE; LeaveCriticalSection(&g_slot.lock); job = true; continue; }
        if (auto i = g_tries.find(x.h); i != g_tries.end() && i->second >= TRIES) ok = false; if (ok && (int)(GetTickCount() - x.at) < g_limit) continue; if (!x.cost) { done(x); continue; } /* nothing is wrong with it */ empty_(x); job = true; }
    for (auto& p : g_parked) if (p.o && frame::g_count - p.frame > PARK) job = true; if (job) frame::post(JOB, work); LeaveCriticalSection(&g_desk);
}
static bool settle() { // nobody waits any longer: what is not the right one goes, and the client makes it when it is wanted next. False: no frame comes
    EnterCriticalSection(&g_desk); for (auto& x : g_stand) if (x.state == WAITING || x.state == RIPE) { if (x.cost || x.state == RIPE) empty_(x); else done(x); }
    for (int i = 0; i < 100; i++) { results(); if (!g_waiting) break; frame::post(JOB, work); frame::done(JOB, 10); } bool ok = !g_waiting; LeaveCriticalSection(&g_desk); return ok;
}
static void forgetAll() { EnterCriticalSection(&g_desk); EnterCriticalSection(&g_slot.lock); g_built = 0; while (g_slot.state != IDLE && g_thread) Sleep(1); std::vector<Way>().swap(g_ways); g_rules.clear(); LeaveCriticalSection(&g_slot.lock); LeaveCriticalSection(&g_desk); } // the reader may still be at one that took too long
static void closed() { settle(); forgetAll(); } // our files are about to be closed. g_more is 0 already, so no new one comes
static bool can(char* why, int size) { if (!shipping::can(why, size)) return false; if (!frame::find()) { snprintf(why, size, NOT_FOUND); return false; } snprintf(why, size, "from the next shader on that nobody knew of; needs \"ready\""); return true; }
static bool set(bool on) {
    if (!g_have_) { InitializeCriticalSection(&g_desk); if (!g_made) { InitializeCriticalSection(&g_slot.lock); InitializeCriticalSection(&g_turn); g_made = true; } g_have_ = true; }
    if (on) { if (g_waiting && !settle()) return false; if (!frame::hold()) return false; memset((void*)&g_sum_, 0, sizeof g_sum_); g_never.clear(); g_trust = 1; g_hurry.urgent = urgent_; g_hurry.tick = tick; g_hurry.made = made; g_hurry.closed = closed; g_hurry.holds = holds; EnterCriticalSection(&g_slot.lock); g_bring = bring; g_stoodIn = stood; g_aside = aside; g_on = 1; LeaveCriticalSection(&g_slot.lock); g_hurry.on = true; if (g_wake) SetEvent(g_wake); return true; }
    EnterCriticalSection(&g_slot.lock); g_on = 0; g_aside = 0; LeaveCriticalSection(&g_slot.lock); bool ok = settle(); g_hurry.on = false; forgetAll(); ok = frame::done(JOB, 200) && ok; frame::g_due[JOB] = 0; return frame::drop() && ok;
}
static int tell(char* o, int size) {
    if (!g_maker || (g_state != WORKS && g_state != WAITS)) return snprintf(o, size, "nothing done: it needs \"ready\", and that is off or cannot work"); auto& s = g_sum_; if (!g_trust) return snprintf(o, size, "nothing done any more: %ld of %ld that should have been the same were not. Please tell us", s.wrong, s.same); if (!g_built) return snprintf(o, size, "waits until \"ready\" knows its files");
    return snprintf(o, size, "%ld shaders nobody knew did not stop the picture: for %ld the very same one was there, for %ld one with less in it until the right one came (%.0f ms on average, %.0f at most); %ld are still awaited. For %ld there was none, and the client made them, as it did with %ld that took too long. %u to choose from, choosing takes %.2f ms at most", s.same + s.less, s.same, s.less, s.n ? s.ms / s.n : 0, s.most, g_waiting, s.none, s.gave, (U)g_ways.size(), s.looks);
}
} }
