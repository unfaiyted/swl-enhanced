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
static U8 **g_heap, *g_free, *g_down, *g_sorted; static U *g_bytes, *g_step, **g_kinds; static void** g_hook; static Pool*** g_pools; static U* g_poolCount; static CRITICAL_SECTION** g_poolLock;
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
    for (void* p : {(void*)g_heap, (void*)g_hook, (void*)g_bytes, (void*)g_step, (void*)g_kinds, (void*)g_poolCount, (void*)g_pools, (void*)g_poolLock}) if (!inside(p)) return false; swlpad_trimCall = trim; return true;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static U8* heap() { // null until the client has made it
    U8* o = found() ? *(U8* volatile*)g_heap : 0; if (!o || at<void**>(o, 0)[4] != g_free) return 0; U8* h = at<U8*>(o, 0x10); return h && at<U>(h, 0x1B4) & 2 && at<volatile U>(h, 0x1AC) ? h : 0; } // with a lock, and not empty
static bool lock(U8* h) { auto l = &at<volatile LONG>(h, 0x1B8); for (int i = 0; InterlockedCompareExchange(l, 1, 0); i++) { if (i > 20000) return false; Sleep(0); } return true; } // as the client does it, but not for ever
static void unlock(U8* h) { InterlockedExchange(&at<volatile LONG>(h, 0x1B8), 0); }
struct Look { U areas, back; };
static Look look(U8* h) { // under the lock: what the client's function would return
    Look r = {}; Area* first = &at<Area>(h, 0x1BC); U8* top = at<U8*>(h, 0x18); U room = at<U>(h, 0xC), step = *g_step, end = room > 0x28 && step ? ((room - 0x28 + step - 1) / step - 1) * step : 0; Area* last = 0;
    if (top) for (Area* a = first; a; a = a->next) if (top >= a->at && top < a->at + a->size) { last = a; break; }
    bool link = false; for (Area* a = first; a; a = a->next) { r.areas++; link |= last && (U8*)a >= last->at && (U8*)a < last->at + last->size; if (a == first || (a->flags & 9) != 1) continue; U8* c = a->at + (-(U)a->at & 7); U head = at<U>(c, 4); if (!(head & 2) && c + (head & ~3u) >= a->at + a->size - 0x28) r.back += a->size; }
    if (last && end && !link && (last->flags & 9) == 1 && last->size >= end) { MEMORY_BASIC_INFORMATION m; U8* p = last->at + last->size - end; if (VirtualQuery(p, &m, sizeof m) && m.BaseAddress == p && m.AllocationBase == p && m.State == MEM_COMMIT && m.RegionSize <= end) r.back += end; } return r;
}
static bool pools(U* all, U* used) { // small blocks. Their number only grows, but the table moves with it
    CRITICAL_SECTION* l = *g_poolLock; *all = *used = 0; if (!l) return true; for (int i = 0; !TryEnterCriticalSection(l); i++) { if (i > 1000) return false; Sleep(0); }
    Pool** t = *g_pools; for (U i = 0, n = t ? *g_poolCount : 0; i < n; i++) { *all += t[i]->places * (t[i]->size + 12); *used += (t[i]->places - t[i]->free) * t[i]->size; } LeaveCriticalSection(l); return true; // 12: what each place costs besides
}
static bool given(U* b) { void* f = *g_hook; U* k = *g_kinds; if (f == g_down) { *b = *(volatile U*)g_bytes; return true; } if (f != g_sorted || !k) return false; *b = 0; for (int i = 0; i < 128; i++) *b += ((volatile U*)k)[i]; return true; } // what the client has handed out, pools included. Else somebody else counts
static int spare() { U8* h = heap(); U all, used, b; if (!h || !given(&b) || !pools(&all, &used)) return -1; return std::max(0, (int)(at<volatile U>(h, 0x1AC) - (b - used))) >> 20; } // MB free inside the allocator, -1: not known. For store
static const char HEAD[] = ",heap_mb,heap_used_mb,heap_areas,heap_back_mb,pools_mb";
static void line(char* o, int size) { // the end of a line of perf.csv
    U8* h = heap(); U all, used; if (!h || !pools(&all, &used)) { snprintf(o, size, ",,,,,"); return; } char n[16] = ""; U b; if (given(&b)) snprintf(n, sizeof n, "%d", std::max(0, (int)(b - used)) >> 20);
    U holds = at<volatile U>(h, 0x1AC); if (!lock(h)) { snprintf(o, size, ",%u,%s,,,%u", holds >> 20, n, all >> 20); return; } Look l = look(h); unlock(h); snprintf(o, size, ",%u,%s,%u,%u,%u", holds >> 20, n, l.areas, l.back >> 20, all >> 20);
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
