// shipped: the client comes with a file of ready-made shaders, but refuses three groups in it, because one source file was changed after they were made. So it makes the same ones again while you play, on the thread that draws, 11 to 142 ms each.
// Here such a shader is taken from the file instead. On this computer 994 of 994 that the client had made anew were the same to the byte (docs/client/shaders.md).
//  - Where: the one call of the compiler in the client's function that makes a missing shader (0xDC19F8). It holds the lock of this shader's entry there. If we have it, the client's own function copies the code into the entry, as it does for the others when it loads the file, and we go on behind the next step (0xDC1A1E).
//  - That step would note the shader for saving. So what we hand in is never written into the player's own file (shader.cache.dx11.local3): 0xDC07B0 saves only what was noted there. It counts only what was compiled, too.
//  - When: only if the three groups carry exactly the check values we know, their sources as they are installed have exactly the other values we know, the options have the same places, and the graphics card is one for shader model 5.0. After an update that changes any of it nothing is taken any more.
//  - What: the key must be the same in all 32 bytes, read again from the file with the code; length, kind and the check value inside the code must be right.
//  - The disk: a thread of ours reads. The client's waits for it 10 ms at most, less than any of them takes to make; then it makes the shader itself, as always. The same for everything else that is not as expected.
// Counting for perf.csv (always, reads only): how many shaders the client holds in memory, how much their code takes, how many were ever used. On our own thread and without a lock: the client only ever adds to these lists, except when it starts them all over; a read that fails ends the count.
#pragma once
#include "shipped.h"
extern "C" { void *swlpad_shippedWas, *swlpad_shippedOn, *swlpad_shippedPut; }
namespace tweak { namespace shipping {
typedef patch::U8 U8; typedef unsigned U; enum { SHIPPED = 1, ROOM = 2, WAIT = 10, WAIT_GIVEN = 40 };
template <class T> static T& at(void* p, int off) { return *(T*)((U8*)p + off); }
static patch::Call g_call; static U8 *g_shaders, *g_find, *g_give; static U8** g_level; // what looks after the shaders; the client's search in a group; its "free"; what knows the graphics card
static char g_file[MAX_PATH + 32], g_sources[MAX_PATH + 32];
static bool find() {
    using namespace patch; HMODULE m = client(); U8* make = only(m, "55 8B EC 83 E4 F8 51 53 8B 5D 0C 56 8B 33 57 85 F6 75 19 6A 01 68 E8 04 00 00"); if (!make) return false; U8 *c = make + 0x58, *f = target(c);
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
static bool sources() { // are the installed ones those we know?
    for (auto& k : ::shipped::KNOWN) { U v = 0; auto read = [](const std::string& name, std::string& t) { if (name.find_first_of("/\\:") != name.npos) return false; File f; if (!f.open((g_sources + name).c_str()) || f.n > 1 << 20) return false; t.resize(f.n); return f.read(0, &t[0], f.n); }; if (!::shipped::source(k.source, read, v) || v != k.now) return false; } return true;
}
// ---------- our thread that reads ----------
enum { IDLE, ASKED, GOOD, BAD, LATE };
static struct { CRITICAL_SECTION lock; ::shipped::Item item; int kind; U8 key[::shipped::KEY], b[::shipped::KEY + 4 + ::shipped::MOST]; volatile LONG state; } g_slot; static bool g_made;
static ::shipped::Index g_index; static FILETIME g_time; static U g_size; static volatile LONG g_ready, g_full, g_redo, g_end; static HANDLE g_thread, g_ask, g_done; static int g_uses; static volatile LONG g_delay; // ready: 0 not yet, 1, -1: not as expected. delay: for the test
static struct { volatile LONG taken, late, wrong, missing, again; double ms, most; } g_sum;
static DWORD WINAPI reader(void*) {
    File f; bool open = f.open(g_file);
    while (!g_end) {
        if (InterlockedExchange(&g_redo, 0)) { SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); bool all = (g_uses & ROOM) != 0; ::shipped::Index x; bool old = open && g_size == f.n && !CompareFileTime(&g_time, &f.t) && (g_index.whole || (!all && !g_index.items.empty()));
            bool ok = old || (open && ::shipped::index(f, x, all, &g_end) && ::shipped::known(x)); if (g_end) break; EnterCriticalSection(&g_slot.lock); if (!old) { g_index.stages.swap(x.stages); g_index.items.swap(x.items); g_index.whole = x.whole; } if (!ok) g_index = {}; g_size = f.n; g_time = f.t; LeaveCriticalSection(&g_slot.lock); g_full = ok && g_index.whole; g_ready = ok ? 1 : -1; SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_ABOVE_NORMAL); /* from now on somebody waits for us */ }
        if (WaitForSingleObject(g_ask, 200) != WAIT_OBJECT_0) continue; auto& s = g_slot; if (g_delay) Sleep(g_delay); U n = ::shipped::KEY + 4 + s.item.len;
        bool ok = f.read(s.item.at, s.b, n) && !memcmp(s.b, s.key, ::shipped::KEY) && ::shipped::get(s.b + ::shipped::KEY) == s.item.len && ::shipped::whole(s.b + ::shipped::KEY + 4, s.item.len, s.kind);
        if (InterlockedCompareExchange(&s.state, ok ? GOOD : BAD, ASKED) == ASKED) SetEvent(g_done); else InterlockedExchange(&s.state, IDLE); }
    return 0;
}
// ---------- where the client would compile ----------
static bool put(U8* entry, U8* code, U n) { __asm__ volatile("pushl %%ebx; pushl %0; call *_swlpad_shippedPut; popl %%ebx" : "+a"(code), "+D"(n), "+S"(entry) :: "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return at<void*>(entry, 0x28) != 0; } // the client's own: takes memory from its heap and copies
static bool ours(const char* name, int kind) { for (auto& k : ::shipped::KNOWN) if (k.kind == kind) return !strcmp(name, ::shipped::NAME); return false; }
static const char* named(U8* object) { return at<U>(object, 0x2C) < 16 ? (char*)object + 0x18 : at<char*>(object, 0x18); }
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_shippedTake(U8* e) { // on whatever thread wants the shader. 1: it has its code now
    if (g_ready != 1 || !e || at<void*>(e, 0x28)) return 0; U8 *map = at<U8*>(e, 0x20), *card = *g_level; if (!map || !at<U8*>(map, 0) || !card || at<int>(card, 0x104) < 0xB000) return 0; int kind = at<int>(map, 4); const char* name = named(at<U8*>(map, 0)); bool mine = ours(name, kind) && g_uses & SHIPPED; if (!mine && !g_full) return 0;
    LARGE_INTEGER q, a, b; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&a); auto& s = g_slot; EnterCriticalSection(&s.lock); auto i = g_index.find(::shipped::id(name, kind, e)); bool ok = false;
    if (!i || !(mine || i->given)) { if (mine) InterlockedIncrement(&g_sum.missing); LeaveCriticalSection(&s.lock); return 0; }
    if (s.state != IDLE) InterlockedIncrement(&g_sum.late); // still at the one that took too long
    else { s.item = *i; s.kind = kind; memcpy(s.key, e, sizeof s.key); s.state = ASKED; SetEvent(g_ask); bool came = WaitForSingleObject(g_done, i->given ? WAIT_GIVEN : WAIT) == WAIT_OBJECT_0;
        if (!came && InterlockedCompareExchange(&s.state, LATE, ASKED) != ASKED) came = WaitForSingleObject(g_done, INFINITE) == WAIT_OBJECT_0; // it was ready in this very moment
        if (!came) InterlockedIncrement(&g_sum.late); else { if (s.state == GOOD) ok = put(e, s.b + ::shipped::KEY + 4, s.item.len); else InterlockedIncrement(&g_sum.wrong); s.state = IDLE; } }
    if (ok) { QueryPerformanceCounter(&b); double ms = (b.QuadPart - a.QuadPart) * 1e3 / q.QuadPart; g_sum.ms += ms; if (ms > g_sum.most) g_sum.most = ms; InterlockedIncrement(i->given && !mine ? &g_sum.again : &g_sum.taken); } LeaveCriticalSection(&s.lock); return ok;
}
// The client's function keeps its lock in edi and its entry in esi, and reads ebx anew; the compiler would take two arguments with it
__attribute__((naked)) static void onMake() { __asm__(PATCH_IN PATCH_SAVE "pushl 168(%esp); call _swlpad_shippedTake; addl $4,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; " PATCH_OUT "jmp *_swlpad_shippedWas; 1: leal 12(%esp),%esp; " PATCH_OUT "jmp *_swlpad_shippedOn"); }
static bool start(int use) {
    if (!g_made) { InitializeCriticalSection(&g_slot.lock); g_made = true; } int was = g_uses; g_uses |= use; if (was) { if (use == ROOM && !g_full) g_redo = 1; return true; }
    g_end = 0; g_ready = g_full = 0; g_redo = 1; g_slot.state = IDLE; g_ask = CreateEventA(0, FALSE, FALSE, 0); g_done = CreateEventA(0, FALSE, FALSE, 0); g_thread = g_ask && g_done ? CreateThread(0, 0, reader, 0, 0, 0) : 0; if (g_thread && patch::lead(g_call)) return true;
    g_end = 1; if (g_thread) { WaitForSingleObject(g_thread, INFINITE); CloseHandle(g_thread); } for (HANDLE h : {g_ask, g_done}) if (h) CloseHandle(h); g_thread = g_ask = g_done = 0; g_uses = 0; return false;
}
static bool stop(int use) {
    if (!(g_uses & use)) return true; g_uses &= ~use; if (g_uses) return true; bool ok = patch::undo(g_call); ok = patch::quiet() && ok; if (!ok) return false; // somebody may still wait for the thread
    g_ready = 0; g_end = 1; if (WaitForSingleObject(g_thread, 4000) != WAIT_OBJECT_0) return false; for (HANDLE h : {g_thread, g_ask, g_done}) CloseHandle(h); g_thread = g_ask = g_done = 0; return true;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); if (ok) { g_call = {(U8*)swlpad_shippedOn - 0x26, (void*)onMake, swlpad_shippedWas}; char p[MAX_PATH] = ""; GetModuleFileNameA(client(), p, sizeof p); if (char* s = strrchr(p, '\\')) s[1] = 0; snprintf(g_file, sizeof g_file, "%sshader.cache.dx11", p); snprintf(g_sources, sizeof g_sources, "%sData\\prog\\", p); } } return ok; }
