// told: the client keeps everything it can draw in thousands of groups, and in every frame its drawing thread asks each whether something is new with it. Only a few have anything, but it must wait for the memory at nearly all of them.
// Here the groups tell: at the places where the client itself makes something new in a group we note the group (t_news.h). When the client begins to ask, we do for the groups noted what it would do, with its own functions and in its own order, and send it on to the end of its way.
//  - All under the two locks the client holds there, on its drawing thread. A group is only given free in this very step, so one that is noted is alive.
//  - The three questions are asked anew of each group noted: it is not taken for new because it told.
//  - Every 16th frame, and at the latest 200 ms after the last time, all are looked through, and then the client goes its own way. If a single one had news that nobody told, the list is not enough: from then on the client asks all, as without us, until it is started again, and ahead and news work as if we were off. What was missed until then was at most that late.
//  - Switching it off hands nothing over. What is new stays marked in the group itself, and the client's next way finds it.
#pragma once
namespace tweak { namespace listed {
using patch::U8; using namespace telling; enum { NET = 16, LATEST = 200 }; // frames, ms
static void (__stdcall* g_end)(char* group); static void (__attribute__((thiscall))* g_free)(void* pool, void* p); static void* g_pool; static void (__cdecl* g_shadow)(char* group); static char* g_list[Told::FULL];
extern "C" { __attribute__((used)) void *swlpad_toldBounds, *swlpad_toldErase; }
static unsigned g_turn; static LONGLONG g_net, g_before, (*g_clock)(); /* the last time all were looked through, the last frame; a clock of the test's */ static volatile bool g_dead; static const char FLAG[] = "SWLPAD_TOLD_MISSED"; // in the environment of the process, so that it outlives a new start of the addon
static struct Work { volatile unsigned frames, done, freed, most, looks, whole; volatile LONGLONG list, look; } g_did; // look: the time to go through all, as the client does it. whole: frames left to the client for another reason
static LONGLONG ticks(int ms) { static LARGE_INTEGER q; if (!q.QuadPart) QueryPerformanceFrequency(&q); return q.QuadPart * ms / 1000; }
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static void bounds(char* group) { __asm__ volatile("call *_swlpad_toldBounds" : "+S"(group) :: "eax", "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
static void erase(ahead::Node* n) { void* e = g_tree; __asm__ volatile("call *_swlpad_toldErase" : "+c"(n), "+D"(e) :: "eax", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
static bool remove(char* g) { // an empty one, step by step as the client
    ahead::Node* n = where(g_tree, g); if (!n) return false; g_end(g); g_free(g_pool, *(void**)(g - 4)); --*(int*)((char*)g_tree + 0x10); erase(n); void** spare = (void**)((char*)g_tree + 0x14); *(void**)n = *spare; *spare = n; return true;
}
static int work() { // in the client's two locks
    if (g_dead) { if (g_users & 1) judge(); else g_told.clear(); return 0; } // news goes on counting
    LONGLONG a = now(), t = g_clock ? g_clock() : a; bool net = ++g_turn >= NET || t + (t - g_before) - g_net > ticks(LATEST); /* the next frame would be too late */ g_before = t; if (g_first || g_told.full) { judge(); g_did.whole = g_did.whole + 1; g_turn = 0; g_net = t; return 0; }
    if (net) { g_turn = 0; g_net = t; unsigned bad = judge(); g_did.look = g_did.look + (now() - a); g_did.looks = g_did.looks + 1; if (bad) { g_dead = true; g_sparse = early::g_needless = false; SetEnvironmentVariableA(FLAG, "1"); } return 0; }
    int n = sorted(g_told, g_list); g_told.clear(); unsigned did = 0; for (int i = 0; i < n; i++) { char* g = g_list[i];
        if (!*(int*)(g + ahead::USERS)) { if (!remove(g)) { g_first = true; return 0; } g_groups--; g_did.freed = g_did.freed + 1; did++; continue; } // not in the tree: cannot be. Then the client shall go through all
        bool is = false; if (g[ahead::CHANGED]) { bounds(g); is = true; } if (g[ahead::STALE]) { g_shadow(g); g[ahead::STALE] = 0; is = true; } did += is; }
    g_did.done = g_did.done + did; if (did > g_did.most) g_did.most = did; g_did.frames = g_did.frames + 1; g_did.list = g_did.list + (now() - a); return 1;
}
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!telling::can(why, size)) return false; char b[4]; if (GetEnvironmentVariableA(FLAG, b, sizeof b)) { g_dead = true; snprintf(why, size, "a group had news and did not tell: off until the game is started again"); return false; }
    if (!looked) { looked = true; U8* p = swlpad_newsSecond - 20; auto word = [&](int o) { return *(U8**)(p + o); }; // the client's way through all, from where it takes the locks
        found = same(p + 0x5A, "83 7E 0C 00 75 73 56 E8 ?? ?? ?? ?? 8B 46 FC 50 B9 ?? ?? ?? ?? E8 ?? ?? ?? ?? FF 0D ?? ?? ?? ?? 8B 03 8B F3") && same(p + 0xAC, "BF ?? ?? ?? ?? 8B CB E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 8B 3D ?? ?? ?? ?? 89 0B 89 1D ?? ?? ?? ?? 8B DE E9")
            && same(p + 0xFF, "80 7E 55 00 74 05 E8 ?? ?? ?? ?? FF D7") && same(p + 0x136, "80 7E 56 00 74 23 56 E8 ?? ?? ?? ?? 83 C4 04 68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 68 ?? ?? ?? ?? C6 46 56 00 FF 15") && word(0x76) == (U8*)g_tree + 0x10 && word(0xAD) == (U8*)g_tree && word(0xBA) == (U8*)g_tree + 0x14 && word(0xC8) == (U8*)g_tree + 0x14 && inside(word(0x6B), 16);
        U8 *e = found ? target(p + 0x61) : 0, *f = found ? target(p + 0x6F) : 0, *r = found ? target(p + 0xB3) : 0, *b_ = found ? target(p + 0x105) : 0, *s = found ? target(p + 0x13D) : 0; found = e && f && r && b_ && s && same(r, "55 8B EC 51 8B 51 04 53 56 8B C1 85 D2") && same(b_, "55 8B EC A1 ?? ?? ?? ?? 83 EC 10 53 57 85 C0") && same(s, "55 8B EC 53 56 8B 75 08 57 85 F6");
        if (found) { g_end = (void (__stdcall*)(char*))e; g_free = (void (__attribute__((thiscall))*)(void*, void*))f; g_pool = word(0x6B); swlpad_toldErase = r; swlpad_toldBounds = b_; g_shadow = (void (__cdecl*)(char*))s; } }
    snprintf(why, size, found ? "all who make something new were found" : NOT_FOUND); return found;
}
static bool set(bool on) { if (on) { g_turn = 0; g_sparse = early::g_needless = true; if (hold(2, work)) return true; } g_sparse = early::g_needless = false; return drop(2) && !on; }
static void tick() { static bool said; if (!g_dead || said) return; said = true; if (!g_say) return; char b[200]; snprintf(b, sizeof b, "told: a group had news (%s) and did not tell. The client asks all of them again, until the game is started anew", g_example.what == BOUNDS ? "bounds" : g_example.what == SHADOW ? "shadow" : "empty"); g_say(b); }
static int tell(char* o, int size) { // since the last time
    static struct { unsigned frames, done, freed, looks, whole; LONGLONG list, look; } was; decltype(was) a = {g_did.frames, g_did.done, g_did.freed, g_did.looks, g_did.whole, g_did.list, g_did.look}, d = {a.frames - was.frames, a.done - was.done, a.freed - was.freed, a.looks - was.looks, a.whole - was.whole, a.list - was.list, a.look - was.look}; was = a; LARGE_INTEGER q; QueryPerformanceFrequency(&q); double ms = 1e3 / q.QuadPart, one = d.looks ? d.look * ms / d.looks : 0, list = d.frames ? d.list * ms / d.frames : 0;
    if (g_dead) return snprintf(o, size, "OFF until the game is started again: a group had news and did not tell (%s, things in it %d, flags %08x)", g_example.what == BOUNDS ? "bounds" : g_example.what == SHADOW ? "shadow" : "empty", g_example.users, g_example.flags);
    return snprintf(o, size, "%d groups; to go through all takes %.3f ms, the list %.3f: about %.3f ms a frame less. %u frames by the list, %.1f groups in each, up to %u; %u groups taken out; %u times all looked through, nobody missed", g_groups, one, list, d.looks && d.frames ? ((one - list) * d.frames - one * (d.looks + d.whole)) / (d.frames + d.looks + d.whole) : 0, /* where all are looked through, the client goes too */ d.frames, d.frames ? (double)d.done / d.frames : 0, (unsigned)g_did.most, d.freed, d.looks);
}
} }
