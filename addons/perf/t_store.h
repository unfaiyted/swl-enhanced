// store: the client has a store for files nobody uses at the moment (meshes, textures, animations ...), so that they need not be read and prepared again. It has never kept anything. With this it does.
// On a timer (500, so probably twice a second) the client looks at the next 500 of all things it has loaded, and collects what only the store itself still uses. After the last it decides about these, and starts again: a round. Its own log text calls the two ways on from there "released" and "kept". Two things are wrong:
//  - It lets go of a thing if last use + 1000 x time to live is later than now. All three are in seconds since the start, and the time to live is 1,800 or 65,535: true for the first 20 days. And it is the wrong way round, it lets go of what is NOT yet too old. Here: if last use + time to live is earlier than now.
//  - It sorts by last use, but the oldest first, and keeps until its limit is reached. So the oldest would stay and the newest go. Here the newest come first.
// With that comes a limit of our own, as addresses are short: 128 MB unless set otherwise, not the 512 of the client. When addresses get short the limit goes down step by step, and up again when there is room (store.h), and what could not be loaded is not kept either, so it is tried again as now.
// How large a thing is (until 2026-12-29 we asked the client: it said 16 MB where 170 were held):
//  - The client's answer is wrong for three kinds. A list of the meshes of a model (1010030, 1010516) says 0. A texture says 240 bytes and what was unpacked in main memory, though its picture is on the card. A mesh counts its data once, but has it in main memory and in a buffer of the card.
//  - A texture can be asked for as mere data: the thing then is the file as read (+0x90), 40 KB each, to be used by somebody else. In use there are hardly any (4.9 MB in all). Kept they were 110 MB. Its data is all it has, so there is nothing to spare in it: it goes.
//  - Some things hold others: the list its meshes and materials, an effect its meshes, a character's movements theirs. The held ones have a user, so they are in no list and no sum. So who holds others goes, small as it is; what it held has no user then, and stays by itself, with its own size.
// What goes, goes by the client's own function. Its lists, times and counts stay its own; after switching off its next round lets go of everything.
// When the old zone has been deleted the client orders to tidy at once: up to 8 rounds, one after another, while something goes. More than one, as a model uses its materials and those their textures: each is without a user only when the one above it is gone. So here:
//  - What we let go of is added to the client's own count, else it would end after the first round (until 2026-12-29 it did, and the old zone went bit by bit while the new one was loading: its room came too late).
//  - Nothing waits for a later round: this is in the loading screen, where a long frame does not matter, unlike in play (see slowly).
//  - Only what several zones used stays, and ONCE MB of it at most. The new zone is made only when the server has named it, usually after this, so it finds the room.
//  - The first of these rounds only ends the look round that was under way, and what it had passed already may be unused by now. So it counts as one that let go of something.
#pragma once
#include <algorithm>
#include <unordered_map>
#include "store.h"
#include "../../src/due.h"
extern "C" { void *swlpad_storeSort; }
namespace tweak {
static ::store::Room g_room; static volatile bool g_short; static volatile unsigned g_gap = 4096; static void room(unsigned mb) { g_gap = mb; g_short = !g_room.look(mb); } // are addresses short? Each time the addon has counted them, with the largest free piece. For store and texkeep. Only the addon can count them: Wine calls open addresses above 2 GB reserved, so VirtualQuery alone finds nearly nothing there. Every 30 s is enough while playing (89 MB at most in that time), but not at a change of zone (420), so then store makes room beforehand
namespace kept {
typedef patch::U8 U8; struct Pair { U8* thing; unsigned last; }; struct Known { unsigned bytes, type, zone; };
static patch::Call g_call; static U8 *g_times, *g_jump; static volatile bool g_on; static int g_most = 128; // MB, from the settings
static std::unordered_map<U8*, Known> g_had; static CRITICAL_SECTION g_lock; static bool g_locks; // what the last round kept
static unsigned g_away; static unsigned long long g_awayBytes; static unsigned g_other, g_since, g_things, g_back, g_full, g_old, g_rounds; static unsigned long long g_bytes, g_backBytes; static std::unordered_map<unsigned, unsigned> g_types;
static struct Tally { unsigned rounds, went; unsigned long long bytes; double ms; unsigned unused; } g_tally; // since the last line of perf.csv, under the lock
template <class T> static T& at(void* p, int off) { return *(T*)((U8*)p + off); }
static unsigned size(U8* t) { typedef unsigned (__thiscall *Size)(void*); return at<Size>(at<void*>(t, 0), 0x40)(t); } // as the client counts it
enum { OWN = 0x3BAA0C40, ONCE = 32 }; static LONG users(U8* t) { LONG n = at<volatile LONG>(t, 8); typedef int (__thiscall *Users)(void*); return n == OWN ? at<Users>(at<void*>(t, 0), 0x14)(t) : n; } // some count their users themselves, and say so with this number
static void *g_texture, *g_mesh; // the client's functions that tell the size of these two
struct Real { unsigned bytes; bool away; };
static bool holder(unsigned type) { switch (type) { case 1010030: case 1010516: case 1010207: case 1010200: case 1010511: case 1010220: return true; } return false; } // by their destructors: these let go of counted things. Lists of meshes, effects, movements, grass
static Real real(U8* t) {
    void* f = at<void*>(at<void*>(t, 0), 0x40); unsigned b = size(t);
    if (f == g_texture) { U8* raw = at<U8*>(t, 0x90); if (raw) b += at<unsigned>(raw, 0x20); if (at<void*>(t, 0xAC)) { unsigned n = at<unsigned>(t, 0xB0) * at<unsigned>(t, 0xB4), k = at<unsigned>(t, 0xB8); b += (k == 0x31545844 ? n / 2 : k == 0x33545844 || k == 0x35545844 || k == 0x31495441 || k == 0x32495441 ? n : n * 4) / 3 * 4; } return {b, raw != 0}; } // DXT1; DXT3 and 5, ATI1 and 2; anything else counts as 4 bytes each. A third more for the smaller sizes
    if (f == g_mesh) return {b * 2 + at<unsigned>(t, 0xA0) * 0x820, false}; // its parts, of 0x820 bytes each
    return {std::max(b, at<unsigned>(t, 0x80)), holder(at<unsigned>(t, 0x64))}; // +0x80: the length of the file, for all that say less or nothing
}
static int (*g_inside)() = trimming::spare; static volatile bool g_moved; static ::store::Zones g_zones;
static unsigned clock() { FILETIME f; GetSystemTimeAsFileTime(&f); return (unsigned)(((ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000000 - 11644473600ull); } // the seconds the client counts in
static void zone(unsigned id) { if (g_locks) EnterCriticalSection(&g_lock); g_zones.moved(id, clock()); if (g_locks) LeaveCriticalSection(&g_lock); g_moved = true; } // the addon saw another zone. Its thread is also the one that makes the lock
static ::store::Limit g_limit; static unsigned g_low; // g_low: the smallest limit since the last time it was told
static unsigned limit(bool* hurry) { unsigned gap = g_gap, held = (unsigned)(g_bytes >> 20); *hurry = ::store::Limit::hurry(gap, gap < ::store::Limit::GO ? g_inside() : -1); if (g_moved) { g_moved = false; g_limit.moved(gap, g_inside(), held); } if (g_limit.rest) *hurry = true; /* the new zone is loading and wants the room, and frames are long anyway */ return g_limit.look(gap, gap < ::store::Limit::GO ? g_inside() : -1, held, g_most); }
static void letGo(U8* m, U8* t) { typedef void (__thiscall *Use)(void*); if (at<LONG>(t, 8) == OWN) at<Use>(at<void*>(t, 0), 0xC)(t); else InterlockedIncrement(&at<LONG>(t, 8)); typedef bool (__thiscall *Go)(void*, U8*); at<Go>(at<void*>(m, 0), 4)(m, t); } // the function takes one use with it
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_storeRound(Pair* a, Pair* z, U8* m, int once, int* count) { // a to z: what nobody uses, as the client has just sorted it. It holds one more use of each, so 2 means that nobody took it since. once: by the order to tidy at once. count: how many the client let go of in this round, as it tells its caller
    static DWORD onceAt; bool first = (once & 255) && due::since(GetTickCount(), onceAt) > 2000; if (once & 255) onceAt = due::stamp(GetTickCount());
    LARGE_INTEGER q0, q1, qf; QueryPerformanceCounter(&q0); unsigned went = 0; unsigned long long wentBytes = 0; std::reverse(a, z); size_t n = z - a; std::vector<::store::Thing> t(n); std::vector<char> keep; unsigned start = at<unsigned>(m, 0x90), now = clock() - start, full = 0;
    if (g_on) { EnterCriticalSection(&g_lock); std::stable_partition(a, z, [&](const Pair& p) { return g_zones.first(g_zones.see(at<unsigned>(p.thing, 0x60), at<unsigned>(p.thing, 0x64), p.last + start)); }); LeaveCriticalSection(&g_lock); } // what this zone or several used comes first, in each part the latest
    for (size_t i = 0; i < n; i++) t[i] = {a[i].last, at<WORD>(a[i].thing, 0x78), 0, at<int>(a[i].thing, 0x68) == 7};
    unsigned away = 0; unsigned long long awayBytes = 0; if (g_on) for (size_t i = 0; i < n; i++) { Real r = real(a[i].thing); t[i].bytes = r.bytes; t[i].away = r.away; if (r.away) { away++; awayBytes += r.bytes; } }
    bool hurry = true; unsigned most = 0; if (g_on && (once & 255)) { most = std::min<unsigned>(g_limit.now, ONCE); EnterCriticalSection(&g_lock); for (size_t i = 0; i < n; i++) if (!g_zones.see(at<unsigned>(a[i].thing, 0x60), at<unsigned>(a[i].thing, 0x64), a[i].last + start).many) t[i].failed = true; LeaveCriticalSection(&g_lock); } else if (g_on) { most = limit(&hurry); if (most < g_low) g_low = most; }
    unsigned long long bytes = ::store::choose(t, now, (unsigned long long)most << 20, keep, full); if (!hurry) ::store::slowly(t, keep, std::max<unsigned>(::store::PART, n / 8), bytes); std::unordered_map<U8*, Known> has; has.reserve(n); unsigned old = 0; EnterCriticalSection(&g_lock);
    for (size_t i = 0; i < n; i++) if (keep[i]) has[a[i].thing] = {t[i].bytes, at<unsigned>(a[i].thing, 0x64), g_zones.see(at<unsigned>(a[i].thing, 0x60), at<unsigned>(a[i].thing, 0x64), a[i].last + start).zone};
    std::unordered_map<U8*, char> here; for (Pair* p = a; p < z; p++) here[p->thing] = 1;
    for (auto& k : g_had) if (!here.count(k.first)) { g_back++; g_other += k.second.zone != g_zones.here(); g_backBytes += k.second.bytes; g_types[k.second.type]++; } // kept the last time and not without a user now: it is in use again
    for (size_t i = 0; i < n; i++) if (!keep[i] && g_had.count(a[i].thing)) old++; // was kept and goes now
    g_away = away; g_awayBytes = awayBytes; g_full += full; g_old += old; g_rounds++; g_things = (unsigned)has.size(); g_bytes = bytes; g_had.swap(has); LeaveCriticalSection(&g_lock);
    for (size_t i = 0; i < n; i++) if (!keep[i] && users(a[i].thing) == 2) { letGo(m, a[i].thing); went++; wentBytes += t[i].bytes; } // the client then passes over it, and counts what is left
    if (g_on) *count += went ? (int)went : first;
    QueryPerformanceCounter(&q1); QueryPerformanceFrequency(&qf); double ms = (q1.QuadPart - q0.QuadPart) * 1e3 / qf.QuadPart; EnterCriticalSection(&g_lock); g_tally.rounds++; g_tally.went += went; g_tally.bytes += wentBytes; g_tally.ms = std::max(g_tally.ms, ms); g_tally.unused = (unsigned)n; LeaveCriticalSection(&g_lock);
}
static Tally tally() { Tally t = {}; if (!g_locks) return t; EnterCriticalSection(&g_lock); t = g_tally; g_tally = {}; g_tally.unused = t.unused; LeaveCriticalSection(&g_lock); return t; }
__attribute__((naked)) static void onSort() { __asm__(PATCH_IN "pushl 16(%esp); pushl 16(%esp); pushl 16(%esp); pushl 16(%esp); call *_swlpad_storeSort; addl $16,%esp; " PATCH_SAVE "leal 200(%esp),%eax; pushl %eax; pushl 8(%ebp); pushl %esi; pushl 180(%esp); pushl 180(%esp); call _swlpad_storeRound; addl $20,%esp; " PATCH_LOAD PATCH_OUT "ret"); } // esi: the store. 8(%ebp): the round's own argument, at once or not. 200: 160 saved, our return address, the four words for the sorting, and there 0x14: the round's count
static U8* round() { return patch::only(client(), "55 8B EC 83 E4 F8 81 EC FC 00 00 00 53 56 33 DB 8B F0 57 8D BE 40 01 00 00"); } // the start of the client's round
static bool find() {
    using namespace patch; HMODULE m = client(); U8* from = round();
    U8* sort = only(m, "C1 F8 03 68 ?? ?? ?? ?? 50 51 8B C4 89 08 51 8B C4 89 38 E8 ?? ?? ?? ?? 33 DB 83 C4 10 39 9E 38 01 00 00 0F 86");
    U8* old = only(m, "3B 86 98 00 00 00 73 4B 8B 0F 0F B7 51 78 69 D2 E8 03 00 00 03 51 74 3B 54 24 18 77 36 8B 01 8B 50 40 FF D2 01 86 A0 00 00 00 83 96 A4 00 00 00 00 8B 3F");
    U8* go = old ? old + 0x53 : 0; if (!from || !sort || !old || sort < from || old < sort || old - from > 0x400 || !same(go, "51 8B 0F 8B C4 C7 00 00 00 00 00 85 C9 74 22 89 08") || !same(go + 0x31, "8B 16 8B 42 04 8B CE FF D0")) return false;
    U8 *less = *(U8**)(sort + 4), *f = target(sort + 19); if (!f || !code(f, 16) || !code(less, 24) || !same(less, "55 8B EC 8B 45 08 8B 48 04 8B 55 0C 3B 4A 04 1B C0 F7 D8 5D C3")) return false; // sorts by last use, the oldest first
    U8* last = only(m, "6A 00 E8 ?? ?? ?? ?? 2B 05 ?? ?? ?? ?? 8B 5D 28 89 47 74"); if (!last) return false; // found again: last use = now - start, in the same seconds
    g_texture = only(m, "8B 81 A4 00 00 00 8B 89 9C 00 00 00 8D 84 08 F0 00 00 00 C3"); g_mesh = only(m, "8B 81 A8 00 00 00 C3 CC"); if (!g_texture || !g_mesh) return false;
    g_call = {sort + 19, (void*)onSort, f}; swlpad_storeSort = f; g_times = old + 16; g_jump = old + 27; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); if (ok && !g_locks) { InitializeCriticalSection(&g_lock); g_locks = true; } } snprintf(why, size, ok ? "the store was found, up to %d MB" : "this client is not as expected", g_most); return ok; }
static void fresh() { g_back = g_other = g_full = g_old = g_rounds = 0; g_since = GetTickCount(); g_backBytes = 0; g_types.clear(); }
static bool repair(bool on) { bool ok = true; if (on) ok = byte(g_times, 1) && byte(g_times + 1, 0) && byte(g_jump, 0x72); else { ok = byte(g_jump, 0x77); ok = byte(g_times + 1, 3) && ok; ok = byte(g_times, 0xE8) && ok; } return ok; } // x 1000 becomes x 1, "later" becomes "earlier". Whatever a round sees in between, it lets go of too much at worst or keeps for one round
static bool set(bool on) {
    using namespace patch; if (on) { EnterCriticalSection(&g_lock); fresh(); g_had.clear(); g_things = 0; g_bytes = 0; g_limit = {}; g_limit.now = g_low = g_most; g_moved = false; LeaveCriticalSection(&g_lock); g_on = true; if (lead(g_call) && repair(true)) return true; }
    g_on = false; bool ok = repair(false); ok = undo(g_call) && ok; ok = quiet() && ok; EnterCriticalSection(&g_lock); g_had.clear(); LeaveCriticalSection(&g_lock); return on ? false : ok;
}
struct Kind { unsigned type, things; unsigned long long bytes; };
static std::vector<Kind> kinds(unsigned* away, unsigned long long* awayBytes) { // what is kept, by the number of its kind, the largest first
    std::unordered_map<unsigned, Kind> m; std::vector<Kind> v; if (!g_locks) return v; EnterCriticalSection(&g_lock); for (auto& k : g_had) { auto& q = m[k.second.type]; q.type = k.second.type; q.things++; q.bytes += k.second.bytes; } *away = g_away; *awayBytes = g_awayBytes; LeaveCriticalSection(&g_lock);
    for (auto& k : m) v.push_back(k.second); std::sort(v.begin(), v.end(), [](const Kind& a, const Kind& b) { return a.bytes > b.bytes; }); return v;
}
static int tell(char* o, int size) { // since the last time
    EnterCriticalSection(&g_lock); std::vector<std::pair<unsigned, unsigned>> v; for (auto& t : g_types) v.push_back({t.second, t.first}); std::sort(v.rbegin(), v.rend()); char types[80] = ""; int l = 0; for (size_t i = 0; i < v.size() && i < 4; i++) l += snprintf(types + l, sizeof types - l, "%s%u of %u", i ? ", " : ": ", v[i].first, v[i].second);
    char held[90] = ""; if (g_on && g_low < (unsigned)g_most) snprintf(held, sizeof held, " (addresses were short: limit down to %u, now %u of %d MB)", g_low, g_limit.now, g_most);
    int n = snprintf(o, size, "%.1f MB in %u things%s, %u came back (%.1f MB%s; %u last used in another zone), %u kept ones went, %u found no room, %u not worth it and waiting to go (%.1f MB); a round takes %.1f s", g_bytes / 1048576., g_things, held, g_back, g_backBytes / 1048576., types, g_other, g_old, g_full, g_away, g_awayBytes / 1048576., g_rounds ? (GetTickCount() - g_since) / 1000. / g_rounds : 0.); fresh(); g_low = g_limit.now; LeaveCriticalSection(&g_lock); unsigned w; unsigned long long wb; if (n > 0 && n < size) { n += snprintf(o + n, size - n, ". Most:"); int c = 0; for (auto& k : kinds(&w, &wb)) if (c++ < 5 && n < size) n += snprintf(o + n, size - n, "%s %.1f MB in %u of %u", c > 1 ? "," : "", k.bytes / 1048576., k.things, k.type); } return n;
}
} }
