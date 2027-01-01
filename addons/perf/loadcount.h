// What the line about a loading screen (loading.h) needs from the client and from Direct3D: the client's own numbers of its downloads, and how long the driver takes for what it makes. Nothing of the addon is needed here, so test/findperf.cpp can check it.
#pragma once
#include <d3d11.h>
#include "tweaks.h"
#include "../../src/due.h"
namespace loading {
using patch::U8; using tweak::disk::Span; enum { STILL = 100 }; static volatile LONG g_on, g_stood, g_stoodMost; static void** g_table; // on: a loading screen is being looked at. stood: ms without a new picture, in pauses of STILL and more. table: the functions of the Direct3D device
static void frame(DWORD was, DWORD now) { const LONG gap = due::age(now, was); if (!g_on || !was || gap < STILL) return; InterlockedExchangeAdd(&g_stood, gap); if (gap > g_stoodMost) g_stoodMost = gap; } // on the drawing thread
// ---------- the client's own numbers of its downloads ----------
static const volatile int *g_ordered, *g_finished, *g_failed, *g_ends[4], *g_more[2]; static const volatile unsigned* g_bytes; // ends: two lists, where each ends and begins
static bool downloads() {
    using namespace patch; static bool looked, ok; if (looked) return ok; looked = true; HMODULE m = tweak::client(); if (!m) return false; auto at = [](U8* p) { return *(const volatile int**)p; };
    U8* t = only(m, "A1 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 03 0D ?? ?? ?? ?? 50 51 68 ?? ?? ?? ?? 8D 45 D0 E8"); if (!t || !same(t + 0x4F, "8B 0D ?? ?? ?? ?? A1 ?? ?? ?? ?? D9 E0")) return false; // "Files:%d/%d", " (%.1f/%.1f MB)"
    U8* a = only(m, "8B 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D7 8B 35 ?? ?? ?? ?? 2B 35 ?? ?? ?? ?? A1 ?? ?? ?? ?? 2B 05 ?? ?? ?? ?? 8B 1D ?? ?? ?? ?? C1 FE 02 03 35 ?? ?? ?? ?? C1 F8 02 03 05"); if (!a) return false;
    g_ordered = at(t + 1); g_finished = at(t + 7); g_failed = at(t + 13); g_bytes = (const volatile unsigned*)at(t + 0x51); g_ends[0] = at(a + 15); g_ends[1] = at(a + 21); g_ends[2] = at(a + 26); g_ends[3] = at(a + 32); g_more[0] = at(a + 47); g_more[1] = at(a + 56);
    ok = inside((void*)g_ordered) && inside((void*)g_finished) && inside((void*)g_failed) && inside((void*)g_bytes, 8); for (auto p : g_ends) ok &= inside((void*)p); for (auto p : g_more) ok &= inside((void*)p); return ok;
}
static int waiting() { int a = *g_ends[0] - *g_ends[1], b = *g_ends[2] - *g_ends[3]; if (a < 0 || b < 0 || a > 4 << 20 || b > 4 << 20) return 0; return std::max(0, a / 4 + b / 4 + *g_more[0] + *g_more[1]); } // a list that is being moved in this moment: as if there was none
static unsigned long long received() { unsigned high, low; do { high = g_bytes[1]; low = g_bytes[0]; } while (high != g_bytes[1]); return (unsigned long long)high << 32 | low; }
// ---------- the driver ----------
static Span g_driver; static volatile LONG g_inside, g_made[3]; static void** g_vt; static void* g_was[4]; enum { SLOTS = 4 }; static const int SLOT[SLOTS] = {3, 5, 12, 15}; // CreateBuffer, CreateTexture2D, CreateVertexShader, CreatePixelShader
struct Timed { bool on; int kind; Timed(int k) : on(g_on != 0), kind(k) { InterlockedIncrement(&g_inside); if (on) g_driver.step(1); } ~Timed() { if (on) { g_driver.step(-1); InterlockedIncrement(&g_made[kind]); } InterlockedDecrement(&g_inside); } };
typedef HRESULT(WINAPI* Make)(void*, const void*, const void*, void**); typedef HRESULT(WINAPI* Shader)(void*, const void*, SIZE_T, void*, void**);
template <int K> __attribute__((force_align_arg_pointer)) static HRESULT WINAPI onMake(void* d, const void* desc, const void* data, void** out) { Timed t(K); return ((Make)g_was[K])(d, desc, data, out); }
template <int K> __attribute__((force_align_arg_pointer)) static HRESULT WINAPI onShader(void* d, const void* code, SIZE_T len, void* link, void** out) { Timed t(2); return ((Shader)g_was[K])(d, code, len, link, out); }
static void* const TO[SLOTS] = {(void*)onMake<0>, (void*)onMake<1>, (void*)onShader<2>, (void*)onShader<3>};
static bool hook(void** table) { if (!table || g_vt) return false; for (int i = 0; i < SLOTS; i++) g_was[i] = table[SLOT[i]]; g_vt = table; bool ok = true; for (int i = 0; i < SLOTS; i++) ok = tweak::views::slot(g_vt + SLOT[i], TO[i], g_was[i]) && ok; return ok; }
static bool unhook() { if (!g_vt) return true; bool ok = true; for (int i = 0; i < SLOTS; i++) if (g_vt[SLOT[i]] != g_was[i]) ok = tweak::views::slot(g_vt + SLOT[i], g_was[i], TO[i]) && ok; if (ok) g_vt = 0; return patch::quiet(g_inside) && ok; } // false: somebody else has put himself on top of ours, so it stays
}
