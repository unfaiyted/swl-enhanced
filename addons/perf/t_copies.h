// copies: once a frame, while its drawing thread stands still, the client copies the state of everything that moves: a sorted tree of copies, each with its original, that with its list of meshes. They lie all over the memory, and the client waits at nearly every step.
// Here the processor is told beforehand which places the client will read next. That changes nothing: the client copies everything itself, in its own order. So nothing can be missing, late or different.
// We stand before the call of that part, under the same lock as the client takes in it. In between nothing comes into the tree or goes out of it: that happens through orders, which have been carried out by then. We follow only pointers that the client itself follows right after; the rest is only asked for, which cannot fail.
// If one of the places is gone all the same, that must not end the game: see `net`.
// Two ways, chosen by CopiesEarly. Early (1): the main thread first waits for the drawing thread, for some milliseconds with nothing to do. The asking is done there, shortly before the wait usually ends, so it costs nothing while both stand. What was asked for is lost again within a millisecond or two (measured: test/findcopies.h), so it goes round and round until the drawing thread is done.
//   The drawing thread is still at work then, so nothing is followed: only addresses are asked for that were noted down in an earlier frame, right after the client's copying, when all of it was fresh in the processor. Asking for an address that is gone does nothing. A thing that came since is missing in the list for at most NOTE frames, one that went is asked for in vain.
//   The wait itself stays the client's: the same thing is waited for, once. If the drawing thread is done sooner, we stop at the next CHUNK.
// In place (0): as it was first, right before the copying, while both stand.
// One frame in four, by chance, goes without, to compare: the log has the time from the end of the wait to the end of the copying, in which both threads stand, and that of the copying alone. By chance and not in turns, since other switches do something every 8th frame.
#pragma once
#include <xmmintrin.h>
extern "C" { extern char __ImageBase; __attribute__((used)) char* swlpad_copiesStack; void swlpad_copiesBack(); int __cdecl swlpad_copiesTry(void (*f)()); } // 1: it was torn off. As in t_sparks.h, with a stack of its own: that one is for the drawing thread, this for the main thread
__asm__(".text; .p2align 4; .globl _swlpad_copiesTry; _swlpad_copiesTry: pushl %ebp; pushl %ebx; pushl %esi; pushl %edi; movl 20(%esp),%eax; movl %esp,_swlpad_copiesStack; call *%eax; xorl %eax,%eax; jmp 1f; "
    ".globl _swlpad_copiesBack; _swlpad_copiesBack: movl _swlpad_copiesStack,%esp; cld; movl $1,%eax; 1: popl %edi; popl %esi; popl %ebx; popl %ebp; ret");
