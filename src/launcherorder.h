// Has Funcom's launcher fetch single files, with its own functions: it orders, loads, checks and writes as it does with every other file. Nothing here loads anything or writes into RDB. What is ordered when says fetch.h; the places in the program, launcherknown.h; the study, docs/client/launcher.md, "Clothes, weapons and figures".
// The rules, each with its reason:
// - Only from the launcher's main thread, after a picture. Repair, "Apply" and the end of the program begin there and nowhere else, so none of them can begin while we are inside.
// - Only while its patching thread says that it is done and no mark is set. Repair and "Apply" are begun by a press, and up to a second later that thread takes everything down, with the state still at "done". So for some seconds after any press that reached the launcher nothing in here is touched (quiet).
// - Everything found when it was done has to be the same each time: the source, its tables, the downloads and their thread. Otherwise we are out until it has worked and is done again.
// - The main thread never waits for a lock of the launcher's: taken means later.
// Test: test/order_test.cpp, with a launcher of ours in its place.
#pragma once
#include <atomic>
#include "fetch.h"
#include "launcherknown.h"
#ifdef _WIN32
#include <windows.h>
#else
#define __stdcall
#endif
namespace order {
using extras::Entry; using extras::Index; using extras::U; using extras::U64; typedef uint8_t U8;
#ifdef _WIN32
inline bool tryLock(void* l) { return TryEnterCriticalSection((CRITICAL_SECTION*)l); } inline void unlock(void* l) { LeaveCriticalSection((CRITICAL_SECTION*)l); } inline void nap(int ms) { Sleep(ms); }
#else
bool tryLock(void*); void unlock(void*); void nap(int ms); // the test's
#endif
typedef bool (__stdcall *OrderFn)(const void* what, const void* place, U flags, U size); typedef void (__stdcall *SaveFn)(void* source, U force); typedef bool (*ReadableFn)(const void*, size_t);
enum { DONE = 0xE /* patching is done, Start is there */, S_LOCK = 0x30, S_FLAGS = 0x88, S_KEYS = 0xCC, S_COUNT = 0xD0, S_PLACES = 0xDC, S_PLACED = 0xE0, S_SIZE = 0xE8, WRITES = 4, CLOSES = 8, UNDER = 0x80 };
struct What { U none[4], id, kind; }; struct Place { U8 file, flags, lang[2]; U at, size; U8 hash[16]; }; static_assert(sizeof(Place) == 28 && sizeof(What) == 24, "as the launcher has them");

class Launcher : public fetch::Hands {
    U8* base = 0; const LauncherOrders* k = 0; ReadableFn can = 0; struct Print { U source = 0, manager = 0, thread = 0, multi = 0, keys = 0, places = 0, count = 0; bool operator==(const Print& o) const { return source == o.source && manager == o.manager && thread == o.thread && multi == o.multi && keys == o.keys && places == o.places && count == o.count; } } was; bool has = false;
    template <class T> T& at(unsigned long rva) const { return *(T*)(base + rva); } template <class T> struct Loose { T v; } __attribute__((packed)); template <class T> static T of(U p, U off) { return ((const volatile Loose<T>*)((uintptr_t)p + off))->v; } static void* ptr(U p) { return (void*)(uintptr_t)p; }
    bool print(Print& p) const { // of the program's own data, which is always there; then of the source, looked at only if it can be read
        p.source = at<U>(k->source); p.manager = at<U>(k->manager); p.thread = at<U>(k->http + 0xC); p.multi = at<U>(k->http + 0xCC); if (!p.source || !p.manager || !p.thread || !p.multi) return false; if (has && p.source != was.source) return false; if (!has && !can(ptr(p.source), S_SIZE)) return false;
        p.keys = of<U>(p.source, S_KEYS); p.places = of<U>(p.source, S_PLACES); p.count = of<U>(p.source, S_COUNT); const U f = of<U>(p.source, S_FLAGS); return p.count > 1000 && p.count <= extras::MOST && p.count == of<U>(p.source, S_PLACED) && p.keys && p.places && f & WRITES && !(f & CLOSES); }
    U lower(U kind, U id) const { const U* key = (const U*)ptr(was.keys); U a = 0, b = was.count; while (a < b) { const U m = a + (b - a) / 2; if (key[m * 2] != kind ? key[m * 2] < kind : key[m * 2 + 1] < id) a = m + 1; else b = m; } return a; }
    const Place* find(U kind, U id) const { const U i = lower(kind, id); const U* key = (const U*)ptr(was.keys); return i < was.count && key[i * 2] == kind && key[i * 2 + 1] == id ? (const Place*)ptr(was.places) + i : 0; }
public:
    void begin(void* program, const LauncherOrders* known, ReadableFn readable) { base = (U8*)program; k = known; can = readable; } bool set() const { return base; }
    bool shut = false; /* not now: see quiet */ bool done() const { return at<U>(k->state) == DONE; }
    bool idle() const { const U h = at<U>(k->http + 8); return at<U>(k->state) == DONE && !at<U8>(k->marks) && !at<U8>(k->marks + 1) && !at<U8>(k->marks + 2) && !at<U8>(k->ending) && h & 1 && !(h & 2); } // only its own variables, so it can be asked at any time
    bool take() { has = false; Print p; if (!idle() || !print(p) || !can(ptr(p.keys), p.count * 8ull) || !can(ptr(p.places), p.count * 28ull)) return false; was = p; return has = true; } void drop() { has = false; }
    bool same() const { Print p; return has && print(p) && p == was; } // the source is only looked at if it is the one we know; that it still is there follows from idle and quiet
    U source() const { return has ? was.source : 0; }
    bool snapshot(Index& x) { // the five kinds as they are in memory now: some 220,000 entries in three to eight milliseconds. false: not now, and with x empty: something is odd
        x = Index(); if (!tryLock(ptr(was.source + S_LOCK))) return false; x.lists.reserve(1); bool ok = true; const U* key = (const U*)ptr(was.keys); const Place* p = (const Place*)ptr(was.places);
        for (U kind : extras::kindOf) { auto& v = *x.of(kind); const U a = lower(kind, 0), b = lower(kind + 1, 0); v.resize(b - a); for (U i = a; i < b; i++) { Entry& e = v[i - a]; e.kind = key[i * 2]; e.id = key[i * 2 + 1]; memcpy((char*)&e + 8, p + i, 28); ok &= e.kind == kind && (i == a || e.id > v[i - a - 1].id); } }
        unlock(ptr(was.source + S_LOCK)); if (!ok) x = Index(); return true; }
    // Has the player "Full client" ticked? As its options window asks (0x44C510) and sets it (0x44C690), at once: "FullClient" in the setting "SelectedBundleGroups". A table sorted by name, each setting at +0x10 of its place the name, at +0x50 the value: kind 12, how long, where. That begins with its whole length, then comes one value after another: +8 how long with its head, +0x10 how many, +0x14 which kind of number, +0x18 how long its name is, +0x1C the name, then the number.
    // Only the names are looked at on the way, and only this one value is read. Only on the launcher's main thread, where the tick is changed
    fetch::Tick ticked() const { static const char name[] = "SelectedBundleGroups", part[] = "FullClient"; enum { NAME = 20, PART = 10 }; const U table = at<U>(k->prefs); if (!table || !can(ptr(table), 8)) return fetch::UNREAD; const U head = of<U>(table, 4); if (!head || !can(ptr(head), 12)) return fetch::UNREAD; U n = of<U>(head, 4);
        for (int i = 0; i < 40; i++) { if (!n || !can(ptr(n), 0xF4) || of<U8>(n, 0xF1)) return fetch::UNREAD; const U len = of<U>(n, 0x20), text = of<U>(n, 0x24) < 16 ? n + 0x10 : of<U>(n, 0x10); if (!len || len > 1000 || !can(ptr(text), len)) return fetch::UNREAD; int c = memcmp(ptr(text), name, len < NAME ? len : NAME); if (!c) c = len < NAME ? -1 : len > NAME; if (c) { n = of<U>(n, c < 0 ? 8 : 0); continue; }
            const U size = of<U>(n, 0x54), v = of<U>(n, 0x58); if (of<U>(n, 0x50) != 12 || size <= 16 || size > 65536 || !v || !can(ptr(v), size)) return fetch::UNREAD; const U all = of<U>(v, 0); if (all > size) return fetch::UNREAD;
            for (U at = 4; at + 0x1C <= all;) { const U one = v + at, whole = of<U>(one, 8), kind = of<U>(one, 0x14), l = of<U8>(one, 0x18); if (whole < 0x1C + l || whole > all - at) return fetch::UNREAD; at += whole; if (l != PART || memcmp(ptr(one + 0x1C), part, PART)) continue; const U wide = kind == 2 || kind == 6 ? 1 : kind == 3 ? 2 : kind == 4 || kind == 5 ? 4 : 99; if (!of<U>(one, 0x10) || whole < 0x1C + l + wide) return fetch::UNREAD; U x = 0; memcpy(&x, ptr(one + 0x1C + l), wide); return x == 1 ? fetch::TICKED : x == 0 ? fetch::UNTICKED : fetch::UNREAD; }
            return fetch::UNREAD; }
        return fetch::UNREAD; }
    // ---------- what fetch.h asks ----------
    bool enter() override { if (shut || !tryLock(&at<U8>(k->httpLock))) return false; if (tryLock(ptr(was.source + S_LOCK))) return true; unlock(&at<U8>(k->httpLock)); return false; }
    void leave() override { unlock(ptr(was.source + S_LOCK)); unlock(&at<U8>(k->httpLock)); }
    fetch::Is look(const fetch::Want& w) override { const Place* p = find(w.kind, w.id); return !p ? fetch::GONE : p->file != extras::GONE ? fetch::THERE : p->flags & extras::REFUSED ? fetch::REFUSED : p->flags & UNDER ? fetch::UNDERWAY : p->flags & (extras::PACKAGE | extras::NEVER) ? fetch::GONE : fetch::MISSING; }
    bool order(const fetch::Want& w) override { const Place* p = find(w.kind, w.id); if (!p || p->file != extras::GONE || p->flags & (extras::REFUSED | UNDER | extras::PACKAGE | extras::NEVER) || !p->size) return false; const What what = {{}, w.id, w.kind}; return ((OrderFn)(base + k->order))(&what, p, 0, p->size); }
    U most() override { return at<volatile U>(k->http + 0xC8); } // HTTPMaxConnections in LocalConfig.xml, which it keeps between 1 and 16
    U errors() override { return at<volatile U>(k->errors); } U64 bytes() override { U a, b; do { b = at<volatile U>(k->bytes + 4); a = at<volatile U>(k->bytes); } while (b != at<volatile U>(k->bytes + 4)); return (U64)b << 32 | a; }
    void save(U from) { ((SaveFn)(base + k->save))(ptr(from), 0); } void* lock(U from) const { return ptr(from + S_LOCK); } // for Saver
};

// The launcher's own routine for writing the index, about once a minute, so that little is loaded twice if the launcher is killed: it does this itself only when it ends. 27 MB, too long for the main thread, and the source must not go away meanwhile.
// So the main thread asks while it is allowed inside, and waits, mostly for some microseconds, until our other thread holds the source's lock. Whatever the launcher does next, its own saving at the end waits for that lock before anything is taken down.
class Saver {
    enum { REST, ASKED, TRYING, HOLDS }; std::atomic<int> s{REST}; std::atomic<U> from{0}; std::atomic<unsigned> saves{0};
public:
    bool busy() const { return s != REST; }
    template <class Wake> bool ask(const Launcher& l, Wake wake) { // the main thread. true: it is being written
        int was = REST; const unsigned n = saves; if (!l.source() || s != REST) return false; from = l.source(); if ( !s.compare_exchange_strong(was, ASKED)) return false; wake(); for (int i = 0; i < 20; i++) { if (s != ASKED && s != TRYING) break; nap(i < 4 ? 0 : 1); }
        was = ASKED; if (s.compare_exchange_strong(was, REST)) return false; while (s == TRYING) nap(0); /* it does not wait either, so this is short */ return saves != n; }
    void work(Launcher& l) { // our thread
        int was = ASKED; if (!s.compare_exchange_strong(was, TRYING)) return; void* const lock = l.lock(from); if (!tryLock(lock)) { s = REST; return; } saves++; s = HOLDS; l.save(from); unlock(lock); s = REST; }
};
}
