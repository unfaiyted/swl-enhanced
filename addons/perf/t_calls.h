// Counts what the client asks of Direct3D, a frame. To find out what is worth changing, not to play with: every counted call takes a little longer.
#pragma once
#include <d3d11.h>
#include "draw.h"
namespace tweak { namespace calls {
using patch::U8; enum { SLOTS = 59 }; static void** g_vt; static ID3D11DeviceContext** g_ctx; static patch::Call g_up[64]; static int g_ups; static unsigned g_then[SLOTS]; static LONG g_frames;
static perf::Repeats* g_rep; static LONG g_sample; static long g_sum[3];
extern "C" { __attribute__((used)) unsigned swlpad_drawN[SLOTS]; __attribute__((used)) void* swlpad_drawWas[SLOTS]; __attribute__((used)) void* swlpad_drawUp; __attribute__((used)) volatile LONG swlpad_drawLook;
__attribute__((used, force_align_arg_pointer)) void swlpad_drawUpload(const char* o) { // the client's own buffer of constants: its copy of the bytes, their number
    if (frame::g_count != g_sample) { swlpad_drawLook = 0; g_sum[0] += g_rep->uploads; g_sum[1] += g_rep->again; g_sum[2] += g_rep->same; return; } if (*(void**)(o + 8) && *(int*)(o + 0x10) > 0 && *(int*)(o + 0x10) <= 65536) g_rep->add((uintptr_t)o, *(void**)(o + 8), *(int*)(o + 0x10)); } }
__attribute__((naked)) static void onUpload() { __asm__("cmpl $0,_swlpad_drawLook; je 1f; " PATCH_IN PATCH_SAVE "pushl %esi; call _swlpad_drawUpload; addl $4,%esp; " PATCH_LOAD PATCH_OUT "1: jmp *_swlpad_drawUp"); }
#define SWLPAD_COUNT(X) X(7) X(8) X(9) X(10) X(11) X(12) X(13) X(14) X(16) X(17) X(18) X(19) X(20) X(21) X(24) X(25) X(26) X(27) X(28) X(29) X(33) X(35) X(36) X(43) X(44) X(45) X(46) X(47) X(48) X(50) X(53) X(57)
#define X(n) __attribute__((naked)) static void on##n() { __asm__(PATCH_IN "incl _swlpad_drawN+4*" #n "; " PATCH_OUT "jmp *_swlpad_drawWas+4*" #n); }
SWLPAD_COUNT(X)
#undef X
struct One { int slot; void* to; }; static const One g_one[] = {
#define X(n) {n, (void*)on##n},
SWLPAD_COUNT(X)
#undef X
};
static bool slot(void** at, void* to, void* was) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; /* with the right to run: such a table of Windows or a driver may share its page with code another thread is in */ bool ok = InterlockedCompareExchangePointer(at, to, was) == was; VirtualProtect(at, 4, o, &o); return ok; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); U8* f = only(m, "55 8B EC 8B 46 0C 8D 48 FF 83 EC 0C 83 F9 07 77 15 FF 24 8D ?? ?? ?? ?? B8 02 00 00 00 EB 0C B8 03 00 00 00 EB 05 B8 01 00 00 00 8B 0D ?? ?? ?? ?? 8B 11 57 8D 7D F4 57 6A 00 50 8B 46 14 6A 00 50 51 8B 4A 38 FF D1 5F 85 C0 78 27 8B 56 10 8B 46 08");
        Text t[8]; for (int i = 0, k = f ? texts(m, t, 8) : 0; i < k; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f && g_ups < 64) g_up[g_ups++] = {p, (void*)onUpload, f};
        if (f && inside(*(void**)(f + 0x2D))) { g_ctx = *(ID3D11DeviceContext***)(f + 0x2D); swlpad_drawUp = f; found = g_ups > 0 && g_ups < 64 && frame::find(); } }
    snprintf(why, size, found ? "only to look, costs a little" : NOT_FOUND); return found;
}
static void sample() { if (swlpad_drawLook) return; g_rep->start(); g_sample = frame::g_count; swlpad_drawLook = 1; }
static void tick() { frame::post(0, sample); }
static bool g_stuck; // see t_views.h
static bool off() { bool ok = true; if (g_vt) for (auto& s : g_one) ok = slot(g_vt + s.slot, swlpad_drawWas[s.slot], s.to) && ok; g_vt = 0; if (!ok) g_stuck = true; for (int i = 0; i < g_ups; i++) patch::undo(g_up[i]); frame::done(0, 200); swlpad_drawLook = 0; return patch::quiet() && ok; }
static bool set(bool on) {
    if (!on) { bool ok = off(); ok = frame::drop() && ok; if (ok) { delete g_rep; g_rep = 0; } return ok; } if (g_stuck || !*g_ctx || !consts::tidy()) return false; /* it stands in the same places */ if (!g_rep) g_rep = new perf::Repeats; if (!frame::hold()) return false;
    memset(swlpad_drawN, 0, sizeof swlpad_drawN); memset(g_then, 0, sizeof g_then); memset(g_sum, 0, sizeof g_sum); g_frames = frame::g_count; g_vt = *(void***)*g_ctx; for (auto& s : g_one) swlpad_drawWas[s.slot] = g_vt[s.slot];
    bool ok = true; for (auto& s : g_one) ok = slot(g_vt + s.slot, s.to, swlpad_drawWas[s.slot]) && ok; for (int i = 0; i < g_ups; i++) ok = patch::lead(g_up[i]) && ok; if (!ok) { off(); frame::drop(); } return ok;
}
static int tell(char* o, int size) { // since the last time, a frame
    LONG f = frame::g_count, n = f - g_frames; if (n < 1) return snprintf(o, size, "no frame yet"); g_frames = f; unsigned d[SLOTS]; for (int i = 0; i < SLOTS; i++) { unsigned v = swlpad_drawN[i]; d[i] = (v - g_then[i]) / n; g_then[i] = v; }
    long s0 = g_sum[0] ? g_sum[0] : 1; return snprintf(o, size, "draws %u, instanced %u, map %u, constants %u, textures %u, samplers %u, shaders %u, vertices %u, indices %u, layouts %u, states %u, targets %u, clears %u, copies %u, resolves %u, queries %u, answers %u, uploads repeated %ld%%, same buffer %ld%%",
        d[12] + d[13], d[20] + d[21], d[14], d[7] + d[16], d[8] + d[25], d[10] + d[26], d[9] + d[11], d[18], d[19], d[17] + d[24], d[35] + d[36] + d[43] + d[44] + d[45], d[33], d[50] + d[53], d[46] + d[47] + d[48], d[57], d[27] + d[28], d[29], g_sum[1] * 100 / s0, g_sum[2] * 100 / s0);
}
} }
namespace tweak { static bool consts::other() { return calls::g_vt != 0; } }