namespace tweak { namespace copies { using patch::U8;
struct Node { Node *right, *left, *parent; int colour; char* copy; }; enum { TREE = 0x1C, MOST = 4096, EARLY = 16, MESHES = 64, LINES = 12288, NOTE = 16, CHUNK = 32, BEFORE = 700, ROUNDS = 1500, BINS = 1024, BIN = 2 }; /* LINES: 768 KB, what a second cache of 1 MB can hold beside the rest. BEFORE: so long before the wait usually ends we begin, ROUNDS: so long we go on at most. Both and BIN in microseconds */ // the tree hangs in the client's list at TREE, which is also its end; the list begins with its lock
static bool g_early = true; static patch::Call g_call, g_wait, g_stand; extern "C" { __attribute__((used)) void *swlpad_copiesWait, *swlpad_copiesStand; } static U8** g_semaphore; static volatile U8* g_begin; // g_begin: the client makes its semaphores at the next wait
static void (*g_was)(); static char** g_list; static void* g_model; // g_model: the function that copies a model, by which we know one
static Node* g_node[MOST]; static char* g_copy[MOST]; static int g_n, g_models; // as they were last time, then as they are
namespace net {
static volatile DWORD g_thread; static volatile bool g_torn; static bool g_told; static void* g_handler; static volatile DWORD g_where; // g_thread: who is in the hint right now, 0 nobody
__attribute__((force_align_arg_pointer)) static LONG CALLBACK caught(EXCEPTION_POINTERS* p) { // only reading, by us, inside the hint. All other exceptions pass untouched
    patch::In in; auto e = p->ExceptionRecord; auto c = p->ContextRecord; if (!g_thread || g_thread != GetCurrentThreadId() || e->ExceptionCode != EXCEPTION_ACCESS_VIOLATION || e->NumberParameters < 2 || e->ExceptionInformation[0]) return EXCEPTION_CONTINUE_SEARCH;
    auto base = (DWORD)&__ImageBase; if (c->Eip - base >= ((IMAGE_NT_HEADERS*)(base + ((IMAGE_DOS_HEADER*)base)->e_lfanew))->OptionalHeader.SizeOfImage) return EXCEPTION_CONTINUE_SEARCH; g_thread = 0; g_where = e->ExceptionInformation[1]; c->Eip = (DWORD)swlpad_copiesBack; return EXCEPTION_CONTINUE_EXECUTION;
}
static void run(void (*f)()) { auto l = (CRITICAL_SECTION*)*g_list; if (g_torn || !l) return; EnterCriticalSection(l); g_thread = GetCurrentThreadId(); bool bad = swlpad_copiesTry(f); g_thread = 0; LeaveCriticalSection(l); if (bad) g_torn = true; } // the lock outside the hint: whatever happens in it, we have it once
static bool up() { g_torn = g_told = false; if (!g_handler) g_handler = AddVectoredExceptionHandler(1, caught); return g_handler != 0; }
static bool down() { if (!patch::quiet()) return false; if (g_handler && !RemoveVectoredExceptionHandler(g_handler)) return false; g_handler = 0; return patch::quiet(); }
}
static inline void ask(const char* p) { _mm_prefetch(p, _MM_HINT_T0); }
static inline char* ptr(const char* p) { return *(char* const volatile*)p; }
static Node* next(Node* n) { if (Node* r = n->right) { while (r->left) r = r->left; return r; } Node* p = n->parent; while (n == p->right) { n = p; p = p->parent; } return n->right != p ? p : n; } // as the client's library goes
__attribute__((force_align_arg_pointer)) static void hint() {
    Node *end = (Node*)(*g_list + TREE), *p = end->left; int had = g_n, n = 0, models = 0; g_n = 0; auto old = [&](int i) { if (i < had) { ask((char*)g_node[i]); ask(g_copy[i]); } }; for (int i = 0; i < EARLY; i++) old(i); // the order of last time: where something came or went, a few are for the wrong place
    for (; p != end && n < MOST; p = next(p), n++) { old(n + EARLY); g_node[n] = p; g_copy[n] = p->copy; }
    for (int i = 0; i < n + EARLY; i++) { // three steps of the same way, each for a copy further on
        if (i < n) { char *c = g_copy[i], *m = ptr(c + 8); for (int o : {0x40, 0x80, 0xC0, 0xE0}) ask(c + o); for (int o : {0x10, 0x4F, 0x8F, 0x100, 0x134, 0x16C, 0x254, 0x294}) ask(m + o); }
        if (int k = i - EARLY / 2; k >= 0 && k < n) { char* c = g_copy[k]; if (ptr(ptr(c) + 8) == g_model) { ask(ptr(ptr(c + 8) + 0x254)); ask(ptr(c + 0xE0)); } }
        if (int k = i - EARLY; k >= 0) { char* c = g_copy[k]; if (ptr(ptr(c) + 8) != g_model) continue; models++; char *m = ptr(c + 8), *has = ptr(m + 0x254), *held = ptr(c + 0xE0); unsigned a = (unsigned)ptr(m + 0x258), b = (unsigned)ptr(c + 0xE4); if (has) for (unsigned j = 0; j < a && j < MESHES; j++) ask(ptr(has + j * 4) + 0x2C); if (held) for (unsigned j = 0; j < b && j < MESHES; j++) ask(ptr(held + j * 4) + 0x79C); }
    } g_n = n; g_models = models;
}
// ---------- the early way ----------
static unsigned g_line[LINES]; static int g_lines, g_noted, g_new; extern "C" { __attribute__((used)) volatile LONG swlpad_copiesIn; } static volatile LONG& g_waiting = swlpad_copiesIn; // g_waiting: the main thread is in our wait. Not patch::g_in: this may take some milliseconds
static inline void note(const char* p) { unsigned l = (unsigned)p >> 6; if (l < 0x400 || g_new >= LINES || (g_new && g_line[g_new - 1] == l)) return; g_line[g_new++] = l; }
__attribute__((force_align_arg_pointer)) static void collect() { // right after the copying, under the client's lock and in the net, in the order in which the client goes
    Node *end = (Node*)(*g_list + TREE), *p = end->left; int n = 0, models = 0; g_lines = g_new = 0; for (; p != end && n < MOST; p = next(p), n++) { char *c = p->copy, *m = ptr(c + 8); note((char*)p); note(c); for (int o : {0x40, 0x80, 0xC0, 0xE0}) note(c + o); for (int o : {0x10, 0x4F, 0x8F, 0x100, 0x134, 0x16C, 0x254, 0x294}) note(m + o);
        if (ptr(ptr(c) + 8) != g_model) continue; models++; char *has = ptr(m + 0x254), *held = ptr(c + 0xE0); unsigned a = (unsigned)ptr(m + 0x258), b = (unsigned)ptr(c + 0xE4); if (has) for (unsigned j = 0; j < a && j < MESHES; j++) { note(has + j * 4); note(ptr(has + j * 4) + 0x2C); } if (held) for (unsigned j = 0; j < b && j < MESHES; j++) { note(held + j * 4); note(ptr(held + j * 4) + 0x79C); } }
    g_lines = g_new; g_n = n; g_models = models;
}
enum Mode { NONE, PLACE, AHEAD, MODES }; static int g_mode, g_force = -1; static unsigned g_seed = 2463534242u; static volatile unsigned g_done, g_cut; // g_force: for the tests. g_done: once round at least, g_cut: the drawing thread was done before
static volatile unsigned g_bin[MODES][2][BINS]; static LONGLONG g_free, g_freq; static unsigned g_waited[8], g_took; static int g_waits; // microseconds: how long the last waits were, how long the hint takes
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static unsigned since(LONGLONG a, LONGLONG b) { return (unsigned)std::min<LONGLONG>((b - a) * 1000000 / g_freq, 1000000); }
static void count(int what, unsigned us) { unsigned b = us / BIN; g_bin[g_mode][what][b < BINS ? b : BINS - 1]++; } // the last: too long to be this, for example a zone being loaded
static LONGLONG g_began; // when the main thread began to wait
extern "C" __attribute__((used, force_align_arg_pointer)) int __cdecl swlpad_copiesEarly() { // before the client's wait. 1: we have waited, the client need not
    g_seed ^= g_seed << 13; g_seed ^= g_seed >> 17; g_seed ^= g_seed << 5; g_mode = g_force >= 0 ? g_force : !(g_seed & 3) || net::g_torn ? NONE : g_early ? AHEAD : PLACE; g_began = now(); if (g_mode != AHEAD || !g_lines || *g_begin || !*g_semaphore) return 0;
    HANDLE h = *(HANDLE*)g_semaphore; unsigned least = ~0u; for (unsigned w : g_waited) least = std::min(least, w); int rest = g_waits < 8 ? 0 : ((int)least - BEFORE) / 1000; if (rest > 0) { DWORD r = WaitForSingleObject(h, std::min(rest, 20)); if (r == WAIT_OBJECT_0) { g_cut = g_cut + 1; return 1; } if (r != WAIT_TIMEOUT) return 0; }
    LONGLONG a = now(), z = a; do { for (int i = 0; i < g_lines;) { DWORD r = WaitForSingleObject(h, 0); /* also gives the processor time to fetch: what is asked for too fast is dropped */ if (r == WAIT_OBJECT_0) { if (z == a) g_cut = g_cut + 1; else g_done = g_done + 1; return 1; } if (r != WAIT_TIMEOUT) return 0; for (int e = std::min(i + CHUNK, g_lines); i < e; i++) _mm_prefetch((const char*)(g_line[i] << 6), _MM_HINT_T0); }
        LONGLONG b = now(); g_took = since(z, b); z = b; } while (since(a, z) < ROUNDS); g_done = g_done + 1; return 0;
}
extern "C" __attribute__((used, force_align_arg_pointer)) void __cdecl swlpad_copiesFree() { g_free = now(); if (g_began) g_waited[g_waits++ & 7] = since(g_began, g_free); if (g_waits > 1 << 30) g_waits = 8; } // the wait is over: from here on both stand
__attribute__((naked)) static void onWait() { __asm__("lock; incl _swlpad_copiesIn; " PATCH_SAVE "call _swlpad_copiesEarly; movl %eax,156(%esp); " PATCH_LOAD "lock; decl _swlpad_copiesIn; testl %eax,%eax; jne 1f; jmp *_swlpad_copiesWait; 1: ret"); } // eax is free here: the client's wait has no answer. 156: its place among the saved registers
__attribute__((naked)) static void onStand() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_copiesFree; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_copiesStand"); }
__attribute__((force_align_arg_pointer)) static void onCopying() { patch::In in; LONGLONG a = now(); if (g_mode == PLACE) net::run(hint); g_was(); if (g_mode == AHEAD && (!g_lines || ++g_noted >= NOTE)) { g_noted = 0; net::run(collect); } LONGLONG b = now(); count(0, since(a, b)); if (g_free) count(1, since(g_free, b)); g_free = 0; } // no arguments, no answer. The noting down counts against us
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 80 7C 24 0D 00 0F 31 A3"); U8* f = p ? target(p) : 0; // the copying, and all of its way through the tree
        U8 *q = p ? p - 0x16 : 0, *w = q && same(q, "E8 ?? ?? ?? ?? 8B 55 0C F3 0F 10 45 08 52 E8 ?? ?? ?? ?? 83 C4 04") ? target(q) : 0, *h = w ? target(q + 0xE) : 0; // the wait for the drawing thread, and what comes right after it
        U8* s = only(m, "E8 ?? ?? ?? ?? 8B 47 08 50 89 44 24 10 E8 ?? ?? ?? ?? 88 87 D8 00 00 00 8B 87 E4 00 00 00 33 DB 89 44 24 10 85 C0 74"); U8* g = s ? target(s) : 0; // the copy of a model, and what is the same for all kinds
        ok = f && g && w && h && same(w, "80 3D ?? ?? ?? ?? 00 74 5D 56 8B 35") && same(w + 0x5F, "C6 05 ?? ?? ?? ?? 00 A1 ?? ?? ?? ?? 85 C0 74 09 6A FF 50 FF 15 ?? ?? ?? ?? C3") && inside(*(U8**)(w + 2)) && inside(*(U8**)(w + 0x67)) && same(f, "55 8B EC 83 E4 F8 83 EC 0C 0F 31 53 56 A3 ?? ?? ?? ?? A1 ?? ?? ?? ?? 57 8B C8 51 89 15 ?? ?? ?? ?? 89 4C 24 14 8D 78 18 FF 15 ?? ?? ?? ?? 8B 77 08 8D 5F 04 3B F3 74 42 8B 4E 10 8B 01 8B 50 08 FF D2 8B 0E 8B C6 85 C9 74 14 8B C1 8B 48 04 85 C9 74 21 8B C1 8B 48 04 85 C9 75 F7 EB 16 8B 4E 08 3B 31 75 09 8B C1 8B 49 08 3B 01 74 F7 39 08 74 02 8B C1 8B F0 3B C3 75 BE")
            && same(s - 0x12, "55 8B EC 83 E4 F8 83 EC 1C 53 56 57 8B F9 89 7C 24 14") && same(s + 0x2E, "8B 87 E0 00 00 00 8D 34 98") && same(s + 0x51, "8B 36 8D 8E 9C 07 00 00") && same(s + 0x199, "8B 4C 24 0C 8B 81 58 02 00 00") && same(s + 0x1AF, "8B 91 54 02 00 00 8D 34 9A") && same(s + 0x1D2, "8B 06 8B 40 2C") && same(g, "55 8B EC 83 E4 F8 51 53 56 8B F1 8B 46 08 0F 28 40 50 0F 28 58 40") && inside(*(U8**)(f + 19));
        if (ok) { g_call = {p, (void*)onCopying, f}; g_was = (void (*)())f; g_list = *(char***)(f + 19); g_model = s - 0x12; g_wait = {q, (void*)onWait, w}; swlpad_copiesWait = w; g_stand = {q + 0xE, (void*)onStand, h}; swlpad_copiesStand = h; g_begin = *(U8**)(w + 2); g_semaphore = *(U8***)(w + 0x67); } }
    snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok;
}
static bool set(bool on) {
    if (on) { g_n = g_models = g_lines = g_noted = g_waits = g_mode = 0; g_free = g_began = 0; g_took = 0; g_done = g_cut = 0; memset((void*)g_bin, 0, sizeof g_bin); LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_freq = f.QuadPart; if (net::up() && patch::lead(g_call) && patch::lead(g_stand) && patch::lead(g_wait)) return true; }
    bool ok = patch::undo(g_wait); ok = patch::undo(g_stand) && ok; ok = patch::undo(g_call) && ok; ok = patch::quiet(g_waiting) && ok; ok = net::down() && ok; return ok && !on;
}
static void tick() { if (!net::g_torn || net::g_told) return; net::g_told = true; char b[200]; snprintf(b, sizeof b, "Perf: copies read a place in memory that was gone (%08lx). Nothing is lost, but it does nothing any more until it is switched on again.", net::g_where); if (g_say) g_say(b); }
static int tell(char* o, int size) { // since the last time
    static unsigned was[MODES][2][BINS], before[2]; double mean[MODES][2], mid[MODES][2]; unsigned n[MODES], late = 0; if (g_done < before[0] || g_cut < before[1]) { memset(was, 0, sizeof was); before[0] = before[1] = 0; } // switched on anew
    for (int m = 0; m < MODES; m++) for (int k = 0; k < 2; k++) { static unsigned d[BINS]; unsigned all = 0, up = 0; double sum = 0; for (int i = 0; i < BINS; i++) { unsigned v = g_bin[m][k][i]; d[i] = v >= was[m][k][i] ? v - was[m][k][i] : v; was[m][k][i] = v; } for (int i = 0; i < BINS - 1; i++) all += d[i], sum += d[i] * (i + .5) * BIN; late += k ? d[BINS - 1] : 0; int i = 0; for (; i < BINS - 1; i++) if ((up += d[i]) * 2 > all) break; mean[m][k] = all ? sum / all / 1000 : 0; mid[m][k] = all ? (i + .5) * BIN / 1000 : 0; if (k) n[m] = all; }
    unsigned done = g_done - before[0], cut = g_cut - before[1]; before[0] += done; before[1] += cut; int w = n[AHEAD] >= n[PLACE] ? AHEAD : PLACE; int l = snprintf(o, size, "%s%d things copied, %d of them models. Both threads stand, mean and middle: without %.3f %.3f ms (%u frames), with %.3f %.3f (%u); of it the copying: without %.3f %.3f, with %.3f %.3f", net::g_torn ? "off since a place was gone; " : "", g_n, g_models, mean[NONE][1], mid[NONE][1], n[NONE], mean[w][1], mid[w][1], n[w], mean[NONE][0], mid[NONE][0], mean[w][0], mid[w][0]);
    if (w == AHEAD && l < size) l += snprintf(o + l, size - l, "; early: %d places in %.3f ms, once round at least in %u frames, not in %u", g_lines, g_took / 1000., done, cut); if (late && l < size) l += snprintf(o + l, size - l, "; %u frames too long to count", late); return l;
}
} }
