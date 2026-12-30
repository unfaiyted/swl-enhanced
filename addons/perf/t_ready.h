// ready: no shader should be made on the thread that draws while somebody plays. What was ever wanted on this computer, and what `instance` will want because of it, is made beforehand and kept.
//  - Which: every shader the client has used or made itself, now or in an earlier session (all that is not merely loaded from its file); for each of them, while `instance` is on, the one for many things at once; and each with the anti-aliasing chosen now. Not those that are in the client's file and can be taken from there (t_shipped.h).
//  - Made by whom: a second process with several threads (work.h), so not in the 4 GB of the game. If none can be started, by one or two threads in here. Only pixel and vertex shaders: for these it was compared that the same bytes come out.
//  - Kept where: in our own file, shaders.bin in the addon's folder (ready.h), one write for each, at once. Not in the client's, and it does not count them: it complains after 1000 new ones in one session. Each carries the check value of its source; if that changes, it is made again.
//  - Used how: at the same place as the ready-made ones, read by the same thread, with the same check of key, length and content. Only then does it take memory in the client, as any shader in use.
//  - When all that is done: those nobody has met yet (variants.h), about 10,400 single forms with another light and 28,700 for `instance`, each different one made once. In a file of their own, variants.bin, packed. Only before the world and while a zone loads; what is not done then goes on the next time, also after a crash.
//  - What the client still makes itself is copied from it into our file right after, so a crash loses nothing. It is also written into missed.txt (missed.h), once each, so that it can be sent to us and come with the next version. `/perf shaders` tells.
//  - When: before the world and while a zone loads on all processors that nobody else needs then, looked at every second, less on a small computer or a battery; while playing one at a time, only if a processor is free, and only for what has been wanted since the start; in a fight none.
//  - In what order: what has been used since the start, then what was used in earlier sessions, the newest first, then the list that comes with us, of what others needed (keys.h), and what the client only has in its file; only the first of these while playing, also when all have to be made again because the anti-aliasing or a source has changed. So somebody new has most of them before the first login.
//  - The player sees how far it is, while there is no world to look at and it is more than a few.
// If the client wants one that is being made in this moment it makes it, too: nobody waits for us.
#pragma once
#include <map>
#include <set>
#include <deque>
#include "missed.h"
#include "work.h"
#include "t_shaderroom.h"
#include "t_instance.h"
namespace tweak { namespace forge {
using namespace shipping; typedef ::shipped::U64 U64; enum { NOTES = 64, TRIES = 2, CRASHES = 3 }; enum : U { SHARP = 0x01FFFF00 }; // SHARP: the bits of anti-aliasing among those all shaders share
static char g_exe[MAX_PATH]; // for the test; otherwise it lies in that folder
static char g_home[MAX_PATH]; // the addon's folder, ends in a backslash. Empty: nothing is kept, so nothing is done
static volatile LONG g_inside; // 1: threads in here, no process. Also for the test
struct Task { int stage; U8 key[32]; U64 h; int turn; }; enum { USED, EARLIER, REST, ALL, TURNS }; struct Note { U8* entry; int kind; char name[64]; U8 key[32]; DWORD at; int zone; bool play, draws; volatile LONG us; U n; }; // us, draws: filled in when it is made. n: the how manyth
static HANDLE g_collector; static volatile LONG g_enough, g_collects; // without `ready`: only notes what the client makes, see below
static HANDLE g_maker, g_write = INVALID_HANDLE_VALUE; static volatile LONG g_stop, g_state; enum { WAITS, WORKS, NOT, NOFILE, OTHER, BROKEN, DISK };
static File g_store; static U g_end_at; static std::map<U64, ::shipped::Item> g_have; // have: under g_slot.lock, changed only by the maker
static Note g_note_[NOTES]; static volatile LONG g_zone; static std::set<U64> g_told; static int g_lines; static struct { volatile LONG n, known, drawing, us, written; } g_lack; static std::deque<std::string> g_last; static CRITICAL_SECTION g_say_; static bool g_saying; /* told: what missed.txt has. lack: this session, while somebody played. last: the last few, for the player */ static volatile LONG g_noted, g_read; // left by whoever wanted a shader, fetched by the maker
static std::vector<Task> g_old, g_listed; static std::set<U64> g_asked, g_marked; static std::map<U64, int> g_tries; static std::deque<Task> g_queue[TURNS]; // all of these only on the maker: used in earlier sessions; in the list that comes with us; in the queue or being made; noted in the file; failed so often
static struct { volatile LONG made, copied, client, failed, crashes, left, workers, quick, alike; double ms; } g_did; static struct { volatile LONG done, all; } g_show; // for the player: so many of so many. all 0: nothing to say
static const std::vector<::shipped::Stage>& stages() { return g_index.stages; } // stays as it is while we are on: the lister has finished
static int stageOf(const char* name, int kind) { for (size_t i = 0; i < stages().size(); i++) if (stages()[i].kind == kind && stages()[i].name == name) return (int)i; return -1; }
static bool given(int stage, const U8* key, U64 h) { auto i = g_index.find(h); if (!i) { U8 its[32]; int was, to; return beside(stages()[stage].name.c_str(), stages()[stage].kind, key, its, was, to) != 0; } return i && (i->fits || (g_uses & SHIPPED && ours(stages()[stage].name.c_str(), stages()[stage].kind))); } // it comes from the client's own file
static bool joining() { return instance::g_slot[0] && *instance::g_slot[0] == instance::g_on[0]; }
static size_t remaining(); // of all variants, those that are not in a queue yet, and the ones given back
static bool nothing() { return g_queue[USED].empty() && (g_calm != FREE || (g_queue[EARLIER].empty() && g_queue[REST].empty() && !remaining())); } // to do now. While somebody plays only what has been wanted since the start, or since the client started its shaders over
static std::deque<Task>& first() { return g_queue[!g_queue[USED].empty() ? USED : !g_queue[EARLIER].empty() ? EARLIER : REST]; }
static LONG waiting() { size_t n = 0; for (auto& q : g_queue) n += q.size(); return (LONG)(n + remaining() - g_queue[ALL].size()); }
// ---------- on the thread that wants a shader, under g_slot.lock ----------
static File* varied(const char* name, int kind, const void* key, ::shipped::Item& item); // one of all variants, see below
static File* more(const char* name, int kind, const void* key, ::shipped::Item& item) { auto i = g_have.find(::shipped::id(name, kind, key)); if (i == g_have.end()) return varied(name, kind, key, item); item = i->second; return &g_store; }
static void missed(const char* name, int kind, U8* entry) {
    g_did.client++; LONG n = g_noted; if (n - g_read >= NOTES || strlen(name) >= sizeof g_note_[0].name) return; Note& o = g_note_[n % NOTES]; o.entry = entry; o.kind = kind; strcpy(o.name, name); memcpy(o.key, entry, 32); o.at = GetTickCount(); o.zone = g_zone; o.play = g_calm != FREE; o.draws = false; o.us = 0; o.n = n; InterlockedExchange(&g_noted, n + 1);
}
static void timed(U8* entry, LONG us, bool draws) { LONG n = g_noted; for (LONG i = n - 1; i >= 0 && i >= n - 16; i--) { Note& o = g_note_[i % NOTES]; if (o.entry == entry && !o.us) { o.draws = draws; InterlockedExchange(&o.us, us > 0 ? us : 1); return; } } } // on the thread that made it
// ---------- our file ----------
static bool keep(int stage, const U8* key, const U8* code, U len) { // len 0: only that it is used
    auto& s = stages()[stage]; ::made::Record r; if (g_write == INVALID_HANDLE_VALUE || g_end_at > ::made::FULL || !::made::record(r, s.name, s.kind, key, s.now, s.layout, len)) return false;
    std::vector<U8> b(sizeof r + len); memcpy(b.data(), &r, sizeof r); if (len) memcpy(b.data() + sizeof r, code, len); OVERLAPPED o = {}; o.Offset = g_end_at; DWORD n = 0; if (!WriteFile(g_write, b.data(), (DWORD)b.size(), &n, &o) || n != b.size()) { g_state = DISK; return false; } // half of it does no harm: the next one is written over it
    U64 h = ::shipped::id(s.name.c_str(), s.kind, key); if (len) { ::shipped::Item i = {h, g_end_at + (U)offsetof(::made::Record, key), len, 1}; EnterCriticalSection(&g_slot.lock); g_have[h] = i; LeaveCriticalSection(&g_slot.lock); } else g_marked.insert(h); g_end_at += (U)b.size(); return true;
}
static void listed() { // only for groups whose options are still the same and at the same places
    std::vector<U8> b; for (auto& k : ::made::KEYS) { int s = stageOf(k.name, k.kind); if (s < 0 || stages()[s].layout != k.layout || !::made::unpack(k, b)) continue; for (size_t i = 0; i < b.size(); i += 32) { Task t = {s, {}, ::shipped::id(k.name, k.kind, &b[i]), REST}; memcpy(t.key, &b[i], 32); g_listed.push_back(t); } }
}
static void lacked(); static void closeEvery();
static bool load() {
    if (!*g_home) return false; std::string f = std::string(g_home) + "shaders.bin"; g_write = CreateFileA(f.c_str(), GENERIC_WRITE, FILE_SHARE_READ, 0, OPEN_ALWAYS, 0, 0); if (g_write == INVALID_HANDLE_VALUE) g_state = OTHER; // a second game has it: we use what is there and add nothing
    if (!g_store.open(f.c_str())) return false; g_end_at = ::made::scan(g_store, [](const ::made::Record& r, U at) { int s = stageOf(r.name, r.kind); if (s < 0 || stages()[s].layout != r.layout) return; Task t = {s, {}, ::shipped::id(r.name, r.kind, r.key), EARLIER}; memcpy(t.key, r.key, 32); if (g_marked.insert(t.h).second) g_old.push_back(t); // with other options the key means nothing any more
        if (r.len && stages()[s].now && r.source == stages()[s].now) g_have[t.h] = {t.h, at + (U)offsetof(::made::Record, key), r.len, 1}; });
    std::reverse(g_old.begin(), g_old.end()); if (g_write != INVALID_HANDLE_VALUE && g_end_at < g_store.n) { SetFilePointer(g_write, (LONG)g_end_at, 0, FILE_BEGIN); SetEndOfFile(g_write); } listed(); lacked(); return true;
}
static bool g_surveyed; static std::vector<Task> g_seen; // seen: what the client has used since the start, until the list is made
static void unload() { if (g_write != INVALID_HANDLE_VALUE) CloseHandle(g_write); g_write = INVALID_HANDLE_VALUE; g_store.close(); g_have.clear(); g_old.clear(); g_listed.clear(); g_asked.clear(); g_marked.clear(); g_tries.clear(); for (auto& q : g_queue) q.clear(); closeEvery(); g_seen.clear(); g_surveyed = false; g_show.all = 0; }
// ---------- missed.txt ----------
static std::string lackFile() { return std::string(g_home) + "missed.txt"; }
static void lacked() { // what is in it from earlier. If it is not to be read, nothing is known, and at most a line comes twice
    g_told.clear(); g_lines = 0; File f; if (!f.open(lackFile().c_str())) return; if (f.n > 4 << 20) { g_lines = ::made::LINES; return; } std::string t(f.n, 0); if (f.n && f.read(0, &t[0], f.n)) g_lines = ::made::missed(t, [](U64 h) { g_told.insert(h); });
}
static void lack(const Note& o, int stage, bool known) {
    ::made::Missed m; auto& s = stages()[stage]; m.name = s.name; m.kind = s.kind; m.layout = s.layout; memcpy(m.key, o.key, 32); m.zone = o.zone; m.us = (U)o.us; m.play = o.play; m.draws = o.draws; m.known = known; auto i = ::made::option(s.options, "USE_INSTANCING"); m.many = i && ::made::bits(o.key, ::made::SHARED + i->at, i->n); std::string l = ::made::line(m);
    if (o.play) { g_lack.n++; g_lack.known += known; if (o.draws) { g_lack.drawing++; g_lack.us += o.us; } char b[160]; snprintf(b, sizeof b, "%.35s %s %s, zone %d, %.0f ms%s%s", m.name.c_str(), m.kind == ::shipped::PS ? "PS" : "VS", m.many ? "for many at once" : "single", m.zone, m.us / 1e3, m.draws ? ", the drawing waited" : "", known ? ", was on the list" : ""); EnterCriticalSection(&g_say_); g_last.push_back(b); if (g_last.size() > 3) g_last.pop_front(); LeaveCriticalSection(&g_say_); }
    if (g_lines >= ::made::LINES || !g_told.insert(::shipped::id(s.name.c_str(), s.kind, o.key)).second) return; HANDLE h = CreateFileA(lackFile().c_str(), FILE_APPEND_DATA, FILE_SHARE_READ, 0, OPEN_ALWAYS, 0, 0); if (h == INVALID_HANDLE_VALUE) return; DWORD n; if (!GetFileSize(h, 0)) { l = ::made::MISSED + l; g_lines = 3; } if (WriteFile(h, l.data(), (DWORD)l.size(), &n, 0)) { g_lines++; g_lack.written++; } CloseHandle(h);
}
struct Mask { U8 b[32]; }; static std::vector<Mask> g_mask; static std::vector<char> g_same; // for each stage: the options that count there, from the client; whether the file knows them all. Others are left alone
enum : U { LIT = 1u << 31 };
// ---------- those nobody has met yet (variants.h): lit single forms, and what `instance` could want of every single form in the client's file ----------
// In the game's memory: 12 bytes for each variant, 20 for each shader, and 8 for each variant that is still to be made; under 1 MB together. The shaders themselves are only in the file
struct Got { U lo, hi, at; U64 h() const { return (U64)hi << 32 | lo; } bool operator<(const Got& o) const { return h() < o.h(); } }; struct Code { ::every::Text text; U at; bool operator<(const Code& o) const { return text < o.text; } };
static struct { bool open, listed, join; U now, end; HANDLE write = INVALID_HANDLE_VALUE; File file, from; std::vector<Got> have; std::vector<Code> codes; std::map<::every::Text, std::vector<Task>> wait; struct Base { U at; std::string raw; }; std::map<int, std::deque<Base>> bases; struct Next { U at, stage; }; std::vector<Next> next; /* stage: with LIT for a single form */ std::map<int, ::every::Way> ways; } g_every; // have: under g_slot.lock, changed only by the maker; all else is the maker's. wait: alike to one that is just being made. bases: the last few that stand for themselves. from: the client's file
static size_t remaining() { return g_every.next.size() + g_queue[ALL].size(); }
static bool has(U64 h) { Got g = {(U)h, (U)(h >> 32), 0}; return std::binary_search(g_every.have.begin(), g_every.have.end(), g); }
static File* varied(const char* name, int kind, const void* key, ::shipped::Item& item) { U64 h = ::shipped::id(name, kind, key); Got g = {(U)h, (U)(h >> 32), 0}; auto i = std::lower_bound(g_every.have.begin(), g_every.have.end(), g); if (i == g_every.have.end() || i->h() != h) return 0; item = {h, i->at, 0, 1}; return &g_every.file; }
static std::string everyFile() { return std::string(g_home) + "variants.bin"; }
static void closeEvery() { auto& e = g_every; if (e.write != INVALID_HANDLE_VALUE) CloseHandle(e.write); e.write = INVALID_HANDLE_VALUE; e.file.close(); e.from.close(); std::vector<Got>().swap(e.have); std::vector<Code>().swap(e.codes); e.next = {}; e.wait.clear(); e.bases.clear(); e.ways.clear(); e.open = e.listed = false; }
static bool put(HANDLE h, U at, const void* p, U n) { OVERLAPPED o = {}; o.Offset = at; DWORD k = 0; return WriteFile(h, p, n, &k, &o) && k == n; }
static void openEvery() { // once the client has said which options count: what a variant belongs to depends on that, too
    auto& e = g_every; e.open = true; std::string f = everyFile(); e.write = CreateFileA(f.c_str(), GENERIC_WRITE, FILE_SHARE_READ, 0, OPEN_ALWAYS, 0, 0); if (!e.file.open(f.c_str())) return; std::map<U, int> marks; for (auto& g : ::every::GROUPS) { int s = stageOf(g.name, g.kind); if (s >= 0 && g_same[s] && stages()[s].now && !stages()[s].source.empty()) marks[e.ways.emplace(s, ::every::Way(stages()[s], g_mask[s].b, 0)).first->second.mark()] = s; }
    std::vector<Got> have; e.end = ::every::scan(e.file, [&](const ::every::Row& r, U at) { if (r.size) e.codes.push_back({r.text, at}); auto m = marks.find(r.mark); if (m == marks.end()) return; auto& s = stages()[m->second]; U64 h = ::shipped::id(s.name.c_str(), s.kind, r.key); have.push_back({(U)h, (U)(h >> 32), at}); });
    std::sort(e.codes.begin(), e.codes.end()); std::sort(have.begin(), have.end()); EnterCriticalSection(&g_slot.lock); e.have.swap(have); LeaveCriticalSection(&g_slot.lock);
    if (e.write != INVALID_HANDLE_VALUE) { if (!e.end && put(e.write, 0, ::every::HEAD, ::every::FIRST)) e.end = ::every::FIRST; if (!e.end || SetFilePointer(e.write, (LONG)e.end, 0, FILE_BEGIN) == INVALID_SET_FILE_POINTER) { CloseHandle(e.write); e.write = INVALID_HANDLE_VALUE; } else SetEndOfFile(e.write); } // what a crash has cut off goes
}
static void list() { // which are still to be made. Only where they are in the client's file is kept, that is 310 KB at most
    auto& e = g_every; U now = 0; { Peek peek; if (!peek(now, g_shaders + 0x138)) return; } now &= SHARP; bool join = joining(); if (e.listed && e.now == now && e.join == join) return; e.next.clear(); e.listed = false; if (e.write == INVALID_HANDLE_VALUE) { e.listed = true; e.now = now; e.join = join; return; } if (e.from.h == INVALID_HANDLE_VALUE && !e.from.open(g_file)) return;
    std::map<int, ::every::Likely> likely; for (auto& w : e.ways) likely.emplace(w.first, ::every::Likely(stages()[w.first])); for (auto* v : {&g_seen, &g_old, &g_listed}) for (auto& t : *v) if (auto i = likely.find(t.stage); i != likely.end()) i->second.add(t.key);
    typedef decltype(e.next)::value_type Next; std::vector<Next> bands[2][::every::BANDS]; std::vector<::every::One> all;
    for (int lit = 1; lit >= 0; lit--) for (auto& g : ::every::GROUPS) { int n = stageOf(g.name, g.kind); auto w = e.ways.find(n); if (w == e.ways.end()) continue; auto& s = stages()[n]; w->second = ::every::Way(s, g_mask[n].b, now); if (lit ? !w->second.light : !join) continue; all.clear(); auto& odds = likely.at(n);
        for (U at = s.first; at < s.end;) { U8 k[36]; ::every::One o; if (g_stop || g_calm != FREE || !e.from.read(at, k, sizeof k)) return; if (lit ? w->second.lit(k, o.key) : w->second.from(k, o.key)) { U64 h = ::shipped::id(s.name.c_str(), s.kind, o.key); if (!has(h) && !(lit && given(n, o.key, h))) { o.at = at; o.odds = odds.odds(o.key); all.push_back(o); } } at += (U)sizeof k + ::shipped::get(k + 32); }
        size_t from[::every::BANDS + 1]; ::every::order(all, from); for (int b = 0; b < ::every::BANDS; b++) for (size_t i = from[b]; i < from[b + 1]; i++) bands[lit][b].push_back({all[i].at, (U)n | (lit ? LIT : 0)}); }
    size_t n = 0; for (auto& l : bands) for (auto& b : l) n += b.size(); e.next.reserve(n); for (auto& l : bands) for (int b = ::every::BANDS; b--;) e.next.insert(e.next.end(), l[b].rbegin(), l[b].rend()); e.listed = true; e.now = now; e.join = join; // taken from the end: first the single forms
}
static bool pull(Task& t) { // the next of them
    auto& e = g_every; if (!g_queue[ALL].empty()) { t = g_queue[ALL].front(); g_queue[ALL].pop_front(); return true; }
    while (!e.next.empty()) { auto x = e.next.back(); e.next.pop_back(); U8 k[36]; int n = (int)(x.stage & ~LIT); auto& s = stages()[n]; auto& w = e.ways.at(n); if (!e.from.read(x.at, k, sizeof k) || !(x.stage & LIT ? w.lit(k, t.key) : w.from(k, t.key))) continue; t.stage = n; t.turn = ALL; t.h = ::shipped::id(s.name.c_str(), s.kind, t.key); if (g_have.count(t.h) || g_asked.count(t.h) || has(t.h)) continue; if (auto i = g_tries.find(t.h); i != g_tries.end() && i->second >= TRIES) continue; g_asked.insert(t.h); return true; }
    e.from.close(); return false;
}
static bool write(const Task& t, const ::every::Text& text, const std::string* code) { // code 0: another row has the shader
    auto& e = g_every; auto c = std::lower_bound(e.codes.begin(), e.codes.end(), Code{text, 0}); bool there = c != e.codes.end() && c->text == text; U mark = e.ways.at(t.stage).mark(), at = e.end, len = 0, base = 0; std::string b; if (at > ::every::FULL || (!there && !code)) return false;
    if (there) { ::every::Row o; if (!e.file.read(c->at, &o, sizeof o) || !::every::good(o, c->at)) return false; len = o.len; base = c->at; }
    else { auto& v = e.bases[t.stage]; std::string own = ::every::pack("", *code), back; const std::string* with = 0; b = own; for (auto& x : v) { std::string p = ::every::pack(x.raw, *code); if (p.size() < b.size()) { b.swap(p); base = x.at; with = &x.raw; } } if (b.size() * 3 > own.size()) { b = own; base = 0; with = 0; v.push_back({at, *code}); if (v.size() > 4) v.pop_front(); }
        len = (U)code->size(); if (!::every::unpack(with && base ? *with : std::string(), (const U8*)b.data(), (U)b.size(), len, back) || back != *code) return false; }
    ::every::Row r = ::every::row(mark, t.key, text, len, (U)b.size(), base); b.insert(0, (const char*)&r, sizeof r); if (!put(e.write, at, b.data(), (U)b.size())) { g_state = DISK; return false; } e.end = at + (U)b.size(); if (!there) e.codes.insert(c, {text, at});
    Got g = {(U)t.h, (U)(t.h >> 32), at}; EnterCriticalSection(&g_slot.lock); e.have.insert(std::lower_bound(e.have.begin(), e.have.end(), g), g); LeaveCriticalSection(&g_slot.lock); g_asked.erase(t.h); return true;
}
static bool varied(const Task& t, LONG state, const ::every::Text& text, const std::string& code) { // one is done. False: it cannot go on
    auto& e = g_every; auto bad = [&](const Task& t) { g_tries[t.h] = TRIES; g_did.failed++; g_asked.erase(t.h); }; auto w = e.wait.find(text); auto no = [&] { if (g_state == DISK) return false; if (e.end > ::every::FULL) { e.next.clear(); g_queue[ALL].clear(); } bad(t); return true; };
    if (state == ::work::SAME) { bool there = std::binary_search(e.codes.begin(), e.codes.end(), Code{text, 0}); if (!there) { e.wait[text].push_back(t); return true; } if (!write(t, text, 0)) return no(); g_did.alike++; return true; }
    std::vector<Task> others; if (w != e.wait.end()) { others.swap(w->second); e.wait.erase(w); } if (state != ::work::DONE) { bad(t); for (auto& o : others) bad(o); return true; } if (!write(t, text, &code)) { for (auto& o : others) bad(o); return no(); } g_did.made++; for (auto& o : others) { if (!write(o, text, 0)) { if (!no()) return false; bad(o); } else g_did.alike++; } return true;
}
static void unwait() { for (auto& w : g_every.wait) for (auto& t : w.second) g_queue[ALL].push_back(t); g_every.wait.clear(); } // whoever was at it is gone
// ---------- what is wanted ----------
static bool groups(Peek& peek) {
    static const int KIND[6] = {::shipped::VS, ::shipped::PS, ::shipped::GS, ::shipped::HS, ::shipped::DS, ::shipped::CS}; g_mask.assign(stages().size(), Mask{}); g_same.assign(stages().size(), 0); struct { void* a; U8** list; U n; } all; if (!peek(all, g_shaders) || all.n > 400) return false;
    for (U o = 0; o < all.n; o++) { U8 *object, *maps[6], m[32]; char name[64]; if (!peek(object, all.list + o) || !peek(maps, object) || !text(peek, object + 0x18, name, sizeof name)) return false;
        for (int i = 0; i < 6; i++) { int s = maps[i] ? stageOf(name, KIND[i]) : -1; if (s < 0) continue; if (!peek(m, maps[i] + 0x38)) return false; memcpy(g_mask[s].b, m, 32); g_same[s] = ::made::covers(g_index.shared, stages()[s].options, m); } } return true;
}
static bool consider(int stage, const U8* key, int turn, const std::set<U64>& there, std::deque<Task>& to) {
    auto& s = stages()[stage]; if (!g_same[stage] || ::made::bits(key, ::made::DEBUG, ::made::DEBUGS) || !s.now || s.source.empty() || (s.kind != ::shipped::PS && s.kind != ::shipped::VS)) return false; Task t = {stage, {}, ::shipped::id(s.name.c_str(), s.kind, key), turn}; memcpy(t.key, key, 32);
    if (turn == USED && g_asked.count(t.h)) for (int i = EARLIER; i < TURNS; i++) for (auto k = g_queue[i].begin(); k != g_queue[i].end(); ++k) if (k->h == t.h) { g_queue[i].erase(k); g_queue[USED].push_back(t); return false; } // it has turned out to be wanted now
    if (there.count(t.h) || g_have.count(t.h) || g_asked.count(t.h) || has(t.h) || given(stage, key, t.h)) return false; if (auto i = g_tries.find(t.h); i != g_tries.end() && i->second >= TRIES) return false; g_asked.insert(t.h); to.push_back(t); return true;
}
static bool survey() { // goes through all the client knows. False: it was just changing it, so once more later
    std::set<U64> there; std::vector<Task> known, rest; Peek peek; if (!groups(peek)) return false; U8* last = 0; int stage = -1;
    bool ok = shipping::walk(peek, [&](U8* object, U8* m, Map& d, U8*, Entry& x) { if (g_stop) return false; if (m != last) { last = m; char name[64]; stage = text(peek, object + 0x18, name, sizeof name) ? stageOf(name, d.kind) : -1; } if (stage < 0) return true;
        Task t = {stage, {}, ::shipped::id(stages()[stage].name.c_str(), d.kind, x.key), x.object ? USED : REST}; memcpy(t.key, x.key, 32); auto i = g_index.find(t.h); bool file = i && i->fits; if (!file && (x.code || x.object || x.queued)) there.insert(t.h); if (x.object) known.push_back(t); else if (!file) rest.push_back(t); return true; });
    U now = 0; if (!ok || !peek(now, g_shaders + 0x138)) return false; g_seen = g_every.listed ? std::vector<Task>() : known; g_surveyed = true; std::deque<Task> single, many; bool join = joining(); known.insert(known.end(), g_old.begin(), g_old.end()); size_t list = known.size(); known.insert(known.end(), g_listed.begin(), g_listed.end()); size_t end = known.size(); known.insert(known.end(), rest.begin(), rest.end()); size_t n = 0;
    for (auto& t : known) { U8 k[2][32], m[32]; memcpy(k[0], t.key, 32); memcpy(k[1], t.key, 32); U mask = ::shipped::get(g_mask[t.stage].b) & SHARP, w = ::shipped::get(t.key); w = (w & ~mask) | (now & mask); memcpy(k[1], &w, 4); auto& s = stages()[t.stage];
        bool ours = n >= list && n < end; n++; if (ours && !join) if (auto o = ::made::option(s.options, "USE_INSTANCING"); o && ::made::bits(t.key, ::made::SHARED + o->at, o->n)) continue; // nobody draws many at once now
        for (int i = ours; i < 2; i++) { consider(t.stage, k[i], t.turn, there, single); if (join && ::made::many(s.name, s.options, k[i], g_mask[t.stage].b, m) && (consider(t.stage, m, t.turn, there, many) || has(::shipped::id(s.name.c_str(), s.kind, m))) && t.turn != REST && !g_marked.count(t.h)) keep(t.stage, t.key, 0, 0); } } // noted, so that the next session knows of it before anybody asks
    for (auto* q : {&single, &many}) for (auto& t : *q) g_queue[t.turn].push_back(t); return true;
}
static void notes(std::deque<Note>& open) { // what the client had to make itself: copied as soon as it is there
    for (; g_read != g_noted; InterlockedIncrement(&g_read)) open.push_back(g_note_[g_read % NOTES]); Peek peek;
    for (size_t i = 0; i < open.size();) { Note& o = open[i]; DWORD age = GetTickCount() - o.at; if (age < 300) { i++; continue; } int s = stageOf(o.name, o.kind); { Note& w = g_note_[o.n % NOTES]; if (w.n == o.n && w.entry == o.entry && w.us) { o.us = w.us; o.draws = w.draws; } } Entry a, b; Map m; char name[64]; bool done = s < 0 || !stages()[s].now || !peek(a, o.entry) || memcmp(a.key, o.key, 32) || !peek(m, a.map) || m.kind != o.kind || !text(peek, m.object + 0x18, name, sizeof name) || strcmp(name, o.name);
        if (!done && a.code && a.len <= ::shipped::MOST) { std::vector<U8> c(a.len); done = true; U64 h = ::shipped::id(o.name, o.kind, o.key); if (!g_have.count(h) && a.len && swlpad_peek(c.data(), a.code, a.len) && peek(b, o.entry) && !memcmp(b.key, a.key, 32) && b.map == a.map && b.code == a.code && b.len == a.len && ::shipped::whole(c.data(), a.len, o.kind) && keep(s, o.key, c.data(), a.len)) g_did.copied++; }
        if (done || age > 15000) { if (s >= 0 && o.us && (o.kind == ::shipped::PS || o.kind == ::shipped::VS)) lack(o, s, g_asked.count(::shipped::id(o.name, o.kind, o.key)) != 0); open.erase(open.begin() + i); } else i++; }
}
// ---------- those who work ----------
struct Shop { ::work::Room* r; HANDLE map, ask, done, process, job, thread[2]; DWORD since; bool lived; Task task[::work::SLOTS]; bool busy[::work::SLOTS]; }; static Shop g_shop; static ::work::Tools g_tools; static bool g_careful; // so many there are at work: see workers(). careful: after a crash only one at a time, so that we know which it was
static double g_others; // how many processors everybody but our second process keeps busy, the game included. Looked at every second
static int workers() {
    static int n, small; static ULONGLONG busy, own; static HANDLE whose; static DWORD at; DWORD t = GetTickCount(); if (!n) { SYSTEM_INFO i; GetSystemInfo(&i); n = (int)i.dwNumberOfProcessors; if (n < 1) n = 1; }
    if (!at || t - at >= 1000 || whose != g_shop.process) { auto when = [](const FILETIME& f) { return (ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime; }; FILETIME idle, k, u; ULONGLONG all = 0, ours = 0; if (GetSystemTimes(&idle, &k, &u)) all = when(k) + when(u) - when(idle); if (g_shop.process && g_shop.r) ours = (ULONGLONG)(U)g_shop.r->used * 10000;
        if (at && t != at && whose == g_shop.process && all >= busy) { double v = ((double)(all - busy) - (double)(ours - own)) / 1e4 / (t - at); g_others = v < 0 ? 0 : v; } busy = all; own = ours; whose = g_shop.process; at = t ? t : 1; SYSTEM_POWER_STATUS p; small = n <= 4 || (GetSystemPowerStatus(&p) && p.ACLineStatus == 0); }
    int most = g_inside ? 2 : (int)::work::THREADS, spare = n - (int)(g_others + .99) - 1; if (small && most > (n + 1) / 2) most = (n + 1) / 2; if (g_calm == FIGHT || (g_calm == PLAY && spare < 1)) return 0; if (g_calm == PLAY || g_careful || spare < 1) return 1; return spare < most ? spare : most;
}
static bool closeShop() { // false: a thread in here is still at it, so everything has to stay
    auto& s = g_shop; if (!s.r) return true; InterlockedExchange(&s.r->stop, 1); ReleaseSemaphore(s.ask, ::work::THREADS, 0); if (s.process && WaitForSingleObject(s.process, 1500) != WAIT_OBJECT_0) { TerminateProcess(s.process, 1); WaitForSingleObject(s.process, 1000); } for (HANDLE t : s.thread) if (t && WaitForSingleObject(t, 3000) != WAIT_OBJECT_0) return false; // the process is the one we started
    for (int i = 0; i < ::work::SLOTS; i++) if (s.busy[i]) g_queue[s.task[i].turn].push_front(s.task[i]); UnmapViewOfFile(s.r); unwait(); for (HANDLE h : {s.map, s.ask, s.done, s.process, s.job, s.thread[0], s.thread[1]}) if (h) CloseHandle(h); g_tools.close(); s = {}; g_did.workers = 0; return true;
}
static bool openShop() {
    static LONG count; auto& s = g_shop; s = {}; char tail[40], a[64], b[64], c[64]; snprintf(tail, sizeof tail, "%lu_%lx_%ld", GetCurrentProcessId(), GetTickCount(), ++count); ::work::names(tail, a, b, c);
    s.map = CreateFileMappingA(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof(::work::Room), a); s.ask = CreateSemaphoreA(0, 0, 1 << 20, b); s.done = CreateEventA(0, FALSE, FALSE, c); s.r = s.map ? (::work::Room*)MapViewOfFile(s.map, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(::work::Room)) : 0; if (!s.r || !s.ask || !s.done) { if (s.r) UnmapViewOfFile(s.r); for (HANDLE h : {s.map, s.ask, s.done}) if (h) CloseHandle(h); s = {}; return false; }
    auto& r = *s.r; r.game = GetCurrentProcessId(); r.threads = workers(); r.low = g_calm != FREE; lstrcpynA(r.sources, g_sources, sizeof r.sources); lstrcpynA(r.kept, everyFile().c_str(), sizeof r.kept); HMODULE d = GetModuleHandleA("d3dcompiler_43.dll"); if (!d || !GetModuleFileNameA(d, r.compiler, sizeof r.compiler)) { lstrcpynA(r.compiler, g_file, sizeof r.compiler - 24); if (char* e = strrchr(r.compiler, '\\')) strcpy(e + 1, "d3dcompiler_43.dll"); } r.magic = ::work::MAGIC; s.since = GetTickCount();
    if (!g_inside) { std::string exe = *g_exe ? g_exe : std::string(g_home) + "swlpad_shaders.exe", line = "\"" + exe + "\" " + tail, dir(g_file, strrchr(g_file, '\\') ? strrchr(g_file, '\\') + 1 - g_file : 0); // no box may come up if Windows refuses it, so for this moment also for what we start
        STARTUPINFOA i = {}; i.cb = sizeof i; i.dwFlags = STARTF_USESHOWWINDOW; i.wShowWindow = SW_HIDE; PROCESS_INFORMATION p = {}; UINT mode = SetErrorMode(SEM_FAILCRITICALERRORS); SetErrorMode(mode | SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX); bool runs = CreateProcessA(exe.c_str(), &line[0], 0, 0, FALSE, CREATE_NO_WINDOW | BELOW_NORMAL_PRIORITY_CLASS, 0, dir.empty() ? 0 : dir.c_str(), &i, &p); SetErrorMode(mode); if (runs) { CloseHandle(p.hThread); s.process = p.hProcess; s.job = CreateJobObjectA(0, 0); JOBOBJECT_EXTENDED_LIMIT_INFORMATION l = {}; l.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE; if (s.job && SetInformationJobObject(s.job, JobObjectExtendedLimitInformation, &l, sizeof l)) AssignProcessToJobObject(s.job, s.process); } } // it also ends by itself when the game is gone
    if (s.process) return true; g_inside = 1; r.threads = workers(); if (!g_tools.open(r)) { closeShop(); return false; } for (int i = 0; i < 2; i++) s.thread[i] = CreateThread(0, 1 << 20, ::work::hand, new ::work::Hand{s.r, &g_tools, s.ask, s.done, i}, STACK_SIZE_PARAM_IS_A_RESERVATION, 0); if (s.thread[0]) return true; closeShop(); return false;
}
static void again(const Task& t, bool guilty) { if (guilty && ++g_tries[t.h] >= TRIES) { g_did.failed++; g_asked.erase(t.h); return; } g_queue[t.turn].push_front(t); }
static bool tend() { // gives out work and takes back what is done. False: it cannot go on
    auto& s = g_shop; auto& r = *s.r; bool dead = s.process && WaitForSingleObject(s.process, 0) == WAIT_OBJECT_0; s.lived |= r.alive > 0; r.threads = workers(); r.low = g_calm != FREE; g_did.workers = r.threads; int flying = 0;
    if (g_calm != FREE) for (int i = 0; i < ::work::SLOTS; i++) if (s.busy[i] && s.task[i].turn != USED && InterlockedCompareExchange(&r.slot[i].state, ::work::FREE, ::work::ASKED) == ::work::ASKED) { s.busy[i] = false; g_queue[s.task[i].turn].push_front(s.task[i]); } // the loading screen is over: what nobody has begun waits for the next one
    for (int i = 0; i < ::work::SLOTS; i++) { auto& o = r.slot[i]; if (!s.busy[i]) continue; LONG state = o.state; if (state != ::work::DONE && state != ::work::BAD && state != ::work::SAME) { flying++; continue; } Task t = s.task[i]; U len = o.len; std::vector<U8> code; if (state == ::work::DONE && len <= ::shipped::MOST) code.assign(o.code, o.code + len); s.busy[i] = false; g_did.ms += o.ms; g_did.quick += o.quick; ::every::Text proof = o.proof; InterlockedExchange(&o.state, ::work::FREE);
        if (t.turn == ALL) { bool ok = state == ::work::SAME || (state == ::work::DONE && !code.empty() && ::shipped::whole(code.data(), len, stages()[t.stage].kind)); if (!varied(t, ok ? state : (LONG)::work::BAD, proof, std::string(code.begin(), code.end()))) return false; continue; }
        if (code.empty() || !::shipped::whole(code.data(), len, stages()[t.stage].kind)) { g_tries[t.h] = TRIES; g_did.failed++; g_asked.erase(t.h); continue; } if (g_have.count(t.h) || keep(t.stage, t.key, code.data(), len)) { g_did.made++; g_asked.erase(t.h); } else return false; }
    if (dead) { for (int i = 0; i < ::work::SLOTS; i++) if (s.busy[i]) { s.busy[i] = false; again(s.task[i], s.lived && r.slot[i].state == ::work::TAKEN); } bool lived = s.lived; closeShop(); if (!lived) { g_inside = 1; return true; } g_careful = true; return ++g_did.crashes < CRASHES; } // it never got to work: then in here. It crashed: never in here
    if (s.process && !s.lived && GetTickCount() - s.since > 15000) { if (!closeShop()) return false; g_inside = 1; return true; }
    for (int i = 0; i < ::work::SLOTS && !nothing() && flying < 2 * r.threads; i++) { if (s.busy[i]) continue; Task t; if (g_queue[USED].empty() && g_queue[EARLIER].empty() && g_queue[REST].empty()) { if (!pull(t)) break; } else { auto& q = first(); t = q.front(); q.pop_front(); } auto& g = stages()[t.stage]; auto& o = r.slot[i]; std::string d = ::made::told(g_index.shared, g.options, t.key, g_mask[t.stage].b, g.kind, g.dx9); if (g.source.size() >= sizeof o.source || d.size() >= sizeof o.text) { g_tries[t.h] = TRIES; g_did.failed++; g_asked.erase(t.h); continue; }
        strcpy(o.source, g.source.c_str()); strcpy(o.target, g.kind == ::shipped::PS ? "ps_5_0" : "vs_5_0"); strcpy(o.text, d.c_str()); o.flags = g.dx9 ? 0x9000 : 0x8800; o.id++; o.len = 0; o.once = t.turn == ALL; s.task[i] = t; s.busy[i] = true; flying++; InterlockedExchange(&o.state, ::work::ASKED); ReleaseSemaphore(s.ask, 1, 0); } // the flags are those of the client
    g_did.left = waiting() + flying; return true;
}
static void played() { // for the log, when a zone is left: what the drawing thread had to wait for since the last time
    static LONG n, us, f, fus; auto &s = g_stood[1], &w = g_fetched[1]; if (s.n < n || w.n < f) n = us = f = fus = 0; LONG a = s.n - n, b = w.n - f; if (g_say && (a || b)) { char o[240]; snprintf(o, sizeof o, "shaders while playing, until now: the client made %ld itself and the drawing thread stood %.0f ms for them; %ld were fetched, %.1f ms", a, (s.us - us) / 1e3, b, (w.us - fus) / 1e3); g_say(o); } n = s.n; us = s.us; f = w.n; fus = w.us;
}
static bool foreign() { auto p = (const char*)GetModuleHandleA("d3dcompiler_43.dll"); return p && !memcmp(p + 0x40, "Wine builtin DLL", 16); } // not Microsoft's compiler but Wine's own, which cannot do all of them: nothing it makes is to be kept for good
static DWORD WINAPI maker(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); while (!g_stop && !g_full) Sleep(50); if (g_stop) return 0; U8* card = *g_level; if (g_full < 0 || !card || at<int>(card, 0x104) < 0xB000 || foreign()) { g_state = NOT; return 0; }
    g_state = WORKS; if (!load()) { g_state = NOFILE; unload(); return 0; } EnterCriticalSection(&g_slot.lock); g_more = more; g_missed = missed; LeaveCriticalSection(&g_slot.lock);
    std::deque<Note> open; DWORD next = GetTickCount(), idle = next, since = 0; bool can = g_write != INVALID_HANDLE_VALUE; LONG calm = -1, made = 0, alike = 0, most = 0; double others = 0;
    while (!g_stop) { if (g_shop.done) WaitForSingleObject(g_shop.done, 50); else Sleep(50); if (!can) { g_read = g_noted; continue; } DWORD t = GetTickCount(); notes(open); LONG now = g_calm; workers(); // so that it is known how busy the others are before there is work
        if (now != calm) { if (calm == FREE && g_did.made > made && g_say) { char b[200]; snprintf(b, sizeof b, "shaders made beforehand, before the world or while a zone loaded: %ld in %.1f s, and %ld that came out like another; %ld at a time at most; everybody else kept up to %.1f processors busy; %ld still to make", g_did.made - made, (t - since) / 1000., g_did.alike - alike, most, others, g_did.left); g_say(b); } if (now == FREE && calm != -1) played(); if (now == FREE) next = t; calm = now; since = t; made = g_did.made; alike = g_did.alike; most = 0; others = 0; g_show.all = 0; } if (g_did.workers > most) most = g_did.workers; if (g_others > others) others = g_others; if (g_calm != FIGHT && (int)(t - next) >= 0) next = GetTickCount() + (survey() ? 15000 : 2000); if (!g_every.open) { static DWORD tried; if (t - tried >= 1000) { tried = t; Peek peek; if (groups(peek)) openEvery(); } } else if (now == FREE && g_surveyed) list(); // at once, so that the player sees from the beginning how many there are LONG left = waiting() + (g_shop.r ? (LONG)std::count(g_shop.busy, g_shop.busy + ::work::SLOTS, true) : 0); g_did.left = left; if (now != FREE || !left) g_show.all = 0; else { LONG all = g_show.all; if (all < left) all = left + (all ? g_show.done : 0); g_show.done = all - left; g_show.all = all; }
        if (!nothing() || (g_shop.r && std::count(g_shop.busy, g_shop.busy + ::work::SLOTS, true))) { idle = t; if (!g_shop.r && workers() && !openShop()) { g_state = BROKEN; can = false; } else if (g_shop.r && !tend()) { if (g_state == WORKS) g_state = BROKEN; can = false; } } else if (g_shop.r && t - idle > 5000) closeShop(); // nothing to do: its memory is free again
        if (!can) closeShop(); }
    EnterCriticalSection(&g_slot.lock); g_more = 0; g_missed = 0; while (g_slot.state != IDLE) Sleep(1); LeaveCriticalSection(&g_slot.lock); // the reader may still be at one that took too long
    bool ok = closeShop(); unload(); return ok ? 0 : 1;
}
// ---------- `shipped` alone: nothing is made and nothing kept, but what the client has to make is written into missed.txt all the same ----------
static DWORD WINAPI collector(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); while (!g_enough && !g_full) Sleep(50); if (g_enough || g_full < 0 || !*g_home) return 0;
    listed(); lacked(); for (auto& t : g_listed) g_asked.insert(t.h); std::vector<Task>().swap(g_listed); g_read = g_noted; EnterCriticalSection(&g_slot.lock); g_missed = missed; LeaveCriticalSection(&g_slot.lock); g_collects = 1; std::deque<Note> open;
    while (!g_enough) { Sleep(100); notes(open); } g_collects = 0; EnterCriticalSection(&g_slot.lock); g_missed = 0; LeaveCriticalSection(&g_slot.lock); g_asked.clear(); return 0;
}
static void begin() { if (!g_saying) { InitializeCriticalSection(&g_say_); g_saying = true; } g_timed = timed; }
static bool collect(bool on) { // false: it does not end
    if (on) { if (g_collector || g_maker || !(g_uses & SHIPPED)) return true; begin(); g_enough = 0; g_collector = CreateThread(0, 0, collector, 0, 0, 0); return true; }
    g_enough = 1; if (g_collector) { if (WaitForSingleObject(g_collector, 7000) != WAIT_OBJECT_0) return false; CloseHandle(g_collector); g_collector = 0; } return true;
}
static bool ship(bool on) { // the switch `shipped`
    if (!on && !collect(false)) return false; bool ok = shipping::set(on); collect(true); return ok;
}
static bool can(char* why, int size) { return shipping::can(why, size); }
static bool set(bool on) {
    if (on) { if (!collect(false)) return false; g_stop = 0; g_state = WAITS; if (!g_uses) forget(); memset((void*)&g_did, 0, sizeof g_did); begin(); g_read = g_noted; g_careful = false; if (!start(READY)) { collect(true); return false; } g_maker = CreateThread(0, 0, maker, 0, 0, 0); if (g_maker) return true; stop(READY); collect(true); return false; }
    g_stop = 1; if (g_maker) { DWORD how = 1; if (WaitForSingleObject(g_maker, 7000) != WAIT_OBJECT_0 || !GetExitCodeThread(g_maker, &how) || how) return false; CloseHandle(g_maker); g_maker = 0; } bool ok = stop(READY); collect(true); return ok;
}
static void shaders(void (*say)(const char*, ...)) { // /perf shaders
    if (g_maker ? g_state != WAITS && g_state != WORKS : !g_collector) { say(g_maker ? "Perf: \"ready\" is on but cannot work, so nothing is collected. The reason is in the answer to /perf." : "Perf: \"shipped\" and \"ready\" are off, so nothing is collected."); return; }
    if (!g_maker && !g_collects) { say("Perf: nothing is collected: the game's file of shaders is still being read, or is not as expected."); return; }
    say("Perf: while you played the game made %ld shader%s itself; %ld of them held up the drawing, %.0f ms in all. %ld were on our list%s.", g_lack.n, g_lack.n == 1 ? "" : "s", g_lack.drawing, g_lack.us / 1e3, g_lack.known, g_maker ? ", but not made yet" : ": \"ready\" would make those beforehand, but it is off"); std::deque<std::string> l; EnterCriticalSection(&g_say_); l = g_last; LeaveCriticalSection(&g_say_); for (auto& x : l) say("  %s", x.c_str());
    if (size_t have = g_every.have.size(), left = remaining(); have || left) say("  Made for places nobody has been to yet: %u of %u are ready, %.1f MB on disk.%s", (U)have, (U)(have + left), g_every.end / 1048576., left ? " The others are made before the login, at the choice of characters and while zones load." : "");
    if (g_lines > 3) say("  %d are written down in swlpad/addons/perf/missed.txt, in the game's folder%s. Send us that file, and the next version can make them beforehand for everybody.", g_lines - 3, g_lines >= ::made::LINES ? "; it is full" : "");
}
static int tell(char* o, int size) {
    static const char* const S[] = {"waits for the list of the file", "at work", "nothing done: the client's shaders or the compiler are not as expected", "nothing done: its file cannot be opened", "another game is adding to the file, so this one only reads it", "stopped making them: it failed too often", "stopped making them: the disk cannot be written"}; LONG n = g_did.made; auto &p = g_stood[1], &e = g_stood[0], &w = g_fetched[1];
    return snprintf(o, size, "%s; while playing the drawing thread stood %.0f ms for %ld shaders the client made (longest %.0f) and %.1f ms for %ld fetched (longest %.1f), otherwise %.0f ms for %ld made. %ld made beforehand, %.0f ms each, %ld still to make, %ld used. The client made %ld on any thread, %ld of them are kept now. %ld could not be made; the second process %s, %ld crashes", S[g_state], p.ms(), p.n, p.most / 1e3, w.ms(), w.n, w.most / 1e3, e.ms(), e.n,
        n, n ? g_did.ms / n : 0, g_did.left, g_sum.ahead, g_did.client, g_did.copied, g_did.failed, g_inside ? "could not be started, so it is done in the game" : g_did.workers ? "works" : "rests", g_did.crashes); // the host's log cuts a line at 512
}
} }
