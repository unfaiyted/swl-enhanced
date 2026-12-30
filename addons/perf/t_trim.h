// trim, and the columns heap_mb to pools_mb: the client takes most of its memory from an allocator of its own, which gets it from Windows in areas of 64 KB and up. What is freed goes back into its lists, not to Windows,
// so the addresses stay taken: the graphics driver cannot have them. It has a function that returns areas, but calls it only when its newest piece has more than 2 MB free at the end, which is rare.
// Counting (always, reads only): what it holds, what of that is in use, and what that function would return right now. The first two are plain numbers. For the last we go once through its list of areas, under its lock, as it does itself each time it grows.
// trim: calls that function once after each change of zone, under the client's lock. Nothing of the client's code is changed.
//  - Why that is safe: the function is the client's own, it calls it in the midst of a free on whatever thread that happens (0x8B6F21), and always under this lock. It returns only areas in which nothing at all is in use.
//  - Which thread: any. The lock is a number that is 0 or 1 and knows no owner. So ours, which owns no memory of this allocator and calls nothing in between. The same thread must not take it twice: we never do.
//  - What waits: every thread of the client that wants memory just then. Hence never while playing, and the log says how long it took.
// How much it returns depends on whether what stays lies together. On made-up data (test/findtrim.h): next to nothing up to most of it. heap_back_mb says it for the game, also while this is off.
#pragma once
extern "C" { void* swlpad_trimCall; }
namespace tweak { namespace trimming {
using patch::U8; typedef unsigned U;
struct Pool { void* a[2]; U free, size, places; };
struct Area { U8* at; U size; Area* next; U flags; }; // 1: from Windows, 8: not ours to return
static U8 **g_heap, *g_free, *g_down, *g_sorted; static U *g_bytes, *g_step, **g_kinds; static void** g_hook; static Pool*** g_pools; static U* g_poolCount; static CRITICAL_SECTION** g_poolLock; static U **g_taken, **g_gone; static const char* g_names; static struct Io { CRITICAL_SECTION* lock; const char* name; struct IoPool* first; }* g_io; static LONG* g_ioMade; // the last five only for counting: 0 if not found
struct IoPool { IoPool* next; void* free_; U free, size, places; };
template <class T> static T& at(void* p, int off) { return *(T*)((U8*)p + off); }
static bool find() {
    using namespace patch; HMODULE m = client();
    U8* give = only(m, "55 8B EC 83 E4 F8 56 8B 75 08 57 85 F6 74 64 FF 05 ?? ?? ?? ?? 56 E8 ?? ?? ?? ?? 8B C8 83 C4 04 85 C9 74 23"); // the client's "free", for everything
    U8* down = only(m, "55 8B EC 8B 45 0C FF 0D ?? ?? ?? ?? 29 05 ?? ?? ?? ?? 5D C3"); // counts what is freed
    U8* meth = only(m, "55 8B EC 56 8B F1 83 7E 10 00 75 16 6A 01 6A 7A 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 8B 45 08 85 C0 74 0C 8B 4E 10 51 E8 ?? ?? ?? ?? 83 C4 04 5E 5D C2 04 00");
    if (!give || !down || !meth || !same(give + 0x47, "8B 46 FC 50 8D 4E F4 51 FF 15 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 33 D2 83 C4 08 66 89 56 F0 85 C9 74 0B 2B 76 EC 8B 01 8B 50 10 56 FF D2")) return false;
    U8* f = target(meth + 0x2D); if (!f || !code(f, 0x4A0) || !same(f, "55 8B EC 83 EC 08 53 8B 5D 08 56 57 8B F8 85 FF 0F 84 8C 04 00 00 83 C7 F8 83 3D ?? ?? ?? ?? 00 75 09 E8 ?? ?? ?? ?? 85 C0 75 09 F6 83 B4 01 00 00 02 74 13 8D B3 B8 01 00 00 E8") || !same(f + 0x79, "29 B3 AC 01 00 00")) return false; // the allocator's: its size, its lock
    U8 *lock = target(f + 0x3A), *trim = target(f + 0xF1); if (!lock || !same(lock, "57 8B 3D ?? ?? ?? ?? 6A 00 6A 01 56 FF D7 85 C0 74 1E") || !same(f + 0x466, "F6 83 B4 01 00 00 02 74 33 8B 35 ?? ?? ?? ?? 8B 3D ?? ?? ?? ?? 33 C0 50 81 C3 B8 01 00 00 53 A3 ?? ?? ?? ?? A3 ?? ?? ?? ?? FF 15")) return false; // 0 becomes 1, and 0 again
    if (!trim || !code(trim, 0xE8) || !same(trim, "55 8B EC 51 53 8B 5D 08 56 8B 73 18 33 D2 89 55 FC 85 F6 0F 84 C2 00 00 00 8B 43 0C 83 C1 28 3B C1 0F 86 9D 00 00 00 2B C1 8B 0D ?? ?? ?? ?? 8D 44 08 FF F7 F1 57 8D 78 FF 0F AF F9 8D 83 BC 01 00 00") || !same(trim + 0x61, "8B 46 0C A8 08 75 5B A8 01 74 57 8B 4E 04 3B CF 72 50 8B 16") || !same(trim + 0x95, "2B CF 03 CA 8B C7 E8") || !same(trim + 0xC4, "53 E8 ?? ?? ?? ?? 8B 55 FC 83 C4 04 03 D0 75 07 C7 43 1C FF FF FF FF 33 C0 85 D2 5E 0F 95 C0 5B 8B E5 5D C3")) return false;
    U8 *empty = target(trim + 0xC5), *back = target(trim + 0x9B); if (!empty || !back || !same(empty, "55 8B EC 83 EC 18 8B 45 08 8B 88 C4 01 00 00 05 BC 01 00 00") || !same(empty + 0x47, "A8 01 0F 84 17 02 00 00 A8 08 0F 85 0F 02 00 00")) return false;
    if (!same(empty + 0x57, "8B C2 83 E0 07 74 05 F7 D8 83 E0 07 8D 34 10 8B 46 04 8B D8 83 E3 FC A8 02 0F 85 F0 01 00 00 8D 54 17 D8 8D 04 33 3B C2 0F 82") || !same(back, "55 8B EC 83 EC 1C 53 56 57 8B F8 8B F1 85 FF 74 46")) return false; // when an area is empty; how it goes back
    g_sorted = only(m, "55 8B EC 56 8B 75 08 32 D2 33 C0 EB 03 8D 49 00 8A 0C 30 84 C9 74 08 40 8A D1 83 F8 08 7C F1 8B 4D 0C 0F B6 C2 8B 15 ?? ?? ?? ?? 03 C0 03 C0 F7 D9 03 D0 F0 0F C1 0A"); if (!g_sorted) return false; g_kinds = at<U**>(g_sorted, 0x27); // the same by kind of block, 128 of them: the client puts this in the place of the simple count at its start
    U8* pool = only(m, "56 FF 15 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? A1 ?? ?? ?? ?? 3B C8 0F 85 0D 01 00 00 6A 00 8D 0C 85 00 40 00 00 6A 08 51"); U8* own = pool ? target(pool - 0xF) : 0; if (!own || !same(pool + 0x3E, "8B 0D") || !same(own + 0x3A, "A1 ?? ?? ?? ?? C3")) return false; // small blocks have pools beside the allocator
    g_heap = at<U8**>(give, 0x57); g_hook = at<void**>(give, 0x51); g_bytes = at<U*>(down, 14); g_down = down; g_free = meth; g_step = at<U*>(trim, 0x2B); g_poolCount = at<U*>(pool, 9); g_pools = at<Pool***>(pool, 0x40); g_poolLock = at<CRITICAL_SECTION**>(own, 0x3B);
    for (void* p : {(void*)g_heap, (void*)g_hook, (void*)g_bytes, (void*)g_step, (void*)g_kinds, (void*)g_poolCount, (void*)g_pools, (void*)g_poolLock}) if (!inside(p)) return false; swlpad_trimCall = trim;
    g_taken = g_gone = 0; if (same(g_sorted - 0x13, "03 05 ?? ?? ?? ?? BA 01 00 00 00 F0 0F C1 10") && same(g_sorted + 0x37, "03 05 ?? ?? ?? ?? B9 01 00 00 00 F0 0F C1 08")) { g_taken = at<U**>(g_sorted, -0x11); g_gone = at<U**>(g_sorted, 0x39); if (!inside(g_taken) || !inside(g_gone)) g_taken = 0; } // blocks taken and given back since the start, by kind
    if (U8* n = only(m, "33 DB C7 44 24 0C ?? ?? ?? ?? 8B 74 24 0C 89 5C 24 1C C7 44 24 10 80 00 00 00")) g_names = at<const char*>(n, 6); if (!inside(g_names, 128 * 32)) g_names = 0; // the names of the kinds, from its own report
    if (U8* i = only(m, "51 B8 01 00 00 00 56 57 84 05 ?? ?? ?? ?? 75 2C 09 05")) if (i[0x3C] == 0xBF && i[0x53] == 0xB9 && at<void*>(i, 0x3D) == at<void*>(i, 0x54)) { g_io = at<Io*>(i, 0x3D); g_ioMade = at<LONG*>(i, 10); if (!inside(g_io, sizeof *g_io) || !inside(g_ioMade)) g_io = 0; } // buffers of 64 KB for files, in pools of their own
    return true;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static U8* heap() { // null until the client has made it
    U8* o = found() ? *(U8* volatile*)g_heap : 0; if (!o || at<void**>(o, 0)[4] != g_free) return 0; U8* h = at<U8*>(o, 0x10); return h && at<U>(h, 0x1B4) & 2 && at<volatile U>(h, 0x1AC) ? h : 0; } // with a lock, and not empty
static bool lock(U8* h) { auto l = &at<volatile LONG>(h, 0x1B8); for (int i = 0; InterlockedCompareExchange(l, 1, 0); i++) { if (i > 20000) return false; Sleep(0); } return true; } // as the client does it, but not for ever
static void unlock(U8* h) { InterlockedExchange(&at<volatile LONG>(h, 0x1B8), 0); }
static volatile bool g_whole; static volatile U g_keep; // `steps` is on: the unused end goes from the beginning of a piece on, and so many bytes of it stay
static U8* whole(void* at_, U& n) { // from where on the client can give these bytes back: from the beginning of an allocation. 0: none begins in them
    U8* p = (U8*)at_; U keep = g_keep; if (n <= keep) return 0; p += keep; n -= keep; MEMORY_BASIC_INFORMATION m; for (int i = 0; i < 8 && VirtualQuery(p, &m, sizeof m); i++) { if (m.AllocationBase == p) return p; U k = (U)((U8*)m.BaseAddress + m.RegionSize - p); if (k >= n) return 0; p += k; n -= k; } return 0;
}
struct Look { U areas, back, sizes; };
static Look look(U8* h) { // under the lock: what the client's function would return
    Look r = {}; Area* first = &at<Area>(h, 0x1BC); U8* top = at<U8*>(h, 0x18); U room = at<U>(h, 0xC), step = *g_step, end = room > 0x28 && step ? ((room - 0x28 + step - 1) / step - 1) * step : 0; Area* last = 0;
    if (top) for (Area* a = first; a; a = a->next) if (top >= a->at && top < a->at + a->size) { last = a; break; }
    bool link = false; for (Area* a = first; a; a = a->next) { r.areas++; r.sizes += a->size; link |= last && (U8*)a >= last->at && (U8*)a < last->at + last->size; if (a == first || (a->flags & 9) != 1) continue; U8* c = a->at + (-(U)a->at & 7); U head = at<U>(c, 4); if (!(head & 2) && c + (head & ~3u) >= a->at + a->size - 0x28) r.back += a->size; }
    if (last && end && !link && (last->flags & 9) == 1 && last->size >= end) { MEMORY_BASIC_INFORMATION m; U8* p = last->at + last->size - end; if (g_whole) p = whole(p, end); if (p && VirtualQuery(p, &m, sizeof m) && m.BaseAddress == p && m.AllocationBase == p && m.State == MEM_COMMIT && m.RegionSize <= end) r.back += end; } return r;
}
struct Small { U all, used, places, empty; }; // bytes held, bytes and places in use, pools in which nothing is
static bool enter(CRITICAL_SECTION* l) { for (int i = 0; !TryEnterCriticalSection(l); i++) { if (i > 1000) return false; Sleep(0); } return true; }
static bool pools(Small* r) { // small blocks. Their number only grows, but the table moves with it
    CRITICAL_SECTION* l = *g_poolLock; *r = {}; if (!l) return true; if (!enter(l)) return false;
    Pool** t = *g_pools; for (U i = 0, n = t ? *g_poolCount : 0; i < n; i++) { U in = t[i]->places - t[i]->free; r->all += t[i]->places * (t[i]->size + 12); r->used += in * t[i]->size; r->places += in; r->empty += !in; } LeaveCriticalSection(l); return true; // 12: what each place costs besides
}
static bool buffers(Small* r) { // for files. The client counts them as handed out, but they are in neither the heap nor the pools
    *r = {}; if (!g_io || !(*(volatile LONG*)g_ioMade & 1)) return true; CRITICAL_SECTION* l = g_io->lock; if ((U)l < 2) return true; if (!enter(l)) return false;
    int most = 4096; for (IoPool* p = g_io->first; p && most--; p = p->next) { U in = p->places - p->free; r->all += p->places * (p->size + 4) + 0x14; r->used += in * p->size; r->places += in; r->empty += !in; } LeaveCriticalSection(l); return true;
}
static bool given(U* b) { void* f = *g_hook; U* k = *g_kinds; if (f == g_down) { *b = *(volatile U*)g_bytes; return true; } if (f != g_sorted || !k) return false; *b = 0; for (int i = 0; i < 128; i++) *b += ((volatile U*)k)[i]; return true; } // what the client has handed out, pools included. Else somebody else counts
static int blocks() { if (!g_taken || *g_hook != g_sorted || !*g_taken || !*g_gone) return -1; U n = 0; for (int i = 0; i < 128; i++) n += ((volatile U*)*g_taken)[i] - ((volatile U*)*g_gone)[i]; return (int)n < 0 ? -1 : (int)n; } // living now, pools included. -1: not known
// Free inside the heap, in bytes. HEAD_OF: the client puts 0x14 in front of a block over 256 bytes, then comes its allocator's 4 and the rounding to 8 (0x8AD7F0)
enum { HEAD_OF = 32 }; static U inside_(U holds, U given, int blocks, const Small& s, const Small& io) { long long f = (long long)holds - (given - s.used - io.used); if (blocks >= 0) f -= HEAD_OF * std::max(0ll, (long long)blocks - s.places - io.places); return (U)std::max(0ll, f); }
static int spare() { U8* h = heap(); Small s, io; U b; if (!h || !given(&b) || !pools(&s) || !buffers(&io)) return -1; return (int)(inside_(at<volatile U>(h, 0x1AC), b, blocks(), s, io) >> 20); } // MB free inside the allocator, -1: not known. For store
// Free pieces inside the heap, and what of them could be given back by cutting the piece out of its entry: areas (each one VirtualAlloc) of which nothing is in use. The client's own function returns only entries that are empty as a whole.
struct Holes { U big, huge, back, runs; double held, ms; bool all; }; // bytes in pieces from 64 KB and from 1 MB; how long the client's lock was held and how long it took altogether; all: false if it was stopped, then it is only a part
static bool holes(U8* h, Holes* r, double most = 1) { // most: ms under the lock
    *r = {}; std::vector<std::pair<U8*, U>> v; std::vector<U8*> s; v.reserve(8192); s.reserve(8192); LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); auto ms = [&](LARGE_INTEGER t) { return (t.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; }; if (!lock(h)) return false; QueryPerformanceCounter(&a); bool all = true; int n = 0;
    auto more = [&] { if (v.size() == v.capacity()) return false; if (++n % 32) return true; QueryPerformanceCounter(&b); return ms(b) < most; }; auto take = [&](U8* p, U size) { if (p && size >= 65536) v.push_back({p, size}); };
    for (int bin = 16; bin < 32 && all; bin++) { U8* todo[70]; int k = 0; if (U8* root = at<U8*>(h, 0x12C + bin * 4)) todo[k++] = root; // a tree for each size from 64 KB: two children, and a ring of others of the same size
        while (k && all) { U8* t = todo[--k]; U size = at<U>(t, 4) & ~3u; U8* p = t; do { if (!(all = more())) break; take(p, size); p = at<U8*>(p, 8); } while (p != t); for (int c = 0; c < 2; c++) if (U8* x = at<U8*>(t, 0x10 + 4 * c)) { if (k < 70) todo[k++] = x; else all = false; } } }
    for (Area* a = &at<Area>(h, 0x1BC); a && s.size() < s.capacity(); a = a->next) s.push_back(a->at); if (all) { take(at<U8*>(h, 0x14), at<U>(h, 8)); take(at<U8*>(h, 0x18), at<U>(h, 0xC)); } QueryPerformanceCounter(&b); unlock(h); r->held = ms(b); std::sort(s.begin(), s.end()); // the piece it cuts from first, and the last one
    for (auto& x : v) { r->big += x.second; if (x.second >= 1 << 20) r->huge += x.second; U8 *p = x.first, *e = p + x.second, *last = 0; MEMORY_BASIC_INFORMATION m; QueryPerformanceCounter(&b); if (ms(b) > 25) { all = false; break; } // from here on without the lock: only Windows is asked, so if the client uses a piece meanwhile this is a little wrong and no more
        while (p < e && VirtualQuery(p, &m, sizeof m)) { U8 *from = (U8*)m.AllocationBase, *to = (U8*)m.BaseAddress + m.RegionSize; if (to <= p) break; if (m.State == MEM_COMMIT && (from >= x.first + 0x40 || (from + 8 >= x.first && std::binary_search(s.begin(), s.end(), from))) && to <= e) { r->back += to - from; r->runs += from != last; last = to; } p = to; } } // 0x40: the mark that ends an entry and the note about the next need room before it, unless the entry begins here
    r->all = all; QueryPerformanceCounter(&b); r->ms = ms(b); return true;
}
static const char HEAD[] = ",heap_mb,heap_used_mb,heap_areas,heap_back_mb,pools_mb";
static void line(char* o, int size) { // the end of a line of perf.csv
    U8* h = heap(); Small s; if (!h || !pools(&s)) { snprintf(o, size, ",,,,,"); return; } char n[16] = ""; U b; if (given(&b)) snprintf(n, sizeof n, "%d", std::max(0, (int)(b - s.used)) >> 20);
    U holds = at<volatile U>(h, 0x1AC); if (!lock(h)) { snprintf(o, size, ",%u,%s,,,%u", holds >> 20, n, s.all >> 20); return; } Look l = look(h); unlock(h); snprintf(o, size, ",%u,%s,%u,%u,%u", holds >> 20, n, l.areas, l.back >> 20, s.all >> 20);
}
// ---------- the switch ----------
static struct { U times, before, after; double ms, given; bool missed; } g_did; static bool g_moved;
__attribute__((naked)) static int __cdecl call(U8*) { __asm__("pushl %ebx; pushl %esi; pushl %edi; xorl %ecx,%ecx; pushl 16(%esp); call *_swlpad_trimCall; addl $4,%esp; popl %edi; popl %esi; popl %ebx; ret"); } // ecx: how much of the end to leave, 0 as the client has it
static bool can(char* why, int size) { bool ok = found(); snprintf(why, size, ok ? "from the next change of zone on" : "this client is not as expected"); return ok; }
static bool set(bool on) { g_moved = false; if (on) g_did = {}; return true; }
static void zone() { g_moved = true; } // the addon saw another zone
static int tell(char* o, int size) {
    if (!g_did.times) return snprintf(o, size, g_did.missed ? "the client's memory was busy, nothing done" : "no change of zone yet");
    return snprintf(o, size, "at the last change of zone %.1f MB before, %.1f after, %.1f ms; %u times, %.1f MB together", g_did.before / 1048576., g_did.after / 1048576., g_did.ms, g_did.times, g_did.given);
}
static void trim() {
    U8* h = heap(); if (!h) return; LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); if (!lock(h)) { g_did.missed = true; return; } QueryPerformanceCounter(&a); U was = at<U>(h, 0x1AC); call(h); U is = at<U>(h, 0x1AC); unlock(h); QueryPerformanceCounter(&b);
    g_did.times++; g_did.before = was; g_did.after = is; g_did.ms = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; g_did.given += (was - is) / 1048576.; if (g_say) { char s[300] = "trim: "; tell(s + 6, sizeof s - 6); g_say(s); }
}
static void tick() { if (g_moved) { g_moved = false; trim(); } }
} }
