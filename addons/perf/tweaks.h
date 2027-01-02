// What /perf can switch: each is off until asked for, does nothing if the client is not as expected, and is put back when it is switched off or the addon stops.
// Everything here runs on the addon's own thread, except where it says otherwise.
#pragma once
#include <windows.h>
#include <stdio.h>
#include "logic.h"
#pragma clang diagnostic ignored "-Wunused-function" // of patch.h, not everything is needed here
#include "patch.h"
namespace tweak {
static DWORD g_render, g_main; // the threads. main: the one with the window, which also shows the finished frames. render: the client's own, 0 if not known
static void (*g_say)(const char*); // a line for the log, from our own thread. Null in the tests
static void (*g_doing)(const char*), (*g_code)(int); // doing: this switch goes in now, 0: it is in. code: one of src/codes.h, for the box of this start. Null in the tests, too
static void remember(int n) { if (g_code) g_code(n); }
static HMODULE g_client; static HMODULE client() { return g_client ? g_client : GetModuleHandleA(0); } // the program to look in; test/findperf.cpp gives the client's file instead
static DWORD* renderPlace() { // where the client's render thread notes its id as soon as it runs
    patch::U8* p = patch::only(client(), "B0 42 8D 7C 24 0C E8 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? A3 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 74 09 6A FF 50"); DWORD* at = p ? *(DWORD**)(p + 18) : 0; return at && patch::inside(at) ? at : 0;
}
static DWORD renderThread() { DWORD* at = renderPlace(); DWORD id = at ? *at : 0; HANDLE t = id ? OpenThread(THREAD_QUERY_INFORMATION, FALSE, id) : 0; bool ours = t && GetProcessIdOfThread(t) == GetCurrentProcessId(); if (t) CloseHandle(t); return ours ? id : 0; }
static int g_wine = -1; static bool wine() { if (g_wine < 0) g_wine = GetProcAddress(GetModuleHandleA("ntdll.dll"), "wine_get_version") != 0; return g_wine; } // Linux below us, or real Windows? The tests say it themselves
// One byte of the client's code. Processors read an instruction either as it was or as it is, never half of it.
static bool byte(patch::U8* at, patch::U8 v) { DWORD o; if (!VirtualProtect(at, 1, PAGE_EXECUTE_READWRITE, &o)) return false; *(volatile patch::U8*)at = v; VirtualProtect(at, 1, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 1); return *at == v; }

// ---------- cores: the render thread on the fast ones, the main thread off processor 0 ----------
namespace cores {
static perf::Plan g_plan; static bool g_known; static DWORD_PTR g_was[2]; static HANDLE g_t[2];
static double timing(int cpu) { // the least time of a few short runs. Only if Windows tells nothing about the clocks
    HANDLE me = GetCurrentThread(); DWORD_PTR old = SetThreadAffinityMask(me, (DWORD_PTR)1 << cpu); if (!old) return 0; Sleep(0); double best = 1e30; LARGE_INTEGER a, b; volatile unsigned x = 1;
    for (int r = 0; r < 6; r++) { QueryPerformanceCounter(&a); for (int i = 0; i < 200000; i++) x = x * 1664525u + 1013904223u; QueryPerformanceCounter(&b); best = std::min(best, (double)(b.QuadPart - a.QuadPart)); } SetThreadAffinityMask(me, old); return best > 0 ? 1e6 / best : 0;
}
static void together(std::vector<perf::Cpu>& c) { // which processors share a core, and Windows' efficiency class
    int n = (int)c.size(); for (int i = 0; i < n; i++) c[i].core = i;
    typedef BOOL (WINAPI *Sets)(void*, ULONG, PULONG, HANDLE, ULONG); if (auto f = (Sets)GetProcAddress(GetModuleHandleA("kernel32.dll"), "GetSystemCpuSetInformation")) { static char b[16384]; ULONG l = 0;
        if (f(b, sizeof b, &l, 0, 0)) for (char* p = b; p + 20 <= b + l && *(DWORD*)p >= 20; p += *(DWORD*)p) if (int i = (BYTE)p[14]; !*(WORD*)(p + 12) && i < n) { c[i].core = (BYTE)p[15]; c[i].eff = (BYTE)p[18]; } }
}
static std::vector<perf::Cpu> look() {
    SYSTEM_INFO si; GetSystemInfo(&si); int n = (int)std::min<DWORD>(si.dwNumberOfProcessors, 32); std::vector<perf::Cpu> c(n); together(c);
    struct Power { ULONG number, max, now, limit, a, b; } p[32] = {}; bool told = false; typedef LONG (WINAPI *Info)(int, void*, ULONG, void*, ULONG); HMODULE m = LoadLibraryA("powrprof.dll");
    if (auto f = m ? (Info)GetProcAddress(m, "CallNtPowerInformation") : 0; f && f(11, 0, 0, p, sizeof(Power) * n) == 0) { told = true; for (int i = 0; i < n; i++) { c[i].speed = p[i].max; told &= p[i].max > 0; } } if (m) FreeLibrary(m);
    if (!told) for (int i = 0; i < n; i++) c[i].speed = timing(i); return c;
}
static DWORD_PTR process() { DWORD_PTR p = 0, s = 0; GetProcessAffinityMask(GetCurrentProcess(), &p, &s); return p; }
static bool can(char* why, int size) {
    if (!g_render || !g_main) { snprintf(why, size, g_main ? "the render thread was not found" : "no frame seen yet"); return false; } if (!g_known) { g_plan = perf::plan(look(), process()); g_known = true; }
    if (g_plan.two) { snprintf(why, size, "%d fast and %d slow processors, by %s", g_plan.fast, g_plan.slow, g_plan.by); return true; }
    HANDLE t = OpenThread(THREAD_SET_INFORMATION | THREAD_QUERY_INFORMATION, FALSE, g_main); DWORD_PTR all = process(), old = t ? SetThreadAffinityMask(t, all) : 0; if (old) SetThreadAffinityMask(t, old); if (t) CloseHandle(t);
    bool pinned = old && old != all; snprintf(why, size, pinned ? "all processors alike, only the main thread is set free" : "all processors alike and the main thread is free already"); return pinned;
}
static bool set(bool on) {
    if (on) { DWORD id[2] = {g_render, g_main}; DWORD_PTR to[2] = {(DWORD_PTR)g_plan.render, (DWORD_PTR)g_plan.main}; bool any = false;
        for (int i = 0; i < 2; i++) { g_was[i] = 0; if (!to[i] || !(g_t[i] = OpenThread(THREAD_SET_INFORMATION | THREAD_QUERY_INFORMATION, FALSE, id[i]))) continue; g_was[i] = SetThreadAffinityMask(g_t[i], to[i]); any |= g_was[i] != 0; } return any; }
    for (int i = 1; i >= 0; i--) { if (!g_t[i]) continue; if (g_was[i]) SetThreadAffinityMask(g_t[i], g_was[i]); CloseHandle(g_t[i]); g_t[i] = 0; } return true;
}
}

// ---------- query: the wait for what is visible may push the work to the graphics card ----------
// The client asks 10,000 times and more whether an answer is there, each time with "do not send what is waiting" (1). If the question itself still waits, nobody sends it. With 0 it goes out at the first try.
namespace query {
static patch::U8* g_at[2];
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client();
        if (U8* p = only(m, "8D 4C 24 18 51 19 15 ?? ?? ?? ?? 89 54 24 40 56 BA 01 00 00 00 C7 44 24 14 10 27 00 00 E8 ?? ?? ?? ?? 83 F8 03 75 56")) { U8 *q = p + 0x68, *f = target(p + 29); // the second question, in the loop
            if (f && inside(q, 24) && same(q, "8D 4C 24 18 51 56 BA 01 00 00 00 E8 ?? ?? ?? ?? 83 F8 03") && target(q + 11) == f && same(f, "55 8B EC A1 ?? ?? ?? ?? 8B 08 52 8B 55 0C 6A 08 52 8B 55 08 8B 52 08 52 50 8B 41 74 FF D0 83 F8 01 75 09")) { g_at[0] = p + 17; g_at[1] = q + 7; } } }
    snprintf(why, size, g_at[0] ? "the wait was found" : "this client is not as expected"); return g_at[0] != 0;
}
static bool set(bool on) { bool ok = byte(g_at[0], on ? 0 : 1); ok = byte(g_at[1], on ? 0 : 1) && ok; if (on && !ok) for (auto p : g_at) byte(p, 1); return ok; }
}

