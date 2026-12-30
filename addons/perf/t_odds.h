// odds: two small things on the drawing thread, too small for a switch each. See docs/client/open-finds.md.
//  - For every state of drawing the client looks through 84, 56 and 40 bytes, twice, for one that is 0 or 255, four bytes at a time (0xDC24D0). Here sixteen at a time, the same answer. One of the six calls stays the client's: its address lies across two lines of the cache and could not be changed in one go.
//  - Each question to NVIDIA's library begins by looking the library up by its name (0x14F78F0). Here the answer is kept, and the library held for good, so that it cannot go. Without such a card there is nothing to win.
// The few instructions for that lie in a page of their own, which stays when this DLL goes. So nobody has to be counted in and out, which would cost more than there is to win.
#pragma once
extern "C" { void swlpad_oddFind(); void swlpad_oddFindEnd(); void swlpad_oddName(); void swlpad_oddNameEnd(); }
__asm__(".text\n.globl _swlpad_oddFind\n_swlpad_oddFind: movl 12(%esp),%ecx; cmpl $16,%ecx; jb 9f; incl 0x11111111; movl 4(%esp),%edx; subl $32,%esp; movups %xmm0,(%esp); movups %xmm1,16(%esp); movd 40(%esp),%xmm1; punpcklbw %xmm1,%xmm1; pshuflw $0,%xmm1,%xmm1; pshufd $0,%xmm1,%xmm1; leal -16(%edx,%ecx),%ecx; "
    "1: cmpl %ecx,%edx; jae 2f; movdqu (%edx),%xmm0; pcmpeqb %xmm1,%xmm0; pmovmskb %xmm0,%eax; testl %eax,%eax; jne 3f; addl $16,%edx; jmp 1b; 2: movl %ecx,%edx; movdqu (%edx),%xmm0; pcmpeqb %xmm1,%xmm0; pmovmskb %xmm0,%eax; testl %eax,%eax; je 4f; 3: bsfl %eax,%eax; addl %edx,%eax; "
    "4: movups (%esp),%xmm0; movups 16(%esp),%xmm1; addl $32,%esp; ret; 9: jmp *0x22222222\n.globl _swlpad_oddFindEnd\n_swlpad_oddFindEnd:\n" // the client's own leaves the xmm registers alone, so this does too
    ".globl _swlpad_oddName\n_swlpad_oddName: movl 0x33333333,%eax; testl %eax,%eax; je 1f; incl 0x44444444; ret $4; 1: jmp *0x55555555\n.globl _swlpad_oddNameEnd\n_swlpad_oddNameEnd:\n");
