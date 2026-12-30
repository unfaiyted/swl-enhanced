// splash: at each teleport and at the start of each change of zone the game shows a large picture, and everything stands still while it is unpacked, about 100 ms (docs/client/loading.md). About half of that goes into copies of it at a half, a quarter and so on of its size, down to one point. The graphics card takes such a copy only for a picture that is drawn smaller than it is.
// The client draws this one over the whole screen: it cuts off what is too much at two sides and stretches the rest. So if the screen has at least as many points as the picture one way, width or height, the picture is drawn at its own size or larger, and only the picture itself is ever looked at. Then we ask d3dx11 for that one alone. On a smaller screen everything stays as it was.
// Only this picture: the client's call that makes it sets a mark, and only while that call is under way the one number is changed.
#pragma once
extern "C" { __attribute__((used)) void* swlpad_spMake; }
namespace tweak { namespace splash {
using patch::U8; typedef void* (__stdcall *Picture)(void*, const void*, const void*, int); typedef unpacking::Load Load; typedef HRESULT (WINAPI *Desc)(void*, DXGI_SWAP_CHAIN_DESC*);
static patch::Call g_call[2]; static void*** g_chain; static unpacking::Look* g_look; static volatile bool g_want; static DWORD g_who; static volatile LONG g_work; static unsigned g_one, g_all, g_w, g_h, g_sw, g_sh; static double g_ms, g_long; // since the last time: made in one size, made in all; the last picture and the screen
struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } };
static bool enough(unsigned w, unsigned h, unsigned sw, unsigned sh) { return w && h && sw && sh && (sw >= w || sh >= h); } // the larger of the two factors is at least 1
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_spAsk(Load* l, SIZE_T size, const void* data) {
    if (g_who != GetCurrentThreadId()) return; void** chain = *g_chain; unpacking::Info i = {}; DXGI_SWAP_CHAIN_DESC d = {}; bool ok = g_want && chain && *g_look && l->sizes == (UINT)-1 && l->w == (UINT)-1 && l->h == (UINT)-1 && !l->bind && SUCCEEDED((*g_look)(data, size, 0, &i, 0)) && SUCCEEDED(((Desc)((void**)*chain)[12])(chain, &d));
    if (ok) { g_w = i.v[0]; g_h = i.v[1]; g_sw = d.BufferDesc.Width; g_sh = d.BufferDesc.Height; } if (ok && enough(g_w, g_h, g_sw, g_sh)) { l->sizes = 1; g_one++; } else g_all++;
}
__attribute__((naked)) static void onMake() { __asm__(PATCH_IN PATCH_SAVE "pushl 164(%esp); pushl %edx; pushl %ecx; call _swlpad_spAsk; addl $12,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_spMake"); } // ecx: what to make, edx: the size, on the stack the file
__attribute__((force_align_arg_pointer)) static void* __stdcall onPicture(void* room, const void* data, const void* size, int flags) {
    Work in; LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a); g_who = GetCurrentThreadId(); void* r = ((Picture)g_call[0].was)(room, data, size, flags); g_who = 0; QueryPerformanceCounter(&b); double t = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; g_ms += t; if (t > g_long) g_long = t; return r;
}
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* fit = only(m, "8B 0D ?? ?? ?? ?? F3 0F 10 83 40 02 00 00 F3 0F 10 8B 44 02 00 00 F3 0F 10 A1 F8 01 00 00"); // cuts it to the shape of the screen: this and the next say that it is the picture we mean
    U8* full = only(m, "66 0F D6 43 68 F3 0F 7E 44 24 28 66 0F D6 43 70 8B 75 08 83 BE B4 04 00 00 00");
    if (!fit || !full || full - fit != 0x2EA) return false; U8* load = target(fit - 0x111); if (!load || !same(load, "55 8B EC 51 56 68 00 10 00 00 68 88 02 00 00") || !same(load + 0x25, "6A 0F 52 8B 11 52 50 E8")) return false;
    U8 *room = load + 0x2C, *bitmap = target(room), *whole = bitmap && code(bitmap, 0xC0) && same(bitmap + 0xB3, "E8 ?? ?? ?? ?? 8B F8 83 C4 08") ? target(bitmap + 0xB3) : 0, *texture = whole && code(whole, 0x80) ? target(whole + 0x7A) : 0, *site = texture && code(texture, 0x70) ? texture + 0x5C : 0; if (!site || !same(texture, "55 8B EC 81 EC F8 00 00 00") || !same(site + 5, "83 C4 08 85 C0 79 0E")) return false;
    U8* make = target(site); if (!make || !same(make, "55 8B EC 6A FF 68") || !same(make + 0x2F, "6A 00 8B 45 0C 50 6A 00 51 52 8B 45 08 50 8B 0D ?? ?? ?? ?? 51 FF 15")) return false;
    U8* look = only(m, "03 4B 08 33 F6 56 89 54 24 48 8D 54 24 20 52 56 50 51 FF 15 ?? ?? ?? ?? 85 C0 0F 85"); U8* chain = only(m, "A1 ?? ?? ?? ?? 3B C3 74 52 8B 08 8D 55 F8 52 68 ?? ?? ?? ?? 53 50 8B 41 24"); if (!look || !chain) return false; // d3dx11's question what a picture is; what the finished frame is shown with
    g_look = *(unpacking::Look**)(look + 20); g_chain = *(void****)(chain + 1); if (!inside(g_look) || !inside(g_chain)) return false; g_call[0] = {room, (void*)onPicture, bitmap}; g_call[1] = {site, (void*)onMake, make}; swlpad_spMake = make; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { g_one = g_all = 0; g_ms = g_long = 0; g_who = 0; g_want = true; if (lead(g_call[1]) && lead(g_call[0])) return true; }
    g_want = false; bool ok = undo(g_call[0]); ok = undo(g_call[1]) && ok; for (int i = 0; i < 100 && g_work; i++) Sleep(50); ok = quiet(g_work) && ok; return quiet() && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    unsigned a = g_one, b = g_all; double t = g_ms, l = g_long; g_one = g_all = 0; g_ms = g_long = 0; return snprintf(o, size, "%u pictures made in one size, %u in all sizes as ever; %.0f ms on average, at most %.0f; the last %u x %u for a screen of %u x %u", a, b, a + b ? t / (a + b) : 0, l, g_w, g_h, g_sw, g_sh);
}
} }
