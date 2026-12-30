// Two places in the client: where its camera shakes, and where the result of an ability is shown, which is when the blow lands. Only looked at: nothing of the client is changed but the ways to our two functions, and those only while their settings are on. Findings and addresses: docs/client/feel.md
// Both run on the client's main thread, and keep nothing of the client's.
#pragma once
#include "patch.h"
namespace site {
typedef void (*OnShake)(int power, float length, float fade, float share); typedef void (*OnBlow)(float amount, bool critical); static OnShake g_onShake; static OnBlow g_onBlow;
template <class T> static T& at(char* p, int o) { return *(T*)(p + o); }
// ---- the shake: the first function of its class, once a frame while the camera is placed ----
typedef bool(__thiscall* Shake)(char*, float, float*, float*); static void** g_slot; static Shake g_shakeWas; static void* g_far; static float g_left;
__attribute__((noinline)) static float far_(char* me, float* pos) { // the client's own: how much is left at this distance. It wants the shake in edi and answers in xmm0
    float v; void* f = g_far; __asm__ volatile("pushl %%ebp; movl %%esp,%%ebp; andl $-16,%%esp; subl $12,%%esp; pushl %%ecx; call *%%eax; movl %%ebp,%%esp; popl %%ebp" : "=Yz"(v), "+a"(f), "+c"(pos) : "D"(me) : "edx", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7", "memory", "cc"); return v;
}
__attribute__((force_align_arg_pointer)) static bool __fastcall ourShake(char* me, void*, float step, float* pos, float* turn) {
    patch::In in; bool on = g_shakeWas(me, step, pos, turn); float left = on ? at<float>(me, 0x18) : 0; bool news = left > g_left + .0005f; g_left = left; // the time that is left only grows when a new one begins
    if (news && g_onShake) { float power = at<float>(me, 0x24); g_onShake(at<int>(me, 0x70), left, at<float>(me, 0x1C), far_(me, pos) * (power < 0 ? 0 : power > 1 ? 1 : power)); } return on;
}
static bool poke(void** p, void* v) { DWORD o; if (!VirtualProtect(p, 4, PAGE_READWRITE, &o)) return false; InterlockedExchangePointer(p, v); VirtualProtect(p, 4, o, &o); return true; }
static bool findShake(HMODULE m) {
    using namespace patch; void** t = vtable(m, ".?AVShakeCameraEffect_c@@"); if (!t) return false; U8* f = (U8*)t[0]; if (!code(f, 0x440) || !same(f, "55 8B EC 83 E4 F0 83 EC 54 53 56 57 8B F9 8B 07 8B 50 04 FF D2 84 C0 0F 84 ?? ?? ?? ?? F3 0F 10 47 18 F3 0F 5C 45 08")) return false;
    U8* d = target(f + 0x72); if (!same(f + 0x5C, "F3 0F 5E C1") || !same(f + 0x6E, "8B 75 0C 56 E8") || !same(f + 0xA9, "39 5F 70") || !d || !code(d, 0xF8) || !same(d, "55 8B EC 83 E4 F0 83 EC 18 8B 47 08 8B 4F 04 F3 0F 10 05") || !same(d + 0xF5, "C2 04 00")) return false;
    g_slot = t; g_shakeWas = (Shake)f; g_far = d; return true;
}
// ---- the blow: one function shows a result, and is called from three places: all that was put aside when the ability lands, and two for what comes later ----
extern "C" { void* swlpad_blowWas; } static patch::Call g_calls[3];
extern "C" __attribute__((force_align_arg_pointer)) void __cdecl swlpad_blow(char* ability, char* result) {
    char* who = at<char*>(ability, 0x34); if (!who || !at<bool>(who, 0x32B)) return; // yours
    int kind = at<int>(result, 12); float v = at<float>(result, 0); if ((kind != 0 && kind != 1 && kind != 8) || !(v > 0)) return; // these three take health
    if (at<unsigned>(result, 0x40) == at<unsigned>(who, 4) && at<unsigned>(result, 0x44) == at<unsigned>(who, 8)) return; if (g_onBlow) g_onBlow(v, at<bool>(result, 0x15)); // not at yourself
}
__attribute__((naked)) static void onBlow() { __asm__(PATCH_IN PATCH_SAVE "pushl %eax; pushl %ecx; call _swlpad_blow; leal 8(%esp),%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_blowWas"); }
static bool findBlow(HMODULE m) {
    using namespace patch; U8 *all = only(m, "8B 4D 08 51 8B C6 8B CF E8 ?? ?? ?? ?? 83 C6 48 3B F3 75 EC"), *shot = only(m, "8B 45 0C 6A 13 8B CB E8 ?? ?? ?? ?? FF 4F 0C"), *late = only(m, "6A 13 8B C7 8B CB E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C2 08 00"); if (!all || !shot || !late) return false;
    U8* f = target(all + 8); if (!f || target(shot + 7) != f || target(late + 6) != f || !code(f, 0x1E0) || !same(f, "55 8B EC 83 E4 F8 83 EC 14 53 56 57 8B F8 8B F1 8B 86 40 01 00 00 50 8B 46 34 8D 5F 40 53 83 C0 04 57 E8") || !same(f + 0x27, "8B 47 0C 83 C4 0C 83 F8 03")) return false;
    if (!only(m, "80 7E 15 00 0F 84 ?? ?? ?? ?? F6 05") || !only(m, "80 BB 12 02 00 00 00 75 17 81 C3 20 01 00 00 53 8B C7 E8")) return false; // a critical one; and what has not landed is put aside
    if (!only(m, "81 78 04 50 C3 00 00 56 8B F1 0F 85 ?? ?? ?? ?? 80 B8 2B 03 00 00 00")) return false; // your own character
    swlpad_blowWas = f; g_calls[0] = {all + 8, (void*)onBlow, f}; g_calls[1] = {shot + 7, (void*)onBlow, f}; g_calls[2] = {late + 6, (void*)onBlow, f}; return true;
}
static bool stop() { // false: our code must stay in memory
    bool ok = true; if (g_slot) { if (*g_slot == (void*)ourShake) ok = poke(g_slot, (void*)g_shakeWas); else if (*g_slot != (void*)g_shakeWas) ok = false; } for (auto& c : g_calls) if (c.at) ok &= patch::undo(c); g_onShake = 0; g_onBlow = 0; return patch::quiet() && ok;
}
static bool startShake(HMODULE m, OnShake f) { if (!findShake(m)) return false; g_left = 1e9f; g_onShake = f; return poke(g_slot, (void*)ourShake); } // one that is already going on is not news
static bool startBlow(HMODULE m, OnBlow f) { if (!findBlow(m)) return false; g_onBlow = f; for (auto& c : g_calls) if (!patch::lead(c)) return false; return true; }
}
