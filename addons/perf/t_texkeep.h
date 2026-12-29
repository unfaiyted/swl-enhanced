// texkeep: textures the client lets go of stay on the graphics card for a while. If one is needed again it is there at once, and the client does not unpack it a second time.
// The client lets go in two steps. Far from a thing it gives up the full version of its texture and keeps the small one; when nothing uses the file any more, it deletes the texture. Coming back, it reads the file and unpacks it, on the thread that draws: mostly under 1 ms, but 7 to 18 ms for pictures it stores as PNG, among them those of the ground.
// The client counts who uses a version of a texture. We are one more user, so it stays as it is, and nobody else can get it. When it is wanted again we put it where the client looks before it unpacks: a texture that has both versions is left alone there. The file is read all the same (by other threads).
// What a texture is, is known for certain: by the number of its file, how it is used, and how many sizes the settings leave out. Kept is only what nobody else uses and what cannot be written to or drawn into.
// All of it happens inside the client's step for textures, once a frame, on its drawing thread and under its locks. Only its order to give everything back (the device goes, or no memory left) comes from elsewhere: then everything here goes first.
#pragma once
#include <d3d11.h>
#include "texkeep.h"
extern "C" { void *swlpad_texStep, *swlpad_texChange, *swlpad_texCreate, *swlpad_texBegin, *swlpad_texEnd, *swlpad_texFlush, *swlpad_texBack, *swlpad_texObj; }
namespace tweak { namespace keeping {
typedef patch::U8 U8; using ::texkeep::Key; using ::texkeep::Part; using ::texkeep::SMALL; using ::texkeep::FULL;
enum { CALLS = 5, FLUSHES = 12 }; static patch::Call g_call[CALLS + FLUSHES]; static int g_calls;
static DWORD *g_limit, *g_quality; static DWORD g_base; // the client's own limit for all textures, and how many of the largest sizes its settings leave out
static ::texkeep::Store g_s; static ::texkeep::Costs g_cost; static CRITICAL_SECTION g_lock; static bool g_locks;
static volatile bool g_want; static int g_most = 512; // MB, from the settings
static volatile unsigned g_hits, g_made, g_again, g_fresh, g_refused, g_dropped, g_top; static double g_spared, g_lost, g_best; static LONGLONG g_t; static Key g_k; static bool g_timed; static U8 *g_w, *g_tex; static Key g_wk;
static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1e3 / f.QuadPart; }
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
template <class T> static T& at(void* p, int off) { return *(T*)((U8*)p + off); }
struct Hold { Hold() { EnterCriticalSection(&g_lock); } ~Hold() { LeaveCriticalSection(&g_lock); } };
static void back(void* w) { __asm__ volatile("pushl $0; pushl $0; call *_swlpad_texBack" : "+a"(w) :: "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); } // one user less, by the client's own function
static void gone(std::vector<Part> (&out)[2]) { g_dropped = g_dropped + (unsigned)(out[0].size() + out[1].size()); for (auto& p : out[FULL]) back(p.p); for (auto& p : out[SMALL]) { typedef void* (__thiscall *Delete)(void*, int); at<Delete>(at<void*>(p.p, 0), 0)(p.p, 1); } } // never with our lock held
static void drop() { std::vector<Part> out[2]; { Hold h; g_s.clear(out); } gone(out); }
static bool key(U8* e, Key& k) { memcpy(k.v, e + 0x14, 24); k.v[6] = at<DWORD>(e, 0x4C); k.v[7] = at<DWORD>(e, 0x50); k.v[8] = *g_quality; return k.v[4] && k.v[5]; } // without a number of its own it is not from a file
static unsigned size(U8* w) { return at<DWORD>(at<U8*>(w, 8), 4); } // as the client counts it
static bool plain(U8* w, LONG users) { // nobody else uses it, and it cannot change
    U8* t = at<U8*>(w, 4); auto d = t ? at<ID3D11Texture2D*>(t, 0xC) : 0; if (!d || !at<U8*>(w, 8) || at<volatile LONG>(w, 0) != users) return false; D3D11_TEXTURE2D_DESC i; d->GetDesc(&i); return i.Usage == D3D11_USAGE_DEFAULT && i.BindFlags == D3D11_BIND_SHADER_RESOURCE && !i.CPUAccessFlags;
}
static void put(const Key& k, int which, void* p, unsigned bytes) { std::vector<Part> out[2]; { Hold h; g_s.put(k, which, {p, bytes + bytes / 3}, out); g_s.trim((unsigned long long)g_most << 20, out); g_top = std::max<unsigned>((unsigned)g_top, (unsigned)(g_s.bytes >> 20)); } gone(out); } // a third more: the client may leave out the smaller sizes when it counts
static void* take(const Key& k, int which) { Hold h; return g_s.take(k, which); }
static bool has(U8* e, int which) { Key k; if (!g_want || g_short || !key(e, k)) return false; Hold h; auto i = g_s.at.find(k); return i != g_s.at.end() && i->second->part[which].p; } // for unpack: then there is nothing to unpack
static void deleted(U8* e) { // the client is about to delete this one
    U8* t = at<U8*>(e, 0x10); Key k; if (!t || !key(e, k)) return; U8 *s = at<U8*>(t, 0x10), *f = at<U8*>(t, 0x14); if (!s || !plain(s, 1)) { if (s) g_refused = g_refused + 1; return; }
    if (f) { if (!plain(f, 1)) { g_refused = g_refused + 1; return; } at<U8*>(t, 0x14) = 0; put(k, FULL, f, size(f)); } at<U8*>(e, 0x10) = 0; put(k, SMALL, t, size(s));
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_texOnStep(U8* m) { // the client's step begins; m: its list of textures, which it has locked
    if (!g_want || g_short) { drop(); if (*g_limit != g_base) *g_limit = g_base; return; }
    U8** d = at<U8**>(m, 0x70); for (unsigned i = 0, n = at<DWORD>(m, 0x74); i < n; i++) if (d[i]) deleted(d[i]);
    DWORD kept; { Hold h; kept = (DWORD)g_s.bytes; } if (*g_limit != g_base + kept) *g_limit = g_base + kept; // what is kept must not count against what the client may load
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_texBefore(U8* m, DWORD index) { // the client looks whether this one is still wanted in full
    g_w = 0; if (!g_want || g_short) return; U8 *e = at<U8**>(m, 0x18)[index], *t = e ? at<U8*>(e, 0x10) : 0, *f = t ? at<U8*>(t, 0x14) : 0; if (!f || !at<DWORD>(e, 0x44) || !key(e, g_wk)) return; g_tex = t; g_w = f; InterlockedIncrement(&at<LONG>(f, 0));
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_texAfter() { U8* w = g_w; g_w = 0; if (!w) return; if (at<U8*>(g_tex, 0x14) == w) return back(w); if (!plain(w, 1)) { g_refused = g_refused + 1; return back(w); } put(g_wk, FULL, w, size(w)); }
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_texMake(U8* e) { // 1: here is the texture as it was, 0: make one
    Key k; g_timed = false; if (!g_want || g_short || !key(e, k)) return 0; if ((swlpad_texObj = take(k, SMALL))) { g_made = g_made + 1; return 1; } return 0;
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_texLoad(U8* e, U8* r) { // the client is about to unpack the file of this request
    g_timed = false; U8* t = at<U8*>(e, 0x10); if (!g_want || g_short || at<DWORD>(r, 4) != 2 || !at<DWORD>(e, 0x44) || !t || at<U8*>(t, 0x14) || !key(e, g_k)) return;
    double c = g_cost.of(g_k); if (at<U8*>(t, 0x10)) if (void* f = take(g_k, FULL)) { at<void*>(t, 0x14) = f; g_hits = g_hits + 1; if (c > 0) { g_spared += c; g_best = std::max(g_best, c); } return; }
    if (c >= 0) { g_again = g_again + 1; g_lost += c; } else g_fresh = g_fresh + 1; g_timed = true; g_t = now();
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_texLoaded() { if (g_timed) g_cost.learn(g_k, ms(now() - g_t)); g_timed = false; }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_texAll() { drop(); }
__attribute__((naked)) static void onStep() { __asm__(PATCH_IN PATCH_SAVE "pushl %edi; call _swlpad_texOnStep; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_texStep"); } // edi: the list
__attribute__((naked)) static void onChange() { __asm__(PATCH_IN PATCH_SAVE "pushl 168(%esp); pushl 168(%esp); call _swlpad_texBefore; addl $8,%esp; " PATCH_LOAD "pushl 12(%esp); pushl 12(%esp); pushl 12(%esp); call *_swlpad_texChange; " PATCH_SAVE "call _swlpad_texAfter; " PATCH_LOAD PATCH_OUT "ret $12"); }
__attribute__((naked)) static void onCreate() { __asm__(PATCH_IN PATCH_SAVE "pushl %ebx; call _swlpad_texMake; addl $4,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; " PATCH_OUT "jmp *_swlpad_texCreate; 1: movl _swlpad_texObj,%eax; " PATCH_OUT "ret"); } // ebx: the entry; the texture comes back in eax
__attribute__((naked)) static void onBegin() { __asm__(PATCH_IN PATCH_SAVE "pushl %esi; pushl %ebx; call _swlpad_texLoad; addl $8,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_texBegin"); } // ebx: the entry, esi: the request
__attribute__((naked)) static void onEnd() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_texLoaded; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_texEnd"); }
__attribute__((naked)) static void onFlush() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_texAll; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_texFlush"); }
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* step = only(m, "8B 03 68 FF FF 00 00 50 E8 ?? ?? ?? ?? 8D 4C 24 20 8D 54 24 30 89 7C 24 40"); // the step, with both locks taken
    U8* change = only(m, "8B 36 8B 56 2C 8B 47 18 8D 1C 90 85 DB 75 16 6A 01 6A 18 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 39 33 75 0F 8B 56 2C 8D 4C 24 40 51 52 57 E8"); // each whose use has changed
    U8* del = only(m, "39 5F 74 0F 86 E4 00 00 00 8B 4F 70 8D 34 99 85 F6 75 16 6A 01 6A 18 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 8B 36 85 F6 0F 84 AC 00 00 00 8B 4E 04 85 C9 74 08 8B 11 8B 02 6A 01 FF D0 8B 0E 85 C9 74 08 8B 11 8B 02 6A 01 FF D0 8B 4E 10 85 C9 74 08 8B 11 8B 02 6A 01 FF D0"); // and those to be deleted: a texture of 0 is passed over
    U8* make = only(m, "8B 43 4C 50 8D 44 24 34 E8 ?? ?? ?? ?? 8B F8 83 C4 04 89 7B 10 85 FF 0F 84"); // makes the texture
    U8* load = only(m, "2B 05 ?? ?? ?? ?? 89 44 24 18 85 C0 0F 84 BF 00 00 00 83 7E 04 02 0F 85 88 00 00 00 80 BF 9C 00 00 00 00 75 7F"); // unpacks it
    U8* less = only(m, "55 8B EC 56 8B F1 8B 4E 18 8B 46 0C 57 8B F9 85 C9 75 05 BF 05 00 00 00 53 8B 5D 08 3B DF 7F 19 8B 46 14 85 C0 74 10 6A 00 6A 00 E8 ?? ?? ?? ?? C7 46 14 00 00 00 00 8B C7 85 DB 5B 75 19 8B 46 10 85 C0 74 10 6A 00 6A 00 E8"); // gives up the full version
    U8* give = only(m, "55 8B EC 83 E4 F8 83 EC 14 53 56 57 8B F8 83 C9 FF F0 0F C1 08 0F 85 33 01 00 00 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 8B 47 08 8B 48 04 01 08 01 0D"); // one user less
    U8* most = only(m, "68 ?? ?? ?? ?? FF D7 8B 15 ?? ?? ?? ?? 89 15 ?? ?? ?? ?? 5F 5E 5B"); // the limit, taken over in each frame
    U8* all = only(m, "55 8B EC 83 E4 F8 51 53 56 8B 35 ?? ?? ?? ?? 57 68 ?? ?? ?? ?? FF D6 A1 ?? ?? ?? ?? 85 C0 0F 95 C3 85 C0 74 0E E8"); // gives everything back
    if (!step || !change || !del || !make || !load || !less || !give || !most || !all || target(less + 0x2B) != give || del < step || del - step > 0x180 || change < step || change > del) return false;
    U8 *a = step + 8, *b = change + 51, *c = make + 8, *d = load + 0x63, *e = load + 0x82; g_limit = *(DWORD**)(most + 9); g_quality = *(DWORD**)(load + 2); if (!inside(e, 5) || !same(d - 6, "B0 4F 8D 7C 24 1C E8 ?? ?? ?? ?? 8B 44 24 20 8B 4B 10 8B 11 8B 52 04 50 8B 44 24 1C 50 8B 46 14 50 FF D2 8B C7 E8") || !inside(g_limit) || !inside(g_quality)) return false;
    void* ours[] = {(void*)onStep, (void*)onChange, (void*)onCreate, (void*)onBegin, (void*)onEnd}; U8* site[] = {a, b, c, d, e}; void** real[] = {&swlpad_texStep, &swlpad_texChange, &swlpad_texCreate, &swlpad_texBegin, &swlpad_texEnd};
    for (int i = 0; i < CALLS; i++) { U8* t = target(site[i]); if (!t || !code(t, 16)) return false; *real[i] = t; g_call[i] = {site[i], ours[i], t}; }
    swlpad_texBack = give; swlpad_texFlush = all; g_calls = CALLS; Text t[8]; int n = texts(m, t, 8);
    for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *z = p + t[i].len - 5; p < z && (p = (U8*)memchr(p, 0xE8, z - p)); p++) if (p + 5 + *(int*)(p + 1) == all) { if (g_calls == CALLS + FLUSHES) return false; g_call[g_calls++] = {p, (void*)onFlush, all}; }
    return g_calls >= CALLS + 3; // the device goes, no memory left, and at least one more
}
static bool can(char* why, int size) {
    static bool looked, ok; if (!looked) { looked = true; ok = find(); if (ok && !g_locks) { InitializeCriticalSection(&g_lock); g_locks = true; } } snprintf(why, size, ok ? "the places were found, up to %d MB" : "this client is not as expected", g_most); return ok;
}
static void zero() { g_hits = g_made = g_again = g_fresh = g_refused = g_dropped = g_top = 0; g_spared = g_lost = g_best = 0; }
static bool set(bool on) {
    using namespace patch; bool ok = true;
    if (on) { DWORD v = *g_limit; if (g_client) v = 512u << 20; if (v < 64u << 20 || v > 2048u << 20) return false; g_base = v; g_w = 0; g_timed = false; zero(); g_want = true; for (int i = g_calls - 1; i >= 0 && ok; i--) ok = lead(g_call[i]); if (ok) return true; } // the first call last: nothing is kept before all others stand
    bool was = g_want; g_want = false; if (was && ok) for (int i = 0; i < 100; i++) { { Hold h; if (g_s.all.empty()) break; } Sleep(10); } // the client's own thread lets go of everything at its next step. If none comes, we do it below
    ok = true; for (int i = 0; i < g_calls; i++) ok = undo(g_call[i]) && ok; ok = quiet() && ok; drop(); if (!g_client && *g_limit != g_base) *g_limit = g_base; { g_cost.ms.clear(); } return ok;
}
static int tell(char* o, int size) { // since the last time
    unsigned held, n; { Hold h; held = (unsigned)(g_s.bytes >> 20); n = (unsigned)g_s.all.size(); }
    int l = snprintf(o, size, "%u MB in %u textures (most %u)%s; %u came back, %.1f ms spared, longest %.1f; %u unpacked again (%.1f ms), %u new; %u made from kept, %u let go, %u not kept", held, n, g_top, g_short ? ", stopped: addresses are short" : "", g_hits, g_spared, g_best, g_again, g_lost, g_fresh, g_made, g_dropped, g_refused); zero(); g_top = held; return l;
}
} }
