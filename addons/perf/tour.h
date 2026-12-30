// The last columns of perf.csv and the file memory.csv: what a visit to a zone costs in memory, what it leaves behind, and what could be given back. Why each: docs/client/memory.md, section 7. Reads only, on our own thread, but for one hook that counts:
// when a zone has gone the client tidies its store of files at once, in up to 8 rounds while something goes. How many it really makes, how long they take and what they bring says whether the old zone goes before the new one comes.
#pragma once
extern "C" { void* swlpad_tidyWas; }
namespace tour {
using namespace tweak; namespace T = tweak::trimming; typedef unsigned U;
static const char HEAD[] = ",why,visit,used_peak_mb,heap_peak_mb,heap_empty_mb,blocks,pools_used_mb,pools_empty,io_mb,io_used_mb,single_mb,top_mb,things,unused,rounds,round_ms,went,went_mb,once,once_ms,once_went,once_mb,hole_back_mb,hole64_mb,hole1m_mb,hole_n,hole_held_us,hole_ms";
static const char KINDS[] = "time,zone,visit,why,kind,name,bytes,blocks,taken,zone_name\r\n";
// ---------- tidying at once ----------
static patch::Call g_call; static patch::U8** g_store; static CRITICAL_SECTION g_lock; static bool g_locks; static struct Once { U most, went; double ms; long long bytes; } g_once; static LARGE_INTEGER g_from; static U g_before;
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_tidyBefore() { g_before = 0; T::given(&g_before); QueryPerformanceCounter(&g_from); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_tidyAfter(U round, U went) { LARGE_INTEGER t, f; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&f); U b = g_before; T::given(&b); EnterCriticalSection(&g_lock); g_once.most = std::max(g_once.most, round + 1); g_once.went += went; g_once.ms += (t.QuadPart - g_from.QuadPart) * 1e3 / f.QuadPart; g_once.bytes += (int)(g_before - b); LeaveCriticalSection(&g_lock); }
__attribute__((naked)) static void onRound() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_tidyBefore; " PATCH_LOAD "pushl 4(%esp); call *_swlpad_tidyWas; " PATCH_SAVE "pushl %eax; pushl %esi; call _swlpad_tidyAfter; addl $8,%esp; " PATCH_LOAD PATCH_OUT "ret $4"); } // eax: the store, then how many went. esi: the number of the round
static bool hook() { using namespace patch; HMODULE m = client(); patch::U8* p = only(m, "8B 3D ?? ?? ?? ?? 33 F6 6A 01 8B C7 E8 ?? ?? ?? ?? 85 C0 74 06 46 83 FE 08 72 ED 5F 5E"); patch::U8* f = p ? target(p + 12) : 0; if (!f || f != kept::round() || !inside(*(void**)(p + 2)) || !T::found()) return false; if (!g_locks) { InitializeCriticalSection(&g_lock); g_locks = true; } g_store = *(patch::U8***)(p + 2); g_call = {p + 12, (void*)onRound, f}; swlpad_tidyWas = f; return lead(g_call); }
static bool unhook() { if (!g_call.at) return true; bool ok = patch::undo(g_call); g_call.at = 0; return patch::quiet() && ok; }
// ---------- zones ----------
static std::vector<std::pair<int, int>> g_visits; static int g_visit, g_due; static DWORD g_at; // how often we were in each; which of the lines after a change comes next
static void zone(int id, bool first) { for (auto& v : g_visits) if (v.first == id) { g_visit = ++v.second; goto known; } g_visits.push_back({id, g_visit = 1}); known: g_at = GetTickCount(); g_due = first ? 0 : 1; }
static const char* due(bool skip) { static const struct { const char* why; DWORD after; } L[] = {{"zone", 1000}, {"zone15", 15000}, {"zone60", 60000}}; if (!g_due || GetTickCount() - g_at < L[g_due - 1].after) return 0; const char* w = L[g_due - 1].why; g_due = g_due == 3 ? 0 : g_due + 1; return skip ? 0 : w; } // one more line then. The first a moment later: the name of the zone comes after its number
// ---------- the highest ----------
struct Now { U used, heap; }; static U g_usedPeak, g_heapPeak; static T::Small g_small, g_io;
static bool look(Now* n) { patch::U8* h = T::heap(); U b; if (!h || !T::given(&b)) return false; T::Small s; if (T::pools(&s)) g_small = s; if (T::buffers(&s)) g_io = s; *n = {b - g_small.used - g_io.used, T::at<volatile U>(h, 0x1AC)}; if ((int)n->used < 0) n->used = 0; return true; }
static void tick() { Now n; if (look(&n)) { g_usedPeak = std::max(g_usedPeak, n.used); g_heapPeak = std::max(g_heapPeak, n.heap); } } // four times a second
// ---------- a line ----------
struct Snap { char zone[16]; bool ok; U used, heap, empty, back, open, gap, peak; }; static Snap g_snap, g_old; static U g_high; // now, and before the last change of zone; the highest since then
static void now(const char* zone, U open, U gap) { // without a line, for /perf alone
    Now w = {}; patch::U8* h = T::heap(); bool ok = h && look(&w); g_snap = {{}, ok, w.used, w.heap, ok ? T::inside_(w.heap, w.used + g_small.used + g_io.used, T::blocks(), g_small, g_io) : 0, 0, open, gap, 0}; lstrcpynA(g_snap.zone, zone, sizeof g_snap.zone);
}
static void line(char* o, int size, const char* why, const char* zone, U open, U gap) {
    int n = 0; auto add = [&](const char* f, auto... v) { if (n < size) n += snprintf(o + n, size - n, f, v...); }; auto none = [&](const char* f) { add("%s", f); }; auto mb = [](U b) { return b >> 20; }; add(",%s,%d", why, g_visit); tick(); Now w; patch::U8* h = T::heap(); bool ok = h && look(&w); int blocks = T::blocks(); T::Look l = {}; bool walked = h && T::lock(h); if (walked) { l = T::look(h); T::unlock(h); }
    U empty = ok ? T::inside_(w.heap, w.used + g_small.used + g_io.used, blocks, g_small, g_io) : 0;
    if (ok) add(",%u,%u,%u", mb(g_usedPeak), mb(g_heapPeak), mb(empty)); else none(",,,"); if (ok && blocks >= 0) add(",%d", blocks); else none(","); if (ok) add(",%u,%u,%u,%u", mb(g_small.used), g_small.empty, mb(g_io.all), mb(g_io.used)); else none(",,,,"); if (walked) add(",%u,%u", mb(w.heap > l.sizes ? w.heap - l.sizes : 0), mb(T::at<U>(h, 0xC))); else none(",,");
    U things = g_call.at && *g_store ? *(volatile U*)(*g_store + 0x20) : ~0u; if (things < 10000000) add(",%u", things); else none(","); kept::Tally t = kept::tally(); if (kept::g_on) add(",%u,%u,%.1f,%u,%u", t.unused, t.rounds, t.ms, t.went, (U)(t.bytes >> 20)); else none(",,,,,");
    if (g_call.at) { EnterCriticalSection(&g_lock); Once c = g_once; g_once = {}; LeaveCriticalSection(&g_lock); add(",%u,%.0f,%u,%d", c.most, c.ms, c.went, (int)(c.bytes >> 20)); } else none(",,,,");
    T::Holes e; if (h && strcmp(why, "time") && strcmp(why, "zone15") && T::holes(h, &e)) add(e.all ? ",%u,%u,%u,%u,%.0f,%.1f" : ",>%u,>%u,>%u,>%u,%.0f,%.1f", mb(e.back), mb(e.big), mb(e.huge), e.runs, e.held * 1000, e.ms); else none(",,,,,,");
    if (!strcmp(why, "zone")) { g_old = g_snap; g_high = 0; } g_high = std::max(g_high, g_usedPeak); g_snap = {{}, ok, w.used, w.heap, empty, l.back, open, gap, g_usedPeak}; lstrcpynA(g_snap.zone, zone, sizeof g_snap.zone); g_usedPeak = g_heapPeak = 0; if (n >= size) *o = 0;
}
static std::string kinds(const char* time, const char* zone, const char* why, const std::string& place) { // who holds how much: one line for each kind of block there is. The client keeps this count itself, and exactly
    std::string s; if (!T::heap() || *T::g_hook != T::g_sorted || !*T::g_kinds) return s; bool n = T::blocks() >= 0; for (int i = 0; i < 128; i++) { U b = ((volatile U*)*T::g_kinds)[i], t = n ? ((volatile U*)*T::g_taken)[i] : 0, g = n ? ((volatile U*)*T::g_gone)[i] : 0; if (!b && !t) continue; char name[33] = "", l[240]; if (T::g_names) { lstrcpynA(name, T::g_names + i * 32, 33); for (char* c = name; *c; c++) if (*c == ',' || (unsigned char)*c < 32) *c = ' '; } snprintf(l, sizeof l, "%s,%s,%d,%s,%d,%s,%u,%u,%u,%s\r\n", time, zone, g_visit, why, i, name, b, t - g, t, place.c_str()); s += l; }
    unsigned away = 0; unsigned long long awayBytes = 0; char l[240]; auto row = [&](unsigned kind, const char* name, unsigned long long bytes, unsigned things) { snprintf(l, sizeof l, "%s,%s,%d,%s,%u,%s,%llu,%u,,%s\r\n", time, zone, g_visit, why, kind, name, bytes, things, place.c_str()); s += l; }; // and what `store` keeps, by the kind of file
    for (auto& k : tweak::kept::kinds(&away, &awayBytes)) row(k.type, "kept by store", k.bytes, k.things); if (away) row(0, "store: waiting to go", awayBytes, away); return s;
}
template <class Name> static void say(void (*tell)(const char*, ...), Name name) { // in words, for /perf
    Snap &n = g_snap, &o = g_old; if (!n.ok) { tell("  Memory: %u MB free for anything new, the largest piece %u.", n.open, n.gap); return; }
    auto mb = [](U b) { return b >> 20; }; tell("  Memory: the game holds %u MB, of it %u in use and %u empty, which only the game itself can fill again. Free for anything new: %u MB, the largest piece %u.", mb(n.heap), mb(n.used), mb(n.empty), n.open, n.gap);
    if (o.ok && *o.zone) { auto d = [](U a, U b) { return (int)(a >> 20) - (int)(b >> 20); }; tell("  Since the change from %s to %s, %d s ago: held %+d MB, in use %+d, free %+d. At most %u MB were in use meanwhile.", name(o.zone).c_str(), name(n.zone).c_str(), (int)((GetTickCount() - g_at) / 1000), d(n.heap, o.heap), d(n.used, o.used), (int)n.open - (int)o.open, mb(g_high)); }
}
}
