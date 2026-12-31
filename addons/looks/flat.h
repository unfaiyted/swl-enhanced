// Names over heads, the sign of an object, conversations and waypoints as the plain flat pictures they are, and a look at how large the client draws what is not flat. What was found out: docs/findings.md, "Names and signs that fill the screen"
// The game's interface tells the client for each of them how far away it is (_z). That makes nothing visibly smaller (0.07 % at 25 m), but it takes them out of the ordinary way of drawing into the one for pictures in space, with a camera of its own. That camera is the only thing left that could make a sign fill the screen.
#pragma once
#include <math.h>
#include "patch.h"
namespace flat {
typedef unsigned char U8; static const double FAR_ = 10000;
static patch::Call g_z, g_cam[3]; static void* g_setZ; static bool g_zOn, g_camOn; static volatile bool g_flat;
struct Seen { LONG kept, set, odd, cams, looks, wild, mended; float now, least, most, worst; double z; }; static Seen g_seen = {}; // kept: times something stayed flat; set: times it did not; odd: distances that make no sense; cams: how often the camera was worked out; looks: how often it was used; mended: made anew because it was wrong; wild: how often it was one that no screen needs; now, least, most: how large it draws, 1 is as it is meant
template <class T> static T& at(void* p, int o) { return *(T*)((char*)p + o); }
static bool plain(void* o) { char* g = at<char*>(o, 0x30); return !g || (at<double>(g, 0x40) == 0 && at<double>(g, 0x50) == 0 && at<double>(g, 0x58) == 0); } // not in space so far: no distance, not turned
extern "C" { __attribute__((used)) void* swlpad_looksZ; __attribute__((used, force_align_arg_pointer)) double __cdecl swlpad_looksFlat(void* o, double z) { // what the client is given instead. "Not a number" is what its own function leaves alone (0x126BF80)
    if (!(z >= 0 && z <= FAR_)) { g_seen.odd++; g_seen.z = z; } if (!o || !g_flat || !(z >= 0 && z <= FAR_) || at<void*>(at<void*>(o, 0), 0x54) != g_setZ) { g_seen.set++; return z; } g_seen.kept++; return plain(o) ? (double)NAN : 0; } } // one that is in space already gets 0
__attribute__((naked)) static void ours() { __asm__(PATCH_IN "pushl 4(%esp); call *_swlpad_looksZ; subl $8,%esp; fstpl (%esp); pushl 12(%edi); call _swlpad_looksFlat; addl $12,%esp; " PATCH_OUT "ret $4"); } // for the client's own "as a number": the value in ecx, one word on the stack, which it takes away, the result in st0. edi: the clip as the scripts know it, its picture 12 behind
typedef void(__thiscall* Cam)(char*);
static float large(char* m) { float w = at<float>(m, 0x22C), x = at<float>(m, 0x1F0); int wide = at<int>(m, 0x1C8) - at<int>(m, 0x1C0); return wide > 0 ? x / w * wide / 2 * 20 : 1; } // points on the screen for one point of the interface, at no distance. The client counts in twentieths
static bool wild(float v) { return !(v > .3f && v < 2.5f); }
__attribute__((force_align_arg_pointer)) static void __fastcall camera(char* m, void*) {
    patch::In in; bool anew = at<U8>(m, 0x270) != 0; ((Cam)g_cam[0].was)(m); float v = large(m); Seen& s = g_seen; if (anew) s.cams++; if (!s.looks++) s.least = s.most = v; s.now = v; if (v < s.least) s.least = v; if (v > s.most) s.most = v; if (wild(v)) { s.wild++; s.worst = v; if (g_flat && !anew) { at<U8>(m, 0x270) = 1; ((Cam)g_cam[0].was)(m); s.mended++; } } } // looked at before each picture in space, also when it is kept from before: one that was made for a small picture of its own would be many times too large for the screen. Then, if that is wanted, the client works it out again
static bool findZ(HMODULE m) {
    using namespace patch; U8* p = only(m, "8B 40 74 80 78 34 01 0F 85 ?? ?? ?? ?? 8B 4F 0C 8B 01 8B 57 FC 83 C0 54 89 85 78 FF FF FF 8B 42 7C 8D 4F FC FF D0 8B 8D 7C FF FF FF 50 E8 ?? ?? ?? ?? 8B 95 78 FF FF FF 8B 4F 0C 8B 02 83 EC 08 DD 1C 24 FF D0"); U8* t = p ? target(p + 45) : 0; if (!t || !code(t, 64)) return false; // _z of a clip: its value as a number, then the picture's own function for it
    U8* s = only(m, "55 8B EC 83 EC 08 DD 45 08 56 DD 55 F8 8B F1 8B 4D FC 8B C1 25 00 00 F0 7F 33 D2 75 14 3D 00 00 F0 7F 75 0D 8B 45 F8 81 E1 FF FF 0F 00 0B C1 75 75 DD 55 F8 39 55 F8 75 09 81 7D FC 00 00 F0 FF 74 13 DD 5D F8 39 55 F8 75 12 81 7D FC 00 00 F0 7F 75 09 EB 02 DD D8 D9 EE DD 5D 08 8B 46 10 85 C0 74 1C 8B 40 08 8B 10 8B C8 8B 82 00 01 00 00 FF D0 84 C0 74 09 8B CE E8 ?? ?? ?? ?? EB 0E 8B 16 8B 82 C4 00 00 00 6A 00 8B CE FF D0 8B 4E 30 DD 45 08 DD 59 40"); // that function: leaves "not a number" alone, and where it keeps the distance
    if (!s || !same(s + 0xA6, "DD D8 5E 8B E5 5D C2 08 00")) return false; g_setZ = s; g_z = {p + 45, (void*)ours, t}; swlpad_looksZ = t; return true;
}
static bool findCam(HMODULE m) { // the camera of what is in space, worked out anew when something about it has changed; three callers
    using namespace patch; U8* f = only(m, "53 8B DC 83 EC 08 83 E4 F0 83 C4 04 55 8B 6B 04 89 6C 24 04 8B EC 81 EC 28 01 00 00 A1 ?? ?? ?? ?? 33 C5 89 45 FC 56 8B F1 80 BE 70 02 00 00 00 57 0F 84 ?? ?? ?? ?? 8B 8E C0 01 00 00 8B 86 B0 01 00 00 3B C8 75 2E 8B 96 C8 01 00 00"); if (!f || !same(f + 0x28A, "8D 8E F0 01 00 00")) return false;
    Text t[8]; int n = texts(m, t, 8), k = 0; for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f) { if (k == 3) return false; g_cam[k++] = {p, (void*)camera, f}; } return k == 3;
}
static bool start(HMODULE m, bool flat) { g_flat = flat; memset((void*)&g_seen, 0, sizeof g_seen); if (!findZ(m) || !findCam(m)) return false; g_zOn = patch::lead(g_z); g_camOn = g_zOn; for (auto& c : g_cam) g_camOn = g_camOn && patch::lead(c); return g_camOn; }
static bool stop() { g_flat = false; if (g_zOn) { patch::undo(g_z); if (g_cam[0].at) for (auto& c : g_cam) patch::undo(c); } g_zOn = g_camOn = false; return patch::quiet(); } // what stayed flat gets its distance back with the interface's next look at it
}
