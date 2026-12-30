// news: only counts. In every frame the drawing thread asks each of the thousands of groups of things to draw whether it has news (see ahead). It would be enough if the groups told. This finds out whether that would be right: it notes who tells, and just before the client asks it looks itself for a group that has news although nobody told. There must never be one.
//  - Five places set one of the two marks, or take the last thing out of a group, and one makes a group. Each does it under one lock of the client, and we stand where it lets go of that lock: there the group is in a register, and no other thread is at the groups.
//  - The client asks under the same lock (and another before it). We stand where it takes the two, so between our look and its own nothing can change.
//  - Nothing of the client is written to but the address of what is called at these places. Each is put in one go, so a thread calls either Windows or us.
// "told" (t_told.h) uses the same places and the same table, and does the client's work with it. With both on, news are counted only where the whole tree is looked through, at least every 16th frame.
// The first look only clears the table: what was told before we were there is not known. If "ahead" leaves out the client's look, ours is left out too, and what was told is kept for the next.
#pragma once
#include "news.h"
extern "C" { __attribute__((used)) void **swlpad_newsEnter, **swlpad_newsLeave; __attribute__((used)) patch::U8 *swlpad_newsSecond, *swlpad_newsEnd; } // where the client keeps the address of the two functions of Windows; where it goes on once it holds both locks; where it is done and gives them back
namespace tweak { namespace telling {
using patch::U8; using namespace ::news; enum { THREADS = 3 }; // the one that draws, the main one, any other
struct Sum { unsigned looks, busy, all, most, what[WHAT], empty, idle, unknown, told[WHO][THREADS]; }; // looks: frames. busy: with any news. all, most: groups with news. empty: frames with an empty group. unknown: frames without an answer
static Told g_told; static volatile unsigned g_total; static Sum g_sum; static unsigned g_missed[WHAT], g_checked, g_outside, g_lost; static int g_groups; static unsigned g_run; static bool g_first; // g_missed to g_lost: since it was switched on. g_lost: groups that came or went and we did not see it
static struct { int what, users, flags, frame; } g_example; static CRITICAL_SECTION* g_lock; static ahead::Node* g_tree; static U8* g_back; static int g_made, g_gone; static volatile bool g_sparse; /* told is at work: all are looked through only now and then */ static int (*g_work)(); // told's. 1: all is done, the client need not look
static void note(char* group, int who) { // on any thread, in the client's lock
    DWORD me = GetCurrentThreadId(); if ((DWORD)(size_t)g_lock->OwningThread != me) { InterlockedIncrement((LONG*)&g_outside); return; } // then the table must not be touched, and the places are not what we took them for
    g_sum.told[who][me == g_render ? 0 : me == g_main ? 1 : 2]++; g_made += who == MADE; g_told.add((uintptr_t)group, who);
}
extern "C" { __attribute__((used, force_align_arg_pointer)) void swlpad_news(char* group, int who) { note(group, who); }
__attribute__((used, force_align_arg_pointer)) void swlpad_newsLeft(char* group, U8* back) { if (back == g_back) note(group, LEFT); else if (!*(int*)(group + ahead::USERS)) note(group, EMPTY); } // here the client lets go twice: after the mark, if there is one, and at the end
}
static unsigned judge() { // looks through all. How many had news that nobody told
    Found f = look(g_tree->left, g_tree, g_told); bool full = g_told.full; g_told.clear(); int expect = g_groups - g_gone + g_made; g_made = 0; g_gone = f.what[NOBODY]; g_groups = f.groups; if (g_first) { g_first = false; return 0; } // the client takes out the empty ones right after this
    Sum& s = g_sum; s.looks++; s.busy += f.news > 0; s.all += f.news; if ((unsigned)f.news > s.most) s.most = f.news; for (int i = 0; i < WHAT; i++) s.what[i] += f.what[i]; s.empty += f.what[NOBODY] > 0; s.idle += f.idle; g_lost += f.groups != expect; if (full) { s.unknown++; return 0; }
    unsigned bad = 0; g_checked++; for (int i = 0; i < WHAT; i++) if (f.missed[i]) { g_missed[i] += f.missed[i]; if (!g_total) g_example = {i, *(int*)(f.first + ahead::USERS), *(int*)(f.first + 0x44), (int)g_checked}; g_total = g_total + f.missed[i]; bad += f.missed[i]; } return bad;
}
extern "C" { __attribute__((used, force_align_arg_pointer)) int swlpad_newsLook() { if (g_work) return g_work(); judge(); return 0; } }
// The client expects of these no more than of Windows' own: only what a function of Windows leaves alone is left alone.
#define NEWS_AT(name, group, who) __attribute__((naked)) static void name() { __asm__(PATCH_IN "pushl %0; pushl %%" group "; call _swlpad_news; addl $8,%%esp; movl _swlpad_newsLeave,%%eax; movl (%%eax),%%eax; " PATCH_OUT "jmp *%%eax" :: "i"(who)); }
NEWS_AT(onMoved, "ebx", MOVED) NEWS_AT(onKind, "esi", KIND) NEWS_AT(onLamp, "esi", LAMP) NEWS_AT(onLampOff, "esi", LAMPOFF) NEWS_AT(onMade, "esi", MADE)
__attribute__((naked)) static void onLeft() { __asm__(PATCH_IN "movl (%esp),%eax; pushl %eax; pushl %esi; call _swlpad_newsLeft; addl $8,%esp; movl _swlpad_newsLeave,%eax; movl (%eax),%eax; " PATCH_OUT "jmp *%eax"); }
__attribute__((naked)) static void onEnter() { __asm__(PATCH_IN "pushl 4(%esp); movl _swlpad_newsEnter,%eax; call *(%eax); movl (%esp),%eax; cmpl _swlpad_newsSecond,%eax; jne 1f; call _swlpad_newsLook; testl %eax,%eax; je 1f; movl _swlpad_newsEnd,%eax; movl %eax,(%esp); 1: " PATCH_OUT "ret $4"); }
static struct Place { U8* at; void* to; void* was; } g_at[7]; enum { LOOK_ = 6 }; // the address in the instruction, which says where the address of the function is; `to`: ours; `was`: what stood there
static bool put(U8* at, void* v) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)at, (LONG)(size_t)v); VirtualProtect(at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 4); return *(void* volatile*)at == v; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); static void* ours[7] = {(void*)onMoved, (void*)onKind, (void*)onLeft, (void*)onLamp, (void*)onLampOff, (void*)onMade, (void*)onEnter};
        #define NEWS_MARK "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 68 ?? ?? ?? ?? C6 "
        U8 *p[7] = {only(m, "F3 0F 11 83 B0 00 00 00 8B 9B 68 01 00 00 83 C4 04 85 DB 74 1A " NEWS_MARK "43 55 01 FF 15"), only(m, "33 C1 89 8E 6C 01 00 00 74 24 8B B6 68 01 00 00 85 F6 74 1A " NEWS_MARK "46 55 01 FF 15"),
            only(m, "8B 3D ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D7 8B 46 08 3B C3 75 0B 8B 93 5C 01 00 00 89 56 08 EB 32 B9 01 00 00 00 8B D0 8B 80 5C 01 00 00 39 4E 0C 7E 2A 3B C3 74 10 41 8B D0 8B 80 5C 01 00 00 3B 4E 0C 7C EE EB 16 8B 80 5C 01 00 00 89 82 5C 01 00 00 "
                "C7 83 68 01 00 00 00 00 00 00 83 BB 68 01 00 00 00 74 19 6A 01 68 5F 02 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 C7 83 5C 01 00 00 00 00 00 00 FF 4E 0C 8B 1D ?? ?? ?? ?? 74 12 68 ?? ?? ?? ?? FF D7 68 ?? ?? ?? ?? C6 46 55 01 FF D3 68 ?? ?? ?? ?? FF D3 5F 5B 8B E5 5D C2 04 00"),
            only(m, "56 8B B3 68 01 00 00 85 F6 74 1A " NEWS_MARK "46 56 01 FF 15"), only(m, "84 DB 75 27 8B 55 FC 8B B2 68 01 00 00 85 F6 74 1A " NEWS_MARK "46 56 01 FF 15"),
            only(m, "8B 55 0C 8D 70 13 83 E6 F0 89 46 FC 8B 45 08 52 50 E8 ?? ?? ?? ?? 68 ?? ?? ?? ?? 8B F0 FF 15 ?? ?? ?? ?? 8B C6 5F 5E 8B E5 5D C3"), only(m, "8B 35 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D6 68 ?? ?? ?? ?? FF D6 8B 1D ?? ?? ?? ?? 81 FB ?? ?? ?? ?? 0F 84 79 01 00 00 EB 03 8D 49 00 8B 73 18")};
        static const int at[7] = {43, 42, 140, 33, 39, 31, 2}, lock[7] = {22, 21, 7, 12, 18, 23, 14}, enter[7] = {28, 27, 2, 18, 24, -1, 2}; // where in each stand the address to change, the lock, and the address of the function that takes it
        found = true; for (auto q : p) found = found && q; auto word = [&](int i, int o) { return *(U8**)(p[i] + o); };
        if (found) { U8 *l = word(6, 14), *e = word(6, 2), *v = word(0, 43); found = inside(l, 24) && inside(e) && inside(v) && e != v && word(6, 22) == word(6, 28) + 4 && inside(word(6, 28), 16);
            for (int i = 0; i < 7; i++) found = found && word(i, lock[i]) == l && (enter[i] < 0 || word(i, enter[i]) == e) && (i == LOOK_ || word(i, at[i]) == v); found = found && word(2, 147) == l && word(2, 154) == l && word(2, 165) == l;
            found = found && same(p[6] + 0x19F, "8B 35 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D6 68 ?? ?? ?? ?? FF D6 5F 5E 5B C3") && word(6, 0x1A1) == v && word(6, 0x1A6) == l && *(int*)(p[6] + 34) == 0x179; // the way out, to which the client itself jumps from here if there is no group
            int marks = 0; Text t[8]; for (int i = 0, k = patch::texts(m, t, 8); i < k; i++) for (U8 *q = t[i].at + 16, *z = t[i].at + t[i].len - 8; q < z && (q = (U8*)memchr(q, 0xC6, z - q)); q++) marks += q[1] >= 0x40 && q[1] < 0x48 && q[1] != 0x44 && (q[2] == 0x55 || q[2] == 0x56) && q[3] == 1 && q[-5] == 0x68 && *(U8**)(q - 4) == l; // all that set a mark under this lock: no more than we know
            found = found && marks == 5;
            if (found) { g_lock = (CRITICAL_SECTION*)l; g_tree = (ahead::Node*)word(6, 28); swlpad_newsEnter = (void**)e; swlpad_newsLeave = (void**)v; swlpad_newsSecond = p[6] + 20; swlpad_newsEnd = p[6] + 0x19F; g_back = p[2] + 164; static void* slot[7]; for (int i = 0; i < 7; i++) { slot[i] = ours[i]; g_at[i] = {p[i] + at[i], &slot[i], word(i, at[i])}; } } } }
    snprintf(why, size, found ? "only counts" : NOT_FOUND); return found;
}
struct Locked { bool on; Locked() { on = g_lock->DebugInfo != 0; if (on) EnterCriticalSection(g_lock); } ~Locked() { if (on) LeaveCriticalSection(g_lock); } }; // without debug info it is not made yet: only in the test
static int g_users; // 1 news, 2 told
static bool hold(int who, int (*work)()) {
    bool fresh = !g_users, ok = true; { Locked l; if (fresh || who == 1) { g_run++; g_sum = {}; memset(g_missed, 0, sizeof g_missed); g_checked = g_outside = g_lost = 0; g_total = 0; } if (fresh) { g_told.clear(); g_made = g_gone = g_groups = 0; } g_first = true; if (work) g_work = work; }
    if (fresh) for (auto& p : g_at) ok = put(p.at, p.to) && ok; if (ok) g_users |= who; return ok; // the look comes last: at the first one all others are there
}
static bool drop(int who) {
    { Locked l; if (who == 2) g_work = 0; g_first = true; } g_users &= ~who; if (g_users) return true; bool ok = true; // what is told and not done yet is still marked in the groups, and the client's next look finds it
    for (int i = LOOK_; i >= 0; i--) if (*(void**)g_at[i].at == g_at[i].to && !put(g_at[i].at, g_at[i].was)) { patch::g_led = true; ok = false; }
    { Locked l; } return patch::quiet() && ok; // one of the places keeps our address in a register, but only while it holds this lock
}
static bool set(bool on) { if (on && hold(1, 0)) return true; return drop(1) && !on; }
static void tick() { static unsigned said, run; unsigned n = g_total; if (run != g_run) run = g_run, said = 0; if (n == said || said >= 1000 || !g_say) return; char b[160]; snprintf(b, sizeof b, "news: %u times a group had news and nobody had told. The list of news would not be enough", n); g_say(b); said = n < 1000 ? n : 1000; }
static int tell(char* o, int size) { // since the last time; what nobody told: since it is on
    static Sum was; static unsigned run; Sum a = g_sum; if (run != g_run) run = g_run, was = {}; Sum d = a; for (size_t i = 0; i < sizeof d / 4; i++) ((unsigned*)&d)[i] -= ((unsigned*)&was)[i]; was = a; d.most = a.most; static const char* const name[WHO] = {"moved", "other kind", "a thing left", "lamp", "lamp off", "made", "empty"};
    double f = d.looks ? d.looks : 1; int n = snprintf(o, size, "nobody told: %u (bounds %u, shadow %u, empty %u) in %u frames since it is on%s. %d groups, %u frames, with news in %u; news a frame %.1f groups, up to %u; bounds %.1f, shadow %.1f, empty %.2f, in %u frames; told but nothing to do %.1f; told (drawing/main/other thread):", (unsigned)g_total, g_missed[0], g_missed[1], g_missed[2], g_checked,
        g_total ? "" : g_sparse ? ", as it should be (told is on, so only some frames are looked at)" : ", as it should be", g_groups, d.looks, d.busy, d.all / f, d.most, d.what[0] / f, d.what[1] / f, d.what[2] / f, d.empty, d.idle / f);
    for (int i = 0; i < WHO && n < size; i++) n += snprintf(o + n, size - n, "%s %s %u/%u/%u", i ? "," : "", name[i], d.told[i][0], d.told[i][1], d.told[i][2]); if (n < size && (d.unknown || g_outside || g_lost)) n += snprintf(o + n, size - n, "; NOT RIGHT: too many at once in %u frames, told outside the lock %u, came or went unseen in %u frames", d.unknown, g_outside, g_lost);
    if (n < size && g_total) n += snprintf(o + n, size - n, "; the first nobody told: %s, things in it %d, flags %08x, frame %d", g_example.what == BOUNDS ? "bounds" : g_example.what == SHADOW ? "shadow" : "empty", g_example.users, g_example.flags, g_example.frame); return n;
}
} }
