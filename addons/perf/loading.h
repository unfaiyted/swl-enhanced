// What a loading screen was spent with: the part that needs Windows. The sums and the lines are in loads.h. docs/perf-addon.md, "What a loading screen was spent with".
// Always there while Perf is on, and only at work in a loading screen: between them each place of ours asks one flag and goes on. Nothing is changed, held up or decided here.
//  - Files: the one place where the client reads its large files (t_disk.h). Downloads: the client's own numbers, those of a text it can write about its downloads (0x9570C0), and how many are still to come (0xBE8BBC, see t_loadsign.h). Read without its lock: a number of one moment ago does no harm here.
//  - The driver: how long four functions of the Direct3D device take, in its table: buffers, textures, vertex and pixel shaders. On Windows that is where a driver works or makes the threads wait.
//  - The threads: their processor time, four times a second, on Perf's own thread. What all but the main and the drawing thread use is called unpacking: loaders and what works for them.
// What the client and the driver are asked stands in loadcount.h. Included in addon.cpp, as it needs the host, the two threads and the visits.
#pragma once
#include "loads.h"
#include "../../src/due.h"
namespace loading {
// ---------- between two looks ----------
static ULONGLONG game() { FILETIME a, b, k, u; return GetProcessTimes(GetCurrentProcess(), &a, &b, &k, &u) ? grow::when(k) + grow::when(u) : 0; }
static bool g_counts; // the driver is counted. LoadCount: 0 never, 1 always, 2 by itself: under Wine and Proton, not on real Windows. It stands in four places of the graphics driver's table and only serves the lines about loading
static LONG readyMade() { auto& s = tweak::shipping::g_sum; return s.taken + s.again + s.ahead + s.moved; } static LONG compiled() { return tweak::shipping::g_stood[0].n + tweak::shipping::g_stood[1].n + tweak::shipping::g_elsewhere; }
struct Before { // of all that only grows
    LONGLONG at = 0; ULONGLONG game = 0; Used used = {}; LONG ours = 0, kind[3] = {}, ready = 0, made = 0, late = 0, stood = 0; tweak::disk::Load disk; Span::Now driver; int files = 0, failed = 0; unsigned long long bytes = 0;
    static Before now() { Before b; b.at = ticks(); b.game = loading::game(); b.used = ::used(); b.ours = tweak::forge::g_spent; for (int i = 0; i < 3; i++) b.kind[i] = g_made[i]; b.ready = readyMade(); b.made = compiled(); b.late = tweak::shipping::g_sum.late; b.stood = g_stood; b.disk = tweak::disk::loaded(); b.driver = g_driver.now(); if (downloads()) { b.files = *g_finished; b.failed = *g_failed; b.bytes = received(); } return b; }
};
static loads::Phase g_phase; static loads::One g_one, g_last; static Before g_first, g_then; static grow::Before g_rest; static LONG g_restOurs; static double g_held; static DWORD g_listAt, g_sayAt, g_slowAt, g_roomed; static std::string g_onSaid; static int g_n, g_calcs; static bool g_reads;
static double ms(LONGLONG t) { return t * 1000. / g_freq; }
static void slow() { // once a second: what costs half a millisecond, or is too coarse for a quarter of a second
    DWORD t = GetTickCount(); if (t - g_slowAt < 1000 && g_slowAt) return; DWORD gone = g_rest.at ? t - g_rest.at : 0; auto l = grow::load(g_rest); LONG ours = tweak::forge::g_spent; if (gone) g_one.sum.others += std::max(0., l.others * gone - (ours - g_restOurs)); g_restOurs = ours; g_slowAt = t;
    int cpu; double us = grow::calc(&cpu); auto& p = g_one.pc; g_calcs++; p.calc += (us - p.calc) / g_calcs; p.calcMost = std::max(p.calcMost, us);
}
static void begin() {
    g_one = loads::One(); g_one.n = ++g_n; auto& p = g_one.pc; SYSTEM_INFO i; GetSystemInfo(&i); p.cores = g_one.sum.cores = std::max(1, (int)i.dwNumberOfProcessors); p.windows = !tweak::wine(); SYSTEM_POWER_STATUS s; p.battery = GetSystemPowerStatus(&s) && s.ACLineStatus == 0; MEMORYSTATUSEX m; m.dwLength = sizeof m; if (GlobalMemoryStatusEx(&m)) p.freeMb = m.ullAvailPhys / 1048576., p.allMb = m.ullTotalPhys / 1048576.;
    p.on = names(tweak::now(), " "); p.driver = g_counts; g_roomed = 0;
    g_one.c.held = g_held; g_held = 0; g_stoodMost = 0; g_stood = 0; InterlockedExchange(&tweak::disk::g_counting, 1); InterlockedExchange(&g_on, 1); tweak::disk::worst(true); g_rest = grow::Before(); g_slowAt = 0; g_calcs = 0; g_first = g_then = Before::now(); slow();
    LONGLONG a = ticks(); for (int k = 0; k < 4; k++) Sleep(1); p.sleep = ms(ticks() - a) / 4; // our thread alone waits
}
static void look(int state, bool away) {
    Before b = Before::now(); loads::Look l; l.ms = ms(b.at - g_then.at); l.state = state; l.away = away; l.files = downloads() ? waiting() : 0; l.came = b.bytes != g_then.bytes || b.files != g_then.files; l.read = ms(b.disk.span.area - g_then.disk.span.area); l.reading = ms(b.disk.span.any - g_then.disk.span.any); l.driver = ms(b.driver.area - g_then.driver.area);
    l.game = (double)(b.game - g_then.game) / 1e4; l.main = b.used.main - g_then.used.main; l.render = tweak::g_render == tweak::g_main ? 0 : b.used.render - g_then.used.render; l.ours = b.ours - g_then.ours; const int still = due::age(GetTickCount(), g_shown); l.stood = still >= STILL ? std::min((double)still, l.ms) : 0; // a picture that has not come for so long
    g_one.sum.add(l); g_one.c.workers = std::max(g_one.c.workers, (unsigned)std::max(0L, (long)tweak::forge::g_did.workers)); g_one.pc.helper = std::max(g_one.pc.helper, tweak::forge::g_inside ? 2 : tweak::forge::g_did.workers > 0 ? 1 : 0); g_then = b; slow();
    if (DWORD t = GetTickCount(); due::at(t, g_roomed)) { addresses(true); g_roomed = due::in(t, 5000); } // here and not while somebody plays
}
static void finish() {
    InterlockedExchange(&g_on, 0); InterlockedExchange(&tweak::disk::g_counting, 0); const Before &a = g_first, &b = g_then; auto& c = g_one.c; auto more = [](auto n, auto o) { return n > o ? (unsigned)(n - o) : 0u; }; g_one.kind = g_phase.kind; g_one.ms = g_phase.to - g_phase.from; // a count that began anew meanwhile: 0
    c.files = more(b.files, a.files); c.failed = more(b.failed, a.failed); c.mb = b.bytes > a.bytes ? (b.bytes - a.bytes) / 1048576. : 0; c.reads = b.disk.reads - a.disk.reads; c.met = b.disk.met - a.disk.met; c.readMb = (b.disk.bytes - a.disk.bytes) / 1048576; c.metMs = b.disk.metMs - a.disk.metMs; c.readMost = tweak::disk::worst(false);
    c.buffers = b.kind[0] - a.kind[0]; c.textures = b.kind[1] - a.kind[1]; c.shaders = b.kind[2] - a.kind[2]; c.ready = more(b.ready, a.ready); c.made = more(b.made, a.made); c.late = more(b.late, a.late); g_one.pc.open = g_room.open; g_one.pc.gap = g_room.gap; c.stoodMost = g_stoodMost; g_one.sum.stood = g_stood; // what the drawing thread has seen is exact; the looks only say who was the cause
}
static void judged(const loads::One& o) { // what this start should be remembered for: the codes of src/codes.h. The same bounds as in tools/diagnose
    session::Box* b = session::find(); if (o.pc.freeMb > 0 && o.pc.freeMb < 700) tweak::remember(503); else if (o.pc.freeMb > 0) session::fine(b, parts::MEMORY); if (o.ms < 20000) { session::fine(b, parts::LOADING); return; }
    const double disk = o.sum.why[loads::DISK] + o.sum.why[loads::UNPACK], driver = o.sum.why[loads::DRIVER]; if (disk >= .35 * o.ms && disk >= driver) tweak::remember(502); else if (driver >= .35 * o.ms) tweak::remember(504); }
static void say() { // a moment after the end: the number of the zone comes with our interface
    g_sayAt = 0; g_last = g_one; g_last.zone = atoi(g_zone); g_last.visit = tour::g_visit; std::vector<std::string> v = {loads::line(g_last), loads::computer(g_last)}; if (g_onSaid != g_last.pc.on) { g_onSaid = g_last.pc.on; for (auto& l : loads::switches(g_last)) v.push_back(l); } /* only when others are on than the last time */ char gone[500]; if (tweak::givenup::line(gone, sizeof gone)) v.push_back(gone); if (tweak::givenup::waited(gone, sizeof gone)) v.push_back(gone); judged(g_last); for (auto& l : v) { g_host->log(g_host, "%s", l.c_str()); record::loading(l); }
}
static void tick() { // four times a second, on Perf's thread
    DWORD t = GetTickCount(); int state = depth::state(); bool out = tweak::gathering::g_out; if (state == 6) { char b[8]; if (g_listAt && g_host->data(g_host, "shaderwait", b, sizeof b) > 0 && *b == '1') g_held += t - g_listAt; g_listAt = t; } else { if (state == 12 || state == 1) g_held = 0; g_listAt = 0; }
    DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); bool was = g_phase.on; if (was) { if (g_phase.to == 0) look(state, p != GetCurrentProcessId()); } auto w = g_phase.look(ms(ticks()), state, out);
    if (w == loads::Phase::BEGINS) { if (g_sayAt) say(); begin(); } else if (w == loads::Phase::ENDS) { finish(); g_sayAt = due::stamp(t); } else if (w == loads::Phase::DROPPED) { finish(); g_n--; } else if (g_sayAt && t - g_sayAt >= 1500) say();
}
static void start() {
    const int want = num("LoadCount", 2, 0, 2); g_counts = want == 1 || (want == 2 && tweak::wine()); into("the count of what is read from the large files"); bool a = tweak::disk::use(tweak::disk::COUNTS), b = downloads(), c = false; if (g_counts) { into("the count of what the graphics driver is asked for"); c = g_counts = hook(g_table); } g_reads = a;
    g_host->log(g_host, "what loading screens are spent with: files %s, downloads %s, the graphics driver %s", a ? "counted" : "not counted", b ? "counted" : "not counted", c ? "counted" : want == 2 ? "not counted, as LoadCount is by itself off on Windows" : "not counted");
}
static bool stop() { InterlockedExchange(&g_on, 0); InterlockedExchange(&tweak::disk::g_counting, 0); bool ok = unhook(); return (!g_reads || tweak::disk::leave(tweak::disk::COUNTS)) && ok; }
}