namespace tweak { namespace odds {
using patch::U8; typedef void*(__cdecl* Find)(const void*, int, unsigned); enum { CALLS = 5, NAME = 128, DATA = 2048 };
static struct { volatile LONG finds, names; volatile HMODULE lib; void *find, *name, *place; }* g_d; static U8* g_page; // place: what the client's code reads in place of its import
static patch::Call g_call[CALLS]; static void** volatile* g_name; static void** g_import; static Find g_was, g_our; static HMODULE g_held; static bool g_on; static unsigned g_last; // g_last: the frame of the last tell
static void write(U8* to, void (*from)(), void (*end)(), std::initializer_list<void*> in) { memcpy(to, (void*)from, (U8*)end - (U8*)from); U8* last = to + ((U8*)end - (U8*)from); DWORD k = 0x11111111; if (from == swlpad_oddName) k *= 3; for (void* v : in) { for (U8* p = to; p + 4 <= last; p++) if (*(DWORD*)p == k) *(void**)p = v; k += 0x11111111; } }
static bool find() {
    using namespace patch; HMODULE m = client(); U8* p = only(m, "6A 54 51 8D 9F B0 00 00 00 53 E8 ?? ?? ?? ?? 83 C4 0C 6A 38 85 C0 0F 95 C1 8D B7 3C 01 00 00 6A 00 56 88 8F C4 01 00 00 E8 ?? ?? ?? ?? 83 C4 0C 85 C0 6A 28 8D 87 9C 01 00 00 0F 95 C2 6A 00 50 88 97 C5 01 00 00 E8");
    U8* n = only(m, "83 C0 01 A3 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 8B 4D 08 89 01 8B 55 08 83 3A 00 0F 85"); if (!p || !n) return false; int i = 0; U8* f = target(p + 0x0A); if (!f || !same(f, "8B 44 24 0C 53 85 C0 74 52 8B 54 24 08 33 DB 8A 5C 24 0C")) return false;
    for (int o : {0x0A, 0x46, 0x5E, 0x9C, 0xC5}) { U8* c = p + o; if (target(c) != f || ((DWORD)(c + 1) & 63) > 60) return false; g_call[i++] = {c, 0, f}; }
    U8* a = n + 15; if (((DWORD)a & 7) > 4 || !inside(*(void**)a) || strcmp(*(char**)(n + 9), "nvapi.dll")) return false; g_name = (void** volatile*)a; g_import = *(void***)a; g_was = (Find)f; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; char w[8]; ok = find() && asked::can(w, sizeof w); } snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok; }
static void tick() { if (g_on && !g_held) { HMODULE h = 0; if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_PIN, "nvapi.dll", &h) && h) { g_held = h; g_d->lib = h; } } } // it may be loaded later than we are. From then on it stays as long as the game runs, also when this goes off: somebody may just have been told where it is
static bool names(void** to) { DWORD o; if (!VirtualProtect((void*)g_name, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchangePointer((void* volatile*)g_name, to); VirtualProtect((void*)g_name, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), (void*)g_name, 4); return true; }
static bool set(bool on) {
    using namespace patch; if (on) {
        if (!g_page) { g_page = (U8*)VirtualAlloc(0, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE); if (!g_page) return false; g_d = (decltype(g_d))(g_page + DATA); g_d->find = (void*)g_was; g_d->place = g_page + NAME; g_our = (Find)(void*)g_page; write(g_page + NAME, swlpad_oddName, swlpad_oddNameEnd, {(void*)&g_d->lib, (void*)&g_d->names, &g_d->name}); write(g_page, swlpad_oddFind, swlpad_oddFindEnd, {(void*)&g_d->finds, &g_d->find}); FlushInstructionCache(GetCurrentProcess(), g_page, DATA); }
        g_d->name = *g_import; g_d->finds = g_d->names = 0; g_last = *asked::g_frame; bool ok = true; /* the page stays from last time: the address anew */ for (auto& c : g_call) { c.to = g_page; ok &= lead(c); } if (ok && names((void**)&g_d->place)) { g_on = true; tick(); return true; }
    }
    bool ok = names(g_import); for (auto& c : g_call) if (c.to) ok &= undo(c); g_on = false; return ok && !on;
}
static double each(Find f) { alignas(16) static U8 b[84]; memset(b, 7, sizeof b); LARGE_INTEGER q, t0, t1; QueryPerformanceFrequency(&q); double best = 1e9; static volatile unsigned sink; for (int r = 0; r < 15; r++) { QueryPerformanceCounter(&t0); for (int i = 0; i < 500; i++) { sink = sink + (f(b, 0, 84) != 0) + (f(b, 0, 40) != 0) + (f(b, 255, 84) != 0) + (f(b, 255, 56) != 0) + (f(b, 255, 40) != 0); } QueryPerformanceCounter(&t1); best = std::min(best, (t1.QuadPart - t0.QuadPart) * 1e9 / q.QuadPart / 2500); } return best; } // ns for one, nothing found and all in the cache
static double byName(void* f) { LARGE_INTEGER q, t0, t1; QueryPerformanceFrequency(&q); QueryPerformanceCounter(&t0); for (int i = 0; i < 1000; i++) ((HMODULE(WINAPI*)(const char*))f)("nvapi.dll"); QueryPerformanceCounter(&t1); return (t1.QuadPart - t0.QuadPart) * 1e6 / q.QuadPart; }
static int tell(char* o, int size) { // since the last time
    unsigned now = *asked::g_frame, frames = now > g_last ? now - g_last : 1; g_last = now; double finds = InterlockedExchange(&g_d->finds, 0) / (double)frames, names = InterlockedExchange(&g_d->names, 0) / (double)frames, was = each(g_was), our = each(g_our), look = g_held ? byName(g_d->name) : 0; g_d->finds = 0;
    return snprintf(o, size, "%.0f searches a frame, %.0f ns each instead of %.0f; %.0f names not looked up, %.0f ns each; together worth about %.3f ms a frame", finds, our, was, names, look, (finds * (was - our) + names * look) / 1e6);
}
} }
