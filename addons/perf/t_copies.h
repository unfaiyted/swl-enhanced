// copies: once a frame, while its drawing thread stands still, the client copies the state of everything that moves: a sorted tree of copies, each with its original, that with its list of meshes. They lie all over the memory, and the client waits at nearly every step.
// Here the processor is told beforehand which places the client will read next. That changes nothing: the client copies everything itself, in its own order. So nothing can be missing, late or different.
// We stand before the call of that part, under the same lock as the client takes in it. In between nothing comes into the tree or goes out of it: that happens through orders, which have been carried out by then. We follow only pointers that the client itself follows right after; the rest is only asked for, which cannot fail.
// If one of the places is gone all the same, that must not end the game: see `net`.
// One frame in 16 goes without, to compare: the log has both times.
#pragma once
#include <xmmintrin.h>
extern "C" { extern char __ImageBase; __attribute__((used)) char* swlpad_copiesStack; void swlpad_copiesBack(); int __cdecl swlpad_copiesTry(void (*f)()); } // 1: it was torn off. As in t_sparks.h, with a stack of its own: that one is for the drawing thread, this for the main thread
__asm__(".text; .p2align 4; .globl _swlpad_copiesTry; _swlpad_copiesTry: pushl %ebp; pushl %ebx; pushl %esi; pushl %edi; movl 20(%esp),%eax; movl %esp,_swlpad_copiesStack; call *%eax; xorl %eax,%eax; jmp 1f; "
    ".globl _swlpad_copiesBack; _swlpad_copiesBack: movl _swlpad_copiesStack,%esp; cld; movl $1,%eax; 1: popl %edi; popl %esi; popl %ebx; popl %ebp; ret");
namespace tweak { namespace copies {
struct Node { Node *right, *left, *parent; int colour; char* copy; }; enum { TREE = 0x1C, MOST = 4096, EARLY = 16, MESHES = 64, WITHOUT = 16 }; // the tree hangs in the client's list at TREE, which is also its end; the list begins with its lock
static patch::Call g_call; static void (*g_was)(); static char** g_list; static void* g_model; // g_model: the function that copies a model, by which we know one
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
static unsigned g_turn; static volatile LONGLONG g_sum[2]; static volatile unsigned g_count[2]; // 0 without, 1 with, its own time included
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
__attribute__((force_align_arg_pointer)) static void onCopying() { patch::In in; int with = ++g_turn % WITHOUT != 0 && !net::g_torn; LONGLONG a = now(); if (with) net::run(hint); g_was(); g_sum[with] = g_sum[with] + (now() - a); g_count[with] = g_count[with] + 1; } // no arguments, no answer
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 80 7C 24 0D 00 0F 31 A3"); U8* f = p ? target(p) : 0; // the copying, and all of its way through the tree
        U8* s = only(m, "E8 ?? ?? ?? ?? 8B 47 08 50 89 44 24 10 E8 ?? ?? ?? ?? 88 87 D8 00 00 00 8B 87 E4 00 00 00 33 DB 89 44 24 10 85 C0 74"); U8* g = s ? target(s) : 0; // the copy of a model, and what is the same for all kinds
        ok = f && g && same(f, "55 8B EC 83 E4 F8 83 EC 0C 0F 31 53 56 A3 ?? ?? ?? ?? A1 ?? ?? ?? ?? 57 8B C8 51 89 15 ?? ?? ?? ?? 89 4C 24 14 8D 78 18 FF 15 ?? ?? ?? ?? 8B 77 08 8D 5F 04 3B F3 74 42 8B 4E 10 8B 01 8B 50 08 FF D2 8B 0E 8B C6 85 C9 74 14 8B C1 8B 48 04 85 C9 74 21 8B C1 8B 48 04 85 C9 75 F7 EB 16 8B 4E 08 3B 31 75 09 8B C1 8B 49 08 3B 01 74 F7 39 08 74 02 8B C1 8B F0 3B C3 75 BE")
            && same(s - 0x12, "55 8B EC 83 E4 F8 83 EC 1C 53 56 57 8B F9 89 7C 24 14") && same(s + 0x2E, "8B 87 E0 00 00 00 8D 34 98") && same(s + 0x51, "8B 36 8D 8E 9C 07 00 00") && same(s + 0x199, "8B 4C 24 0C 8B 81 58 02 00 00") && same(s + 0x1AF, "8B 91 54 02 00 00 8D 34 9A") && same(s + 0x1D2, "8B 06 8B 40 2C") && same(g, "55 8B EC 83 E4 F8 51 53 56 8B F1 8B 46 08 0F 28 40 50 0F 28 58 40") && inside(*(U8**)(f + 19));
        if (ok) { g_call = {p, (void*)onCopying, f}; g_was = (void (*)())f; g_list = *(char***)(f + 19); g_model = s - 0x12; } }
    snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok;
}
static bool set(bool on) { bool ok = true; if (on) { g_n = g_models = 0; g_sum[0] = g_sum[1] = 0; g_count[0] = g_count[1] = 0; if (net::up() && patch::lead(g_call)) return true; } ok = patch::undo(g_call); ok = net::down() && ok; return ok && !on; }
static void tick() { if (!net::g_torn || net::g_told) return; net::g_told = true; char b[200]; snprintf(b, sizeof b, "Perf: copies read a place in memory that was gone (%08lx). Nothing is lost, but it does nothing any more until it is switched on again.", net::g_where); if (g_say) g_say(b); }
static int tell(char* o, int size) { // since the last time
    static LONGLONG s[2]; static unsigned n[2]; double ms[2]; LARGE_INTEGER f; QueryPerformanceFrequency(&f); if (g_count[1] < n[1] || g_count[0] < n[0]) { s[0] = s[1] = 0; n[0] = n[1] = 0; } // switched on anew
    for (int i = 0; i < 2; i++) { LONGLONG v = g_sum[i]; unsigned k = g_count[i]; ms[i] = k != n[i] ? (v - s[i]) * 1e3 / f.QuadPart / (k - n[i]) : 0; s[i] = v; n[i] = k; } return snprintf(o, size, "%s%d things copied, %d of them models, %.3f ms without the hint, %.3f ms with it", net::g_torn ? "off since a place was gone; " : "", g_n, g_models, ms[0], ms[1]);
}
} }
