// scratch: the client has three working areas of 2 MB for light, shadow, grass, water and for unpacking textures. If all three are taken, the next thread stands still until one comes back, also the render thread behind loaders that hold theirs while they read from the disk.
// The client's log says so each time ("Out of scratch memories"), several hundred times in a long evening. With this it gets one of four more instead. They are marked as "from VirtualAlloc", which the client knows and gives back with VirtualFree; there we take them back.
#pragma once
extern "C" { void* swlpad_scratchWas; }
namespace tweak { namespace scratch {
enum { MORE = 4, SIZE = 2 << 20 }; struct Head { LONG taken, kind; }; static struct { Head* at; volatile LONG state; } g_block[MORE]; static volatile LONG g_given, g_refused, g_out, g_most;
typedef BOOL (WINAPI *Free)(void*, SIZE_T, DWORD); static Free g_free; static void** g_slot; static patch::Call g_call;
extern "C" __attribute__((used, force_align_arg_pointer)) void* swlpad_scratchTake() {
    for (auto& b : g_block) if (InterlockedCompareExchange(&b.state, stutter::USED, stutter::FREE) == stutter::FREE) { b.at->taken = 1; b.at->kind = 1; InterlockedIncrement(&g_given); LONG n = InterlockedIncrement(&g_out), m = g_most; if (n > m) InterlockedCompareExchange(&g_most, n, m); return (char*)b.at + 16; } InterlockedIncrement(&g_refused); return 0;
}
// Stands where the client writes "Out of scratch memories" and then waits. Ours: leave its function with a block as if one had been free. None left: write and wait as before (eax holds the text).
__attribute__((naked)) static void onEmpty() { __asm__(PATCH_IN "pushl %eax; call _swlpad_scratchTake; testl %eax,%eax; je 1f; addl $16,%esp; popl %edi; popl %esi; " PATCH_OUT "movl %ebp,%esp; popl %ebp; ret; 1: popl %eax; " PATCH_OUT "jmp *_swlpad_scratchWas"); }
static BOOL WINAPI onFree(void* p, SIZE_T size, DWORD how) {
    patch::In in; if (how == MEM_RELEASE && p) for (auto& b : g_block) if (p == b.at && b.state == stutter::USED) { InterlockedDecrement(&g_out); InterlockedExchange(&b.state, stutter::FREE); return TRUE; } return g_free(p, size, how);
}
static bool slot(void* v) { DWORD o; if (!VirtualProtect(g_slot, 4, PAGE_READWRITE, &o)) return false; InterlockedExchangePointer(g_slot, v); VirtualProtect(g_slot, 4, o, &o); return true; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* p = only(m, "55 8B EC 51 80 3D ?? ?? ?? ?? 00 56 57 75 19 6A 01 68 91 00 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 A1 ?? ?? ?? ?? 8B 35 ?? ?? ?? ?? 6A 00 50 FF D6 3D 02 01 00 00 75 49 80 3D ?? ?? ?? ?? 00 74 35 83 3D ?? ?? ?? ?? 00 74 18 68 ?? ?? ?? ?? 6A 03 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 0C 84 C0 74 14 68 ?? ?? ?? ?? 6A 03 B8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 08 8B 0D ?? ?? ?? ?? 6A FF 51 FF D6");
        U8* q = only(m, "8B 46 F4 83 C6 F0 83 E8 00 74 45 48 74 2F 48 74 1E 6A 01 68 F6 00 00 00"); // gives one back: by its kind
        if (p && q && same(q + 0x3D, "68 00 80 00 00 6A 00 56 FF 15 ?? ?? ?? ?? 5E 8B E5 5D C3")) { g_slot = *(void***)(q + 0x47); U8* c = p + 0x75; U8* f = target(c); ok = f && inside(g_slot) && !strncmp(*(char**)(c - 4), "Out of scratch memories", 23); if (ok) { g_call = {c, (void*)onEmpty, f}; swlpad_scratchWas = f; } } }
    snprintf(why, size, ok ? "the wait was found" : "this client is not as expected"); return ok;
}
static void drop() { for (auto& b : g_block) { if (b.state == stutter::FREE) VirtualFree(b.at, 0, MEM_RELEASE); b.state = stutter::NONE; b.at = 0; } g_out = 0; } // one the client still has goes back to Windows when the client frees it
static bool set(bool on) {
    using namespace patch; if (on) { g_given = g_refused = g_most = 0; for (auto& b : g_block) { b.at = (Head*)VirtualAlloc(0, SIZE, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); b.state = b.at ? stutter::FREE : stutter::NONE; } // costs memory only once it is written to
        g_free = (Free)*g_slot; if (g_block[0].at && slot((void*)onFree)) { if (lead(g_call)) return true; slot((void*)g_free); quiet(); } drop(); return false; }
    undo(g_call); bool ok = quiet(); if (*g_slot == (void*)onFree) ok = slot((void*)g_free) && ok; ok = quiet() && ok; if (ok) drop(); return ok;
}
static int tell(char* o, int size) { return snprintf(o, size, "waits spared %ld, still waited %ld, most at once %ld", g_given, g_refused, g_most); }
} }
