// The client can draw equal things (same model, same material) with one call, up to 256 at a time, and ships everything for it, but leaves it off: then each is a call of its own with its own constants.
// Simply switched on it would hurt: it needs shaders of another kind that nobody has compiled yet, and for each one missing it takes a simpler one, which it compiles there and then, on the render thread, for up to seconds. So the client's switch stays off, except while one of its three functions that draw a batch is at work, and there we look first:
// are all shaders for this batch finished? If not, we leave that function before it has drawn anything, have the client's worker make one of the missing ones when it has nothing else to do, and call the function again as always. So the render thread never compiles because of us, and nothing is missing or simpler.
// Compiling holds a lock that the render thread needs when it compiles something of its own. For ours, that lock is given back meanwhile (see `room`).
// Finished ones go into the client's own cache, which it writes every six minutes (0xDBF13E asks for 0xDC0C90 every 360,000 ms) and when it ends. It complains once 1000 new ones have come together, so we stop long before.
#pragma once
#include "draw.h"
namespace tweak { namespace instance {
using patch::U8; static volatile LONG *g_mode, *g_level; enum { KINDS = 3, SITES = 5, MOST = 700 }; typedef void(__attribute__((thiscall)) * Draw)(void*, char**, int);
// Where they come from in the client; the word and bit of a shader's key that mean "many at once"; the bits of things that stay single; the least number the client joins.
// Single stay: figures with bones, faces with a shape of their own, things that fade in or out or dissolve (their pixels need numbers of their own), and surfaces made finer on the graphics card. Everything else the client compares itself before it calls two things equal, also what their pixel shader is told.
struct Kind { const char *cls, *name; int word; unsigned bit, own0; int ownWord; unsigned own; int least; }; static const Kind g_kind[KINDS] = {{".?AVModelColorPassShader_c@@", "models", 2, 1u << 10, 0x201, 4, 0x0B000000, 2}, {".?AVModelDepthPassShader_c@Graphics_n@@", "depth and shadows", 0, 1u << 19, 0x4001, 2, 0xE, 2}, {".?AVDepthPrepassShader_c@@", "first pass", 0, 1u << 19, 0x4001, 2, 0xE, 6}};
static void** g_slot[KINDS]; static Draw g_draw[KINDS]; static patch::Call g_site[SITES]; static int g_sites; static U8 *g_compile, *g_room; static void *g_lock, *g_real; // where the client compiles, and what is there
static int *g_used, *g_calls, *g_prefix; static const char *g_first, *g_shaders; static volatile char* g_force; static char**** g_objects; // constants in use, calls so far, the bytes in front of every key and how many, what looks after the shaders, "simple ones only", all shader objects
static perf::Wanted g_want; static int g_now; static bool g_joined; static unsigned g_checked; struct Sum { unsigned things, joined, saved, single; }; static Sum g_sum[KINDS], g_then[KINDS]; static LONG g_frames, g_since; enum { LATELY = 300 }; // since: the frame it was first on
extern "C" { void *swlpad_instSp, *swlpad_instSet, *swlpad_instFind, *swlpad_instAsk; }
struct Ask { const char* id; unsigned short layout; char create, pad; int rank; }; static void ask(Ask* a) { __asm__ volatile("call *_swlpad_instAsk" : "+D"(a) : : "eax", "ecx", "edx", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7", "memory", "cc"); }
static bool room() { return *(void* const volatile*)(g_shaders + 0x60) == *(void* const volatile*)(g_shaders + 0x64) && *(const volatile int*)(g_shaders + 0x1C) < MOST; } // nothing of the client's own waits, and there are not too many new ones
static struct { unsigned object, key[8]; int stage; LONG frame; } g_flight; // what the one being made is for
static void settle() { // once a frame. The client may have thrown its entry away with all others, so we do not touch it but let the client look it up again
    LONG f = frame::g_count; g_want.now = f; if (g_flight.frame == f) return; g_flight.frame = f; if (!g_want.flight) return; const char* v = 0; bool queued = false, done = false;
    if (g_flight.object < *(const unsigned*)(g_objects + 1)) if (char* s = (*g_objects)[g_flight.object][g_flight.stage]) { v = ((const char*(__attribute__((stdcall))*)(char*, const unsigned*))swlpad_instFind)(s, g_flight.key); queued = *(volatile const char*)(v + 0x58) != 0; done = *(void* const volatile*)(v + 0x24) != 0; }
    g_want.settle(v, queued, done); if (!g_want.flight) *(const void* volatile*)(g_room + 0x80) = 0;
}
static bool ready(unsigned object, const void* key, int bytes, const Kind& k, unsigned short layout, int flags) { // the same parts of the key for the same stages as the client takes
    settle(); unsigned full[8] = {}; int n = *g_prefix; if (*g_force || n < 0 || n % 4 || bytes < 0 || n + bytes > 32) return false; memcpy(full, g_first, n); memcpy((char*)full + n, key, bytes); char** stage = (*g_objects)[object]; bool all = true;
    if (!stage[0] || !(((unsigned*)(stage[0] + 0x38))[n / 4 + k.word] & k.bit)) return false; // these know nothing of many at once
    for (int i = 0; i < 6; i++) { char* s = stage[i]; if (!s || (i == 3 && flags & 1) || (i == 4 && flags & 2)) continue; unsigned part[8]; for (int j = 0; j < 8; j++) part[j] = full[j] & ((unsigned*)(s + 0x38))[j];
        auto v = ((const char*(__attribute__((stdcall))*)(char*, const unsigned*))swlpad_instFind)(s, part); bool queued = *(volatile const char*)(v + 0x58) != 0, done = *(void* const volatile*)(v + 0x24) != 0; all &= done; // the client's entry for it, made if there is none
        if (g_want.look(v, queued, done, room())) { g_flight.object = object; g_flight.stage = i; memcpy(g_flight.key, part, sizeof part); *(const void* volatile*)(g_room + 0x80) = v; Ask a = {v, layout, 1, 0, 1}; ask(&a); } } // rank 1: the client's own have 2 and go first
    return all;
}
// At every place where one of the three chooses its shaders. at: what is on the stack: back, key, bytes, layout, 0, 1, flags. 0: leave, nothing is drawn yet
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_instReady(const unsigned* at, unsigned object) {
    int i = 0; while (i < g_sites && (unsigned)g_site[i].at + 5 != at[0]) i++; if (i == g_sites || g_checked >> i & 1) return 1; g_checked |= 1u << i; // once it was ready it stays so for this batch, and later things are drawn already
    auto& k = g_kind[g_now]; auto key = (const unsigned*)at[1]; if (!(key[k.word] & k.bit)) return 1; if (key[0] & k.own0 || key[k.ownWord] & k.own) return 0; g_joined = ready(object, key, (int)at[2], k, (unsigned short)at[3], (int)at[6]); return g_joined;
}
// Calls the client's function; 0 if we left it at one of those places. It holds nothing there that would have to be given back but its places in the list of constants, see below
__attribute__((naked)) static int attempt(Draw, void*, char**, int) { __asm__("pushl %ebp; pushl %ebx; pushl %esi; pushl %edi; movl 20(%esp),%eax; movl 24(%esp),%ecx; movl 28(%esp),%edx; movl 32(%esp),%ebx; movl %esp,_swlpad_instSp; pushl %ebx; pushl %edx; call *%eax; movl $1,%eax; _swlpad_instOut: movl $0,_swlpad_instSp; popl %edi; popl %esi; popl %ebx; popl %ebp; ret"); }
__attribute__((naked)) static void onSet() { __asm__(PATCH_IN "cmpl $0,_swlpad_instSp; je 1f; " PATCH_SAVE "movl %esp,%ecx; pushl 156(%ecx); addl $160,%ecx; pushl %ecx; call _swlpad_instReady; addl $8,%esp; testl %eax,%eax; " PATCH_LOAD "je 2f; 1: " PATCH_OUT "jmp *_swlpad_instSet; 2: " PATCH_OUT "movl _swlpad_instSp,%esp; xorl %eax,%eax; jmp _swlpad_instOut"); }
template <int K> __attribute__((thiscall, force_align_arg_pointer)) static void onDraw(void* self, char** a, int n) {
    patch::In in; Draw d = g_draw[K]; auto& s = g_sum[K]; s.things += n; if (n < g_kind[K].least) return d(self, a, n);
    if (K == 0 && *(unsigned*)(a[0] + 4) & 1u << 14) { s.single += n; return d(self, a, n); } // fading and seen from both sides: the client chooses twice for these, and the second one is never for many. So nothing is made for the first
    int used = *g_used; unsigned calls = *g_calls; g_now = K; g_joined = false; g_checked = 0; *g_mode = 1; int ok = attempt(d, self, a, n); *g_mode = 0;
    if (!ok) { *g_used = used; s.single += n; return d(self, a, n); } if (g_joined) { s.joined += n; s.saved += n - (*g_calls - calls); }
}
static void* const g_on[KINDS] = {(void*)onDraw<0>, (void*)onDraw<1>, (void*)onDraw<2>};
// Stands in for the compiler where the client calls it: for the one we have asked for, the lock is given back while it works, and one that fails is not tried a second time (that try would hold the lock). A piece of memory of its own that is never given back: a compiler at work may still return to it when this DLL is long gone.
static bool makeRoom() {
    if (g_room) return true; U8* b = (U8*)VirtualAlloc(0, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE); if (!b) return false; int n = 0; auto op = [&](std::initializer_list<int> l) { for (int v : l) b[n++] = (U8)v; }; auto abs = [&](const void* p) { memcpy(b + n, &p, 4); n += 4; }; void **ours = (void**)(b + 0x80), **back = ours + 1, **compiler = ours + 2, **leave = ours + 3, **enter = ours + 4;
    HMODULE k = GetModuleHandleA("ntdll.dll"); *compiler = *(void**)g_real; *leave = (void*)GetProcAddress(k, "RtlLeaveCriticalSection"); *enter = (void*)GetProcAddress(k, "RtlEnterCriticalSection"); if (!*leave || !*enter) { VirtualFree(b, 0, MEM_RELEASE); return false; }
    op({0x8B, 0x45, 0x0C, 0x3B, 0x05}); abs(ours); op({0x75, 0}); int j1 = n; op({0x83, 0x3D}); abs((char*)g_lock + 8); op({1, 0x75, 0}); int j2 = n; // the client's function has its shader at ebp + 12. Another one, or the lock taken more than once: as always
    op({0x68}); abs(g_lock); op({0xFF, 0x15}); abs(leave); op({0x8F, 0x05}); abs(back); op({0xFF, 0x15}); abs(compiler); op({0x50, 0x68}); abs(g_lock); op({0xFF, 0x15}); abs(enter); op({0x58, 0x85, 0xC0, 0x79, 5, 0xB8, 0x0E, 0, 7, 0x80, 0xFF, 0x35}); abs(back); op({0xC3}); // only one of ours is made at a time, so one place for the way back is enough
    b[j1 - 1] = (U8)(n - j1); b[j2 - 1] = (U8)(n - j2); op({0xFF, 0x25}); abs(compiler); *(void**)(b + 0xA0) = b; FlushInstructionCache(GetCurrentProcess(), b, 4096); g_room = b; return true;
}
static bool look() {
    using namespace patch; HMODULE m = client(); // the client's own way to set it, and a place that asks for it
    U8 *p = only(m, "55 8B EC 56 8B 75 08 39 35 ?? ?? ?? ?? 74 52 83 3D ?? ?? ?? ?? 02 7C 49 68 ?? ?? ?? ?? FF 15"), *q = only(m, "39 05 ?? ?? ?? ?? 75 09 39 45 0C 7E 04 B0 01 EB 02 32 C0"); if (!p || !q) return false; LONG* mode = *(LONG**)(p + 9); if (mode != *(LONG**)(q + 2) || !inside(mode) || !inside(*(LONG**)(p + 17))) return false;
    // choosing shaders, its look at one stage, the short way to it that one of the three takes; compiling; the list of constants in use; a drawing call; saving, with its limit
    U8 *set = only(m, "55 8B EC 81 EC 34 01 00 00 53 8B 5D 0C 56 57 8B F0 B0 52 8D 7D A0 E8"), *stage = only(m, "55 8B EC 83 EC 0C 53 8B 5D 10 56 57 8B F8 85 FF 75 19 6A 01 68 95 04 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 8B 45 08 50 57 E8 ?? ?? ?? ?? 8B F0 83 7E 24 00"),
       *way = only(m, "55 8B EC 83 EC 24 F3 0F 7E 01 33 C0 89 45 E8 89 45 EC 89 45 F0 89 45 F4 89 45 F8 8B 41 08 8B 4D 10 51 6A 01 89 45 E4 8B 45 0C 52 50 8B 45 08 6A 0C 8D 4D DC 51 66 0F D6 45 DC E8 ?? ?? ?? ?? 8B E5 5D C2 0C 00"), *comp = only(m, "55 8B EC B8 DC 2C 00 00 E8 ?? ?? ?? ?? 53 56 57 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 8B 7D 0C 8B 5F 20 33 F6 3B DE"),
       *cb = only(m, "83 C0 0F C1 E8 04 3D 00 10 00 00 72 03 33 C0 C3 8B 15 ?? ?? ?? ?? C1 E8 03 56 8D 14 95 ?? ?? ?? ??"), *one = only(m, "55 8B EC 33 C9 3B 05 ?? ?? ?? ?? A3 ?? ?? ?? ?? 0F 94 C1 33 D2 49 81 E1 00 80 00 00 09 0D ?? ?? ?? ?? 3B 05 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 0F 94 C2 FF 05 ?? ?? ?? ?? B8 AB AA AA AA 4A 33 D1 81 E2 00 80 00 00 33 CA 89 0D ?? ?? ?? ?? 8B CF 0F AF CE");
    if (!set || !stage || !way || !comp || !cb || !one || !only(m, "55 8B EC 83 E4 F8 81 EC 3C 01 00 00 53 8B D9 81 7B 1C E8 03 00 00 56 57")) return false;
    if (!same(set + 0x40, "A1 ?? ?? ?? ?? 8D 34 B0") || !same(set + 0x9B, "8B 3D ?? ?? ?? ?? 8D 0C") || !same(set + 0xC1, "57 8D 95 78 FF FF FF 68") || !same(set + 0x727, "80 3D ?? ?? ?? ?? 00 0F 84") || !same(stage + 0x95, "8D 7D F4 E8") || !same(comp + 0x356, "50 FF D2 50 8B 45 E4 50 FF 15 ?? ?? ?? ?? 8D 75") || !same(comp + 0x3AB, "3D 0E 00 07 80 0F 84")) return false;
    U8 *f = target(stage + 0x30), *a = target(stage + 0x98); if (!f || !a || target(way + 0x3A) != set || !same(f, "55 8B EC 83 EC 0C 53 8B 5D 0C 56 57 8B 7D 08 8B 77 78") || !same(a, "56 8B 37 80 7E 58 00 75 26") || !same(a + 0x2F, "BE")) return false;
    g_objects = *(char*****)(set + 0x41); g_prefix = *(int**)(set + 0x9D); g_first = *(const char**)(set + 0xC9); g_force = *(volatile char**)(set + 0x729); g_used = *(int**)(cb + 18); g_calls = *(int**)(one + 0x33); g_shaders = *(const char**)(a + 0x30); g_lock = *(void**)(comp + 0x11); g_compile = comp + 0x360; g_real = *(void**)g_compile;
    for (const void* v : {(const void*)g_objects, (const void*)g_prefix, (const void*)g_first, (const void*)g_force, (const void*)g_used, (const void*)g_calls, (const void*)g_shaders, (const void*)g_lock, (const void*)g_real}) if (!inside(v)) return false;
    swlpad_instSet = set; swlpad_instFind = f; swlpad_instAsk = a; g_sites = 0; auto site = [&](U8* at) { if (g_sites < SITES) g_site[g_sites] = {at, (void*)onSet, set}; g_sites++; }; static const int len[KINDS] = {0x118C, 0xCCD, 0x6C3}, places[KINDS] = {3, 1, 1};
    for (int k = 0; k < KINDS; k++) { void** t = vtable(m, g_kind[k].cls); if (!t || !code(t[5], len[k])) return false; U8* b = (U8*)t[5]; g_slot[k] = t + 5; g_draw[k] = (Draw)b; if (!same(b, "55 8B EC 83 E4") || !same(b + len[k] - 3, "C2 08 00")) return false; bool asks = false; int n = 0; // it begins and ends as expected, asks for the switch, and chooses shaders that often
        for (U8* c = b; c < b + len[k] - 5; c++) { if ((*c == 0x39 || *c == 0x83) && *(LONG**)(c + 2) == mode) asks = true; if (*c == 0xE8) { U8* to = target(c); if (to == set) site(c), n++; if (to == way) site(way + 0x3A), n++; } } if (!asks || n != places[k]) return false; }
    g_mode = mode; g_level = *(LONG**)(p + 17); return g_sites == SITES;
}
static bool can(char* why, int size) { static bool looked, found; if (!looked) { looked = true; found = look() && frame::find(); } snprintf(why, size, found ? "the client has it, unused" : NOT_FOUND); return found; }
static bool put(void* at, void* to, void* was) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; bool ok = InterlockedCompareExchangePointer((void**)at, to, was) == was; VirtualProtect(at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 4); return ok; }
static bool off() { // first nobody begins a batch of ours any more, then the places inside: a batch under way must still find them
    bool ok = true; for (int k = 0; k < KINDS; k++) if (*g_slot[k] == g_on[k]) ok = put(g_slot[k], (void*)g_draw[k], g_on[k]) && ok; if (!patch::quiet()) return false; for (int i = 0; i < g_sites; i++) patch::undo(g_site[i]); if (g_room && *(void**)g_compile == g_room + 0xA0) ok = put(g_compile, g_real, g_room + 0xA0) && ok; return patch::quiet() && ok;
}
static bool set(bool on) {
    if (!on) { bool ok = off(); return frame::drop() && ok; }
    if (*g_mode || (*g_level && *g_level < 2)) return false; if (!makeRoom() || !frame::hold()) return false; memset(g_sum, 0, sizeof g_sum); memset(g_then, 0, sizeof g_then); g_frames = frame::g_count; if (!g_since) g_since = g_frames ? g_frames : 1; // below that level the graphics card cannot; the client's own way refuses, too
    bool ok = put(g_compile, g_room + 0xA0, g_real); for (int i = 0; i < g_sites; i++) ok = ok && patch::lead(g_site[i]); for (int k = 0; k < KINDS; k++) ok = ok && put(g_slot[k], g_on[k], (void*)g_draw[k]); if (!ok) { off(); frame::drop(); } return ok;
}
static bool soon(char* o, int size) { // too soon to compare?
    if (!g_since) { snprintf(o, size, "its shaders are made only while it is on. Switch it on, play some minutes in this area, then compare"); return true; } int n = g_want.here(LATELY); LONG f = frame::g_count - g_since;
    if (f < LATELY) { snprintf(o, size, "it has only just been switched on. Play some minutes in this area, then compare"); return true; } if (n <= 20 || *(const volatile int*)(g_shaders + 0x1C) >= MOST) return false; snprintf(o, size, "%d shaders for this area are still to be made, one at a time. Stay some minutes, /perf shows how many are left", n); return true;
}
static int tell(char* o, int size) { // since the last time, a frame. The render thread counts on while we read
    LONG f = frame::g_count; int n = f - g_frames; if (n < 1) return snprintf(o, size, "no frame yet"); g_frames = f; int at = 0; unsigned saved = 0;
    for (int k = 0; k < KINDS; k++) { Sum s = g_sum[k], &t = g_then[k]; saved += s.saved - t.saved; at += snprintf(o + at, size - at, "%s %u, joined %u, could but stay single %u; ", g_kind[k].name, (s.things - t.things) / n, (s.joined - t.joined) / n, (s.single - t.single) / n); t = s; if (at >= size) return size - 1; }
    return at + snprintf(o + at, size - at, "calls saved %u a frame; shaders ready %d, waiting %d (%d of them here), failed %d%s", saved / n, g_want.finished, g_want.waiting, g_want.here(LATELY), g_want.failed, *(const volatile int*)(g_shaders + 0x1C) >= MOST ? ", no more before a restart" : "");
}
} }
