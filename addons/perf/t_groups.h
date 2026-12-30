// groups: only counts, and changes nothing. When a list of things to draw is in order, equal things stand together as one group, and with `instance` a group is one call. This says how many groups there are in the colour of the picture, why they are not one with another, and how often the material changes from one group to the next (docs/client/visibility.md, 2 and 3).
// In one frame of 16, where the client gives back its working area: then the table of groups is finished, and nothing has been drawn yet. Only read are the table, the things, and of the first part of each group the numbers from which the client has just worked out its key.
// Material: the client's own check value of the state and the textures (0xDC3010). Mesh: its buffers and the piece of them. What else must be equal is told apart in four.
#pragma once
#include <algorithm>
extern "C" { void* swlpad_groupsWas; }
namespace tweak { namespace groups {
using patch::U8; using order::List; template <class T> static T at(const void* p, int off) { return *(const T*)((const U8*)p + off); }
enum { EACH = 16, MOST = 4096, OTHERS = 4 }; struct Group { unsigned material, mesh, rest[OTHERS], layer; int things; }; static Group g_g[MOST]; static unsigned short g_i[MOST]; // written by the client's drawing thread only
static patch::Call g_call; static void* g_known; static LONG g_frame; static bool g_look;
enum { FRAMES, THINGS, GROUPS, ALONE, CLEAR, CLEARED, UNKNOWN, CHANGES, MATERIALS, BY_MESH, BY_MATERIAL, BY_REST, NOTHING, DIFF, SUMS = DIFF + OTHERS }; // clear: groups of what one can see through, or that lies on something else. Their order counts and is not looked at
static volatile unsigned long long g_sum[SUMS], g_ticks; static unsigned long long g_then[SUMS + 1];
static unsigned mix(unsigned h, const void* p, int bytes) { auto w = (const unsigned*)p; for (int i = 0; i < bytes / 4; i++) h = (h ^ w[i]) * 16777619u, h ^= h >> 15; return h; }
static void add(int i, unsigned long long n) { g_sum[i] = g_sum[i] + n; }
static bool take(const char* e, int things, Group& o) { // e: the first thing of a group, as the client has it, 4 bytes behind its beginning. false: its material cannot be told
    const U8 *p = at<const U8*>(e, 0x84), *b = p ? at<const U8*>(p, 0x730) : 0; if (!b || at<int>(b, 0x40) != 0xC) return false; o.material = at<unsigned>(b, 0x44); o.things = things; o.layer = at<unsigned>(e, 0x68) & 0x3F; // the block is 10 further in
    int piece = at<int>(e, 0x88); unsigned h = mix(mix(1, p + 0x304, 24), e + 0x88, 8) ^ at<unsigned short>(p, 0x328); if (const U8* t = at<const U8*>(p, 0x18); piece >= 0 && t) h = mix(h, t + piece * 8, 8); o.mesh = h;
    o.rest[0] = at<unsigned>(p, 0x64); o.rest[1] = mix(1, p + 0xE0, 20); o.rest[2] = mix(mix(1, p + 0x274, 24), p + 0x294, 12); o.rest[3] = mix(mix(1, p + 0x340, 4), p + 0x360, 4); return true;
}
static void judge(int n) { // the groups of one list, in the order in which they are drawn
    for (int i = 0; i < n; i++) g_i[i] = (unsigned short)i; auto less = [](auto f) { std::sort(g_i, g_i + f.n, [&](int a, int b) { auto x = f(a), y = f(b); return x != y ? x < y : a < b; }); };
    for (int i = 1; i < n; i++) if (g_g[i].material != g_g[i - 1].material || g_g[i].layer != g_g[i - 1].layer) add(CHANGES, 1); if (n) add(CHANGES, 1);
    struct By { int n, what; unsigned long long operator()(int i) const { auto& g = g_g[i]; return what == 0 ? (unsigned long long)g.layer << 32 | g.material : what == 1 ? (unsigned long long)g.material << 32 | g.mesh : what == 2 ? g.mesh : g.material; } };
    static U8 like[MOST]; memset(like, 0, n); static int first[MOST]; By by{n, 0}; less(by); for (int i = 0; i < n; i++) if (!i || by(g_i[i]) != by(g_i[i - 1])) add(MATERIALS, 1);
    for (int w = 1; w < 4; w++) { by = {n, w}; less(by); int from = 0; for (int i = 0; i <= n; i++) if (i == n || by(g_i[i]) != by(g_i[from])) { for (int k = from; i - from > 1 && k < i; k++) { like[g_i[k]] |= 1 << w; if (w == 1) first[g_i[k]] = g_i[from]; } from = i; } }
    for (int i = 0; i < n; i++) { if (like[i] & 2) { add(BY_REST, 1); if (first[i] != i) for (int k = 0; k < OTHERS; k++) if (g_g[i].rest[k] != g_g[first[i]].rest[k]) add(DIFF + k, 1); } else add(like[i] & 4 ? BY_MATERIAL : like[i] & 8 ? BY_MESH : NOTHING, 1); }
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_groupsLook(const List* l) {
    LONG f = frame::g_count; if (f != g_frame) { g_frame = f; g_look = f % EACH == 0; if (g_look) add(FRAMES, 1); } if (!g_look || !l || l->n <= 0 || !l->at || !*l->at || !*order::g_data) return; auto t = __rdtsc(); const U8 *p = *order::g_data + l->from, *z = *order::g_data + l->to; int n = 0;
    while (p + 12 <= z) { int k = at<int>(p, 4); if (k < 1 || k > (z - p) / 4 - 2) break; const char* e = *l->at + at<int>(p, 8); p += 8 + k * 4; void** what = at<void**>(e, 0x64); if (!what || at<void**>(what, 0)[6] != g_known) continue; // only the colour pass has this key
        unsigned flags = at<unsigned>(e, 4); add(THINGS, k); add(GROUPS, 1); if (k == 1) add(ALONE, 1); if (flags & 1 || (flags & 0x100100) == 0x100 || flags & 0x10000 || e[0x60]) { add(CLEAR, 1); add(CLEARED, k); continue; } if (n < MOST && take(e, k, g_g[n])) n++; else add(UNKNOWN, 1); }
    judge(n); g_ticks = g_ticks + (__rdtsc() - t);
}
__attribute__((naked)) static void onDone() { __asm__(PATCH_IN PATCH_SAVE "pushl -48(%ebp); call _swlpad_groupsLook; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_groupsWas"); } // the client's only caller has the list in esi, which the function has put on its stack behind 28 bytes and ebx
static bool can(char* why, int size) {
    static bool looked, ok; if (!looked) { looked = true; char w[96]; U8* s = patch::only(client(), "56 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 83 F8 17 74 05 83 F8 29 75 1B 39 3D"); ok = cold::can(w, sizeof w) && s; U8* f = ok ? order::g_take - 0x61 : 0; ok = ok && (patch::target(s + 1) == f || swlpad_onceSort == f) /* onceonly may stand there already */ && patch::same(f, "55 8B EC A1 ?? ?? ?? ?? 83 EC 28 53 8B 5D 08 56 57") && patch::same(order::g_give - 3, "8B 45 F4 E8 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C2 04 00"); if (ok) { g_known = cold::g_known; swlpad_groupsWas = patch::target(order::g_give); g_call = {order::g_give, (void*)onDone, swlpad_groupsWas}; ok = swlpad_groupsWas != 0; } }
    snprintf(why, size, "%s", ok ? "the place where the groups are finished was found" : NOT_FOUND); return ok;
}
static bool set(bool on) {
    if (on) { for (auto& v : g_sum) v = 0; g_ticks = 0; memset(g_then, 0, sizeof g_then); g_look = false; g_frame = -1; if (!frame::hold()) return false; if (patch::lead(g_call)) return true; set(false); return false; }
    bool ok = patch::undo(g_call); ok = patch::quiet() && ok; return frame::drop() && ok;
}
static int tell(char* o, int size) { // since the last time, a frame
    double v[SUMS]; unsigned long long now[SUMS + 1]; for (int i = 0; i < SUMS; i++) now[i] = g_sum[i]; now[SUMS] = g_ticks; unsigned long long n = now[FRAMES] - g_then[FRAMES]; if (!n) return snprintf(o, size, "no frame yet"); for (int i = 0; i < SUMS; i++) v[i] = (double)(now[i] - g_then[i]) / n; double t = (double)(now[SUMS] - g_then[SUMS]) / n / EACH; memcpy(g_then, now, sizeof now);
    return snprintf(o, size, "in the colour, a frame: %.0f things in %.0f groups, %.0f of these with one thing; %.0f groups lie on others or can be seen through. Of the rest: the material changes %.0f times, %.0f would do if it were the order; not one with another group because of numbers %.0f (part %.0f, colours %.0f, pictures %.0f, last %.0f), because of the material %.0f, because of the mesh %.0f, nothing alike %.0f; not told %.0f. This costs %.0f ticks a frame",
        v[THINGS], v[GROUPS], v[ALONE], v[CLEAR], v[CHANGES], v[MATERIALS], v[BY_REST], v[DIFF], v[DIFF + 1], v[DIFF + 2], v[DIFF + 3], v[BY_MATERIAL], v[BY_MESH], v[NOTHING], v[UNKNOWN], t);
}
} }
