// The game's own /follow, watched from inside. The client keeps whom you follow in your character's body (+0x1F0 kind, +0x1F4 number) and asks once a frame whether there is anybody; that one question goes through here.
// All this can do: read, say "not now" (you stand), and forget whom you follow, exactly as the client does itself when you press a key to walk. No position, speed or heading is written, and no key is sent. See docs/follow.md.
#pragma once
#include "patch.h"
#include "follow.h"
extern "C" { void* swlpad_followWas; char* volatile swlpad_followBody; }
namespace trail {
struct Id { unsigned kind, number; }; static const unsigned PLAYER = 0xC350;
struct Now { unsigned steps; bool going; Id who; float x, y, z, dist; };
static patch::Call g_call; static bool g_on; static void* g_lookup; static char** g_nobody; static SRWLOCK g_lock = SRWLOCK_INIT; static Now g_now; static follow::Rest g_rest;
static volatile float g_want = 3; static volatile bool g_stop; // g_stop: forget them, at the next question
static char* who(Id* id) { // the client's list of everybody it knows
    char* out = 0; void* a = id; __asm__ volatile("pushl %[o]; call *%[f]" : "+a"(a) : [o] "r"(&out), [f] "m"(g_lookup) : "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return !out || out == *g_nobody ? 0 : *(char**)(out + 0x14);
}
extern "C" __attribute__((force_align_arg_pointer, used)) int __cdecl swlpad_follow(char* v) { // on the client's thread; what it returns is the answer to "do you follow somebody?"
    Id* id = (Id*)(v + 0x1F0); const float* p = (float*)(v + 0x38); AcquireSRWLockExclusive(&g_lock); int go = 0;
    if (g_stop && id->kind) *id = {0, 0};
    if (!id->kind) { swlpad_followBody = 0; g_now.going = false; g_stop = false; }
    else {
        if (swlpad_followBody != v) g_rest.on = false; swlpad_followBody = v; char* c = id->kind == PLAYER ? who(id) : 0; char* b = c ? *(char**)(c + 0x20) : 0; float dist = -1; if (b) { const float* q = (float*)(b + 0x38); float x = q[0] - p[0], y = q[1] - p[1], z = q[2] - p[2]; dist = sqrtf(x * x + y * y + z * z); }
        g_now = {g_now.steps + 1, true, *id, p[0], p[1], p[2], dist}; go = !g_rest.stands(dist, g_want); // not known: the client itself ends it
    }
    ReleaseSRWLockExclusive(&g_lock); return go;
}
// eax: the body. Nearly all of them follow nobody and go straight on
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "cmpl $0,0x1F0(%eax); jne 1f; cmpl %eax,_swlpad_followBody; je 1f; " PATCH_OUT "jmp *_swlpad_followWas; 1: " PATCH_SAVE "pushl %eax; call _swlpad_follow; addl $4,%esp; movl %eax,156(%esp); " PATCH_LOAD PATCH_OUT "ret"); }
static float at(const patch::U8* p) { const float* f = *(float**)p; return patch::inside(f) ? *f : 0; }
static bool find(HMODULE m) {
    using namespace patch; U8* cmd = only(m, "8B 43 20 8B 4C 24 18 8B 11 89 90 F0 01 00 00 8B 49 04 89 88 F4 01 00 00"); // what /follow writes, and where
    U8* step = only(m, "55 8B EC 83 E4 F0 8B 86 10 01 00 00 81 EC 98 00 00 00 83 38 01 53 57 74 3A"); if (!cmd || !step || !inside(step, 0x100)) return false; // the walking itself
    U8* q = step + 0x53; if (!same(q, "81 BE F0 01 00 00 50 C3 00 00 75 BA 8D 44 24 2C 50 8D 86 F0 01 00 00 E8 ?? ?? ?? ?? 8B 44 24 2C 3B 05 ?? ?? ?? ?? 74 9E 8B 58 14 85 DB 74 97 8B 43 20 F3 0F 10 40 40 0F 16 40 38")) return false;
    if (!same(step + 0xC9, "0F 2F 05") || !same(step + 0xEE, "F3 0F 10 05") || at(step + 0xCC) != 625 || at(step + 0xF2) != 6.25f) return false; // 25 m and 2.5 m, squared
    U8 *look = target(q + 23), **none = *(U8***)(q + 34); U8* ask = only(m, "8B C6 E8 ?? ?? ?? ?? 84 C0 74 05 E8 ?? ?? ?? ?? F3 0F"); if (!look || !inside(none) || !ask || target(ask + 11) != step) return false;
    U8* was = target(ask + 2); if (!was || !same(was, "BA 01 00 00 00 33 C9 84 15") || !same(was + 0x28, "39 B0 F4 01 00 00") || !same(was + 0x36, "39 B0 F0 01 00 00")) return false;
    g_lookup = look; g_nobody = (char**)none; g_call = {ask + 2, (void*)onAsk, was}; swlpad_followWas = was; return true;
}
static bool start() { return g_on = find(GetModuleHandleA(0)) && patch::lead(g_call); }
static Now now() { AcquireSRWLockShared(&g_lock); Now n = g_now; ReleaseSRWLockShared(&g_lock); return n; }
static void end() { AcquireSRWLockExclusive(&g_lock); if (g_now.going) g_stop = true; ReleaseSRWLockExclusive(&g_lock); }
static bool stop() { if (g_on) patch::undo(g_call); g_on = false; return patch::quiet(); }
}