// ---------- limit: frames per second, kept in frame() ----------
namespace limit { static volatile LONG g_on; static bool can(char* why, int size) { snprintf(why, size, "ready"); return true; } static bool set(bool on) { g_on = on; return true; } }

// ---------- resting: fewer frames while another window is in front, kept in frame() too ----------
// Not if there was a fight or a zone was loading when the player left (what our UI says is only read while the game is in front, so this stays until he is back), and not while Perf compares. That another window is in front is seen within 0.2 s; that ours is back, at the next frame.
namespace resting { static volatile LONG g_on, g_now, g_frames, g_waited; static bool can(char* why, int size) { snprintf(why, size, "ready"); return true; } static bool set(bool on) { g_now = 0; g_frames = g_waited = 0; g_on = on; return true; }
static int tell(char* o, int size) { LONG n = InterlockedExchange(&g_frames, 0), ms = InterlockedExchange(&g_waited, 0); return std::min(snprintf(o, size, "%ld frames while another window was in front, %.1f s of rest between them", n, ms / 1e3), size - 1); } }

}
// ---------- one file for each further change: t_<name>.h, namespace of its own ----------
#include "t_latent.h"
#include "t_texlod.h"
#include "stutter.h"
#include "t_loadwait.h"
#include "t_scratch.h"
#include "t_smallcache.h"
#include "t_frame.h"
#include "t_instance.h"
#include "t_views.h"
#include "t_consts.h"
#include "t_calls.h"
#include "t_looks.h"
#include "t_scenes.h"
#include "t_shade.h"
#include "t_passes.h"
#include "t_twice.h"
#include "t_hash.h"
#include "t_checks.h"
#include "t_box.h"
#include "t_math.h"
#include "t_first.h"
#include "t_walk.h"
#include "t_crowd.h"
#include "t_sparks.h"
#include "t_ahead.h"
#include "t_asked.h"
#include "t_copies.h"
#include "t_spread.h"
#include "t_trim.h"
#include "t_store.h"
#include "t_texkeep.h"
#include "t_tree.h"
#include "t_lumps.h"
#include "t_lockwait.h"
#include "t_distances.h"
#include "t_once.h"
#include "t_keepblocks.h"
#include "t_unpack.h"
#include "t_shipped.h"
#include "t_onesweep.h"
#include "t_latesweep.h"
#include "t_keepui.h"
#include "t_keepscene.h"
#include "t_mapback.h"
#include "t_keeppics.h"
#include "t_splash.h"
#include "t_arrive.h"
#include "t_physics.h"
#include "t_reads.h"
#include "t_outside.h"
#include "t_shaderroom.h"
#include "t_ready.h"
#include "t_nofreeze.h"
#include "t_soundroom.h"
#include "t_jobstacks.h"
#include "t_stacks.h"
#include "t_downloads.h"
#include "t_netlock.h"
#include "t_fetch.h"
#include "t_pointer.h"
#include "t_odds.h"
#include "t_texts.h"
#include "t_lists.h"
#include "t_cold.h"
#include "t_bones.h"
#include "t_starts.h"
#include "t_letgo.h"
#include "t_news.h"
#include "t_told.h"
#include "t_tide.h"
#include "t_sunglow.h"
#include "t_gather.h"
#include "t_steps.h"
#include "t_disk.h"
#include "t_umbra.h"
#include "t_groups.h"
#include "t_logwait.h"
#include "t_loadsign.h"
#include "t_givenup.h"
namespace tweak {
// kind: what a change is allowed to take part in.
//  GAIN   faster, looks the same: part of "/perf ab all" and "each"
//  ACTION helps single moments, not steady frames: only by name, best with /perf try
//  HOLD   does not make it faster (a limit): only by name
//  LOOK   changes the picture: only by name
//  START  cannot be switched while the game runs. set(true) comes once, as early as the addon is loaded and before the first frame; never compared live
enum Kind { GAIN, ACTION, HOLD, LOOK, START };
struct Tweak {
    const char *name, *key, *what; Kind kind;  // name: lower-case letters and digits, for /perf ab <name>. key: in [Settings] of addon.ini and in options.ini
    bool (*can)(char* why, int size);          // may it be used here? Looks for its places once and changes nothing. why: a few words either way
    bool (*set)(bool on);                      // on our own thread, never twice the same. true: refused or half done is false, and then everything is as before. false: put everything back; false means client threads may still be in our code, and the addon stays in memory
    void (*tick)();                            // or null: about four times a second on our thread, while it is on
    int (*tell)(char* o, int size);            // or null: numbers of its own for the log, "a 1, b 2"
    bool (*soon)(char* o, int size);           // or null: too soon to compare? Then why, and what to do
    bool on, able, tried; char why[96]; bool said; // ours. said: that it goes in
};
static Tweak g_all[] = {
    // faster, looks the same
    {"cores", "Cores", "render thread on fast cores, main thread off processor 0", GAIN, cores::can, cores::set, 0, 0},
    {"texlod", "TexLod", "textures are not sorted anew for what has hardly moved", GAIN, texlod::can, texlod::set, 0, texlod::tell},
    {"views", "Views", "the check whether a texture is being drawn into, with the answers kept", GAIN, views::can, views::set, 0, views::tell},
    {"hash", "Hash", "check values of render states worked out faster, and kept while they come again", GAIN, hash::can, hash::set, 0, hash::tell},
    {"checks", "Checks", "no question which thread this is at every step of drawing, nor how much memory the game uses in every frame", GAIN, checks::can, checks::set, 0, checks::tell},
    {"box", "Box", "where things lie on the screen worked out faster", GAIN, box::can, box::set, 0, 0},
    {"walk", "Walk", "the list of all text fields is fetched from memory in one go", HOLD, walk::can, walk::set, 0, walk::tell},
    {"distances", "Distances", "what the look at all distances needs is fetched from memory beforehand", GAIN, distances::can, distances::set, 0, 0},
    {"math", "Math", "a few slow sums replaced by quicker ones, the same to the last bit", GAIN, quick::can, quick::set, 0, quick::tell},
    // fewer single long frames
    {"loadwait", "LoadWait", "goes on at once when a file is there", ACTION, loadwait::can, loadwait::set, 0, 0},
    {"scratch", "Scratch", "no waiting for working memory", ACTION, scratch::can, scratch::set, 0, scratch::tell},
    {"spread", "Spread", "new textures are taken in over several frames, not all in one", ACTION, spreading::can, spreading::set, 0, spreading::tell},
    {"store", "Store", "the client's store of unused files keeps some, as it was meant to", ACTION, kept::can, kept::set, 0, kept::tell},
    {"texkeep", "TexKeep", "textures the client lets go of stay on the graphics card, in case they come back", ACTION, keeping::can, keeping::set, 0, keeping::tell},
    {"tree", "Tree", "what can be seen is sorted into its tree without walks that change nothing", ACTION, tree::can, tree::set, 0, tree::tell},
    {"bones", "Bones", "names of bones without a mark for an effect are passed over at a glance", HOLD, bones::can, bones::set, 0, bones::tell}, // by name until it has run in the game
    {"lumps", "Lumps", "things in the picture change their detail over several frames, not all in one", ACTION, lumped::can, lumped::set, 0, lumped::tell},
    {"unpack", "Unpack", "large pictures are unpacked by two threads of our own, not by the one that draws", ACTION, unpacking::can, unpacking::set, 0, unpacking::tell},
    {"onesweep", "OneSweep", "when many windows close at once, Flash looks through its memory once, not for each of them", HOLD, onesweep::can, onesweep::set, 0, onesweep::tell}, // by name until it has run in the game
    {"latesweep", "LateSweep", "Flash looks through its memory some frames after a window has closed, once for several, and not for a file that came too late", HOLD, latesweep::can, latesweep::set, 0, latesweep::tell}, // by name until it has run in the game
    {"keepui", "KeepUi", "at a teleport within the zone the windows that show only yourself stay open", HOLD, keepui::can, keepui::set, 0, keepui::tell}, // by name until it has run in the game
    {"keepscene", "KeepScene", "during a cutscene a few windows are hidden, not thrown away and made again", HOLD, keepscene::can, keepscene::set, 0, keepscene::tell}, // by name until it has run in the game
    {"keeppics", "KeepPics", "pictures of the game's own windows stay once they are loaded, so that a window opens sooner the next time", HOLD, keeppics::can, keeppics::set, keeppics::tick, keeppics::tell}, // by name until it has run in the game
    {"mapback", "MapBack", "pieces of the map are given back when the drawing thread has let go of its lock", HOLD, mapback::can, mapback::set, 0, mapback::tell}, // by name until it has run in the game
    {"splash", "Splash", "the large picture of a teleport is made in the one size that is looked at", HOLD, splash::can, splash::set, 0, splash::tell}, // by name until it has run in the game
    {"arrive", "Arrive", "whoever comes into view is made over several frames, not all in one; possible enemies first", HOLD, arriving::can, arriving::set, 0, arriving::tell}, // by name until it has run in the game
    {"outside", "Outside", "when all textures are wanted at once, pictures are unpacked before the drawing lock is taken", HOLD, outside::can, outside::set, 0, outside::tell}, // by name until it has run in the game
    {"shipped", "Shipped", "ready-made shaders of the client used instead of made again", GAIN, shipping::can, forge::ship, 0, shipping::tell},
    // special cases
    {"consts", "Consts", "the numbers for each draw go into one large buffer", HOLD, consts::can, consts::set, 0, consts::tell}, // by name until somebody has looked at the picture
    {"instance", "Instance", "equal things drawn with one call; gains only after some minutes in an area, when its shaders are made", HOLD, instance::can, instance::set, 0, instance::tell, instance::soon}, // by name until somebody has looked at the picture
    {"shade", "Shade", "lamps throw no shadows of figures if these are not in the picture", HOLD, shades::can, shades::set<shades::UNSEEN>, 0, shades::tell<0>}, // by name until somebody has looked at the picture
    {"twice", "Twice", "large fixed models go into the depth of the picture once, not twice", HOLD, twice::can, twice::set, 0, twice::tell}, // by name until somebody has looked at the picture
    {"onceonly", "OnceOnly", "the numbers of a thing are put together once for each drawing, not twice", HOLD, once::can, once::set, 0, once::tell}, // by name until somebody has looked at the picture
    {"keepblocks", "KeepBlocks", "these numbers stay from frame to frame if nothing they are made of has changed.", HOLD, once::can, keep::set, 0, keep::tell}, // by name until blocks has said that it is right
    {"blocks", "Blocks", "only counts: which of these numbers are put together anew though nothing has changed. Costs time", HOLD, once::can, blocks::set, 0, blocks::tell},
    {"sparks", "Sparks", "what particle effects need is fetched from memory beforehand", HOLD, sparks::can, sparks::set, sparks::tick, sparks::tell}, // by name until it is measured in the game
    {"ahead", "Ahead", "the list of everything that can be drawn is fetched from memory in one go", HOLD, early::can, early::set, 0, early::tell}, // by name until it is measured
    {"told", "Told", "groups of things to draw tell when something is new with them, and are not asked in every frame", HOLD, listed::can, listed::set, listed::tick, listed::tell}, // by name until news has counted for long that nobody is missed
    {"asked", "Asked", "models whose textures are all there are asked about them only every 8th frame", HOLD, asked::can, asked::set, 0, asked::tell}, // by name until it is measured
    {"held", "Held", "the meshes of a model are not let go and taken again in every frame if they are the same", HOLD, asked::canHold, asked::hold, 0, asked::tellHeld}, // by name until it is measured
    {"odds", "Odds", "small things of the drawing thread done in fewer steps: a search for a byte, the name of a library", HOLD, odds::can, odds::set, odds::tick, odds::tell}, // by name until it has run in the game
    {"copies", "Copies", "what the client copies for its drawing thread is fetched from memory beforehand", HOLD, copies::can, copies::set, copies::tick, copies::tell}, // by name until it is measured
    {"lists", "Lists", "short lists are put in order without the work of long ones, and long ones searched eight entries at a time", HOLD, lists::can, lists::set, 0, lists::tell}, // by name until it has run in the game
    {"cold", "Cold", "only counts: whether what the keys of things need has to come from the main memory. Costs a little time", HOLD, cold::can, cold::set, 0, cold::tell},
    {"downloads", "Downloads", "while files are being downloaded, the asking whether they are there takes a breath of 1 ms", HOLD, downloads::can, downloads::set, 0, downloads::tell}, // by name until it is measured
    {"fetch", "Fetch", "a file that still has to be downloaded holds nobody up while the network is asked for the address of its server, and is taken as soon as it is there", HOLD, fetching::can, fetching::set, 0, fetching::tell}, // by name until it has run in the game
    {"logwait", "LogWait", "lines of the game's log are written by a thread of ours, so nobody in the game waits for the disk", HOLD, logwait::can, logwait::set, 0, logwait::tell}, // by name until it has run in the game
    {"loadsign", "LoadSign", "the sign that something is being downloaded takes the last number instead of waiting for the lock of the downloads", HOLD, loadsign::can, loadsign::set, 0, loadsign::tell}, // by name until it has run in the game
    {"givenup", "GivenUp", "a loading screen does not wait up to two minutes for files whose download was given up", HOLD, givenup::can, givenup::set, 0, givenup::tell}, // by name until it has run in the game
    {"pointer", "Pointer", "what of the UI is under the mouse is worked out once a frame, not three times", HOLD, pointer::can, pointer::set, 0, pointer::tell}, // by name until it has run in the game
    {"smallcache", "SmallCache", "half the store of unused files, frees memory", HOLD, smallcache::can, smallcache::set, 0, smallcache::tell},
    {"trim", "Trim", "after a change of zone the client gives back memory it no longer uses", HOLD, trimming::can, trimming::set, trimming::tick, trimming::tell},
    {"gather", "Gather", "the client's memory is put into large pages while a zone loads; only under Linux", HOLD, gathering::can, gathering::set, 0, gathering::tell, gathering::soon}, // by name until it is measured
    {"shaderroom", "ShaderRoom", "the client's memory without the thousands of shaders it never uses; they come from the file if they are wanted", HOLD, shipping::can, shaderroom::set, 0, shaderroom::tell}, // by name until it has run in the game
    {"ready", "Ready", "shaders are made beforehand by a second process and kept, not made while you play", HOLD, forge::can, forge::set, 0, forge::tell}, // by name until it is measured
    {"nofreeze", "NoFreeze", "a shader nobody knew of does not stop the picture: another one stands in for it until it is made. Needs \"ready\"", HOLD, nofreeze::can, nofreeze::set, 0, nofreeze::tell}, // by name until somebody has looked at the picture
    {"soundroom", "SoundRoom", "the sound begins with 64 MB of memory, not 100, and takes more if it needs it", START, soundroom::can, soundroom::set, 0, soundroom::tell},
    {"jobstacks", "JobStacks", "the workers of the job system get 1 MB of stack each, not 2", START, jobstacks::can, jobstacks::set, 0, jobstacks::tell},
    {"stacks", "Stacks", "the stack Wine sets aside for 64-bit code in each new thread is given back but for 64 KB", START, stacks::can, stacks::set, 0, stacks::tell},
    {"texts", "Texts", "the texts of the game are cut into pieces when they are first shown, not all of them at the start", START, texts::can, texts::set, 0, texts::tell},
    {"steps", "Steps", "the client's heap grows by 2 MB, not 64 KB, so that Linux can put it into large pages", START, steps::can, steps::set, 0, steps::tell}, // by name until it is measured
    {"first", "First", "the two main threads go first where several want one processor", HOLD, first::can, first::set, 0, first::tell}, // by name: under Linux it may not leave everything as it was, see there
    // it looks different, from hardly to clearly
    {"far", "LookFar", "a little less detail far away", LOOK, looks::can, looks::set<looks::LEAN>, looks::tick, 0},
    {"small", "LookSmall", "tiny things disappear sooner", LOOK, looks::can, looks::set<looks::SMALL>, looks::tick, 0},
    {"water", "LookWater", "simpler mirrors in water", LOOK, scenes::can<1>, scenes::set<1>, scenes::tick<1>, 0},
    {"lamps", "LookLamps", "half as many lamps with shadows", LOOK, scenes::can<0>, scenes::set<0>, scenes::tick<0>, 0},
    {"lampfar", "LookLampFar", "figures more than 30 m away have no shadow of lamps, that of the sun stays", LOOK, shades::can, shades::set<shades::AWAY>, 0, shades::tell<1>},
    {"detail", "LookDetail", "simpler models and movements from nearer on", LOOK, looks::can, looks::set<looks::DETAIL>, looks::tick, 0},
    {"grass", "LookGrass", "grass only nearby", LOOK, looks::can, looks::set<looks::GRASS>, looks::tick, 0},
    {"range", "LookRange", "smoke, sparks and marks only up to 100 m", LOOK, looks::can, looks::set<looks::RANGE>, looks::tick, 0},
    {"latent", "Latent", "visibility answers one frame later, no waiting for them; what comes into view may be missing for a frame", LOOK, latent::can, latent::set, 0, 0},
    {"tide", "LookTide", "water in view is drawn without waiting for the answer whether it still is; up to three frames longer than needed", LOOK, tide::can, tide::set, 0, tide::tell},
    {"sunglow", "LookSunGlow", "the glow of the sun goes by the last answer that is there, no waiting for the new one; it follows a few frames late", LOOK, sunglow::can, sunglow::set, 0, sunglow::tell},
    {"people", "LookPeople", "does nothing: the game hides only other players by this distance, and only asks for those within 80 m; see crowd", LOOK, looks::can, looks::set<looks::PEOPLE>, looks::tick, 0},
    {"crowd", "LookCrowd", "only the 12 nearest other players are shown; group, targets and enemies always", LOOK, crowded::can, crowded::set, 0, crowded::tell},
    // for testing
    {"limit", "Limit", "frame limit", HOLD, limit::can, limit::set, 0, 0},
    {"query", "Query", "a control for the comparison: the flag it changes does nothing under DXVK, so no difference should be found", HOLD, query::can, query::set, 0, 0},
    {"calls", "Calls", "counts the calls of Direct3D, costs a little", HOLD, calls::can, calls::set, calls::tick, calls::tell},
    {"beside", "SideBySide", "several loaders read from one of the game's large files at the same time, not one after another. For Windows; Wine does so anyway", HOLD, disk::can, beside::set, 0, beside::tell}, // by name until it is measured
    {"foresee", "Foresee", "what a zone needed from the disk last time is read beforehand, forwards through the files, while it loads", HOLD, disk::can, foreseen::set, foreseen::tick, foreseen::tell}, // by name until it is measured
    {"resting", "Resting", "fewer frames a second while another window is in front", HOLD, resting::can, resting::set, 0, resting::tell},
    {"starts", "Starts", "only counts: how often more than about 100 files are wanted in one turn, and what the loaders do meanwhile", HOLD, starts::can, starts::set, 0, starts::tell},
    {"reads", "Reads", "only counts: which files the main thread reads from the disk itself, how long that takes, and how many of them while somebody is being made", HOLD, reads::can, reads::set, 0, reads::tell},
    {"physics", "Physics", "only counts: how long the main thread waits for the physics, in how many steps, and whether anybody was at work on it meanwhile", HOLD, physics::can, physics::set, 0, physics::tell},
    {"letgo", "LetGo", "only counts: textures that windows of the interface threw away and the drawing thread gives back, how many in a frame and how long the slowest took", HOLD, letgo::can, letgo::set, 0, letgo::tell},
    {"lockwait", "LockWait", "only counts: who waits for the client's one lock for drawing, for whom, and how much of it in long frames. Costs a little time", HOLD, lockwait::can, lockwait::set, 0, lockwait::tell},
    {"news", "News", "only counts: which groups of things to draw have news, who tells, and whether ever one has news that nobody told", HOLD, telling::can, telling::set, telling::tick, telling::tell},
    {"groups", "Groups", "only counts: how many things in the colour of the picture are drawn alone and why, and how often the material changes from one to the next", HOLD, groups::can, groups::set, 0, groups::tell},
    {"passes", "Passes", "says how long each part of a frame takes, and what is worked out though nobody sees it", HOLD, passes::can, passes::set, passes::tick, passes::tell},
};
enum { COUNT = sizeof g_all / sizeof *g_all }; typedef perf::Bits Mask; static_assert(COUNT <= Mask::PLACES, "more switches than a Mask has places"); static Mask bit(int i) { return Mask::one(i); }
static bool g_stuck; // something could not be put back safely: this DLL must stay
static bool able(Tweak& t) { if (!t.tried) { t.able = t.can(t.why, sizeof t.why); t.tried = t.able || g_main; } return t.able; }
static bool turn(Tweak& t, bool on) { if (t.on == on) return true; if (on && !able(t)) return false; const bool first = on && !t.said; if (first) { t.said = true; if (g_doing) g_doing(t.name); if (g_say) { char b[80]; snprintf(b, sizeof b, "%s: goes in now", t.name); g_say(b); } } /* before it does: a log that ends here names it. Once, not at every change of a comparison */ patch::g_stayed = false; bool ok = t.set(on); if (first && g_doing) g_doing(0); if (on) { t.on = ok; if (!ok && (!patch::quiet() || patch::g_stayed)) g_stuck = true; /* put back, but is nobody inside any more? */ } else { t.on = false; if (!ok) g_stuck = true; } return ok; }
static void apply(Mask m) { for (int i = COUNT - 1; i >= 0; i--) if (g_all[i].kind != START && !(m & bit(i))) turn(g_all[i], false); for (int i = 0; i < COUNT; i++) if (g_all[i].kind != START && m & bit(i)) turn(g_all[i], true); } // first off, then on: two may use the same place
static Mask now() { Mask m = 0; for (int i = 0; i < COUNT; i++) if (g_all[i].on) m |= bit(i); return m; }
static int find(const char* name) { for (int i = 0; i < COUNT; i++) if (!_stricmp(g_all[i].name, name)) return i; return -1; }
}