static bool can(char* why, int size) {
    if (!found()) { snprintf(why, size, "this client is not as expected"); return false; } if (GetFileAttributesA(g_file) == INVALID_FILE_ATTRIBUTES) { snprintf(why, size, "there is no file of ready-made shaders"); return false; }
    bool ok = sources(); snprintf(why, size, ok ? "from the next shader on that is missing" : "the shaders of this client are not those we know"); return ok;
}
static bool set(bool on) { if (on) { memset(&g_sum, 0, sizeof g_sum); return start(SHIPPED); } return stop(SHIPPED); }
// ---------- counting ----------
extern "C" { __attribute__((naked)) bool __cdecl swlpad_peek(void*, const void*, unsigned) { __asm__("pushl %esi; pushl %edi; movl 12(%esp),%edi; movl 16(%esp),%esi; movl 20(%esp),%ecx; .globl _swlpad_peekAt; _swlpad_peekAt: rep movsb; movb $1,%al; jmp 1f; .globl _swlpad_peekNo; _swlpad_peekNo: xorl %eax,%eax; 1: popl %edi; popl %esi; ret"); } extern char swlpad_peekAt, swlpad_peekNo; }
static LONG CALLBACK caught(EXCEPTION_POINTERS* p) { if (p->ExceptionRecord->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || p->ContextRecord->Eip != (DWORD)&swlpad_peekAt) return EXCEPTION_CONTINUE_SEARCH; p->ContextRecord->Eip = (DWORD)&swlpad_peekNo; return EXCEPTION_CONTINUE_EXECUTION; } // only this one instruction of ours
struct Peek { void* h = AddVectoredExceptionHandler(1, caught); ~Peek() { if (h) RemoveVectoredExceptionHandler(h); } template <class T> bool operator()(T& to, const void* from) { return h && swlpad_peek(&to, from, sizeof to); } };
struct Entry { U8 key[32]; U8* map; void* object; U8* code; U len; U8 lock[24]; U uses, frame, x[2]; U8 queued, y[3]; }; static_assert(offsetof(Entry, uses) == 0x48 && offsetof(Entry, queued) == 0x58, "as the client has it");
struct Map { U8* object; int kind; U8 a[0x78]; U8* list; }; static_assert(offsetof(Map, list) == 0x80, "as the client has it");
template <class F> static bool walk(Peek& peek, F f) { // f(object, map, its data, entry, its data): every shader the client knows of. False: something could not be read, or f had enough
    struct { void* a; U8** list; U n; } all; if (!g_shaders || !peek(all, g_shaders) || all.n > 400) return false; U seen = 0;
    for (U o = 0; o < all.n; o++) { U8 *object, *maps[6]; if (!peek(object, all.list + o) || !peek(maps, object)) return false;
        for (U8* m : maps) if (m) { Map d; U8* node[2]; if (!peek(d, m) || !peek(node, d.list)) return false; for (U8* n = node[0]; n != d.list; n = node[0]) { U8* e; Entry x; if (++seen > 400000 || !peek(node, n) || !peek(e, n + 0x28) || !peek(x, e) || !f(object, m, d, e, x)) return false; } } }
    return true;
}
struct Held { U known, held, bytes, used; double ms; }; static Held held() { Held r = {}; if (!found()) return r; LARGE_INTEGER q, a, b; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&a); Peek peek; if (!walk(peek, [&](U8*, U8*, Map&, U8*, Entry& x) { r.known++; if (x.code) { r.held++; r.bytes += x.len; } if (x.object) r.used++; return true; })) r.known = 0; QueryPerformanceCounter(&b); r.ms = (b.QuadPart - a.QuadPart) * 1e3 / q.QuadPart; return r; }
static const char HEAD[] = ",shaders_held,shaders_mb,shaders_used"; static void line(char* o, int size) { Held h = held(); if (h.known) snprintf(o, size, ",%u,%u,%u", h.held, h.bytes >> 20, h.used); else snprintf(o, size, ",,,"); }
static int tell(char* o, int size) {
    if (g_ready < 1) return snprintf(o, size, g_ready ? "the file of ready-made shaders is not the one we know: nothing is taken from it" : "still reading what is in the file"); LONG n = g_sum.taken + g_sum.again; Held h = held();
    return snprintf(o, size, "%ld ready-made ones used, %.2f ms on average, %.1f at most; made by the client all the same: %ld not in the file, %ld took too long, %ld were not whole. In memory %u shaders, %.1f MB, %u of them used so far (counted in %.0f ms)", n, n ? g_sum.ms / n : 0, g_sum.most, g_sum.missing, g_sum.late, g_sum.wrong, h.held, h.bytes / 1048576., h.used, h.ms);
}
} }
