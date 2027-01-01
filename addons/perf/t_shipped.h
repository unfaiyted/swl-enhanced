// shipped: the client comes with a file of ready-made shaders, but refuses three groups in it, because one source file was changed after they were made. So it makes the same ones again while you play, on the thread that draws, 11 to 142 ms each.
// Here such a shader is taken from the file instead. On this computer 994 of 994 that the client had made anew were the same to the byte (docs/client/shaders.md).
//  - Where: the one call of the compiler in the client's function that makes a missing shader (0xDC19F8). It holds the lock of this shader's entry there. If we have it, the client's own function copies the code into the entry, as it does for the others when it loads the file, and we go on behind the next step (0xDC1A1E).
//  - That step would note the shader for saving. So what we hand in is never written into the player's own file (shader.cache.dx11.local3): 0xDC07B0 saves only what was noted there. It counts only what was compiled, too.
//  - When: only if the three groups carry exactly the check values we know, their sources as they are installed have exactly the other values we know, the options have the same places, and the graphics card is one for shader model 5.0. After an update that changes any of it nothing is taken any more.
//  - What: the key must be the same in all 32 bytes, read again from the file with the code; length, kind and the check value inside the code must be right.
//  - Everything else that is missing and in the file was given back by shaderroom, by this copy of our DLL or an earlier one: the client itself took it from there when it started. So it comes from the file again, whoever gave it back. Only from groups whose source, as installed, has the check value in the file; that is the client's own condition.
//  - What was given back must never be without a way to the file. So a copy of our DLL that ends after that stays in memory, with nothing but this one call, its list and the thread that reads (the keeper). The next copy makes its own list first, then leads the call to itself in one step, and only then sends the keeper away. If there is no next one, or it does not want to, the keeper stays until the game ends.
//  - A pixel shader for models that is not in the file, while one is there that differs only in the place of the second gloss texture: made from that one by changing the place (second.h), a few numbers and no compiling. Only from a group the client takes from the file itself.
//  - The disk: a thread of ours reads. The client's waits for it 10 ms at most, less than any of them takes to make; then it makes the shader itself, as always. The same for everything else that is not as expected.
//  - While there is no world to look at (a zone loads, the login) it waits longer for the client's own file: making one takes 11 to 142 ms and more, and there one late read sent all loaders to the compiler at once. Up to a second from when it asked, the drawing thread up to a tenth; while somebody plays nothing has changed.
// Counting for perf.csv (always, reads only): how many shaders the client holds in memory, how much their code takes, how many were ever used. On our own thread and without a lock: the client only ever adds to these lists, except when it starts them all over; a read that fails ends the count.
#pragma once
#include "variants.h"
#include "../../src/due.h"
extern "C" { void *swlpad_shippedWas, *swlpad_shippedOn, *swlpad_shippedPut; volatile LONG swlpad_making; } // making: threads that want a shader and are with us, in the wait for the file or in the compiler. A count of their own, as they are there for long
namespace tweak { namespace shipping {
typedef patch::U8 U8; typedef unsigned U; enum { SHIPPED = 1, ROOM = 2, OWED = 4, READY = 8, WAIT = 10, WAIT_GIVEN = 40, WAIT_LOADS = 1000, WAIT_DRAWS = 100, VAIN = 5 }; // who needs the way to the file. OWED: something was given back, so it must stay
template <class T> static T& at(void* p, int off) { return *(T*)((U8*)p + off); }
static patch::Call g_call; static U8 *g_shaders, *g_find, *g_give; static U8** g_level; // what looks after the shaders; the client's search in a group; its "free"; what knows the graphics card
// What a keeper leaves for the next copy: a named section with this in it, there as long as the keeper is
struct Keeper { U magic; U8* at; void *to, *was; HMODULE mod; bool(__cdecl* retire)(); }; enum : U { KEEPER = 0x31504B53 }; static Keeper g_keeper; static HANDLE g_note; // the one before us; our own section
static const char* noteName() { static char n[40]; snprintf(n, sizeof n, "swlpad_shaders_%lu", GetCurrentProcessId()); return n; }
static bool before(Keeper& k) { HANDLE h = OpenFileMappingA(FILE_MAP_READ, FALSE, noteName()); if (!h) return false; void* p = MapViewOfFile(h, FILE_MAP_READ, 0, 0, sizeof k); if (p) { memcpy(&k, p, sizeof k); UnmapViewOfFile(p); } CloseHandle(h); return p && k.magic == KEEPER; }
static char g_file[MAX_PATH + 32], g_sources[MAX_PATH + 32];
static bool find() {
    using namespace patch; HMODULE m = client(); U8* make = only(m, "55 8B EC 83 E4 F8 51 53 8B 5D 0C 56 8B 33 57 85 F6 75 19 6A 01 68 E8 04 00 00"); if (!make) return false; U8 *c = make + 0x58, *f = target(c); g_keeper = {}; if (Keeper k; !f && before(k) && k.at == c && *c == 0xE8 && c + 5 + *(int*)(c + 1) == k.to && inside(k.was)) { f = (U8*)k.was; g_keeper = k; } // led to an earlier copy of us
    if (!same(make + 0x2C, "83 7E 24 00 0F 85 9D 00 00 00 83 7E 28 00 75 4C 8D 7E 30 57 FF 15") || !same(make + 0x46, "85 C0 74 21 8B 5E 20 8B 4D 08 8B 43 04 56 51 89 46 54") || !f || !same(c + 5, "84 C0 75 15 57 88 46 58 FF 15 ?? ?? ?? ?? 32 C0 5F 5E 5B 8B E5 5D C2 08 00 56 8B C3 E8 ?? ?? ?? ?? 57 FF 15 ?? ?? ?? ?? 8B 5D 0C 80 7B 06 00")) return false;
    if (!same(f, "55 8B EC B8 DC 2C 00 00 E8 ?? ?? ?? ?? 53 56 57 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 8B 7D 0C 8B 5F 20") || !same(f + 0x2EC, "8B 46 28 8B 7E 2C 8B 75 0C 50 E8")) return false; // the compiler, and where it copies code into an entry
    U8* put = target(f + 0x2F6); if (!put || !same(put, "55 8B EC 8B 46 28 53 50 E8 ?? ?? ?? ?? 33 DB 83 C4 04 89 5E 28 89 5E 2C 39 5E 24 74 4D") || !same(put + 0x6A, "53 6A 08 57 E8") || !same(put + 0x9D, "89 7E 2C 5D C2 04 00")) return false; U8* give = target(put + 8);
    U8 *all = only(m, "8D 45 F4 50 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 85 DB 74 02 89 33"), *look = only(m, "55 8B EC 83 EC 0C 53 8B 5D 0C 56 57 8B 7D 08 8B 77 78 89 75 0C 85 F6 74 23"), *level = only(m, "A1 ?? ?? ?? ?? 81 B8 04 01 00 00 00 B0 00 00 0F 9D 05"); if (!all || target(all + 9) != make || !look || !level || !give) return false;
    g_shaders = *(U8**)(all + 5); g_level = *(U8***)(level + 1); if (!inside(g_shaders, 0x180) || !inside(g_level)) return false; g_find = look; g_give = give; swlpad_shippedPut = put; swlpad_shippedWas = f; swlpad_shippedOn = c + 0x26; return true;
}
// ---------- the file ----------
struct File { HANDLE h = INVALID_HANDLE_VALUE; U n = 0; FILETIME t = {}; ~File() { close(); }
    bool open(const char* name) { h = CreateFileA(name, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); DWORD hi = 0; if (h == INVALID_HANDLE_VALUE) return false; n = GetFileSize(h, &hi); if (hi || n >= 0xFFFFFFF0) { close(); return false; } GetFileTime(h, 0, 0, &t); return true; }
    void close() { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); h = INVALID_HANDLE_VALUE; } U size() { return n; } bool read(U from, void* p, U k) { OVERLAPPED o = {}; o.Offset = from; DWORD got = 0; return ReadFile(h, p, k, &got, &o) && got == k; } };
static bool hashOf(const char* name, U& v) { auto read = [](const std::string& name, std::string& t) { if (!::shipped::below(name)) return false; File f; if (!f.open((g_sources + name).c_str()) || f.n > 1 << 20) return false; t.resize(f.n); return f.read(0, &t[0], f.n); }; return ::shipped::source(name, read, v); }
static bool sources() { for (auto& k : ::shipped::KNOWN) { U v = 0; if (!hashOf(k.source, v) || v != k.now) return false; } return true; } // are the installed ones those we know?
// ---------- looking at the client's lists from our own threads ----------
extern "C" { __attribute__((naked)) bool __cdecl swlpad_peek(void*, const void*, unsigned) { __asm__("pushl %esi; pushl %edi; movl 12(%esp),%edi; movl 16(%esp),%esi; movl 20(%esp),%ecx; .globl _swlpad_peekAt; _swlpad_peekAt: rep movsb; movb $1,%al; jmp 1f; .globl _swlpad_peekNo; _swlpad_peekNo: xorl %eax,%eax; 1: popl %edi; popl %esi; ret"); } extern char swlpad_peekAt, swlpad_peekNo; }
static LONG CALLBACK caught(EXCEPTION_POINTERS* p) { if (p->ExceptionRecord->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || p->ContextRecord->Eip != (DWORD)&swlpad_peekAt) return EXCEPTION_CONTINUE_SEARCH; p->ContextRecord->Eip = (DWORD)&swlpad_peekNo; return EXCEPTION_CONTINUE_EXECUTION; } // only this one instruction of ours
struct Peek { void* h = AddVectoredExceptionHandler(1, caught); ~Peek() { if (h) RemoveVectoredExceptionHandler(h); } template <class T> bool operator()(T& to, const void* from) { return h && swlpad_peek(&to, from, sizeof to); } };
struct Entry { U8 key[32]; U8* map; void* object; U8* code; U len; U8 lock[24]; U uses, frame, x[2]; U8 queued, y[3]; }; static_assert(offsetof(Entry, uses) == 0x48 && offsetof(Entry, queued) == 0x58, "as the client has it");
struct Map { U8* object; int kind; U8 a[0x78]; U8* list; }; static_assert(offsetof(Map, list) == 0x80, "as the client has it");
static bool text(Peek& peek, U8* s, char* to, int size) { U cap; char* from = (char*)s; if (!peek(cap, s + 0x14) || (cap >= 16 && !peek(from, s))) return false; for (int i = 0; i < size; i++) if (!peek(to[i], from + i)) return false; else if (!to[i]) return true; return false; } // a std::string of the client
static bool fit(::shipped::Index& x) { // marks the shaders of the groups the client takes from the file: their source has the check value that is in the file
    struct Span { U from, to; }; std::vector<Span> v; std::vector<std::pair<std::string, U>> seen; Peek peek; struct { void* a; U8** list; U n; } all; if (!peek(all, g_shaders) || all.n > 400) return false; static const int PLACE[7] = {0, 1, 0, 2, 5, 4, 3}; // where a kind has its group and its source in the object
    for (U o = 0; o < all.n; o++) { U8* object; char name[64], from[64]; if (!peek(object, all.list + o) || !text(peek, object + 0x18, name, sizeof name)) return false;
        U8 dx9; if (!peek(dx9, object + 0x1A0)) return false; for (auto& s : x.stages) { U8* map; if (s.name != name || !peek(map, object + PLACE[s.kind] * 4) || !map || !text(peek, object + 0x34 + 0x1C * PLACE[s.kind], from, sizeof from)) continue; U h = 0; bool had = false; for (auto& q : seen) if (q.first == from) { h = q.second; had = true; } if (!had) { if (!hashOf(from, h)) h = 0; seen.push_back({from, h}); } s.source = from; s.now = h; s.dx9 = dx9 != 0; if (h && h == s.file && s.first < s.end) v.push_back({s.first, s.end}); } }
    std::sort(v.begin(), v.end(), [](const Span& a, const Span& b) { return a.from < b.from; }); for (auto& i : x.items) { auto n = std::upper_bound(v.begin(), v.end(), i.at, [](U at, const Span& s) { return at < s.from; }); i.fits = n != v.begin() && i.at < (n - 1)->to; } return true;
}
// ---------- our thread that reads ----------
enum { IDLE, ASKED, GOOD, BAD, LATE };
// Another place to look: the shaders made beforehand (t_ready.h). more: is it there? Under the lock below. A length of 0: packed, in the file of variants.h. missed: the client makes it itself now
static File* (*g_more)(const char* name, int kind, const void* key, ::shipped::Item& item); static void (*g_missed)(const char* name, int kind, U8* entry), (*g_spoiled)(const char* name, int kind, U8* entry); // spoiled: what `more` found is no whole shader
static struct { CRITICAL_SECTION lock; File* from; ::shipped::Item item; int kind, was, to; U8 key[::shipped::KEY], b[::shipped::KEY + 4 + ::shipped::MOST]; volatile LONG state; bool stand; ::shipped::U64 like; } g_slot; static ::shipped::Second g_second; /* was, to: if they differ, the place of the second gloss texture is to be changed */ static bool g_made;
// Nothing found: another one that can stand in until the right one is there (t_nofreeze.h). aside: is there one, on the thread that wants it, under the lock; bring: the reader fetches it; stood: it is in its place now
static bool (*g_aside)(const char* name, int kind, U8* entry, ::shipped::Item& item, File*& from, ::shipped::U64& like), (*g_bring)(File& f); static void (*g_stoodIn)(const char* name, int kind, U8* entry);
static ::shipped::Index g_index; static FILETIME g_time; static U g_size; static volatile LONG g_ready, g_full, g_end, g_halt, g_uses, g_ours; static HANDLE g_thread, g_lister, g_ask, g_done; static volatile LONG g_delay; // ready: 0 not yet, 1 the refused groups are listed, -1 not as expected. full: the same for all others. ours: the call leads to us. halt: for the lister, end: for the reader. delay: for the test
static CRITICAL_SECTION g_turn; static struct { volatile LONG taken, late, wrong, missing, again, ahead, moved; double ms, most; } g_sum;
static DWORD WINAPI reader(void*) {
    File f; f.open(g_file); SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_ABOVE_NORMAL); // somebody waits for us
    while (!g_end) {
        if (WaitForSingleObject(g_ask, 200) != WAIT_OBJECT_0) continue; auto& s = g_slot; if (g_delay) Sleep(g_delay); U n = ::shipped::KEY + 4 + s.item.len; bool ok;
        if (s.stand) ok = g_bring(s.from ? *s.from : f);
        else if (s.from && !s.item.len) { std::string c; ok = ::every::fetch(*s.from, s.item.at, s.key, s.kind, c); if (ok) { memcpy(s.b + ::shipped::KEY + 4, c.data(), c.size()); s.item.len = (U)c.size(); } }
        else ok = (s.from ? *s.from : f).read(s.item.at, s.b, n) && !memcmp(s.b, s.key, ::shipped::KEY) && ::shipped::get(s.b + ::shipped::KEY) == s.item.len && ::shipped::whole(s.b + ::shipped::KEY + 4, s.item.len, s.kind) && (s.was == s.to || ::shipped::move(s.b + ::shipped::KEY + 4, s.item.len, s.was, s.to));
        if (InterlockedCompareExchange(&s.state, ok ? GOOD : BAD, ASKED) == ASKED) SetEvent(g_done); else InterlockedExchange(&s.state, IDLE); }
    return 0;
}
// ---------- the list, on a thread of its own, so that the other can read meanwhile ----------
static void inherit() { // our list is complete: from here on the call leads to us, and the copy before us may go
    EnterCriticalSection(&g_turn); bool mine = !g_halt && g_call.at + 5 + *(int*)(g_call.at + 1) == (U8*)g_keeper.to && patch::lead(g_call); if (mine) { InterlockedOr(&g_uses, OWED); g_ours = 1; } LeaveCriticalSection(&g_turn); if (!mine) return;
    char name[MAX_PATH] = ""; GetModuleFileNameA(g_keeper.mod, name, sizeof name); bool gone = g_keeper.retire(); if (gone) { FreeLibrary(g_keeper.mod); DeleteFileA(name); } g_keeper = {}; if (g_say) g_say(gone ? "shaders given back earlier: this copy brings them now, the one before is gone" : "shaders given back earlier: this copy brings them now, the one before stays in memory");
}
static DWORD WINAPI lister(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); File f; bool open = f.open(g_file);
    if (open && g_index.whole && g_size == f.n && !CompareFileTime(&g_time, &f.t)) g_ready = g_full = 1; // from the last time it was on
    else for (bool all : {false, true}) { ::shipped::Index x; bool ok = open && ::shipped::index(f, x, all, &g_halt) && ::shipped::known(x); while (ok && all && !g_halt && !at<volatile U8>(g_shaders, 0x3C)) Sleep(50); /* the client is still at its own loading */ if (g_halt) return 0; if (ok && all) ok = fit(x);
        if (ok) { EnterCriticalSection(&g_slot.lock); g_index.stages.swap(x.stages); g_index.items.swap(x.items); g_index.shared.swap(x.shared); if (all) { auto st = g_index.stage(::shipped::NAME, ::shipped::PS); if (st) g_second.look(st->options); else g_second = {}; } g_index.whole = all; g_size = f.n; g_time = f.t; LeaveCriticalSection(&g_slot.lock); } if (all) g_full = ok ? 1 : -1; else { g_ready = ok ? 1 : -1; if (!ok) { g_full = -1; return 0; } } }
    if (g_keeper.retire) { if (g_full == 1) inherit(); else g_ready = -1; } return 0; // without a list the one before us goes on
}
// ---------- where the client would compile ----------
// How long somebody stood here. Only the threads that make the picture count (tweak::g_render, g_main); the client has others that compile ahead, and nobody waits for them
enum { FIGHT, PLAY, FREE }; static volatile LONG g_calm = PLAY; // what the player does: fights; walks about; FREE: no world to look at, so before the login, at the choice of characters, while a zone loads. Set from outside
struct Stood { volatile LONG n, us, most; void add(LONG t) { InterlockedIncrement(&n); InterlockedExchangeAdd(&us, t); for (LONG m = most; t > m;) { LONG was = InterlockedCompareExchange(&most, t, m); if (was == m) break; m = was; } } double ms() const { return us / 1e3; } };
static Stood g_stood[2], g_fetched[2]; static volatile LONG g_elsewhere; // [1]: while there is a world. stood: the client compiled. fetched: it waited for our reader, in vain or not. elsewhere: compiled on other threads
static bool draws() { DWORD t = GetCurrentThreadId(); return t == g_render || t == g_main; }
static void (*g_timed)(U8* entry, LONG us, bool draws); // after each one the client has made (t_ready.h). Set once and left: it stays in this DLL
static LONG since(LONGLONG from) { LARGE_INTEGER q, b; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&b); return (LONG)((b.QuadPart - from) * 1000000 / q.QuadPart); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_shippedFrom(LONGLONG* t) { LARGE_INTEGER a; QueryPerformanceCounter(&a); *t = a.QuadPart; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_shippedTo(LONGLONG* t) { LONG us = since(*t); bool d = draws(); if (d) g_stood[g_calm != FREE].add(us); else InterlockedIncrement(&g_elsewhere); if (g_timed) g_timed(((U8**)t)[4], us, d); } // behind the time on the stack: the way back, and the two arguments, the second is the entry
static bool put(U8* entry, U8* code, U n) { __asm__ volatile("pushl %%ebx; pushl %0; call *_swlpad_shippedPut; popl %%ebx" : "+a"(code), "+D"(n), "+S"(entry) :: "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return at<void*>(entry, 0x28) != 0; } // the client's own: takes memory from its heap and copies
static bool ours(const char* name, int kind) { for (auto& k : ::shipped::KNOWN) if (k.kind == kind) return !strcmp(name, ::shipped::NAME); return false; }
static ::shipped::Item* beside(const char* name, int kind, const void* key, U8* its, int& was, int& to) { // the one it can be made from
    if (kind != ::shipped::PS || !(g_uses & SHIPPED) || g_full != 1 || !g_second.ok || strcmp(name, ::shipped::NAME)) return 0; to = g_second.place.get((const U8*)key); for (was = 0; was < 9; was++) if (g_second.key((const U8*)key, was, its)) if (auto i = g_index.find(::shipped::id(name, kind, its)); i && i->fits) return i; was = to = 0; return 0;
}
static const char* named(U8* object) { return at<U>(object, 0x2C) < 16 ? (char*)object + 0x18 : at<char*>(object, 0x18); }
// The threads that make the picture do not queue behind a loader that waits for the disk: they ask for the lock for a while only and let the client compile then. And all that they wait here within a second counts together, not each shader by itself. Is the lock free, all this costs as much as before.
static volatile LONG g_front; static HANDLE g_free; static struct { DWORD from; LONG us; } g_spent[2]; // front: such a thread waits for the lock, so a loader lets it go first. free: the lock was let go meanwhile. spent: in this second, by g_render and by g_main, each its own
static LONG spent(LONG add = 0) { auto& s = g_spent[GetCurrentThreadId() == g_main]; const DWORD t = GetTickCount(); if (!s.from || due::age(t, s.from) >= 1000) s = {due::stamp(t), 0}; return (s.us += add) / 1000; }
static bool enter(CRITICAL_SECTION* l, LONG ms) { // ms: how long at most, -1 a loader, which waits for as long as it takes
    if (ms < 0) { for (int i = 0;; i++) { EnterCriticalSection(l); if (!g_front || i >= 50) return true; LeaveCriticalSection(l); SetEvent(g_free); Sleep(1); } }
    if (TryEnterCriticalSection(l)) return true; LARGE_INTEGER a; QueryPerformanceCounter(&a); InterlockedIncrement(&g_front); bool is = false; for (LONG n; !(is = TryEnterCriticalSection(l)) && (n = ms - since(a.QuadPart) / 1000) > 0;) WaitForSingleObject(g_free, n < 2 ? n : 2); InterlockedDecrement(&g_front); return is; } // others let the lock go without a word, so it also looks by itself
static void leave(CRITICAL_SECTION* l) { LeaveCriticalSection(l); if (g_front) SetEvent(g_free); }
static int g_vain; // so many times in a row the long wait did not help: then not any more until a read comes in time. Under g_slot.lock
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_shippedTake(U8* e) { // on whatever thread wants the shader. 1: it has its code now
    if ((g_ready != 1 && !g_more) || !e || at<void*>(e, 0x28)) return 0; U8 *map = at<U8*>(e, 0x20), *card = *g_level; if (!map || !at<U8*>(map, 0) || !card || at<int>(card, 0x104) < 0xB000) return 0; int kind = at<int>(map, 4); const char* name = named(at<U8*>(map, 0)); bool mine = g_ready == 1 && ours(name, kind) && g_uses & SHIPPED; if (!mine && g_full != 1 && !g_more) return 0;
    LARGE_INTEGER q, a, b; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&a); auto& s = g_slot; const bool front = draws(); const LONG room = front && g_calm == FREE ? std::max<LONG>(WAIT_DRAWS - spent(), 0) : 0;
    if (!enter(&s.lock, !front ? -1 : g_calm != FREE ? WAIT_GIVEN : std::max<LONG>(room - WAIT_GIVEN, WAIT))) { InterlockedIncrement(&g_sum.late); const LONG us = since(a.QuadPart); g_fetched[g_calm != FREE].add(us); spent(us); return 0; } // the rest of the room is for the reading
    auto i = g_index.find(::shipped::id(name, kind, e)); bool ok = false; File* from = 0; ::shipped::Item other; if (i && !(mine || (i->fits && g_full == 1))) i = 0; if (!i && g_more && (from = g_more(name, kind, e, other))) i = &other; U8 its[::shipped::KEY]; memcpy(its, e, sizeof its); int was = 0, to = 0; if (!i) i = beside(name, kind, e, its, was, to); ::shipped::U64 like = 0; bool stand = !i && g_aside && g_aside(name, kind, e, other, from, like); if (stand) i = &other;
    if (!i) { if (mine) InterlockedIncrement(&g_sum.missing); if (g_missed) g_missed(name, kind, e); if (front) spent(since(a.QuadPart)); leave(&s.lock); return 0; }
    const LONG most = g_calm != FREE || from || stand || g_vain >= VAIN ? 0 : front ? room : WAIT_LOADS; auto left = [&] { LONG n = most - since(a.QuadPart) / 1000; return g_calm == FREE && n > 0 ? n : 0; }; // from when it asked, so that several who wait for one another do not add up. Over at once when somebody plays
    while (s.state != IDLE && left()) Sleep(1); // the reader says nothing when it is done with one that came too late
    if (s.state != IDLE) InterlockedIncrement(&g_sum.late); // still at the one that took too long
    else { s.item = *i; s.from = from; s.kind = kind; s.was = was; s.to = to; s.stand = stand; s.like = like; memcpy(s.key, stand ? e : its, sizeof s.key); s.state = ASKED; SetEvent(g_ask); bool came = WaitForSingleObject(g_done, i->fits ? WAIT_GIVEN : WAIT) == WAIT_OBJECT_0; for (LONG n; !came && (n = left());) came = WaitForSingleObject(g_done, n < 20 ? n : 20) == WAIT_OBJECT_0; if (came) g_vain = 0; else if (most) g_vain++;
        if (!came && InterlockedCompareExchange(&s.state, LATE, ASKED) != ASKED) came = WaitForSingleObject(g_done, INFINITE) == WAIT_OBJECT_0; // it was ready in this very moment
        if (!came) InterlockedIncrement(&g_sum.late); else { if (s.state == GOOD) ok = put(e, s.b + ::shipped::KEY + 4, s.item.len); else { InterlockedIncrement(&g_sum.wrong); if (from && !stand && g_spoiled) { g_spoiled(name, kind, e); if (g_missed) g_missed(name, kind, e); } } s.state = IDLE; } }
    if (stand) { if (ok) g_stoodIn(name, kind, e); else if (g_missed) g_missed(name, kind, e); }
    if (front) { const LONG us = since(a.QuadPart); g_fetched[g_calm != FREE].add(us); spent(us); } if (ok && !stand) { QueryPerformanceCounter(&b); double ms = (b.QuadPart - a.QuadPart) * 1e3 / q.QuadPart; g_sum.ms += ms; if (ms > g_sum.most) g_sum.most = ms; InterlockedIncrement(was != to ? &g_sum.moved : from ? &g_sum.ahead : !mine ? &g_sum.again : &g_sum.taken); } leave(&s.lock); return ok;
}
// The client's function keeps its lock in edi and its entry in esi, and reads ebx anew; the compiler would take two arguments with it. If it has to compile it is called from here, with the registers and the two arguments it was given, so that the time can be taken; until it is back it counts as inside
__attribute__((naked)) static void onMake() { __asm__("lock; incl _swlpad_making; " PATCH_SAVE "pushl 168(%esp); call _swlpad_shippedTake; addl $4,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; subl $8,%esp; " PATCH_SAVE "leal 160(%esp),%eax; pushl %eax; call _swlpad_shippedFrom; addl $4,%esp; " PATCH_LOAD "pushl 16(%esp); pushl 16(%esp); call *_swlpad_shippedWas; pushl %eax; leal 4(%esp),%ecx; pushl %ecx; call _swlpad_shippedTo; addl $4,%esp; popl %eax; addl $8,%esp; lock; decl _swlpad_making; ret $8; 1: leal 12(%esp),%esp; lock; decl _swlpad_making; jmp *_swlpad_shippedOn"); }
static void still() { EnterCriticalSection(&g_slot.lock); while (g_slot.state != IDLE && g_thread) { LeaveCriticalSection(&g_slot.lock); Sleep(1); EnterCriticalSection(&g_slot.lock); } } // back with the lock, and the reader is at nothing. It may be long at one read, and until then nobody who wants a shader has to wait for the lock. Before: g_more = 0, so that it is not sent into our files again
static bool empty() { for (int i = 0; i < 80 && swlpad_making; i++) Sleep(50); return patch::quiet(swlpad_making); } // nobody is in here any more. One shader can take the client 2 s
static void ready_() { if (g_made) return; InitializeCriticalSection(&g_slot.lock); InitializeCriticalSection(&g_turn); g_free = CreateEventA(0, FALSE, FALSE, 0); g_made = true; }
static bool start(int use) {
    ready_(); if (InterlockedOr(&g_uses, use)) return true;
    g_end = g_halt = g_ready = g_full = g_ours = 0; g_slot.state = IDLE; g_ask = CreateEventA(0, FALSE, FALSE, 0); g_done = CreateEventA(0, FALSE, FALSE, 0); g_thread = g_ask && g_done ? CreateThread(0, 0, reader, 0, 0, 0) : 0; bool other = g_keeper.retire != 0;
    if (g_thread && !other && patch::lead(g_call)) g_ours = 1; if (g_thread && (g_ours || other) && (g_lister = CreateThread(0, 0, lister, 0, 0, 0))) return true; // with a keeper the lister leads the call to us, once it is done
    if (g_ours && !patch::undo(g_call)) return false; g_ours = 0; if (!empty()) return false; g_end = 1; if (g_thread) { WaitForSingleObject(g_thread, INFINITE); CloseHandle(g_thread); } for (HANDLE h : {g_ask, g_done}) if (h) CloseHandle(h); g_thread = g_ask = g_done = 0; g_uses = 0; return false;
}
static bool listed() { if (!g_lister) return true; g_halt = 1; if (WaitForSingleObject(g_lister, 7000) != WAIT_OBJECT_0) return false; CloseHandle(g_lister); g_lister = 0; return true; } // it may just be waiting for the one before us to go
static bool finish() { // nobody waits for the reader any more; it ends
    if (!empty()) return false; g_ready = g_full = 0; g_end = 1; if (WaitForSingleObject(g_thread, 4000) != WAIT_OBJECT_0) return false; for (HANDLE h : {g_thread, g_ask, g_done}) CloseHandle(h); g_thread = g_ask = g_done = 0; return true;
}
static bool stop(int use) {
    LONG was = InterlockedAnd(&g_uses, ~use); if (!(was & use) || was & ~use) return true; if (!listed()) return false; if (g_uses) return true; // the lister took over from a keeper in this moment, so we have to stay
    if (g_ours && !patch::undo(g_call)) return false; g_ours = 0; return finish();
}
// ---------- the addon ends, but what was given back must still be found ----------
static bool __cdecl retired() { if (g_note) CloseHandle(g_note); g_note = 0; return finish(); } // called by the next copy, on its thread, when the call leads there
static bool stay() { // true: our DLL may be let go. If it has to stay it holds itself
    if (!g_uses) return true; if (!listed()) return false; Keeper k = {KEEPER, g_call.at, g_call.to, g_call.was, 0, retired}; void* p = 0;
    if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (const char*)&swlpad_shippedTake, &k.mod) && (g_note = CreateFileMappingA(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof k, noteName())) && (p = MapViewOfFile(g_note, FILE_MAP_WRITE, 0, 0, sizeof k))) { memcpy(p, &k, sizeof k); UnmapViewOfFile(p); return true; }
    if (g_note) CloseHandle(g_note); g_note = 0; if (k.mod) FreeLibrary(k.mod); return stop(g_uses); // it cannot be handed over: the client makes them itself
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); if (ok) { g_call = {(U8*)swlpad_shippedOn - 0x26, (void*)onMake, swlpad_shippedWas}; char p[MAX_PATH] = ""; GetModuleFileNameA(client(), p, sizeof p); if (char* s = strrchr(p, '\\')) s[1] = 0; snprintf(g_file, sizeof g_file, "%sshader.cache.dx11", p); snprintf(g_sources, sizeof g_sources, "%sData\\prog\\", p); } } return ok; }
static bool can(char* why, int size) {
    if (!found()) { snprintf(why, size, "this client is not as expected"); return false; } if (GetFileAttributesA(g_file) == INVALID_FILE_ATTRIBUTES) { snprintf(why, size, "there is no file of ready-made shaders"); return false; }
    bool ok = sources(); snprintf(why, size, ok ? "from the next shader on that is missing" : "the shaders of this client are not those we know"); return ok;
}
static void forget() { memset((void*)g_stood, 0, sizeof g_stood); memset((void*)g_fetched, 0, sizeof g_fetched); g_elsewhere = 0; }
static bool set(bool on) { if (on) { memset(&g_sum, 0, sizeof g_sum); if (!g_uses) forget(); return start(SHIPPED); } return stop(SHIPPED); }
// ---------- counting ----------
template <class F> static bool walk(Peek& peek, F f) { // f(object, map, its data, entry, its data): every shader the client knows of. False: something could not be read, or f had enough
    struct { void* a; U8** list; U n; } all; if (!g_shaders || !peek(all, g_shaders) || all.n > 400) return false; U seen = 0;
    for (U o = 0; o < all.n; o++) { U8 *object, *maps[6]; if (!peek(object, all.list + o) || !peek(maps, object)) return false;
        for (U8* m : maps) if (m) { Map d; U8* node[2]; if (!peek(d, m) || !peek(node, d.list)) return false; for (U8* n = node[0]; n != d.list; n = node[0]) { U8* e; Entry x; if (++seen > 400000 || !peek(node, n) || !peek(e, n + 0x28) || !peek(x, e) || !f(object, m, d, e, x)) return false; } } }
    return true;
}
struct Held { U known, held, bytes, used; double ms; }; static Held held() { Held r = {}; if (!found()) return r; LARGE_INTEGER q, a, b; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&a); Peek peek; if (!walk(peek, [&](U8*, U8*, Map&, U8*, Entry& x) { r.known++; if (x.code) { r.held++; r.bytes += x.len; } if (x.object) r.used++; return true; })) r.known = 0; QueryPerformanceCounter(&b); r.ms = (b.QuadPart - a.QuadPart) * 1e3 / q.QuadPart; return r; }
static const char HEAD[] = ",shaders_held,shaders_mb,shaders_used"; static void line(char* o, int size) { Held h = held(); if (h.known) snprintf(o, size, ",%u,%u,%u", h.held, h.bytes >> 20, h.used); else snprintf(o, size, ",,,"); }
static int tell(char* o, int size) {
    if (g_ready < 1 || (g_keeper.retire && !g_ours)) return snprintf(o, size, g_ready < 0 ? "the file of ready-made shaders is not the one we know: nothing is taken from it" : "still reading what is in the file"); LONG n = g_sum.taken + g_sum.again + g_sum.ahead + g_sum.moved; Held h = held();
    return snprintf(o, size, "%ld ready-made ones used (%ld with the place of one texture changed), %.2f ms on average, %.1f at most; made by the client all the same: %ld not in the file, %ld took too long, %ld were not whole. In memory %u shaders, %.1f MB, %u of them used so far (counted in %.0f ms)", n, g_sum.moved, n ? g_sum.ms / n : 0, g_sum.most, g_sum.missing, g_sum.late, g_sum.wrong, h.held, h.bytes / 1048576., h.used, h.ms);
}
} }
