// Before every draw the client makes sure that no texture is read that is being drawn into. For that it asks Direct3D which resource belongs to each texture view and to up to eight targets, with three calls each.
// The answer never changes while a view lives. Here the same check is made with the answers kept. An address can come back as another view only through its creation, and there it is forgotten.
#pragma once
#include <d3d11.h>
#include "draw.h"
namespace tweak { namespace views {
using patch::U8; static perf::Views g_map; static patch::Call g_call[3]; static ID3D11DeviceContext** g_ctx; static void** g_vt; static void* g_make[2]; static volatile LONG g_asked, g_missed;
static uintptr_t *g_bound[4], *g_next[4], **g_list; // targets bound now, targets wanted next, the end of the list of what is set later
static uintptr_t resource(uintptr_t v) { uintptr_t r; if (g_map.get(v, &r)) return r; g_missed = g_missed + 1; ID3D11Resource* o = 0; ((ID3D11View*)v)->GetResource(&o); o->Release(); g_map.put(v, (uintptr_t)o); return (uintptr_t)o; }
static uintptr_t target(uintptr_t* t) { return *t && *t != ~(uintptr_t)0 ? resource(*t) : 0; }
// One by one, and the compiler must leave it so: joined into one read of 16 bytes it has to wait for the four writes just before it (44% of the time in here went there).
static inline bool among(uintptr_t r, const uintptr_t* four) { for (int k = 0; k < 4; k++) { uintptr_t v = four[k]; __asm__("" : "+r"(v)); if (v == r) return true; } return false; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_drawViews(uintptr_t* in, uintptr_t* out, void*, int count, unsigned first, unsigned stage) {
    uintptr_t bound[4], next[4]; bool any = false, have = false; g_asked = g_asked + count;
    for (int i = 0; i < count; i++) { uintptr_t v = out[i] = in[i]; if (!v) continue; if (!any) { any = true; for (int k = 0; k < 4; k++) bound[k] = target(g_bound[k]); } uintptr_t r = resource(v); if (!among(r, bound)) continue;
        if (!have) { have = true; for (int k = 0; k < 4; k++) next[k] = target(g_next[k]); } if (among(r, next)) continue; // bound now, but no longer when it is read: set it afterwards
        out[i] = 0; uintptr_t* l = *g_list; l[0] = v; l[1] = (i + first) | stage; *g_list = l + 2; }
}
__attribute__((naked)) static void onViews() { __asm__(PATCH_IN "pushl %eax; pushl %ecx; call _swlpad_drawViews; addl $8,%esp; " PATCH_OUT "ret"); } // source in ecx, result in eax, the rest on the stack, which the caller clears
typedef HRESULT (WINAPI *Make)(void*, void*, const void*, void**);
template <int K> static HRESULT WINAPI onMake(void* d, void* r, const void* desc, void** v) { patch::In in; HRESULT h = ((Make)g_make[K])(d, r, desc, v); if (h >= 0 && v && *v) g_map.forget((uintptr_t)*v); return h; }
static bool slot(void** at, void* to, void* was) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; /* with the right to run: such a table of Windows or a driver may share its page with code another thread is in */ bool ok = InterlockedCompareExchangePointer(at, to, was) == was; VirtualProtect(at, 4, o, &o); return ok; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); U8* f = only(m, "55 8B EC 83 EC 2C 83 7D 08 00 C7 45 FC 00 00 00 00 0F 8E FD 01 00 00 53 56 2B C8 57 8B D8 89 4D D4 EB 03 8B 4D D4 8B 34 19 89 33 85 F6 0F 84 CB 01 00 00 8B 06 8B 50 1C 8D 4D F4 51 56 FF D2 8B 45 F4 8B 08 8B 51 08 50 FF D2 A1");
        static const int at[8] = {0x4A, 0x81, 0xB1, 0xE1, 0x115, 0x149, 0x17D, 0x1AD}; bool ok = f && inside(f, 0x218); for (int i = 0; ok && i < 8; i++) { ok = same(f + at[i], "A1 ?? ?? ?? ?? 85 C0 74 21 83 F8 FF 74 1C") && inside(*(void**)(f + at[i] + 1)); (i < 4 ? g_bound[i] : g_next[i - 4]) = *(uintptr_t**)(f + at[i] + 1); }
        ok = ok && same(f + 0x1DD, "8B 4D FC 03 4D 0C A1 ?? ?? ?? ?? 0B 4D 10 C7 03 00 00 00 00 89 30 89 48 04 83 C0 08 A3 ?? ?? ?? ?? 8B 45 FC 40 83 C3 04") && inside(*(void**)(f + 0x1E4)); if (ok) g_list = *(uintptr_t***)(f + 0x1E4);
        Text t[8]; int n = 0; for (int i = 0, k = ok ? texts(m, t, 8) : 0; i < k; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f) { if (n < 3) g_call[n] = {p, (void*)onViews, f}; n++; }
        ok = ok && n == 3; for (int i = 0; ok && i < 3; i++) { ok = same(g_call[i].at + 5, "A1 ?? ?? ?? ?? 8B 10 8B 52 ?? 83 C4 0C 8D 4C 24 10 51 57") && inside(*(void**)(g_call[i].at + 6)); if (ok) g_ctx = *(ID3D11DeviceContext***)(g_call[i].at + 6); } found = ok; }
    if (!found) { snprintf(why, size, NOT_FOUND); return false; } snprintf(why, size, "the check was found"); return true;
}
static bool g_stuck; // somebody else has put himself on top of ours: we cannot leave, and must not go in a second time, or the two would call each other for ever
static bool off() { for (auto& c : g_call) patch::undo(c); bool ok = patch::quiet(); if (g_vt) { ok = slot(g_vt + 7, g_make[0], (void*)onMake<0>) && ok; ok = slot(g_vt + 9, g_make[1], (void*)onMake<1>) && ok; g_vt = 0; if (!ok) g_stuck = true; ok = patch::quiet() && ok; } return ok; } // if somebody else has put himself on top of ours, it must stay: without a cache it does nothing
static bool set(bool on) {
    if (!on) return off(); if (g_stuck || !*g_ctx) return false; ID3D11Device* d = 0; (*g_ctx)->GetDevice(&d); if (!d) return false; g_vt = *(void***)d; d->Release(); g_make[0] = g_vt[7]; g_make[1] = g_vt[9]; g_map.clear(); g_asked = g_missed = 0;
    if (!slot(g_vt + 7, (void*)onMake<0>, g_make[0])) { g_vt = 0; return false; } bool ok = slot(g_vt + 9, (void*)onMake<1>, g_make[1]); Sleep(50); g_map.clear(); // nobody is still inside the old way of making one
    for (auto& c : g_call) ok = ok && patch::lead(c); if (!ok) off(); return ok;
}
static int tell(char* o, int size) { return snprintf(o, size, "views checked %ld, asked for %ld", (long)g_asked, (long)g_missed); }
} }
