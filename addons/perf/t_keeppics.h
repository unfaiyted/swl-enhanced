// keeppics: the pictures of the game's own windows (frames, buttons, grounds: the .tga files in Data\Gui\Default\gfx, 685 of them, 13 MB in all as textures) are kept once they are loaded.
// The client keeps such a picture only as long as somebody uses it. Whoever closes a window and opens it again waits for every file anew: 109 to 149 ms in one frame, about 60 of them for finding, opening and closing files (docs/client/loading.md, "One of the game's own windows opens").
// 0xD4D520 gives a picture by its name: there already, then one user more, or made, and then written into two tables. Right before it is written into the second one, one user is added here: us. So it is always there already from then on. All of this is under the client's one lock for drawing, which the caller holds, so our list needs no lock of its own.
// The other half is for the first time: "is there such a file?" (0x8743C0) opens the folder, looks for the name in it and closes it. Asking for the marks of the file gives the same answer and takes half as long under Wine (0.08 instead of 0.16 ms). Only for plain names; everything else goes the client's way.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_kpMake, *swlpad_kpTable, *swlpad_kpHit, *swlpad_kpThere; volatile LONG swlpad_kpIn; } // kpIn: threads that ask for a file here. A count of its own, as the disk may take its time, see patch::g_in
namespace tweak { namespace keeppics {
using patch::U8; struct Pic { void** kind; LONG users; void* texture; DWORD w, h; }; // GuiTexture2D
enum { MOST = 1024, LARGEST = 4 << 20, ROOM = 24 << 20 }; // pictures, and bytes: of one, of all
typedef void (WINAPI *Lock)(CRITICAL_SECTION*); typedef void (__thiscall *Free)(void*, int);
static patch::Call g_call[5]; static CRITICAL_SECTION* g_lock; static Lock *g_enter, *g_leave; static volatile LONG* g_depth; static volatile DWORD* g_owner; // the client's lock, how it takes it, how often it is taken and by whom, as the client notes it
static volatile bool g_want; static Pic* g_kept[MOST]; static volatile unsigned g_n, g_bytes, g_made, g_again, g_only, g_asked; static double g_from, g_ms; // under the lock, but for asked. only: nobody but us had it, so it would have been loaded
static double now() { static LARGE_INTEGER f; LARGE_INTEGER t; if (!f.QuadPart) QueryPerformanceFrequency(&f); QueryPerformanceCounter(&t); return t.QuadPart * 1e3 / f.QuadPart; }
static bool tga(const char* name) { size_t l = strnlen(name, 1024); return l > 4 && l < 1024 && !memcmp(name + l - 4, ".tga", 4); } // the client has made it lower case
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_kpFrom() { g_from = now(); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_kpNew(Pic* p, const char* name) {
    double t = g_from; g_from = 0; if (!g_want || !tga(name)) return; g_made = g_made + 1; if (t > 0) g_ms += now() - t; unsigned size = p->w * p->h * 4;
    if (g_short || g_n >= MOST || p->w > 2048 || p->h > 2048 || size > LARGEST || g_bytes + size > ROOM) return; p->users++; g_kept[g_n] = p; g_n = g_n + 1; g_bytes = g_bytes + size;
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_kpOld(Pic* p) { if (!g_want) return; g_again = g_again + 1; if (p->users == 1) for (unsigned i = 0; i < g_n; i++) if (g_kept[i] == p) { g_only = g_only + 1; break; } } // a picture nobody but us had: without us it would be gone. One from before we were switched on is not ours, its one user is a window
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_kpAsk(const char* p) { // 1 there, 0 not, -1: ask the client's way
    wchar_t w[512]; int n = 0; if (!g_want || !p) return -1; for (; p[n]; n++) { U8 c = (U8)p[n]; if (n >= 500 || c < 0x20 || c > 0x7E || strchr("*?\"<>|", c)) return -1; w[n] = c; } w[n] = 0;
    if (n < 4 || strchr("\\/. ", p[n - 1])) return -1; bool is = GetFileAttributesW(w) != INVALID_FILE_ATTRIBUTES; DWORD e = is ? 0 : GetLastError(); if (e && e != ERROR_FILE_NOT_FOUND && e != ERROR_PATH_NOT_FOUND) return -1; /* there perhaps, but locked or not ours to look at: a search still finds it */ g_asked = g_asked + 1; return is;
}
// Each is called in the middle of the client's functions and leaves every register alone. After PATCH_SAVE the stack is 160 bytes lower, and there is the way back.
__attribute__((naked)) static void onMake() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_kpFrom; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_kpMake"); }
__attribute__((naked)) static void onTable() { __asm__(PATCH_IN PATCH_SAVE "leal 244(%esp),%ecx; pushl %ecx; pushl (%eax); call _swlpad_kpNew; addl $8,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_kpTable"); } // eax: where the picture stands. The name: esp+0x50 of the caller
__attribute__((naked)) static void onHit() { __asm__(PATCH_IN PATCH_SAVE "pushl %esi; call _swlpad_kpOld; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_kpHit"); }
__attribute__((naked)) static void onThere() { __asm__("lock; incl _swlpad_kpIn; pushl %ecx; pushl %ecx; call _swlpad_kpAsk; addl $4,%esp; popl %ecx; testl %eax,%eax; js 1f; lock; decl _swlpad_kpIn; ret; 1: lock; decl _swlpad_kpIn; jmp *_swlpad_kpThere"); } // ecx: the name, al: the answer. eax, ecx, edx are the client's to lose here
static void giveBack() { // as the client does it at 0xB875B3
    if (!g_n) return; (*g_enter)(g_lock); if (++*g_depth == 1) *g_owner = GetCurrentThreadId(); for (unsigned i = 0; i < g_n; i++) { Pic* p = g_kept[i]; if (!--p->users) (*(Free**)p)[0](p, 1); } g_n = g_bytes = 0; if (!--*g_depth) *g_owner = 0; (*g_leave)(g_lock);
}
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* f = only(m, "8D 44 24 14 50 8D 44 24 24 8D 4C 24 54 89 5C 24 18 E8 ?? ?? ?? ?? 85 C0 74 2B FF 0D ?? ?? ?? ?? 75 06 89 1D"); if (!f || !code(f - 0x168, 0x360)) return false; U8 *begins = f - 0x168, *in = begins + 0x7E, *table = begins + 0x2EF, *end = table + 0x25, *hit = begins + 0x348;
    if (!same(begins, "55 8B EC 83 E4 F0 81 EC 44 04 00 00 53 56 57 8B F0") || !same(in, "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 40 A3 ?? ?? ?? ?? 83 F8 01 75 0B FF 15 ?? ?? ?? ?? A3") || !same(table - 4, "8D 44 24 14 E8 ?? ?? ?? ?? 8D 54 24 50 8B C8") || !same(end, "FF 0D ?? ?? ?? ?? 75 0A C7 05 ?? ?? ?? ?? 00 00 00 00 68 ?? ?? ?? ?? FF 15") || !same(hit - 3, "8B 77 24 E8 ?? ?? ?? ?? FF 46 04 FF 0D")) return false;
    g_lock = *(CRITICAL_SECTION**)(in + 1); g_enter = *(Lock**)(in + 7); g_depth = *(volatile LONG**)(in + 12); g_owner = *(volatile DWORD**)(in + 34); g_leave = *(Lock**)(end + 25);
    if (!inside(g_lock, sizeof *g_lock) || !inside(g_enter) || !inside((void*)g_depth) || !inside((void*)g_owner) || !inside(g_leave) || *(void**)(end + 2) != (void*)g_depth || *(void**)(end + 10) != (void*)g_owner || *(void**)(end + 19) != g_lock) return false;
    U8 *a = only(m, "83 C4 10 8D 7C 24 19 E8 ?? ?? ?? ?? 8D 4C 24 18 8D 70 02 E8 ?? ?? ?? ?? 84 C0 74 05 3B 75 0C 72"), *b = only(m, "33 CC E8 ?? ?? ?? ?? 8B E5 5D C3 8B CF E8 ?? ?? ?? ?? 5F 5E 5B 8B 8C 24 10 04 00 00"); if (!a || !b) return false; a += 19; b += 13; U8* there = target(a);
    if (!there || target(b) != there || !same(there, "55 8B EC 83 E4 F8 81 EC 58 0A 00 00") || !same(there + 0x81, "3D FF FF FF FF") && !same(there + 0x81, "83 F8 FF 74 1B 50 FF 15 ?? ?? ?? ?? B0 01")) return false;
    U8 *make = target(f + 17), *put = target(table), *look = target(hit); if (!make || !put || !look || !same(make, "55 8B EC 83 EC 54 56 57 8B F1") || !same(put, "55 8B EC 83 E4 F8 83 EC 48 56 57 8B F0 56")) return false;
    swlpad_kpMake = make; swlpad_kpTable = put; swlpad_kpHit = look; swlpad_kpThere = there; g_call[0] = {f + 17, (void*)onMake, make}; g_call[1] = {table, (void*)onTable, put}; g_call[2] = {hit, (void*)onHit, look}; g_call[3] = {a, (void*)onThere, there}; g_call[4] = {b, (void*)onThere, there}; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) {
    using namespace patch; if (on) { g_made = g_again = g_only = g_asked = 0; g_ms = g_from = 0; bool ok = true; g_want = true; for (auto& c : g_call) ok = ok && lead(c); if (ok) return true; }
    g_want = false; bool ok = true; for (auto& c : g_call) ok = undo(c) && ok; ok = quiet() && ok; ok = quiet(swlpad_kpIn) && ok; giveBack(); return ok && !on;
}
static void tick() { if (g_short && g_n) giveBack(); } // it comes back by itself as windows are opened, when there is room again
static int tell(char* o, int size) { // since the last time
    unsigned a = g_made, b = g_again, c = g_only, d = g_asked; double t = g_ms; g_made = g_again = g_only = g_asked = 0; g_ms = 0;
    return snprintf(o, size, "%u pictures of the game's windows kept, %.1f MB%s; %u loaded in %.0f ms; %u asked for again, %u of them would have been loaded anew; %u times asked whether a file is there", g_n, g_bytes / 1048576., g_short ? ", stopped: addresses are short" : "", a, t, b, c, d);
}
} }
