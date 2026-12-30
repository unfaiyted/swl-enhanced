// arrive: whoever comes into view is made over several frames, not all in one. After a jump pad or an arrival the server names 30 to 50 people in one go, and the client makes every one of them (clothes, feats, spells, scripts) before it draws the next picture: 184 ms on 2026-12-30, docs/client/loading.md.
// The client takes the server's messages once a frame, one after the other (0x517930), and gives each to one function (0x518080). We stand at that call. The full description of somebody new is put aside once the frame has given its part to new people, and made at the start of one of the next frames by the same function.
//  - How many in a frame: a frame may be longer by a quarter of what it takes anyway, 2 to 8 ms, both measured as the game runs. Whoever takes more than that is paid off by frames without anybody. So a slow computer makes fewer in a second, and nothing forces more: smooth frames come before the time it takes (decided 2026-12-30, docs/performance.md).
//  - Order: characters of the game first, as any of them may be an enemy, then players, each time the nearest first. Whoever has left meanwhile comes last.
//  - Nobody is forgotten: a possible enemy who has waited for 3 s, or anybody else for 10 s, comes next in the order, and frames give twice as much as long as there is one. More than 300 people or 6000 messages do not wait: for each one more the oldest is made.
//  - Never: who has a target, moves in an action (attacks, casts), is held by somebody, belongs to your group or raid or to you, or is your target; nobody at all in a fight or where players may fight each other. If one of this comes up later, he is made at once.
//  - Every message is looked at when it comes. What concerns only somebody who waits (his steps, values, buffs, name, that he leaves again) waits behind him. If it names a second one who still waits (a buff by him), it and all after it for the same person wait on until that one is made, and he comes next. Whatever we have not read (attacks, casts, marks on the ground, groups and all the rest) is searched for the names of those who wait, two pointers deep, and first makes the one it is for and those it names; the others wait on. Only a change of zone makes everybody. So nothing is lost.
//  - Nothing is held beyond our time: a new engine, switching off or short addresses end it at the next frame.
// The measure is the one long frame there would have been: nobody can be seen in it, so whoever is on the screen before it would have ended came sooner than without this. That is counted.
// All of it is on the client's main thread.
#pragma once
#include <vector>
#include <algorithm>
#include <math.h>
#include "t_crowd.h"
namespace tweak { namespace arriving {
using patch::U8; enum { ENEMY, OTHER, AFTER }; enum { MOST = 6000, PEOPLE = 300, BEHIND = 150, DEBT = 12 }; static const double SHARE = .25, LEAST = 2, LARGEST = 8, LONGEST[2] = {3000, 10000}; // SHARE: how much longer a frame may get by new people, LEAST and LARGEST in ms. LONGEST: ms after which a possible enemy and somebody else comes first, and frames give twice as much. BEHIND: messages for one person. DEBT: frames without anybody after a dear one, at most
typedef int (__stdcall* Take)(U8* engine, U8* what, void* count); struct Id { DWORD type, number; bool operator==(const Id& o) const { return type == o.type && number == o.number; } bool some() const { return type == 0xC350 && number; } };
struct Held { U8* what; void* count; Id who, need[2]; int kind; unsigned frame; double at; bool first; float place[3]; }; // first: it came in the frame in which the waiting began
static constexpr DWORD kind(const char* s) { DWORD h = 0; while (*s) h = h * 31 + (U8)*s++; return h; } // the client's own number of a message, from its name
static constexpr DWORD QUIT = kind("n3ToClientQuitIIR_t");
struct Waiter { Id who; int kind; unsigned messages; bool body, gone, wanted; }; static std::vector<Waiter> g_people; // who waits, with how many messages, his description among them. gone: he has left already. wanted: messages for somebody who is there wait for him
static std::vector<Held> g_held; static volatile LONG g_waiting; static patch::Call g_take, g_pump; static void **g_full, **g_body, **g_thing, **g_thingBody; static U8 **g_fields, **g_single; // the client's classes, its list of playfields, and where its engine stands
static volatile bool g_want, g_fight; static U8* g_engine; static DWORD g_thread; static unsigned g_frame, g_done; static int g_deep; static volatile int g_making; static double g_began, g_rest = 16, g_each = 5, g_credit, g_worked; // credit: ms that may still go into new people, below 0 after a dear one. done: made in this frame. deep: in the client's function. making: somebody is being made now. rest: a frame without the making. each: what making one takes. Both quick to rise and slow to fall, as a busy processor makes both longer at once. worked: making in this frame
static double clock() { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart * 1000. / f.QuadPart; } static double (*g_clock)() = clock;
static void learn(double& mean, double now, double low, double high) { now = std::min(high, std::max(low, now)); mean += (now - mean) * (now > mean ? .5 : .1); }
// Why somebody was made at once
enum Why { FIGHT, PVP, AIMS, ACTS, BOUND, GROUP, TARGET, NAMED, NOBODY, WHYS }; static const char* const WHY[WHYS] = {"a fight", "players may fight here", "has a target", "in an action", "held by another", "your group or pet", "your target", "named by a message", "you are not there yet"};
struct Sum { unsigned enemies, others, after, rounds, sooner, later, frames, why[WHYS], all, forced, single, left; double pass, whole, enemy, other, behind, one, gone, goneMost; }; static Sum g_sum; static double g_pay = 4; // pay: what a frame gives, for tell(). The sums are since the last line. pass: the longest time for messages in a frame; whole: what it would have been. forced: made because they had waited too long, or because too much waited. single: messages we have not read that made only those they name. left, gone: who left the zone or the view, and what that took
struct Stop { DWORD kind; unsigned n; }; static Stop g_stop[8]; // kinds of messages that ended the waiting

struct Follows { DWORD kind; int need; }; // concerns only the one it is for, each read in the client. need: where in it a second one is named
static constexpr Follows FOLLOWS[] = {{kind("CharDCMoveIIR_t"), 0}, {kind("SetPosIIR_c"), 0}, {kind("StopIIR_c"), 0}, {kind("StatIIR_t"), 0}, {kind("Int32StatIIR"), 0}, {kind("FloatStatIIR"), 0}, {kind("StringStatIIR"), 0}, {kind("StatUpdateIIR_c"), 0}, {kind("RegenIIR"), 0}, {kind("CoreRegenIIR"), 0}, {kind("SetNameIIR_t"), 0}, {kind("CharInPlayIIR_t"), 0}, {kind("UpdateClientVisualIIR_t"), 0}, {kind("n3ToClientQuitIIR_t"), 0}, {kind("n3ToClientFadeIIR_t"), 0}, {kind("MagicBuffIIR_c"), 0x3C}, {kind("EffectPackageIIR"), 0x2C}, {kind("LookAtIIR_t"), 0x2C}, {kind("MoveTaskIIR_c"), 0}};
static constexpr DWORD FULL = kind("SimpleCharFullUpdateIIR_t"), THING = kind("SimpleDynelFullUpdateIIR_c"), LOOK = kind("LookAtIIR_t"), MOVE = kind("MoveTaskIIR_c");
static void **g_quietMove[5], **g_loneMove[6], **g_listMove; // the client's ways of moving: along a path, to a place, turning, waiting, onto the ground; and jumps, blows, dodges, animations, which are actions. A list holds several of them. The rest names somebody else (track, link, formation)
enum Way { QUIET, LONE, UNREAD }; static Way way(const U8* task, int deep = 0) { // a list is as its worst
    if (!task) return UNREAD; void** how = *(void** const*)task; for (auto q : g_quietMove) if (q == how) return QUIET; for (auto l : g_loneMove) if (l == how) return LONE; if (how != g_listMove || deep > 3) return UNREAD;
    U8 **a = *(U8** const*)(task + 0x10), **e = *(U8** const*)(task + 0x14); if (!a || e < a || e - a > 256) return e == a ? QUIET : UNREAD; Way w = QUIET; for (; a < e; a++) w = std::max(w, way(*a, deep + 1)); return w; }
static const DWORD ZONE[] = {kind("PlayfieldFIIR_t"), kind("n3TeleportIIR_t"), kind("IntendedTeleportIIR_c")}; // these make everybody
static double g_goneNow; static void left(double took) { g_sum.left++; g_sum.gone += took; g_goneNow += took; g_sum.goneMost = std::max(g_sum.goneMost, g_goneNow); }
static_assert(FULL == 0xFA015807 && LOOK == 0x0D155695 && kind("MagicBuffIIR_c") == 0x6B87E316, "the client's way of numbering messages");
static const char* nameOf(DWORD k) { static const char* const N[] = {"CharacterActionIIR_t", "AttackResultIIR", "GroundEffectIIR_t", "GameTimeIIR_t", "NPCInCombatUpdateIIR", "AddToGroupIIR_c", "RemoveFromGroupIIR_c", "PlayfieldFIIR_t", "n3TeleportIIR_t", "IntendedTeleportIIR_c", "ModifyShieldIIR", "ThreatLevelIIR_c", "HateListUpdateIIR", "SkillIIR_t", "DoorFullUpdateIIR_c", "UpdateSimpleDynelIIR_c", "DestructibleFullUpdateIIR_c", "ClimbingDynelFullUpdateIIR_c", "TombStoneFullUpdateIIR_c", "LootBagFullUpdateIIR_c", "PetIIR_c", "SimpleDynelVisualChangeIIR_c", "SetMorphValueIIR_c", "LockedToChangedIIR_t", "ScryScriptIIR_c", "LuaIIR", "ScryLuaIIR", "GuildUpdateIIR_c", "ChatTextIIR_t", "FormatFeedbackIIR_t", "NPCMapIndicatorIIR", "EmotePreviewIIR", "CombatLogIIR", "CoreFullPlayerCharacterIIR", "FullPlayerCharacterIIR", "SimpleDynelFullUpdateIIR_c", "UpdateInventoryIIR_t", "QuestFullUpdateIIR", "ChainSpellIIR_t", "StatStatisticIIR", "GameActionListIIR_t", "CharInPlayIIR_t", "MoveTaskIIR_c", "BehaviorControlCenterIIR_c"}; for (auto n : N) if (kind(n) == k) return n; return 0; }

static DWORD at(const void* p, int o) { return *(const DWORD*)((const U8*)p + o); } static U8* ptr(const void* p, int o) { return *(U8* const*)((const U8*)p + o); }
static Id idOf(const U8* what) { U8* i = ptr(what, 8); return i ? Id{at(i, 0), at(i, 4)} : Id{}; } static bool there(const U8* what) { return ptr(what, 4) || at(ptr(what, 8), 8); }
static Waiter* waiter(Id a) { if (a.some()) for (auto& w : g_people) if (w.who == a) return &w; return 0; } static bool waits(Id a) { return waiter(a) != 0; }
static void held(const Held& h) { Waiter* w = waiter(h.who); if (!w) { g_people.push_back({h.who, h.kind, 0, false, false, false}); w = &g_people.back(); } w->messages++; if (h.kind != AFTER) { w->body = true; w->kind = h.kind; } else if (*(const DWORD*)(h.what + 0xC) == QUIT) w->gone = true; }
static void given(const Held& h) { Waiter* w = waiter(h.who); if (!w) return; if (h.kind != AFTER) w->body = false; if (!--w->messages) g_people.erase(g_people.begin() + (w - &g_people[0])); }
// Whom of those who wait does a message name that we have not read? Looked for as the client writes a name, a type and a number, in the message and what it points to. What lies behind its end is searched as well: at worst somebody comes sooner
static size_t copy(const void* from, DWORD* to, size_t n) { SIZE_T got = 0; for (; n >= 64; n /= 2) if (ReadProcessMemory(GetCurrentProcess(), from, to, n, &got)) return got / 4; return 0; }
static std::vector<Id> names(const U8* what) { // not from its first 16 bytes, which lead to whom it is for and to his neighbours in the client's list of names
    static const int SIZE_[3] = {76, 64, 32}; std::vector<Id> found; std::vector<std::pair<const void*, int>> todo = {{what + 0x10, 0}}; for (size_t i = 0; i < todo.size() && i < 80; i++) { DWORD b[76]; int deep = todo[i].second; size_t n = copy(todo[i].first, b, SIZE_[deep] * 4);
        for (size_t k = 0; k < n; k++) { if (k + 1 < n && b[k] == 0xC350 && waits({b[k], b[k + 1]}) && std::find(found.begin(), found.end(), Id{b[k], b[k + 1]}) == found.end()) found.push_back({b[k], b[k + 1]}); if (deep < 2 && b[k] > 0x10000 && !(b[k] & 3) && !patch::inside((void*)(size_t)b[k]) && todo.size() < 80) todo.push_back({(void*)(size_t)b[k], deep + 1}); } } return found;
}
static U8* me(U8* engine) { return engine && ptr(engine, 0xA0) ? ((U8* (__thiscall*)(void*))(*(void***)engine)[4])(engine) : 0; } // as the client asks at 0x735F94
static U8* field(DWORD id) { U8 *end = *g_fields, *n = end ? ptr(end, 4) : 0, *hit = end; if (!end) return 0; while (n && !n[0x19]) { if (at(n, 0xC) < id) n = ptr(n, 8); else { hit = n; n = ptr(n, 0); } } if (hit == end || at(hit, 0xC) != id) return 0; U8* c = ptr(hit, 0x10); return c && at(c, 0x10) ? ptr(hit, 0x14) : 0; }
static Id named(const U8* body, int bit, int o) { U8* p = at(body, 0xA8) >> bit & 1 ? ptr(body, o) : 0; return p ? Id{at(p, 8), at(p, 12)} : Id{}; }
static bool mine(const U8* me, Id a, int o) { U8* g = ptr(me, 0x2DC); return g && a.number && at(g, o) == a.type && at(g, o + 4) == a.number; }
static Id owner(const U8* b) { return {0xC350, at(b, 0xA8) >> 7 & 1 ? at(b, 0x24) : 0}; }
static bool aimed(U8* me, Id a) { U8 b[16] = {}; *(DWORD*)(b + 4) = a.type; *(DWORD*)(b + 8) = a.number; return crowded::aims((char*)me, (char*)b); } // is he one of your two targets

// May he wait? The full description of a character: which of the parts below are there says a field of bits at +0xA8 of its body, the parts stand from +0x14 on
static int mayWait(U8* what, U8* you, Held& h) {
    const U8* b = what + 0x60; DWORD has = at(b, 0xA8); h.kind = has >> 5 & 1 && !(has >> 4 & 1) ? OTHER : ENEMY; if (!you) return NOBODY; // a player, and not a character of the game
    U8* f = field(at(what, 0x50)); if (!f) return NOBODY; if (at(f, 0x16C) || at(f, 0x11C)) return PVP;
    if (named(b, 11, 0x34).number) return AIMS; U8* act = has >> 6 & 1 ? ptr(b, 0x20) : 0; if (act && at(act, 0x2C) & 8 && at(act, 0x10)) return ACTS; if (named(b, 18, 0x50).number) return BOUND;
    Id lord = owner(b), aim = named(b, 12, 0x38), self = {at(you, 4), at(you, 8)}; if (mine(you, named(b, 13, 0x3C), 0x3C) || mine(you, named(b, 16, 0x48), 0x34) || lord == self) return GROUP; if (aim == self) return AIMS; if (aimed(you, h.who)) return TARGET;
    h.need[0] = lord; h.need[1] = aim; return -1;
}

// ---------- the long frame that would have been, against what is ----------
struct Round { bool on; unsigned frame; double began, end; std::vector<double> shown; unsigned open; }; static Round g_round; // end: when the picture after everything in one go would have come. shown: when the pictures with each possible enemy came
static void made(const Held& h, double took) { if (h.first && g_round.on) { if (g_frame != g_round.frame) g_round.end += took; /* what the first frame took is counted as a whole */ if (h.kind == ENEMY) g_round.open++; } }
static void picture(double now) { // the frame before is over: what was made in it is on the screen
    Round& r = g_round; if (!r.on) return; if (g_frame == r.frame + 1) r.end += now - r.began; for (; r.open; r.open--) r.shown.push_back(now);
    for (auto& h : g_held) if (h.what && h.first) return; // still some to come
    double end = r.began + r.end; for (double t : r.shown) if (t <= end) g_sum.sooner++; else { g_sum.later++; g_sum.behind = std::max(g_sum.behind, t - end); } g_sum.rounds++; g_sum.whole = std::max(g_sum.whole, r.end); r = {};
}

static void run(size_t i) { // one message, by the client's own function. Out of the list first: it may bring others
    Held h = g_held[i]; g_held[i].what = 0; InterlockedDecrement(&g_waiting); struct Out { const Held& h; ~Out() { given(h); } } out{h}; /* until it is done he counts as waiting: what it brings for him comes after the rest */ bool quit = at(h.what, 0xC) == QUIT; double t = g_clock(); g_deep++; g_making++; ((Take)g_take.was)(g_engine, h.what, h.count); g_making--; g_deep--; double took = g_clock() - t; g_worked += took; g_credit -= took; if (quit) left(took); made(h, took); if (h.kind == AFTER) return;
    g_done++; learn(g_each, took, .1, 100); g_sum.one = std::max(g_sum.one, took); double age = t - h.at; if (h.kind == ENEMY) { g_sum.enemy = std::max(g_sum.enemy, age); g_sum.frames = std::max(g_sum.frames, g_frame - h.frame); } else g_sum.other = std::max(g_sum.other, age);
}
static const DWORD NONE[4] = {}; static void upTo(Id who, size_t end, int deep = 0) { // everything for one, up to a place in the list, and before each whom it names: what came later waits for what came earlier, never the other way, so this ends
    for (size_t i = 0; i < end && i < g_held.size(); i++) if (g_held[i].what && g_held[i].who == who) { for (int k = 0; k < 2; k++) { Id n = g_held[i].need[k]; if (n.some() && !(n == who) && deep < 64) upTo(n, i, deep + 1); }
        if (at(g_held[i].what ? g_held[i].what : (U8*)&NONE, 0xC) == QUIT) for (size_t j = 0; j < i; j++) if (g_held[j].what && !(g_held[j].who == who) && (g_held[j].need[0] == who || g_held[j].need[1] == who) && deep < 64) upTo(g_held[j].who, j + 1, deep + 1); // he leaves: first what names him
        if (g_held[i].what) run(i); }
}
static void tidy() { if (g_deep) return; if (!g_waiting) g_held.clear(); else if (g_held.size() > 64 && (size_t)g_waiting < g_held.size() / 2) g_held.erase(std::remove_if(g_held.begin(), g_held.end(), [](const Held& h) { return !h.what; }), g_held.end()); }
static bool blocked(size_t i) { // does it name somebody for whom an earlier message still waits? Always an earlier one, so the first of all never does, and this ends
    for (Id n : g_held[i].need) if (n.some() && !(n == g_held[i].who) && waits(n)) for (size_t j = 0; j < i; j++) if (g_held[j].what && g_held[j].who == n) { waiter(n)->wanted = true; return true; } return false; }
static void flow(Id who) { // what waits for one who is there, as far as it can go
    for (size_t i = 0; i < g_held.size(); i++) if (g_held[i].what && g_held[i].who == who) { if (at(g_held[i].what, 0xC) == QUIT) { upTo(who, i + 1); continue; } if (blocked(i)) return; run(i); } }
static void rest() { // whoever has been made gets what waited behind him
    for (bool more = true; more;) { more = false; for (size_t i = 0; i < g_people.size(); i++) { LONG was = g_waiting; if (!g_people[i].body) flow(Id(g_people[i].who)); if (g_waiting < was) { more = true; break; } } } tidy();
}
static void soft(size_t i) { // one whose turn it is. Whom his description names comes instead of him, and he when there is time again
    for (int k = 0; k < 16; k++) { size_t first = i; for (Id n : g_held[i].need) if (first == i && n.some() && !(n == g_held[i].who)) for (size_t j = 0; j < i && first == i; j++) if (g_held[j].what && g_held[j].who == n && g_held[j].kind != AFTER) first = j; if (first == i) break; i = first; }
    run(i); rest();
}
static void make(Id who) { upTo(who, g_held.size()); rest(); }
static void makeAll() { for (size_t i = 0; i < g_held.size(); i++) if (g_held[i].what) run(i); tidy(); } // as the server sent them
static void letGo() { for (auto& h : g_held) if (h.what) { h.what = 0; InterlockedDecrement(&g_waiting); if (auto c = (void***)h.count) { if (!InterlockedDecrement((LONG*)c + 1)) { ((void (__thiscall*)(void*))(*c)[1])(c); if (!InterlockedDecrement((LONG*)c + 2)) ((void (__thiscall*)(void*))(*c)[2])(c); } } } g_people.clear(); tidy(); g_round = {}; } // the engine they were for is gone: as the client lets go of a message, 0x5184A0
static unsigned bodies() { unsigned n = 0; for (auto& h : g_held) n += h.what && h.kind != AFTER; return n; }
static double share() { return g_pay = std::min(LARGEST, std::max(LEAST, g_rest * SHARE)); }
static double far_(const Held& h, const U8* you) { U8* node = you ? ptr(you, 0x20) : 0; if (!node) return 0; const float* p = (const float*)(node + 0x38); double d = 0; for (int i = 0; i < 3; i++) d += (h.place[i] - p[i]) * (h.place[i] - p[i]); return d == d ? d : 0; }
static size_t next(const U8* you, bool* late) { // whose turn is it: who has waited too long, whom another needs, then the possible enemies, then the others, the nearest first
    size_t pick = ~0u; double best = 0, now = g_clock(); int rank = 9; *late = false; for (size_t i = 0; i < g_held.size(); i++) { const Held& h = g_held[i]; if (!h.what || h.kind == AFTER) continue; const Waiter* w = waiter(h.who); bool over = now - h.at > LONGEST[h.kind]; int r = over ? 0 : w && w->wanted ? 1 : w && w->gone ? 4 : 2 + h.kind; double d = over ? h.at : far_(h, you); if (r < rank || (r == rank && d < best)) { rank = r; best = d; pick = i; *late = over; } } return pick;
}
static double spent() { return g_clock() - g_began; }
static void took() { double s = spent(); if (s < 5000) g_sum.pass = std::max(g_sum.pass, s); }

// The start of the client's round for messages, once a frame and before anything else
static void frame() {
    double now = g_clock(), gap = now - g_began; if (gap > 0) learn(g_rest, gap - g_worked, 4, 60); g_worked = g_goneNow = 0; g_began = now; g_frame++; g_done = 0; g_thread = GetCurrentThreadId(); g_credit = std::max(-DEBT * g_pay, std::min(g_credit, 0.)) + share(); picture(now); if (!g_waiting) return; if (*g_single != g_engine) return letGo();
    if (!g_want || g_fight || g_short) { if (g_fight) g_sum.why[FIGHT] += bodies(); makeAll(); return took(); }
    U8* you = me(g_engine); if (!you) { g_sum.why[NOBODY]++; makeAll(); return took(); }
    for (bool more = true; more;) { more = false; for (size_t i = 0; i < g_people.size() && !more; i++) if (aimed(you, g_people[i].who)) { g_sum.why[TARGET]++; make(Id(g_people[i].who)); more = true; } } // he has become your target meanwhile
    rest(); for (bool more = false; g_waiting;) { bool late; size_t pick = next(you, &late); if (pick == ~0u) break; if (late && !more) { more = true; g_credit += g_pay; } if (g_credit <= 0) break; g_sum.forced += late; soft(pick); }
    took();
}
static int take(U8* engine, U8* what, void* count) {
    Take was = (Take)g_take.was; if (!what || GetCurrentThreadId() != g_thread) return was(engine, what, count);
    if (g_waiting && engine != g_engine) letGo(); g_engine = engine; Id who = idOf(what); DWORD k = at(what, 0xC); bool full = k == FULL && *(void***)what == g_full && *(void***)(what + 0x60) == g_body;
    auto now = [&](Held* h) { double t = g_clock(); g_making += h != 0; int r = was(engine, what, count); g_making -= h != 0; t = g_clock() - t; g_worked += t; if (k == QUIT) left(t); if (h) { g_done++; g_credit -= t; learn(g_each, t, .1, 100); g_sum.one = std::max(g_sum.one, t); h->first = g_round.on && g_round.frame == g_frame; made(*h, 0); } took(); return r; }; // h: somebody new
    bool rests = !g_want || g_fight || g_short || engine[0x3C] || spent() > 2000; // the last: this is not the round of a frame
    if (rests) { if (g_waiting) { if (g_fight) g_sum.why[FIGHT] += bodies(); makeAll(); } return now(0); }
    Held h = {what, count, who, {}, AFTER, g_frame, g_clock(), false}; const Follows* f = 0; for (auto& x : FOLLOWS) if (x.kind == k) f = &x; if (f && f->need) h.need[0] = {at(what, f->need), at(what, f->need + 4)};
    auto keep = [&] { h.first = !g_round.on || g_round.frame == g_frame; if (!g_round.on) { g_round = {true, g_frame, g_began, 0, {}, 0}; } g_held.push_back(h); held(h); InterlockedIncrement(&g_waiting); if (h.kind == AFTER) g_sum.after++; took(); return 0; };
    if (k == MOVE) { Way w = way(ptr(what, 0x2C)); if (w == LONE) { if (waits(who)) { g_sum.why[ACTS]++; make(who); } return now(0); } if (w == UNREAD) f = 0; }
    if (waits(who)) {
        if (full) { g_sum.why[NAMED]++; make(who); } /* described once more: both now */ else if (!f) {} /* not read: below */ else if (waiter(who)->messages >= BEHIND) { g_sum.forced++; make(who); return now(0); }
        else { U8* you = k == LOOK && h.need[0].number ? me(engine) : 0; bool foe = false; for (auto& x : g_held) foe |= x.what && x.who == who && x.kind == ENEMY; if (you && (foe || h.need[0] == Id{at(you, 4), at(you, 8)})) { g_sum.why[AIMS]++; make(who); if (waits(h.need[0])) make(h.need[0]); return now(0); } h.kind = AFTER; return keep(); } // he aims at you, or a possible enemy at anybody: here he is
    }
    if (k == QUIT) for (size_t i = 0; i < g_held.size(); i++) if (g_held[i].what && (g_held[i].need[0] == who || g_held[i].need[1] == who) && who.some()) { g_sum.why[NAMED]++; make(g_held[i].who); i = ~(size_t)0; } // he leaves, and one who waits is his pet or has his buff: first that one
    if (f) { if (waits(h.need[0])) { g_sum.why[NAMED]++; make(h.need[0]); } return now(0); }
    if (k == THING && *(void***)what == g_thing && *(void***)(what + 0x5C) == g_thingBody && !(at(what, 0xB0) & 0x8000)) return now(0); // a thing, and no trap of somebody's: names nobody
    if (!full || !who.some()) { if (g_waiting) { g_sum.all++; int i = 0; while (i < 7 && g_stop[i].n && g_stop[i].kind != k) i++; g_stop[i].kind = k; g_stop[i].n++; if (std::find(std::begin(ZONE), std::end(ZONE), k) != std::end(ZONE)) makeAll(); else { bool any = waits(who); if (any) make(who); for (Id n : names(what)) if (waits(n)) { make(n); any = true; } g_sum.single += any; } } return now(0); }
    const U8* body = what + 0x60; bool fresh = !there(what); int why = fresh ? mayWait(what, me(engine), h) : NAMED; bool over = g_credit <= 0 || !g_people.empty() || (g_done && spent() + g_each > g_pay);
    if (why < 0 && (over || waits(h.need[0]) || waits(h.need[1])) && !g_deep) { if (g_people.size() >= PEOPLE || g_waiting >= MOST) { size_t old = 0; while (old < g_held.size() && (!g_held[old].what || g_held[old].kind == AFTER)) old++; if (old < g_held.size()) { g_sum.forced++; make(Id(g_held[old].who)); } } if (const U8* p = ptr(what, 0x28)) memcpy(h.place, p + 8, 12); ++(h.kind == ENEMY ? g_sum.enemies : g_sum.others); return keep(); }
    if (fresh && why >= 0 && over) g_sum.why[why]++; for (Id n : {named(body, 11, 0x34), named(body, 12, 0x38), named(body, 18, 0x50), owner(body)}) if (waits(n)) make(n); return now(fresh ? &h : 0); // at once, and before him whom he names
}
extern "C" { __attribute__((used)) void* swlpad_arPump; __attribute__((used)) volatile LONG swlpad_arIn; __attribute__((used, force_align_arg_pointer)) void swlpad_arFrame() __asm__("_swlpad_arFrame"); void swlpad_arFrame() { frame(); } }
struct Work { Work() { InterlockedIncrement(&swlpad_arIn); } ~Work() { InterlockedDecrement(&swlpad_arIn); } }; // a count of its own: making somebody takes long
__attribute__((force_align_arg_pointer)) static int __stdcall onTake(U8* engine, U8* what, void* count) { Work in; return take(engine, what, count); }
__attribute__((naked)) static void onPump() { __asm__("lock; incl _swlpad_arIn; " PATCH_SAVE "cld; call _swlpad_arFrame; " PATCH_LOAD "lock; decl _swlpad_arIn; jmp *_swlpad_arPump"); }

static bool find() {
    using namespace patch; HMODULE m = client(); if (!m || !crowded::find()) return false; // it has looked at group, raid, targets and where players may fight
    U8* t = only(m, "83 EC 08 8B C4 89 08 89 70 04 3B F3 74 0C 8D 56 04 B8 01 00 00 00 F0 0F C1 02 8B 4C 24 48 51 E8 ?? ?? ?? ?? 83 F8 FF 0F 85"); if (!t) return false; t += 31; U8* f = target(t); // each message of a parcel, and the count of its owners
    if (!f || !same(f, "55 8B EC 83 E4 F8 81 EC BC 00 00 00") || !same(f + 0x105, "80 7B 3C 00 75 77") || !same(f + 0x12E, "53 E8 ?? ?? ?? ?? 84 C0 74 4A") || !same(f + 0x17C, "8B E5 5D C2 0C 00")) return false;
    U8* ex = target(f + 0x12F); if (!ex || !same(ex, "55 8B EC 8B 4D 0C 8B 01 8B 50 04 56 FF D2 48 74 4F 48") || !same(ex + 0x60, "8B 4D 0C 8B 01 8B 50 08 FF D2 8B 4D 0C")) return false; // is it ready, then do it
    U8* p = only(m, "56 E8 ?? ?? ?? ?? 8B 86 38 02 00 00 50 E8 ?? ?? ?? ?? 8B BE 3C 02 00 00 E8 ?? ?? ?? ?? 8B 8E F8 02 00 00 51 E8"); if (!p || target(p + 1) != target(p + 13) || target(p + 1) != target(p + 36)) return false; U8* pump = target(p + 1); if (!pump || !same(pump, "55 8B EC 83 E4 F8 81 EC EC 00 00 00")) return false; // the three rounds for messages of a frame
    void** full = vtable(m, ".?AVSimpleCharFullUpdateIIR_t@@"); void** body = vtable(m, ".?AVProtoCoreCharacterIIR@@"); void** thing = vtable(m, ".?AVSimpleDynelFullUpdateIIR_c@@"); void** thingBody = vtable(m, ".?AVProtoSimpleDynelIIR@@"); if (!full || !body || !thing || !thingBody) return false;
    U8* go = (U8*)full[2]; if (!code(go, 64) || thing[2] != go || !same(go + 0x23C, "8B 43 28 8B 0D ?? ?? ?? ?? 85 C0 75 03 8B 41 08 F3 0F 10 40 08 F3 0F 10 48 10") || !same(go + 0x1A, "53 8B D9 56 C7 44 24 18 00 00 00 00 8B 43 50 57 8D 4C 24 14 89 44 24 14 51 8D 44 24 14 E8")) return false; U8* map = target(go + 0x37); if (!map || !same(map, "55 8B EC 51 53 8B 5D 08 56 8B 35 ?? ?? ?? ?? 8B 4E 04 80 79 19 00 8B D6")) return false; // the playfield it is for
    if (!only(m, "8B 8E EC 00 00 00 C1 E9 0D F6 C1 01 74 2B 8B 86 80 00 00 00 85 C0 75 03 8B 42 3C 8B 50 08 8B 48 0C") || !only(m, "8B 96 A8 00 00 00 C1 EA 06 F6 C2 01 74 1B 8B 46 20 3B C7 75 08") || !only(m, "8B 86 A8 00 00 00 C1 E8 0B A8 01 74 1C 8B 46 34 3B C7 75 09")) return false; // what stands where in the description of a character: group, movement, target
    auto part = [&](const char* cls, int o, const char* sig) { void** v = vtable(m, cls); return v && code(v[2], o + 32) && same((U8*)v[2] + o, sig); }; // where three messages name a second person
    if (!part(".?AVMagicBuffIIR_c@@", 0xE7, "8B 53 44 8D 73 3C 56") || !part(".?AVEffectPackageIIR@@", 0x27, "8D 43 2C E8") || !part(".?AVLookAtIIR_t@@", 0x82, "8B 98 B0 02 00 00 8B 46 38 8B 3B 51 51 50 51 83 EC 08 8D 46 2C 54")) return false;
    { const char* const quiet[] = {".?AVPathMoveTask@@", ".?AVSetPosMoveTask@@", ".?AVRotateMoveTask@@", ".?AVWaitMoveTask@@", ".?AVGroundAlignMoveTask@@"}; const char* const lone[] = {".?AVJumpMoveTask@@", ".?AVKnockUpMoveTask@@", ".?AVBallisticMoveTask@@", ".?AVParameterizedBallisticMoveTask@@", ".?AVActiveDodgeMoveTask@@", ".?AVAnimatedMoveTask@@"}; for (int i = 0; i < 5; i++) if (!(g_quietMove[i] = vtable(m, quiet[i]))) return false; for (int i = 0; i < 6; i++) if (!(g_loneMove[i] = vtable(m, lone[i]))) return false; }
    g_listMove = vtable(m, ".?AVListMoveTask@@"); if (!g_listMove || !code(g_listMove[7], 48) || !same((U8*)g_listMove[7] + 0x12, "8B 41 14 2B 41 10 0F B6 49 20 C1 F8 02")) return false; // where a list has its movements
    if (!part(".?AVMoveTaskIIR_c@@", 0xB1, "F3 0F 10 46 38 0F 16 46 30") || !part(".?AVMoveTaskIIR_c@@", 0xCD, "8B 4E 2C 57 E8")) return false;
    U8* own = only(m, "8B 01 8B 50 10 FF D2 8B F0 3B F3 0F 84 ?? ?? ?? ?? A1 ?? ?? ?? ?? 39 98 A0 00 00 00"); if (!own) return false; // who you are
    U8 **fields = *(U8***)(map + 11), **single = *(U8***)(own + 18); if (!inside(fields) || !inside(single)) return false; g_fields = fields; g_single = single; g_full = full; g_body = body; g_thing = thing; g_thingBody = thingBody; g_take = {t, (void*)onTake, f}; g_pump = {p + 1, (void*)onPump, pump}; swlpad_arPump = pump; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static int g_patience = 3000;
static bool set(bool on) {
    if (on) { g_want = true; g_sum = {}; g_credit = 0; if (patch::lead(g_pump) && patch::lead(g_take)) return true; }
    g_want = false; for (int i = 0; i < g_patience && g_waiting; i += 10) Sleep(10); // the client's next frame makes whoever still waits
    bool ok = patch::undo(g_take); for (int i = 0; i < 100 && g_waiting; i++) Sleep(10); if (g_waiting) return false; // it has not come: the first of the two places stays ours, and so does this DLL, so nobody is lost
    ok = patch::undo(g_pump) && ok; return patch::quiet(swlpad_arIn) && patch::quiet() && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    Sum s = g_sum; g_sum = {}; int n = snprintf(o, size, "arrivals made over several frames: %u; put off: %u possible enemies, %u others, %u messages behind them; the longest time for messages in a frame %.0f ms, in one go it would have been a frame of %.0f; longest wait: enemies %.0f ms or %u frames, others %.0f ms; enemies on the screen sooner than in one go: %u, later: %u, by at most %.0f ms; making one took up to %.0f ms, usual now: %.1f, and a frame without %.0f, so each frame gives %.1f; waited too long, or too many: %u; %u left, %.0f ms, at most %.0f in a frame", s.rounds, s.enemies, s.others, s.after, s.pass, s.whole, s.enemy, s.frames, s.other, s.sooner, s.later, s.behind, s.one, g_each, g_rest, g_pay, s.forced, s.left, s.gone, s.goneMost);
    bool any = false; for (int i = 0; i < WHYS && n < size - 1; i++) if (s.why[i]) { n += snprintf(o + n, size - n, "%s %s %u", any ? "," : "; at once:", WHY[i], s.why[i]); any = true; }
    if (s.all && n < size - 1) { n += snprintf(o + n, size - n, "; other messages while somebody waited: %u, %u of them made those they name:", s.all, s.single); for (auto& x : g_stop) if (x.n && n < size - 1) { const char* w = nameOf(x.kind); n += w ? snprintf(o + n, size - n, " %s %u", w, x.n) : snprintf(o + n, size - n, " %08lX %u", x.kind, x.n); x.n = 0; } }
    if (g_short && n < size - 1) n += snprintf(o + n, size - n, "; addresses are short, so it rests"); return std::min(n, size - 1);
}
} }
