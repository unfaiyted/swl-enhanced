// points: when a mesh has been read, a loader makes a small picture out of its points (place and normal of each, for light at the points) and holds the client's one lock for all drawing from the first point to the last, though only the last step, making the texture, needs it. As long as it does, the thread that draws and the main thread wait if they want the lock.
// With this the loader takes the lock only for the texture. The picture is the same to the byte.
//  - Two places in 0xCE7E90: where it enters the lock (a call through the client's table of imports; ours stands in for the table at this one place) and where it calls for the texture. The first is passed over and noted for this thread, the second enters if the first was passed over. Both ways out leave the lock, as ever.
//  - What the loader works on meanwhile is its own (docs/client/models.md, 2): the mesh is not in any list yet, the points are a buffer of its own, the store of point orders has a lock of its own, and what the format of the points says was read without this lock already.
//  - A thread between the two places counts as inside, so the second stays ours until nobody is there. Otherwise somebody would leave a lock he never entered. It waits there for the lock, up to a whole picture, so this is a count of its own: every other switch waits for patch::g_in when it goes off.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_pointsWas, *swlpad_pointsOn, **swlpad_pointsSlot; volatile LONG swlpad_pointsIn; } // In: threads on their way from the first place to the second, and those at the second
namespace tweak { namespace points {
using patch::U8; static U8* g_enter; static LONG g_table; static void* g_ours; static patch::Call g_make; static CRITICAL_SECTION* g_lock; static LONG* g_depth; static DWORD *g_owner, g_tls = TLS_OUT_OF_INDEXES; // g_enter: one before the place of the address, as patch::write counts
static volatile unsigned g_n; static volatile long long g_spared, g_longest; // written with the client's lock held
static unsigned tick() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.LowPart | 1; } // never 0: that says that the lock was entered as ever
extern "C" { __attribute__((used, force_align_arg_pointer)) int swlpad_pointsPass() { return TlsSetValue(g_tls, (void*)tick()); }
__attribute__((used, force_align_arg_pointer)) void swlpad_pointsTake() {
    unsigned from = (unsigned)TlsGetValue(g_tls); if (!from) return; TlsSetValue(g_tls, 0); unsigned took = tick() - from; ((void (WINAPI*)(CRITICAL_SECTION*))*swlpad_pointsSlot)(g_lock); if (++*g_depth == 1) *g_owner = GetCurrentThreadId(); // as the client does it
    g_n = g_n + 1; g_spared = g_spared + took; if (took > g_longest) g_longest = took; InterlockedDecrement(&swlpad_pointsIn); } }
__attribute__((naked)) static void onEnter() { __asm__("lock; incl _swlpad_pointsIn; call _swlpad_pointsPass; testl %eax,%eax; jz 1f; addl $8,%esp; jmp *_swlpad_pointsOn; 1: lock; decl _swlpad_pointsIn; movl _swlpad_pointsSlot,%eax; jmp *(%eax)"); } // passed over: also what the client counts after entering, up to where the work begins. It expects no register to be kept but those a function of Windows keeps
__attribute__((naked)) static void onMake() { __asm__("lock; incl _swlpad_pointsIn; " PATCH_SAVE "call _swlpad_pointsTake; " PATCH_LOAD "lock; decl _swlpad_pointsIn; jmp *_swlpad_pointsWas"); } // counts itself too: after swlpad_pointsTake the count of the way here is gone, and there is still work of ours to do
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* a = only(m, "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 40 A3 ?? ?? ?? ?? 83 F8 01 75 0B FF 15 ?? ?? ?? ?? A3 ?? ?? ?? ?? 8B 75 08 8B 86 20 07 00 00 0F AF 86 24 07 00 00"); // enter, count, and the work begins
        U8* b = only(m, "8D 96 34 07 00 00 89 4C 24 58 8B 48 38 52 53 8D 44 24 60 89 BC 24 84 00 00 00 89 7C 24 70 C7 44 24 68 01 00 00 00 89 BC 24 80 00 00 00 89 7C 24 7C 89 7C 24 78 E8 ?? ?? ?? ?? 53 89 44 24 18 E8 ?? ?? ?? ?? 83 C4 04"); U8 *call = b ? b + 53 : 0, *f = b ? target(call) : 0; // the texture, straight after the work
        ok = a && f && b > a && b - a < 0x400 && *(void**)(a + 12) == *(void**)(a + 18) && inside(*(void**)(a + 1), sizeof *g_lock) && inside(*(void**)(a + 7)) && inside(*(void**)(a + 12)) && inside(*(void**)(a + 34)) && same(f, "55 8B EC 83 EC 44 53 56 57 8B F8");
        U8* out = ok ? call + 0xE4 : 0; ok = out && same(out, "FF 0D ?? ?? ?? ?? 75 06 89 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D3") && *(void**)(out + 2) == *(void**)(a + 12) && *(void**)(out + 15) == *(void**)(a + 1); // and out again
        if (ok) { g_enter = a + 6; g_table = *(LONG*)(a + 7); g_ours = (void*)onEnter; g_lock = *(CRITICAL_SECTION**)(a + 1); g_depth = *(LONG**)(a + 12); g_owner = *(DWORD**)(a + 34); swlpad_pointsSlot = *(void***)(a + 7); swlpad_pointsOn = a + 38; swlpad_pointsWas = f; g_make = {call, (void*)onMake, f}; } }
    snprintf(why, size, "%s", ok ? "the place where points are converted was found" : NOT_FOUND); return ok;
}
static bool idle() { for (int i = 0; i < 80 && swlpad_pointsIn; i++) Sleep(50); return patch::quiet(swlpad_pointsIn); } // no new ones pass over the first place when this is asked, so only one wait for the lock is waited for
static bool set(bool on) {
    using namespace patch; if (on) { if (g_tls == TLS_OUT_OF_INDEXES && (g_tls = TlsAlloc()) == TLS_OUT_OF_INDEXES) return false; g_n = 0; g_spared = g_longest = 0; if (lead(g_make) && write(g_enter, (LONG)&g_ours)) return true; set(false); return false; } // first the way in, then the reason to need it
    if (*(LONG*)(g_enter + 1) == (LONG)&g_ours && !write(g_enter, g_table)) { g_led = true; return false; } if (!idle()) return false; // somebody is still on his way to the second place: it stays ours, and so do we
    bool ok = undo(g_make); ok = idle() && ok; if (ok) { TlsFree(g_tls); g_tls = TLS_OUT_OF_INDEXES; } return ok;
}
static int tell(char* o, int size) { LARGE_INTEGER f; QueryPerformanceFrequency(&f); double ms = f.QuadPart / 1e3; unsigned n = g_n; double all = g_spared / ms, most = g_longest / ms; g_n = 0; g_spared = g_longest = 0; return snprintf(o, size, "%u parts of meshes converted without the lock for drawing, %.2f ms in all, longest %.3f ms", n, all, most); } // since the last time
} }
