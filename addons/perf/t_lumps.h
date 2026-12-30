// lumps: every frame the client works out for each fixed thing how much detail it needs at its distance, and orders the meshes of the new step. Usually about 7 change in a frame, but when running into a new part up to 600 at once: 2 ms for ordering and 10 ms for taking them in, in one frame.
// With this a frame has a share (lumps.h). What is over it keeps its step, and the client asks again at its next look by itself, as it still sees the difference. Nothing is remembered by us.
// Only for what is in the picture already, with more or less detail. What is not there yet, and what is to go, passes at once: this way also carries treasures and other things to click on, what figures hold, and models of spells, and none of it may appear later than without us. Characters do not come here at all: they have nobody to order meshes from, and the client is then not even asked by us.
// And only for what is far away, beyond the reach of any targeting: with another step a thing has another outline, by which the client decides what is seen (t_reach.h). What is nearer changes in the same frame as in the client alone, however many there are at once. If it is not known how far that is, nothing is put off.
// Ours stand at two calls: the look at all things, to know where a frame begins, and the look at one. For that one call we put ourselves in the place of the one who orders its meshes, so we hear the step the client has chosen; then we pass it on, or give the thing its old step back.
// `margin` (t_margin.h) stands here too, as both need the same call. Each works without the other; our calls are there as long as one of them is on.
#pragma once
#include "lumps.h"
#include "t_reach.h"
namespace tweak { namespace lumped {
using patch::U8; typedef __attribute__((stdcall, regparm(1))) void (*Look)(char* thing, float dist, float size); typedef __attribute__((thiscall)) bool (*Order)(void* who, int step); // the thing comes in eax
enum { SHOWN = 0x29, HAD = 0x2A, WHO = 0x2C }; // of a thing: the step in the picture, the step asked for last, who orders its meshes
static patch::Call g_call[3]; static Look g_look; static void (*g_all_)(); static ::lumps::Share g_s; static bool g_in; static int g_step; static volatile bool g_spread, g_fresh; static int g_users; // the last three only on the thread that looks
static volatile unsigned g_new, g_changed, g_gone, g_late, g_frames, g_most, g_lump, g_back, g_again; static volatile double g_long;
// Two counts for docs/client/models.md. Does a thing go back to the step it had less than 10 s before? Then a margin between coming and going would spare both ways. And what are the rare long looks made of: how many things, what they asked for, and was a zone just arriving?
struct Past { char* thing; void* model; int step; DWORD at; }; static Past g_past[1 << 14]; static DWORD g_tick; // the step before the last change. Two things at one place of the table: the later counts, so rather too few are found
struct Looked { unsigned looked, came, changed, went; double ms, order; int zone; }; static Looked g_now, g_worst; static volatile unsigned g_slow; static long long g_order; static volatile DWORD g_zoneAt; static void zone() { g_zoneAt = GetTickCount() | 1; } // order: the time for ordering the meshes alone. zone: seconds since the addon saw another zone, -1: never. It looks every few seconds, so a frame can be a little before that
static void remember(char* t, int step, int had) { auto& p = g_past[(unsigned)t / 16 * 2654435761u >> 18]; void* model = *(void**)t; if (p.thing == t && p.model == model && p.step == step && g_tick - p.at < 10000) { if (step >= 0 && had >= 0) g_back = g_back + 1; else g_again = g_again + 1; } p = {t, model, had, g_tick}; }
// margin: factor on the distance, 1: off. What is held is marked by one bit in a small table: a few may share one, so the counts are not exact, but nothing depends on them
static volatile float g_margin = 1; static float g_width = 1; static unsigned g_marks[2048]; static unsigned g_hold; static volatile unsigned g_kept, g_spared, g_let; // g_width: the factor in this look. g_hold: held in this look. g_kept: the most in one look; g_spared: were let be until the client wanted them as they are again; g_let: went or changed after all
static bool mark(char* t, int set) { unsigned h = (unsigned)t / 16 * 2654435761u >> 16, &w = g_marks[h / 32], b = 1u << h % 32; bool was = w & b; if (set > 0) w |= b; else if (!set) w &= ~b; return was; }
static float g_limit; static reaching::Known g_eye; static volatile unsigned g_close, g_looks, g_blind; static volatile float g_told; // the limit of this look, below 0: not known. Changes within it; looks, and those without a limit; the last limit
static bool away(const char* t, float dist) { // is its near edge beyond the limit? By the client's own sum, and by the place of the camera as well, should the client have gone by another viewer
    if (!(g_limit > 0)) return false; float half = *(const float*)(t + 0x24) * *(const float*)(t + 0x20) * .5f; auto p = (const float*)(t + 0x10); float x = p[0] - g_eye.eye[0], y = p[1] - g_eye.eye[1], z = p[2] - g_eye.eye[2], l = g_limit + half; return dist > l && x * x + y * y + z * z > l * l;
}
static __attribute__((thiscall)) bool hear(void*, int step) { g_step = step; return true; } static void* g_ears[] = {(void*)hear}; static void* g_we[] = {g_ears};
static __attribute__((stdcall, regparm(1))) void onOne(char* t, float dist, float size) {
    void*& who = *(void**)(t + WHO); void* w = who; if (g_in) g_now.looked++; if (!g_in) { patch::In in; return g_look(t, dist, size); } if (!w) return g_look(t, dist, size); // the first: a look that began before we were there
    int had = (signed char)t[HAD], shown = (signed char)t[SHOWN]; enum { NONE = 1000 }; g_step = NONE; who = g_we; g_look(t, dist, size); int step = g_step; if (step == NONE) { who = w; if (g_width > 1 && mark(t, -1)) { mark(t, 0); g_spared = g_spared + 1; } return; } // as before
    bool far_ = away(t, dist); if (far_ && g_width > 1 && shown >= 0 && ::lumps::Margin::less(step, had)) { t[HAD] = (char)had; g_step = NONE; g_look(t, dist / g_width, size * g_width * g_width); int nearer = g_step == NONE ? had : g_step; if (::lumps::Margin::keep(step, had, nearer)) { t[HAD] = (char)had; who = w; mark(t, 1); g_hold++; return; } t[HAD] = (char)step; } who = w; // the size is squared, as the client hands it over
    if (g_width > 1 && mark(t, -1)) { mark(t, 0); g_let = g_let + 1; } if (g_spread && !g_s.take(step, had, shown, !far_)) { t[HAD] = (char)had; return; }
    if (step < 0) { g_gone = g_gone + 1; g_now.went++; } else if (::lumps::Share::free(step, had, shown)) { g_new = g_new + 1; g_now.came++; } else { g_changed = g_changed + 1; g_now.changed++; if (!far_) g_close = g_close + 1; }
    remember(t, step, had); LARGE_INTEGER a, b; QueryPerformanceCounter(&a); (*(Order**)w)[0](w, step); QueryPerformanceCounter(&b); g_order += b.QuadPart - a.QuadPart;
}
static void onAll() {
    patch::In in; LARGE_INTEGER a, b, f; QueryPerformanceCounter(&a); g_tick = GetTickCount(); g_now = {}; g_order = 0; g_hold = 0; if (g_fresh) { g_fresh = false; g_s = {}; } float m = g_margin; if (m <= 1 && g_width > 1) memset(g_marks, 0, sizeof g_marks); g_width = m; g_limit = reaching::now(g_eye) ? ::reach::limit(g_eye.camera, g_eye.aim) : -1; g_looks = g_looks + 1; if (g_limit > 0) g_told = g_limit; else g_blind = g_blind + 1; g_in = true; g_all_(); g_in = false; QueryPerformanceCounter(&b); QueryPerformanceFrequency(&f); double ms = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; if (ms > g_long) g_long = ms;
    if (ms > 5) { g_slow = g_slow + 1; if (ms > g_worst.ms) { g_now.ms = ms; g_now.order = g_order * 1e3 / f.QuadPart; DWORD z = g_zoneAt; g_now.zone = z ? (int)(g_tick - z) / 1000 : -1; g_worst = g_now; } } if (g_hold > g_kept) g_kept = g_hold;
    unsigned left = g_s.left, took = g_s.took; if (left) { g_late = g_late + left; g_frames = g_frames + 1; if (left > g_most) g_most = left; } if (took > g_lump) g_lump = took; g_s.end();
}
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* one = only(m, "F3 0F 59 D2 F3 0F 11 54 24 04 8B C6 F3 0F 11 04 24 E8 ?? ?? ?? ?? 5F 8B E5 5D 8B E3 5B C2 04 00"); // the look at one thing, at the end of the way to it from the camera
        U8* all = only(m, "0F 82 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 ?? 3B 83 78 74 01 74 35"); U8 *f = one ? target(one + 17) : 0, *g = all ? target(all + 6) : 0; // the look at all. The ?? is the byte "checks" changes
        ok = f && g && inside(f, 0x170) && same(f, "55 8B EC 51 53 56 8B F0 A1") && same(f + 0x138, "3A 5E 2A 74 21 8B 4E 2C 88 5E 2A 85 C9 75 0D E8 ?? ?? ?? ?? 5F 5E 5B 59 5D C2 08 00 8B 11 8B 12 0F BE C3 50 FF D2 5F 5E 5B 59 5D C2 08 00") // another step than before? Note it, and tell the one who orders, or else change at once
            && inside(g, 16) && same(g, "55 8B EC 83 EC 14 53 8B 1D")
            && only(m, "80 BE 29 02 00 00 FF 75 63 A1") && only(m, "83 BE 2C 02 00 00 00 8A 86 2A 02 00 00 88 86 29 02 00 00 74 0C"); // when meshes have come: was nothing in the picture, then show it; and now the step asked for last is the one in the picture. That is what SHOWN means to us
        if (ok) { ok = reaching::can(); g_call[0] = {all + 6, (void*)onAll, g}; g_call[1] = {one + 17, (void*)onOne, f}; g_call[2] = reaching::g_call; g_all_ = (void (*)())g; g_look = (Look)f; } }
    snprintf(why, size, ok ? "the look at all things was found" : "this client is not as expected"); return ok;
}
static bool hold() { using namespace patch; if (g_users) return g_users++, true; if (lead(g_call[2]) && lead(g_call[0]) && lead(g_call[1])) return g_users = 1, true; undo(g_call[2]); undo(g_call[1]); undo(g_call[0]); quiet(); return false; }
static bool drop() { using namespace patch; if (--g_users) return true; bool ok = undo(g_call[1]); ok = undo(g_call[0]) && ok; ok = undo(g_call[2]) && ok; return quiet() && ok; }
static bool set(bool on) {
    if (on) { g_fresh = true; memset(g_past, 0, sizeof g_past); g_worst = {}; g_new = g_changed = g_gone = g_late = g_frames = g_most = g_lump = g_back = g_again = g_slow = g_close = g_looks = g_blind = 0; g_long = 0; g_spread = true; if (hold()) return true; g_spread = false; return false; }
    g_spread = false; return drop();
}
static int tell(char* o, int size) { // since the last time
    int n = snprintf(o, size, "%u things came into the picture, %u changed their step, %u let go; in %u frames %u put off, at most %u at once; most in one frame %u, longest look at all %.1f ms", g_new, g_changed, g_gone, g_frames, g_late, g_most, g_lump, g_long);
    auto add = [&](const char* t, auto... v) { if (n < size) n += snprintf(o + n, size - n, t, v...); }; add("; back within 10 s: %u to the step before, %u gone and come or come and gone", g_back, g_again);
    add("; %u changes were near and never wait", g_close); if (g_told > 0) add(" (within %.0f m)", g_told); if (g_blind) add("; in %u of %u frames how near was not known, so nothing waited", g_blind, g_looks);
    if (g_slow) { Looked w = g_worst; add("; %u looks over 5 ms, the longest at %u things, %u came, %u changed, %u went, %.1f ms of it for ordering meshes", g_slow, w.looked, w.came, w.changed, w.went, w.order); if (w.zone >= 0) add(", %d s after a change of zone", w.zone); }
    g_new = g_changed = g_gone = g_late = g_frames = g_most = g_lump = g_back = g_again = g_slow = g_close = g_looks = g_blind = 0; g_told = 0; g_long = 0; g_worst = {}; return n;
}
} }
