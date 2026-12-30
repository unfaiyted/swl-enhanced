// splash: at each teleport and at the start of each change of zone the game shows a large picture, and everything stands still while it is unpacked, about 100 ms (docs/client/loading.md). About half of that goes into copies of it at a half, a quarter and so on of its size, down to one point. The graphics card takes such a copy only for a picture that is drawn smaller than it is.
// The client draws this one over the whole screen: it cuts off what is too much at two sides and stretches the rest. So if the screen has at least as many points as the picture one way, width or height, the picture is drawn at its own size or larger, and only the picture itself is ever looked at. Then we ask d3dx11 for that one alone. On a smaller screen only as many copies are made as the card can come to look at: one for up to half the size, two for up to a quarter.
// The size of the picture is read from its first bytes here. Not by asking d3dx11 what it is: Wine unpacks the whole picture for that answer, 50 ms (seen in the game on 2026-12-30, when this switch made the stop longer).
// Only this picture: the client's call that makes it sets a mark, and only while that call is under way the one number is changed.
#pragma once
extern "C" { __attribute__((used)) void* swlpad_spMake; }
namespace tweak { namespace splash {
using patch::U8; typedef void* (__stdcall *Picture)(void*, const void*, const void*, int); typedef unpacking::Load Load; typedef HRESULT (WINAPI *Desc)(void*, DXGI_SWAP_CHAIN_DESC*);
static patch::Call g_call[2]; static void*** g_chain; static volatile bool g_want; static DWORD g_who; static volatile LONG g_work; static unsigned g_one, g_few, g_all, g_w, g_h, g_sw, g_sh; static double g_ms, g_long; // since the last time: made in one size, in some, in all; the last picture and the screen
struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } };
static bool sized(const U8* p, SIZE_T n, unsigned& w, unsigned& h) { // jpg and png, as the game has them
    if (n >= 24 && !memcmp(p, "\x89PNG\r\n\x1a\n", 8) && !memcmp(p + 12, "IHDR", 4)) { w = p[16] << 24 | p[17] << 16 | p[18] << 8 | p[19]; h = p[20] << 24 | p[21] << 16 | p[22] << 8 | p[23]; return w && h && w <= 16384 && h <= 16384; }
    if (n < 4 || p[0] != 0xFF || p[1] != 0xD8) return false;
    for (SIZE_T i = 2; i + 9 <= n;) { if (p[i] != 0xFF) return false; U8 k = p[i + 1]; if (k == 0xFF) { i++; continue; } if (k == 1 || (k >= 0xD0 && k <= 0xD7)) { i += 2; continue; } if (k == 0xD8 || k == 0xD9 || k == 0xDA) return false; // the picture itself begins, and nobody has said how large it is
        if (k >= 0xC0 && k <= 0xCF && k != 0xC4 && k != 0xC8 && k != 0xCC) { h = p[i + 5] << 8 | p[i + 6]; w = p[i + 7] << 8 | p[i + 8]; return w && h; } unsigned l = p[i + 2] << 8 | p[i + 3]; if (l < 2) return false; i += 2 + l; }
    return false;
}
static unsigned needed(unsigned w, unsigned h, unsigned sw, unsigned sh) { // sizes, 0: not known. Drawn by the larger of the two factors
    if (!w || !h || !sw || !sh) return 0; double r = fmin((double)w / sw, (double)h / sh); unsigned n = 1; for (; r > 1; r /= 2) n++; return n;
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_spAsk(Load* l, SIZE_T size, const void* data) {
    if (g_who != GetCurrentThreadId()) return; void** chain = *g_chain; unsigned w = 0, h = 0, n = 0; DXGI_SWAP_CHAIN_DESC d = {}; bool ok = g_want && chain && l->sizes == (UINT)-1 && l->w == (UINT)-1 && l->h == (UINT)-1 && !l->bind && sized((const U8*)data, size, w, h) && SUCCEEDED(((Desc)((void**)*chain)[12])(chain, &d));
    if (ok) { g_w = w; g_h = h; g_sw = d.BufferDesc.Width; g_sh = d.BufferDesc.Height; n = needed(w, h, g_sw, g_sh); } unsigned full = 1; for (unsigned m = w > h ? w : h; m > 1; m /= 2) full++;
    if (n && n < full) { l->sizes = n; ++(n == 1 ? g_one : g_few); } else g_all++;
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
    U8* chain = only(m, "A1 ?? ?? ?? ?? 3B C3 74 52 8B 08 8D 55 F8 52 68 ?? ?? ?? ?? 53 50 8B 41 24"); if (!chain) return false; // what the finished frame is shown with
    g_chain = *(void****)(chain + 1); if (!inside(g_chain)) return false; g_call[0] = {room, (void*)onPicture, bitmap}; g_call[1] = {site, (void*)onMake, make}; swlpad_spMake = make; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { g_one = g_few = g_all = 0; g_ms = g_long = 0; g_who = 0; g_want = true; if (lead(g_call[1]) && lead(g_call[0])) return true; }
    g_want = false; bool ok = undo(g_call[0]); ok = undo(g_call[1]) && ok; for (int i = 0; i < 100 && g_work; i++) Sleep(50); ok = quiet(g_work) && ok; return quiet() && ok && !on;
}
static int tell(char* o, int size) { // since the last time
    unsigned a = g_one, c = g_few, b = g_all; double t = g_ms, l = g_long; g_one = g_few = g_all = 0; g_ms = g_long = 0; return snprintf(o, size, "%u pictures made in one size, %u in the few that are looked at, %u in all sizes as ever; %.0f ms on average, at most %.0f; the last %u x %u for a screen of %u x %u", a, c, b, a + b + c ? t / (a + b + c) : 0, l, g_w, g_h, g_sw, g_sh);
}
} }
