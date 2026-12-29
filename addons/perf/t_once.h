// onceonly: every part of a model has a block with its numbers and textures. When a list of things to draw is put in order the client builds the block of each, and when it then draws them in colour it throws each away and builds it again from the same (0xE324F4, because of its option MaterialTints).
// Ours stands at that second build. It is left out only if the block was built for this very list: every build takes a running number, and we remember where that stood when the client began to put the list in order. In everything else the client builds as before:
//  - lists that are drawn without having been put in order just before, or after another list came in between, or with another number of the pass;
//  - materials of kind 1A and 1B (what moves by itself or lies on the ground) and 16, and parts whose mesh is chosen by an object of their own;
//  - parts with more than 0.5 at +2B8: the build itself sets a bit of theirs then (+E0, bit 7, at 0xD0F4CA) after using the old one, so the second build can come out differently from the first;
//  - the passes D, E and 2C: there the build asks for sizes and contents of textures, which another thread may just be loading.
// blocks: changes nothing in the picture and costs time. The client also builds every block anew for every list, though most have not changed. This compares each new block with the one a repair would have kept, and counts how often that would have been wrong.
// Its other half counts for onceonly: is the second block really like the first?
#pragma once
#include <intrin.h>
#include <unordered_map>
extern "C" { void *swlpad_onceSort, *swlpad_onceDraw, *swlpad_onceBuild, *swlpad_onceReal, *swlpad_onceNoted[2]; volatile LONG *swlpad_onceNumber, *swlpad_oncePass; volatile LONG swlpad_onceFrom, swlpad_onceWas, swlpad_onceIn, swlpad_onceSpared; void* volatile swlpad_onceList; }
namespace tweak { namespace once {
using patch::U8; enum { SITES = 19 }; static patch::Call g_list[4], g_site[SITES], g_noted[2]; static int g_draw[2]; static U8* g_build; static LONG* g_total; static int g_users; static volatile bool g_skip, g_watch; // draw: which of the sites are the second build
struct Globals { const unsigned *tint, *bright, *far_, *target, *soft; const U8* const* around; const unsigned *turn, *fog; }; static Globals g_known;
template <class T> static T& at(const void* p, int off) { return *(T*)((U8*)p + off); }
// The list is put in order, then drawn. Only the client's drawing thread does either
__attribute__((naked)) static void onSort() { __asm__(PATCH_IN "pushl %eax; movl $0,_swlpad_onceIn; movl _swlpad_onceNumber,%eax; movl (%eax),%eax; movl %eax,_swlpad_onceFrom; movl _swlpad_oncePass,%eax; movl (%eax),%eax; movl %eax,_swlpad_onceWas; movl 8(%esp),%eax; movl %eax,_swlpad_onceList; popl %eax; pushl 4(%esp); call *_swlpad_onceSort; " PATCH_OUT "ret $4"); }
__attribute__((naked)) static void onList() { __asm__(PATCH_IN "pushl %eax; movl $0,_swlpad_onceIn; movl 8(%esp),%eax; cmpl _swlpad_onceList,%eax; jne 1f; movl _swlpad_oncePass,%eax; movl (%eax),%eax; cmpl _swlpad_onceWas,%eax; je 2f; testl %eax,%eax; jne 1f; cmpl $0x10,_swlpad_onceWas; jne 1f; 2: movl _swlpad_onceWas,%eax; cmpl $0xD,%eax; je 1f; cmpl $0xE,%eax; je 1f; cmpl $0x2C,%eax; je 1f; movl $1,_swlpad_onceIn; 1: popl %eax; " // the client draws a list of pass 10 twice, first as pass 0
    "pushl 16(%esp); pushl 16(%esp); pushl 16(%esp); pushl 16(%esp); call *_swlpad_onceDraw; addl $16,%esp; movl $0,_swlpad_onceIn; " PATCH_OUT "ret"); }
// The second build, with the part in ecx. The byte says that the block is up to date; the client has just cleared it. The number must lie between where it stood at the start and now: it runs round after some hours, and a block from long ago must not pass for a new one
__attribute__((naked)) static void onDraw() { __asm__(PATCH_IN "cmpl $0,_swlpad_onceIn; je 1f; movl 0xC8(%ecx),%eax; cmpl $0x1A,%eax; je 1f; cmpl $0x1B,%eax; je 1f; cmpl $0x16,%eax; je 1f; cmpl $0,0x330(%ecx); jne 1f; cmpl $0x3F000000,0x2B8(%ecx); jg 1f; movl 0x730(%ecx),%eax; testl %eax,%eax; je 1f; movl 0x58(%eax),%eax; subl _swlpad_onceFrom,%eax; movl _swlpad_onceNumber,%edx; movl (%edx),%edx; subl _swlpad_onceFrom,%edx; cmpl %edx,%eax; jae 1f; movb $1,0x734(%ecx); incl _swlpad_onceSpared; " PATCH_OUT "ret; 1: " PATCH_OUT "jmp *_swlpad_onceBuild"); }
static bool allowed(const U8* p) { int k = at<int>(p, 0xC8); const U8* b = at<const U8*>(p, 0x730); return swlpad_onceIn && k != 0x1A && k != 0x1B && k != 0x16 && !at<void*>(p, 0x330) && at<int>(p, 0x2B8) <= 0x3F000000 && b && at<unsigned>(b, 0x58) - (unsigned)swlpad_onceFrom < (unsigned)*swlpad_onceNumber - (unsigned)swlpad_onceFrom; } // the same in words

// ---------- blocks: the watcher ----------
enum Why { SURROUNDINGS, PASS, PARENT, GLOBALS, PART, UNKNOWN, WHYS }; static const char* const g_why[WHYS] = {"mirror picture", "pass", "parent", "options", "the part itself", "nothing we know"};
struct Print { unsigned long long numbers, slots, states; bool operator==(const Print& o) const { return numbers == o.numbers && slots == o.slots && states == o.states; } };
struct Inputs { unsigned long long around, globals, part; unsigned pass, parent; };
struct Entry { LONG number; float height; bool valid, noted; Print kept, last; Inputs in; }; // valid: a repair would still trust the block `kept`
static std::unordered_map<const U8*, Entry> g_parts; static unsigned g_quarter; static bool g_inside; static Entry* g_now; static Inputs g_in; static bool g_wasThere; static int g_second;
struct Counts { volatile LONG builds, looked, same, differ[WHYS], had, unclear, stray, again, wrong, kinds[256]; volatile unsigned long long clocks; }; static Counts g_n;
static unsigned long long mix(unsigned long long h, const void* p, int bytes) { auto w = (const unsigned*)p; for (int i = 0; i + 4 <= bytes; i += 4) h = (h ^ w[i / 4]) * 1099511628211ull, h ^= h >> 32; return h; }
static Print print(const U8* part) { // everything the build puts into a block. Left out: its running number, and what is worked out from the rest later on
    Print r = {}; const U8* b = at<const U8*>(part, 0x730); if (!b) return r; b += 0x10; unsigned long long h = 14695981039346656037ull;
    r.numbers = mix(mix(mix(h, at<void*>(b, 0), at<int>(b, 4)), at<void*>(b, 0x10), at<int>(b, 0x14)), b + 0x44, 4); r.states = mix(mix(h, b + 0x58, 0x1C4 - 0x58), b + 0x3C, 8); r.states = (r.states ^ b[0x1C7]) * 1099511628211ull;
    h = mix(h, b + 0x204, 0x50); for (int i = 0; i < 16; i++) { h = mix(h, b + 0x254 + i * 16, 12); h = (h ^ b[0x254 + i * 16 + 12]) * 1099511628211ull; } r.slots = h; return r; // of the last word only one byte is set, the others are whatever lay there
}
static Inputs inputs(const U8* p) {
    Inputs r = {}; unsigned long long h = 14695981039346656037ull; auto& g = g_known; r.around = mix(mix(h, p + 0x340, 4), p + 0x350, 16); const U8* a = *g.around; if (a) r.around = mix(mix(r.around, a + 0x68, 8), a + 0x74, 4);
    r.globals = h; for (auto w : {g.tint, g.bright, g.far_, g.target, g.soft}) r.globals = mix(r.globals, (const void*)((size_t)w & ~(size_t)3), 4); r.globals = mix(mix(r.globals, g.turn, 4), g.fog, 24);
    unsigned pass = *swlpad_oncePass; r.pass = (pass >= 0xD && pass <= 0xF) || pass == 0x29 || pass == 0x2C ? pass : 0; const U8* o = at<const U8*>(p, 0x10); r.parent = o ? (at<unsigned>(o, 0x16C) & 0x2000110) ^ (pass == 0x29 ? at<unsigned>(o, 0x258) * 2654435761u : pass == 0xF ? o[0x229] * 2654435761u : 0) : 0;
    r.part = mix(mix(h, p + 0x14, 0x730 - 0x14), p + 0x738, 0x7E0 - 0x738); return r;
}
static bool stray(const U8* p) { unsigned f = at<unsigned>(p, 0xE8), rows = f >> 7 & 7; return (f & 0x2000 && rows > 4) || ((f & 0x1800) == 0x1800 && !rows); } // a part has room for four rows that move its textures. With others the client sends what happens to lie on its stack, different each time (0xD0FACE, 0xD0FD73)
static bool mine(const U8* p) { return ((unsigned)(size_t)p >> 4) * 2654435761u >> 30 == g_quarter; } // a quarter of all parts at a time: all of them would cost more than the client's own work on them
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_onceNote(const U8* p) { // the client is about to clear the byte without looking
    if (!g_watch || !p || !mine(p)) return; unsigned long long t = __rdtsc(); auto i = g_parts.find(p); if (i != g_parts.end()) { auto& e = i->second; bool up = p[0x734] != 0;
        if (!up && !e.noted) e.valid = false; else if (!up) g_n.unclear = g_n.unclear + 1; e.noted = true; } g_n.clocks = g_n.clocks + (__rdtsc() - t); // cleared by somebody else since the last build: a change that was told, and a repair would heed it
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_onceBefore(const U8* p, const U8* back) {
    g_n.builds = g_n.builds + 1; if (g_inside || !mine(p)) return; if (stray(p)) { g_n.stray = g_n.stray + 1; return; } g_inside = true; unsigned long long t = __rdtsc(); g_second = 0; for (int i : g_draw) if (g_site[i].at + 5 == back) g_second = allowed(p) ? 2 : 1;
    const U8* b = at<const U8*>(p, 0x730); if (g_parts.size() > 60000) g_parts.clear(); auto& e = g_parts[p]; g_now = &e; g_wasThere = b && e.number == at<LONG>(b, 0x58) && e.number; if (!g_wasThere) { e = {}; if (b && g_second == 2) e.last = print(p); } if (!g_second) g_in = inputs(p); /* now, as the build changes the part, too */ g_n.clocks = g_n.clocks + (__rdtsc() - t);
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_onceAfter(const U8* p) {
    if (!g_now || !mine(p)) return; auto it = g_parts.find(p); if (it == g_parts.end() || &it->second != g_now) return; unsigned long long t = __rdtsc(); Entry& e = *g_now; g_now = 0; Print n = print(p); float height = at<float>(p, 0x7E0);
    const U8* b = at<const U8*>(p, 0x730); if (g_second == 2) { g_n.again = g_n.again + 1; if (!(n == e.last)) g_n.wrong = g_n.wrong + 1; }
    if (!g_second && b) { Inputs in = g_in; g_n.looked = g_n.looked + 1; if (g_wasThere && e.valid && !memcmp(&height, &e.height, 4)) {
            if (n == e.kept) g_n.same = g_n.same + 1; else { int w = in.around != e.in.around ? SURROUNDINGS : in.pass != e.in.pass ? PASS : in.parent != e.in.parent ? PARENT : in.globals != e.in.globals ? GLOBALS : in.part != e.in.part ? PART : UNKNOWN; g_n.differ[w] = g_n.differ[w] + 1; if (w >= PART) { auto& k = g_n.kinds[at<unsigned>(p, 0xC8) & 255]; k = k + 1; } } }
        else g_n.had = g_n.had + 1; e.kept = n; e.in = in; e.height = height; e.valid = true; } // had: the repair would have built it, too
    e.last = n; e.number = b ? at<LONG>(b, 0x58) : 0; e.noted = false; g_inside = false; g_n.clocks = g_n.clocks + (__rdtsc() - t);
}
__attribute__((naked)) static void onBuild() { __asm__(PATCH_IN "pushl %ecx; " PATCH_SAVE "movl 164(%esp),%eax; pushl %eax; pushl %ecx; call _swlpad_onceBefore; addl $8,%esp; " PATCH_LOAD "call *_swlpad_onceReal; " PATCH_SAVE "pushl 160(%esp); call _swlpad_onceAfter; addl $4,%esp; " PATCH_LOAD "popl %ecx; " PATCH_OUT "ret"); }
__attribute__((naked)) static void onPlain() { __asm__(PATCH_IN PATCH_SAVE "pushl %ebx; call _swlpad_onceNote; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_onceNoted"); } // the part in ebx
__attribute__((naked)) static void onBones() { __asm__(PATCH_IN PATCH_SAVE "pushl 208(%esp); call _swlpad_onceNote; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_onceNoted+4"); } // on the client's stack, 1C above the four words it has just pushed

static bool find() {
    using namespace patch; static bool looked, ok; if (looked) return ok; looked = true; HMODULE m = client(); U8* b = only(m, "55 8B EC 83 E4 F0 81 EC 54 03 00 00 53 56 57 8B F9 8B 87 C8 00 00 00 89 7C 24 24 C6 87 34 07 00 00 01 83 F8 1B 0F 85"); if (!b || !inside(b, 0x4CD2)) return false;
    U8* fresh = target(b + 0x1FE1); if (!fresh || !same(b + 0x1FE6, "A1 ?? ?? ?? ?? 8B 16 0F 57 C9 C7 42 38 03 00 00 00 83 F8 0D") || !same(b + 0x4CC5, "FF 05 ?? ?? ?? ?? 5F 5E 5B 8B E5 5D C3") || !same(fresh + 0x28, "A1 ?? ?? ?? ?? 66 0F EF C0 66 0F D6 46 3C 89 5E 44 89 46 48 40 6A 54 A3") || *(DWORD*)(fresh + 0x29) != *(DWORD*)(fresh + 0x40)) return false; // empties a block, and gives it its number
    U8* s = only(m, "56 E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 83 F8 17 74 05 83 F8 29 75 1B 39 3D"); if (!s || *(DWORD*)(s + 7) != *(DWORD*)(b + 0x1FE7)) return false; U8* sort = target(s + 1); static const int calls[] = {0x95, 0xCF, 0xEA}; U8* draw = target(s + 0x95); if (!sort || !draw || !same(sort, "55 8B EC A1") || !same(draw, "55 8B EC A1") || !same(s + 0x7E, "89 3D ?? ?? ?? ?? E8") || !same(s + 0x9C, "C7 05 ?? ?? ?? ?? 10 00 00 00")) return false;
    g_list[0] = {s + 1, (void*)onSort, sort}; for (int i = 0; i < 3; i++) { if (target(s + calls[i]) != draw || (s[calls[i] - 1] != 0x56)) return false; g_list[i + 1] = {s + calls[i], (void*)onList, draw}; } // the list is what is pushed last
    U8* d[2] = {only(m, "80 3D ?? ?? ?? ?? 00 74 4D C6 80 34 07 00 00 00 80 3D ?? ?? ?? ?? 00 74 0B 8B C8 E8 ?? ?? ?? ?? 8B 44 24 14 80 B8 34 07 00 00 00 75 0B 8B C8 E8 ?? ?? ?? ?? 8B 44 24 14 8B 80 30 07 00 00"), only(m, "80 3D ?? ?? ?? ?? 00 74 3F C6 87 34 07 00 00 00 80 3D ?? ?? ?? ?? 00 74 07 8B CF E8 ?? ?? ?? ?? 80 BF 34 07 00 00 00 75 07 8B CF E8 ?? ?? ?? ?? 8B BF 30 07 00 00")}; if (!d[0] || !d[1]) return false; d[0] += 0x2F; d[1] += 0x2B;
    Text t[8]; int n = texts(m, t, 8), k = 0, two = 0; for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == b) { if (k < SITES) { g_site[k] = {p, (void*)onBuild, b}; if (p == d[0] || p == d[1]) g_draw[two++] = k; } k++; } if (k != SITES || two != 2) return false;
    U8 *plain = only(m, "8B 4B 64 8B F0 89 4C 24 18 E8 ?? ?? ?? ?? 8B 4C 24 18 0B C8 A1"), *bones = only(m, "8B 54 24 30 52 8D 83 60 02 00 00 50 8B 44 24 20 50 57 8B C6 E8 ?? ?? ?? ?? 8B 7D 08 83 C4 10 84 C0"); if (!plain || !bones) return false; plain += 9; bones += 20; // the last calls before the two places that clear the byte without looking
    if (!same(plain + 0x164, "C6 83 34 07 00 00 00 F3 0F 11 83 E0 07 00 00") || !same(bones + 0x101, "8B 44 24 1C C6 80 34 07 00 00 00 F3 0F 11 80 E0 07 00 00") || !target(plain) || !target(bones)) return false; g_noted[0] = {plain, (void*)onPlain, target(plain)}; g_noted[1] = {bones, (void*)onBones, target(bones)};
    U8* all = only(m, "8B 15 ?? ?? ?? ?? B8 ?? ?? ?? ?? F0 0F C1 10 6A 28 8D 4D D0 51 89 3D"); if (!all || *(DWORD*)(all + 2) != *(DWORD*)(b + 0x4CC7) || *(DWORD*)(all + 23) != *(DWORD*)(all + 2)) return false; // once a frame the client adds its count of builds to a sum
    if (!same(b + 0x2453, "80 3D") || !same(b + 0x27FB, "F3 0F 10 0D") || !same(b + 0x3A71, "A1") || !same(b + 0x429F, "A0") || !same(b + 0x49F0, "A1")) return false; U8* turn = target(b + 0x43DF); if (!turn || !same(turn + 0x29, "F3 0F 10 05") || !same(turn + 0x6E, "F3 0F 5E 0D")) return false;
    g_known = {*(unsigned**)(b + 0x2455), *(unsigned**)(b + 0x2455), *(unsigned**)(b + 0x27FF), *(unsigned**)(b + 0x3A72), *(unsigned**)(b + 0x42A0), *(U8***)(b + 0x49F1), *(unsigned**)(turn + 0x2D), *(unsigned**)(turn + 0x72) - 5}; for (const void* v : {(const void*)g_known.tint, (const void*)g_known.far_, (const void*)g_known.target, (const void*)g_known.soft, (const void*)g_known.around, (const void*)g_known.turn, (const void*)g_known.fog}) if (!inside(v)) return false;
    swlpad_onceNumber = *(volatile LONG**)(fresh + 0x29); swlpad_oncePass = *(volatile LONG**)(s + 7); g_total = *(LONG**)(all + 7); if (!inside((void*)swlpad_onceNumber) || !inside((void*)swlpad_oncePass) || !inside(g_total)) return false;
    swlpad_onceSort = sort; swlpad_onceDraw = draw; swlpad_onceBuild = swlpad_onceReal = g_build = b; swlpad_onceNoted[0] = g_noted[0].was; swlpad_onceNoted[1] = g_noted[1].was; return ok = true;
}
static bool aim() { // the two second builds serve both switches: ours if it is left out, then the watcher, then the client
    swlpad_onceBuild = g_watch ? (void*)onBuild : (void*)g_build; bool ok = true; for (int i : g_draw) { auto c = g_site[i]; c.to = g_skip ? (void*)onDraw : g_watch ? (void*)onBuild : (void*)g_build; U8* now = c.at + 5 + *(int*)(c.at + 1); if (now != (U8*)onDraw && now != (U8*)onBuild && now != g_build) { ok = false; continue; } ok = patch::lead(c) && ok; } return ok;
}
static bool lists(bool on) { if (on) { if (g_users++) return true; swlpad_onceIn = 0; swlpad_onceList = 0; bool ok = true; for (auto& c : g_list) ok = ok && patch::lead(c); return ok; } if (--g_users) return true; bool ok = true; for (auto& c : g_list) ok = patch::undo(c) && ok; return ok; }
static bool can(char* why, int size) { bool ok = find() && frame::find(); snprintf(why, size, "%s", ok ? "both builds were found" : NOT_FOUND); return ok; }
struct Since { LONG frames, builds; void begin() { frames = frame::g_count; builds = *(volatile LONG*)g_total; } int step(LONG* made) { LONG f = frame::g_count, b = *(volatile LONG*)g_total; int n = f - frames; *made = b - builds; frames = f; builds = b; return n; } };
static Since g_since[2]; static LONG g_told;
static bool set(bool on) {
    if (on) { if (!frame::hold()) return false; g_told = swlpad_onceSpared; g_since[0].begin(); bool ok = lists(true); g_skip = true; if (ok && aim()) return true; set(false); return false; }
    g_skip = false; bool ok = aim(); if (!ok) patch::g_led = true; ok = lists(false) && ok; ok = patch::quiet() && ok; return frame::drop() && ok;
}
static int tell(char* o, int size) { LONG made, n = g_since[0].step(&made), s = swlpad_onceSpared; LONG spared = s - g_told; g_told = s; if (n < 1) return snprintf(o, size, "no frame yet"); return snprintf(o, size, "blocks built %.0f a frame (the client's own count), left out %.0f", (double)made / n, (double)spared / n); }
} // once
namespace blocks {
using namespace once;
static bool set(bool on) {
    if (on) { if (!frame::hold()) return false; g_parts.clear(); g_n = {}; g_now = 0; g_inside = false; g_quarter = (g_quarter + 1) & 3; g_since[1].begin(); bool ok = lists(true); g_watch = true; ok = ok && aim(); for (int i = 0; i < SITES; i++) if (i != g_draw[0] && i != g_draw[1]) ok = ok && patch::lead(g_site[i]); for (auto& c : g_noted) ok = ok && patch::lead(c); if (ok) return true; set(false); return false; }
    g_watch = false; bool ok = aim(); if (!ok) patch::g_led = true; for (int i = 0; i < SITES; i++) if (i != g_draw[0] && i != g_draw[1]) ok = patch::undo(g_site[i]) && ok; for (auto& c : g_noted) ok = patch::undo(c) && ok; ok = lists(false) && ok; ok = patch::quiet() && ok; return frame::drop() && ok;
}
static double perMs() { static LARGE_INTEGER f, a; static unsigned long long t; if (!f.QuadPart) { QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a); t = __rdtsc(); Sleep(20); } LARGE_INTEGER b; QueryPerformanceCounter(&b); return (double)(__rdtsc() - t) / ((b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart); }
static int tell(char* o, int size) { // since the last time
    static Counts then; Counts n; memcpy((void*)&n, (const void*)&g_n, sizeof n); if (n.builds < then.builds) memset((void*)&then, 0, sizeof then); LONG made; int f = g_since[1].step(&made); if (f < 1) return snprintf(o, size, "no frame yet"); auto d = [&](volatile LONG Counts::*m) { return n.*m - then.*m; }; LONG differ = 0; for (int i = 0; i < WHYS; i++) differ += n.differ[i] - then.differ[i];
    int at = snprintf(o, size, "built %.0f a frame, costs %.2f ms; second builds %ld, not like the first %ld; of %ld first ones (a quarter of the parts) a repair would keep %ld rightly, %ld wrongly", (double)made / f, (n.clocks - then.clocks) / perMs() / f, d(&Counts::again), d(&Counts::wrong), d(&Counts::looked), d(&Counts::same), differ); if (LONG k = d(&Counts::unclear); k && at < size) at += snprintf(o + at, size - at, ", unclear %ld", k); if (LONG k = d(&Counts::stray); k && at < size) at += snprintf(o + at, size - at, ", stray %ld", k);
    for (int i = 0; i < WHYS && at < size; i++) if (LONG k = n.differ[i] - then.differ[i]) at += snprintf(o + at, size - at, ", %s %ld", g_why[i], k); for (int i = 0; i < 256 && at < size; i++) if (LONG k = n.kinds[i] - then.kinds[i]) at += snprintf(o + at, size - at, ", kind %X %ld", i, k);
    memcpy((void*)&then, (const void*)&n, sizeof n); return at < size ? at : size - 1;
}
} }
