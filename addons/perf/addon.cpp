// Measures how the game runs, writes it down, and compares with and without a change. See docs/perf-addon.md.
// The drawing thread only notes the time of each frame; everything else happens on a thread of our own.
#include <windows.h>
#include <dxgi1_4.h>
#include <psapi.h>
#include <tlhelp32.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <memory>
#include <string>
#include "addon.h"
#include "logic.h"
#include "inifile.h"
#include "tweaks.h"
#include "progress.h"
#include "flash.h"
#include "grow.h"
#include "halves.h"
#include "action.h"
#include "tour.h"
#include "heaps.h"
#include "watch.h"
#include "hang.h"
#include "depth.h"
#include "loadcount.h"
#include "../../src/due.h"
#include "../../src/session.h"

static const AddonHost* g_host; static HANDLE g_end, g_thread; static LONGLONG g_freq; static int X, Y, Every, Block, Drop, Pairs, EachBlock, EachPairs, LimitFps, RestFps; static volatile bool Show; static bool Record, Watch; static volatile bool g_count; static tweak::Mask g_wish; // g_wish: the switches as the settings have them. Record: write down how the game runs. g_count: are the frames counted just now? Always with Record or Watch, else only while somebody has asked for something
static char g_csv[MAX_PATH + 32], g_csvOld[MAX_PATH + 32], g_spikes[MAX_PATH + 32], g_spikesOld[MAX_PATH + 32], g_kinds[MAX_PATH + 32], g_kindsOld[MAX_PATH + 32];
static int num(const char* key, int otherwise, int least, int most) { char b[16], d[16]; snprintf(d, sizeof d, "%d", otherwise); g_host->setting(g_host, key, d, b, sizeof b); int v = atoi(b); return v < least ? least : v > most ? most : v; }
static void into(const char* what) { g_host->log(g_host, "%s: goes in now", what); } // before each hook: a log that ends with this line names the one that did it. The switches say it themselves, tweak::turn
static LONGLONG ticks() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }

// ---------- the drawing thread ----------
struct Frame { LONGLONG at; float ms; short turn; unsigned short gpu; }; static const float GPU_UNIT = .05f; static volatile bool g_notes; static bool g_keeps; /* turn: the client's own number of the frame, -1: not known. gpu: how long it waited for the graphics card, in GPU_UNIT. g_notes: the frames are noted for moment.h, also if nobody counts them */ enum { RING = 1 << 14 }; static Frame g_ring[RING]; static volatile LONG g_head; static volatile LONG g_window; static volatile DWORD g_shown; static IDXGIAdapter3* volatile g_card; // head: frames written so far. 16384 of them are 27 s at 600 a second, and they are fetched every 20 ms
static struct { char line[4][96]; int n; } g_text[2]; static volatile LONG g_side; // the display: written on the other side, then turned
static void first(const AddonCanvas* c) {
    auto sc = (IDXGISwapChain*)c->swapChain; DXGI_SWAP_CHAIN_DESC d; IDXGIDevice* dev = 0; IDXGIAdapter* a = 0; if (!sc || FAILED(sc->GetDesc(&d))) return;
    if (SUCCEEDED(sc->GetDevice(__uuidof(IDXGIDevice), (void**)&dev))) { if (SUCCEEDED(dev->GetAdapter(&a))) { IDXGIAdapter3* q = 0; a->QueryInterface(__uuidof(IDXGIAdapter3), (void**)&q); g_card = q; a->Release(); } ID3D11Device* d3 = 0; if (SUCCEEDED(dev->QueryInterface(__uuidof(ID3D11Device), (void**)&d3)) && d3) { loading::g_table = *(void***)d3; d3->Release(); } dev->Release(); }
    tweak::g_render = GetCurrentThreadId(); tweak::g_main = GetWindowThreadProcessId(d.OutputWindow, 0); g_window = (LONG)(LONG_PTR)d.OutputWindow;
}
static bool front() { DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); return p == GetCurrentProcessId(); }
namespace record { static volatile LONG g_on; } // is a whole run being recorded? record.h
static void frame(const AddonCanvas* c) {
    static LONGLONG was, shown; static bool began; { DWORD t = due::stamp(GetTickCount()); loading::frame(g_shown, t); g_shown = t; } static float waited; bool count = g_count || g_notes; if (!count) was = 0; bool rests = tweak::resting::g_now && !front(); if (!rests) tweak::resting::g_now = 0; LONGLONG now = count || rests || tweak::limit::g_on ? ticks() : 0; if (!began) { began = true; first(c); }
    if (count && was) { LONG h = g_head; float w = grow::g_query ? *grow::g_query : 0, d = w - waited; waited = w; g_ring[h & (RING - 1)] = {now, (float)((now - was) * 1000. / g_freq), (short)(grow::g_now ? *grow::g_now : -1), (unsigned short)(d > 0 ? std::min(d / GPU_UNIT, 65535.f) : 0)}; InterlockedExchange(&g_head, h + 1); } if (count) was = now;
    if (rests || tweak::limit::g_on) { shown = perf::nextShow(shown, now, g_freq / (!rests ? LimitFps : tweak::limit::g_on ? std::min(LimitFps, RestFps) : RestFps)); if (shown > now) g_host->rest(g_host, shown); if (rests) { InterlockedIncrement(&tweak::resting::g_frames); if (shown > now) InterlockedExchangeAdd(&tweak::resting::g_waited, (LONG)((shown - now) * 1000 / g_freq)); } } else shown = 0;
    { auto& s = tweak::forge::g_show; LONG all = s.all, done = s.done; static bool on; if (!all) on = false; else if (all - done >= 20) on = true; char held[4]; if (on && !(g_host->data(g_host, "shaderwait", held, sizeof held) > 0 && *held == '1')) progress(c, done, all, s.secs); } // only before the world or while a zone loads, and not for a handful. shaderwait: the clip on the character list shows it larger
    if (record::g_on) { c->panel(c, 4, 4, 7, 7); c->box(c, 0, 0, 7, 7, 3.5f, 0x90d8504a); } // small and quiet: it runs
    if (!Show) return; auto& t = g_text[g_side]; if (!t.n) return; c->panel(c, (float)X, (float)Y, 330, 12 + t.n * 18.f); c->box(c, 0, 0, 330, 12 + t.n * 18.f, 8, 0x90101318); for (int i = 0; i < t.n; i++) c->text(c, 10, 5 + i * 18.f, 14, i ? 0xff9fb2cc : 0xffe6edf7, t.line[i], 0);
}

// ---------- our own thread: small things ----------
static void put(const char* path, const char* old, const char* head, const char* text, DWORD most) { // appends a line; a new file starts with the names of the columns
    if (HANDLE r = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); r != INVALID_HANDLE_VALUE) { std::string b(strlen(head), 0); DWORD n = 0; bool other = ReadFile(r, &b[0], (DWORD)b.size(), &n, 0) && n && (n != b.size() || b != head); CloseHandle(r); if (other && strcmp(path, old)) MoveFileExA(path, old, MOVEFILE_REPLACE_EXISTING); } // from a version with other columns
    HANDLE h = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, 0, 0); if (h == INVALID_HANDLE_VALUE) return; DWORD w, size = GetFileSize(h, 0);
    if (!size) WriteFile(h, head, (DWORD)strlen(head), &w, 0); WriteFile(h, text, (DWORD)strlen(text), &w, 0); CloseHandle(h); if (size != INVALID_FILE_SIZE && size > most) MoveFileExA(path, old, MOVEFILE_REPLACE_EXISTING);
}
static void tell(const char* f, ...) { va_list a, c; va_start(a, f); va_copy(c, a); int n = vsnprintf(0, 0, f, a); va_end(a); std::string s(std::max(n, 0) + 1, 0); vsnprintf(&s[0], s.size(), f, c); va_end(c); s.pop_back(); bool more = false; for (auto& p : perf::pieces(s, 390)) { std::string l = (more ? "  " : "") + p; more = true; g_host->print(g_host, l.c_str()); g_host->log(g_host, "%s", l.c_str()); } } // a list of all switches takes more than one line
static void note(const char* before, tweak::Tweak& t) { char b[3000] = ""; t.tell(b, sizeof b); bool more = false; for (auto& p : perf::pieces(b, perf::LOG - 60)) { g_host->log(g_host, "%s%s%s: %s", before, t.name, more ? ", more" : "", p.c_str()); more = true; } } // what a switch has counted, for the log. The host cuts a line there after 511 letters
static std::string saved(const char* key) { return perf::saved([&](char* o, int size) { return g_host->saved(g_host, key, "", o, size); }); }
struct Used { double render, main; }; static HANDLE g_t[2]; // processor time so far, in ms. Wine counts it in steps of 10 ms, so it is good over seconds and useless for a single frame
static double used(int i) { if (!g_t[i]) { DWORD id = i ? tweak::g_main : tweak::g_render; if (!id || !(g_t[i] = OpenThread(THREAD_QUERY_INFORMATION, FALSE, id))) return 0; } FILETIME a, b, k, u; if (!GetThreadTimes(g_t[i], &a, &b, &k, &u)) return 0; return ((((ULONGLONG)k.dwHighDateTime << 32) | k.dwLowDateTime) + (((ULONGLONG)u.dwHighDateTime << 32) | u.dwLowDateTime)) / 1e4; }
static Used used() { return {used(0), used(1)}; }

// ---------- what may grow ----------
struct Size { unsigned mapped = 0, open = 0, gap = 0, areas = 0, resident = 0, card = 0, threads = 0, handles = 0, gdi = 0, user = 0, ms = 0; };
static Size measure(bool all = true) { // all: false for the free addresses alone
    static unsigned hadOpen = 4096, hadGap = 4096, hadMapped; bool probe = hadOpen >= 160 && hadGap >= 96; // very short of addresses even a moment's reservation could be the one the client needs: then only the change since the last count. It was 700: but that change misses what is only reserved, and said 418 when 209 were left (2026-12-29) // the addresses as addons/watch counts them: Wine calls open space above 2 GB reserved, so whether it is open shows when a piece can be reserved. It is given back at once
    const DWORD PIECE = 16 << 20; Size s; LONGLONG t = ticks(); ULONGLONG in = 0, open = 0, gap = 0, run = 0; MEMORY_BASIC_INFORMATION m;
    for (ULONGLONG p = 0; p < 0x100000000ull && VirtualQuery((void*)(ULONG_PTR)p, &m, sizeof m) && m.RegionSize; p = (ULONGLONG)(ULONG_PTR)m.BaseAddress + m.RegionSize) { s.areas++;
        if (m.State == MEM_COMMIT) { in += m.RegionSize; run = 0; continue; } if (m.State == MEM_FREE) { open += m.RegionSize; run += m.RegionSize; if (run > gap) gap = run; continue; }
        if (!probe) { run = 0; continue; } for (ULONGLONG q = (ULONGLONG)(ULONG_PTR)m.BaseAddress, e = q + m.RegionSize; q < e; q += PIECE) { void* v = e - q >= PIECE ? VirtualAlloc((void*)(ULONG_PTR)q, PIECE, MEM_RESERVE, PAGE_NOACCESS) : 0; if (!v) { run = 0; continue; } VirtualFree(v, 0, MEM_RELEASE); open += PIECE; run += PIECE; if (run > gap) gap = run; } }
    s.mapped = (unsigned)(in >> 20); s.open = (unsigned)(open >> 20); s.gap = (unsigned)(gap >> 20); if (!probe) { s.open = (unsigned)std::max(0, (int)hadOpen + (int)hadMapped - (int)s.mapped); s.gap = std::min(hadGap, s.open); } hadOpen = s.open; hadMapped = s.mapped; if (probe) hadGap = s.gap; else if (s.open > 300) hadGap = 128; if (!all) return s; PROCESS_MEMORY_COUNTERS c = {}; if (K32GetProcessMemoryInfo(GetCurrentProcess(), &c, sizeof c)) s.resident = (unsigned)(c.WorkingSetSize >> 20);
    if (auto a = g_card) { DXGI_QUERY_VIDEO_MEMORY_INFO v = {}; if (SUCCEEDED(a->QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &v))) s.card = (unsigned)(v.CurrentUsage >> 20); }
    HANDLE h = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0); if (h != INVALID_HANDLE_VALUE) { THREADENTRY32 e = {}; e.dwSize = sizeof e; for (BOOL o = Thread32First(h, &e); o; o = Thread32Next(h, &e)) s.threads += e.th32OwnerProcessID == GetCurrentProcessId(); CloseHandle(h); }
    DWORD n = 0; GetProcessHandleCount(GetCurrentProcess(), &n); if (!n) if (HANDLE e = CreateEventA(0, TRUE, FALSE, 0)) { n = (DWORD)(ULONG_PTR)e / 4; CloseHandle(e); } s.handles = n; // Wine does not count them. A new one gets the lowest free number, so that says how many there are at least
    s.gdi = GetGuiResources(GetCurrentProcess(), 0); s.user = GetGuiResources(GetCurrentProcess(), 1); s.ms = (unsigned)((ticks() - t) * 1000 / g_freq); return s;
}

// ---------- where we are ----------
static char g_zone[16], g_ui[24]; static DWORD g_began, g_zoneAt, g_uiAt; static bool g_fight; static unsigned g_moves; // moves: goes up when the zone or our UI changes
static perf::Named g_named; // the name is the client's own word for the place, from its texts; names of people are never written
static void where() {
    char b[24], c[100]; if (g_host->data(g_host, "zone", c, sizeof c) <= 0) *c = 0; if (g_host->data(g_host, "zoneid", b, sizeof b) > 0 && strcmp(b, g_zone)) { if (*g_zone) tweak::trimming::zone(); tweak::kept::zone(atoi(b)); tweak::foreseen::zone(atoi(b)); tweak::lumped::zone(); tour::zone(atoi(b), !*g_zone); lstrcpynA(g_zone, b, sizeof g_zone); tweak::forge::g_zone = atoi(b); perf::tidy(b, g_zone, sizeof g_zone); g_zoneAt = GetTickCount(); g_moves++; }
    if (*g_zone) g_named.look(g_zone, c, GetTickCount());
    if (g_host->data(g_host, "uistart", b, sizeof b) > 0 && strcmp(b, g_ui)) { strcpy(g_ui, b); g_uiAt = GetTickCount(); g_moves++; } g_fight = g_host->data(g_host, "combat", b, sizeof b) > 0 && *b == '1'; tweak::arriving::g_fight = g_fight; bool out = g_host->data(g_host, "world", b, sizeof b) > 0 ? *b == '0' : !*g_zone; tweak::gathering::g_out = out; tweak::forge::g_calm = out ? tweak::forge::FREE : g_fight ? tweak::forge::FIGHT : tweak::forge::PLAY; // out: login, choice of characters, or a zone loads
}
static DWORD born() { FILETIME a, b, c, d, n; GetSystemTimeAsFileTime(&n); if (!GetProcessTimes(GetCurrentProcess(), &a, &b, &c, &d)) return GetTickCount(); return GetTickCount() - (DWORD)(((((ULONGLONG)n.dwHighDateTime << 32) | n.dwLowDateTime) - (((ULONGLONG)a.dwHighDateTime << 32) | a.dwLowDateTime)) / 10000); } // when the game was started, not this addon
static int since(DWORD t) { return t ? (int)((GetTickCount() - t) / 1000) : -1; }

// ---------- one stretch of time ----------
struct Part { std::vector<float> ms; Used from = {}; tweak::umbra::Count eye = {}; LONGLONG at = 0; int polls = 0, fights = 0; bool away = false; void begin() { ms.clear(); from = used(); eye = tweak::umbra::now(); at = ticks(); polls = fights = 0; away = false; } };
struct Result { perf::Stat s; double render, main; tweak::umbra::Each eye; }; // eye: what the search for the visible did, a frame
static Result end(Part& p) { Result r = {perf::stat(p.ms), 0, 0, {}}; r.eye = tweak::umbra::each(p.eye, r.s.n); Used u = used(); if (r.s.n) { r.render = (u.render - p.from.render) / r.s.n; r.main = (u.main - p.from.main) / r.s.n; } return r; }
static Part g_part, g_block; static bool g_inBlock; static Result g_last, g_early; static int g_lines; static DWORD g_earlyAt; static char g_mark[25]; static flash::Seen g_flash;
static const char HEAD[] = "time,since_start_s,since_zone_s,since_ui_s,zone,fight_pct,switches,mark,frames,fps,median_ms,low1_fps,low01_fps,longest_ms,over33,over50,over100,render_ms,main_ms,mapped_mb,open_mb,gap_mb,areas,resident_mb,card_mb,threads,handles,gdi,user,flash_movies,flash_entries,flash_longest,measured_ms";
static std::string names(tweak::Mask m, const char* between) { return perf::names(m, tweak::COUNT, [](int i) { return tweak::g_all[i].name; }, between); }
static void clock(char* o, int size) { SYSTEMTIME t; GetLocalTime(&t); snprintf(o, size, "%04d-%02d-%02d %02d:%02d:%02d", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond); }
static bool g_mixed; // the switches changed during this stretch: a comparison runs
static Size g_room; static perf::Short g_short; // the last count
static void room(const Size& z) { g_room = z; while (unsigned m = g_short.next(z.gap)) { session::mark(session::find(), steps::ROOM, m); if (m < 512) tweak::remember(505); g_host->log(g_host, "addresses: the largest free piece is below %u MB now: %u MB, and %u MB free in all", m, z.gap, z.open); if (static bool told; m == 128 && !told) { told = true; tell("Perf: the game has used up most of the addresses a 32-bit program can have. When it suits you, close the game and start it again: it gets them back, and a crash becomes less likely."); } }
    unsigned mb = std::min(z.gap, z.open > 100 ? z.open - 100 : 0); tweak::room(mb); tweak::steps::room(mb); } // about 100 MB of the open ones are scraps; this matters when the free piece is no longer counted anew
static DWORD g_roomAt; static unsigned g_roomFor; // when it was counted, and for how many seconds that will do
static void addresses(bool always = false) { // on Perf's own thread. While somebody plays only for the switches that must know when addresses get short, and only as often as they need it; in a loading screen always, for the log
    static int who[10] = {-1}; if (who[0] < 0) { int i = 0; for (const char* n : {"store", "texkeep", "unpack", "steps", "onesweep", "outside", "keeppics", "arrive", "mapback", "keepscene"}) who[i++] = tweak::find(n); } bool any = false; for (int i : who) any |= i >= 0 && tweak::g_all[i].on; if (any || always) { Size z = measure(false); room(z); g_roomFor = store::Room::every(z.gap); } else g_roomFor = 5; g_roomAt = GetTickCount();
}
static DWORD g_sized; static void sizes(const Size& z); // for a recording: when it was given them last
static void line(const char* why = "time") { // why: which line this is, on time or because of a change of zone
    Result r = end(g_part); int fights = g_part.polls ? 100 * g_part.fights / g_part.polls : 0; if (r.s.n) { if (++g_lines == 2) g_early = r, g_earlyAt = GetTickCount(); g_last = r; } // the first line still holds the start
    g_flash = flash::count(g_end); Size z = measure(); room(z); sizes(z);
    char b[600], t[32], began[160], more[700], held[100], shaders[60], visit[400], loads[200], eye[160], half[8]; clock(t, sizeof t); halves::cell(half, sizeof half); std::string sw = g_mixed ? "ab" : names(tweak::now(), "+"); *more = 0; grow::line(more, sizeof more); tweak::trimming::line(held, sizeof held); tweak::shipping::line(shaders, sizeof shaders); tour::line(visit, sizeof visit, why, g_zone, z.open, z.gap); tweak::downloads::line(loads, sizeof loads); tweak::umbra::line(eye, sizeof eye, r.eye); if (strcmp(why, "time") && strcmp(why, "zone15")) if (std::string k = tour::kinds(t, g_zone, why, g_named.name); !k.empty()) put(g_kinds, g_kindsOld, tour::KINDS, k.c_str(), 2 << 20);
    snprintf(began, sizeof began, "%s,%d,%d,%d,%s,%d,", t, since(g_began), since(g_zoneAt), since(g_uiAt), g_zone, fights);
    snprintf(b, sizeof b, ",%s,%d,%.1f,%.2f,%.1f,%.1f,%.0f,%d,%d,%d,%.2f,%.2f,%u,%u,%u,%u,%u,%u,%u,%u,%u,%u,%d,%d,%d,%u", g_mark, r.s.n, r.s.fps, r.s.median, r.s.low1, r.s.low01, r.s.longest, r.s.over33, r.s.over50, r.s.over100, r.render, r.main,
        z.mapped, z.open, z.gap, z.areas, z.resident, z.card, z.threads, z.handles, z.gdi, z.user, g_flash.movies, g_flash.entries, g_flash.longest, z.ms);
    put(g_csv, g_csvOld, (std::string(HEAD) + grow::HEAD + tweak::trimming::HEAD + tweak::shipping::HEAD + tour::HEAD + tweak::downloads::HEAD + tweak::umbra::HEAD + ",half_pct,zone_name\r\n").c_str(), (began + sw + b + more + held + shaders + visit + loads + eye + half + "," + g_named.name + "\r\n").c_str(), 4 << 20); *g_mark = 0; g_mixed = false; g_part.begin();
}
// A frame over 50 ms: did the two threads work, or did they wait (for the disk, the graphics card, each other)? Read from their processor time, so nobody has to be stopped for it.
static void spikes() {
    static LONG seen; static LONGLONG at; static Used base; static bool deep; static int minute, count; LONG h = g_head; LONGLONG now = ticks();
    if (h != seen || !at) { if (deep && at) { Used u = used(); double wall = (now - at) * 1000. / g_freq, ms = g_ring[seen & (RING - 1)].ms; int m = (int)(GetTickCount() / 60000); if (m != minute) { minute = m; count = 0; }
            if (ms >= 50 && wall < ms + 60 && count++ < 60) { char b[200], t[32]; clock(t, sizeof t); auto pct = [&](double v) { return (int)std::min(100., std::max(0., 100 * v / wall)); }; snprintf(b, sizeof b, "%s,%d,%d,%s,%d,%.0f,%d,%d\r\n", t, since(g_began), since(g_zoneAt), g_zone, g_fight, ms, pct(u.render - base.render), pct(u.main - base.main));
                put(g_spikes, g_spikesOld, "time,since_start_s,since_zone_s,zone,fight,about_ms,render_busy_pct,main_busy_pct\r\n", b, 1 << 20); } }
        deep = false; seen = h; at = now; base = used(); return; }
    if ((now - at) * 1000 / g_freq >= 50) deep = true;
}

// ---------- what the threads do in a long frame ----------
static char g_frames[MAX_PATH + 32], g_framesOld[MAX_PATH + 32];
static const volatile DWORD* drawingLock() { // who holds the lock of the client's whole drawing: the first thing the drawing thread takes for a picture. The loaders take it too, to make models
    patch::U8* p = patch::only(tweak::client(), "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? A1 ?? ?? ?? ?? 03 C6 A3 ?? ?? ?? ?? 3B C6 75 07 FF D3 A3 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 3D"); auto s = p ? *(CRITICAL_SECTION**)(p + 1) : 0; return s && patch::inside(s, sizeof *s) ? (const volatile DWORD*)&s->OwningThread : 0;
}
static CRITICAL_SECTION* g_netLock; static patch::U8* const volatile* g_fileStore; // the lock of all downloads; where the client keeps the address of what manages its files, with their lock at +0x44
static void fileLocks() { // for Watch: a file that is ordered takes both, one within the other, and whoever wants another file waits
    using namespace patch; HMODULE m = tweak::client(); U8 *a = only(m, "53 8B 1D ?? ?? ?? ?? 56 57 B0 11 8D 7C 24 10 E8 ?? ?? ?? ?? 8B 45 08 F3 0F 7E 00 8B 48 14 8B 50 10 66 0F D6 44 24 28 F3 0F 7E 40 08 8D 44 24 28 50 8B FB 66 0F D6 44 24 34 89 4C 24 40 89 54 24 3C E8 ?? ?? ?? ?? 8D 43 44 89 44 24 20 85 C0 74 07 50 FF 15"), *b = only(m, "68 ?? ?? ?? ?? FF D3 6A 00 6A ?? FF 15 ?? ?? ?? ?? EB AE 68 ?? ?? ?? ?? FF D3 B0 01 5B C3");
    if (a && inside(*(void**)(a + 3))) { g_fileStore = *(U8* const volatile**)(a + 3); watch::g_also[0] = [] { U8* s = *g_fileStore; return s ? (const volatile DWORD*)&((CRITICAL_SECTION*)(s + 0x44))->OwningThread : 0; }; }
    if (b && inside(*(void**)(b + 1), sizeof *g_netLock)) { g_netLock = *(CRITICAL_SECTION**)(b + 1); watch::g_also[1] = [] { return (const volatile DWORD*)&g_netLock->OwningThread; }; }
}
static int g_sideTid[2]; static watch::Side sideOf(int k, bool state) { // of main (0) or render (1)
    char b[600], p[80]; watch::Side r; if (!g_sideTid[k]) return r; auto get = [&](const char* name) { snprintf(p, sizeof p, "Z:\\proc\\%d\\task\\%d\\%s", tweak::first::g_pid, g_sideTid[k], name); return tweak::first::read(p, b, sizeof b); };
    if (!get("stat")) return r; auto s = turns::stat(b); r.state = s.state; r.minor = s.minor; r.major = s.major; if (state) return r; if (!get("schedstat")) return r; auto t = turns::sched(b); r.ran = t.ran / 1e6; r.ready = t.waited / 1e6; r.ok = s.ok && t.ok; return r;
}
static std::string waysHead() { return std::string("time,since_zone_s,zone,fight,by,main_ms,render_ms,load_ms,flash_ms,jobs_ms,shaders,") + watch::HEAD; }
#include "record.h"
#include "moment.h"
#include "loading.h"
static void sizes(const Size& z) { g_sized = GetTickCount(); if (record::g_on) record::memory(z); }
static const watch::Frames WATCHED = {&g_head, [](LONG i) { return g_ring[i & (RING - 1)].at; }, [](LONG i) { return g_ring[i & (RING - 1)].ms; }, &g_count, [] { return grow::g_now ? (int)*grow::g_now : -1; },
    [](int i) { char b[200], t[32]; clock(t, sizeof t); int n = snprintf(b, sizeof b, "%s,%d,%s,%d,", t, since(g_zoneAt), g_zone, g_fight); if (!grow::g_total || i < 0 || i >= grow::SIZE) snprintf(b + n, sizeof b - n, ",,,,,,,"); else { auto f = stutter::around(grow::frame((i + grow::SIZE - 1) % grow::SIZE), grow::frame(i), grow::frame((i + 1) % grow::SIZE), 16); snprintf(b + n, sizeof b - n, "%s,%.0f,%.0f,%.0f,%.0f,%.0f,%d,", stutter::NAMES[stutter::cause(f)], f.main, f.render, f.load, f.flash, f.jobs, f.shaders); } return std::string(b); },
    [](const char* s) { if (Watch) put(g_frames, g_framesOld, waysHead().c_str(), s, 8 << 20); record::ways(s); }, sideOf};
static HANDLE g_lent; static bool lookOn() { // the threads in long frames, for Watch and for a recording
    fileLocks(); if (!Record) grow::find(); into("what the threads do in long frames"); bool side = tweak::first::seek(); for (int k = 0; k < 2; k++) g_sideTid[k] = side ? tweak::first::g_tid[!k] : 0; g_host->log(g_host, "what Linux says of the two threads: %s", side ? "read" : "not read"); return watch::start(WATCHED, tweak::g_main, tweak::g_render, drawingLock());
}
static void lend(bool on) { // what a recording needs and the settings do not have on
    static bool grew, looks, is; if (on == is) return; is = on; if (on) { watch::g_from = 18; watch::g_least = rec::HITCH; watch::g_minute = 150; if (!Watch) looks = lookOn(); if (!Record) { g_lent = CreateEventA(0, TRUE, FALSE, 0); into("the client's own times"); grew = g_lent && grow::start(g_lent); } into("the count of the interface's scripts"); bool played = num("RecordScripts", 1, 0, 1) && scripts::hook(); into("the count of waits for downloads"); bool waited = num("RecordDownloads", 1, 0, 1) && awaited::hook(); g_host->log(g_host, "recording: the threads in long frames %s, the client's own times %s, the scripts of the interface %s, waits for downloads %s (figures seen being made at %d places)", Watch || looks ? "looked at" : "not to be seen", grow::g_total ? "read" : "not found", played ? "counted" : "not counted", waited ? "counted" : "not counted", awaited::g_figCount); return; }
    if (!scripts::unhook()) tweak::g_stuck = true; if (!awaited::unhook()) tweak::g_stuck = true; watch::g_from = watch::FROM; watch::g_least = watch::LEAST; watch::g_minute = watch::MINUTE; if (looks && !watch::stop()) tweak::g_stuck = true; looks = false; if (g_lent) SetEvent(g_lent); if (grew && !grow::stop()) tweak::g_stuck = true; grew = false; if (g_lent) CloseHandle(g_lent); g_lent = 0;
}

// ---------- with and without ----------
enum { ASK_REPORT = 1, ASK_STOP = 2, ASK_WORDS = 4, ASK_HEAPS = 8 }; static volatile LONG g_ask; static char g_words[160]; static char g_results[MAX_PATH + 32], g_readable[MAX_PATH + 32];
struct Item { std::string label; tweak::Mask off, on; }; // two sets of switches
static struct Run { bool on = false, each = false; std::vector<Item> todo; size_t step = 0; tweak::Mask before = 0; int block = 0, pairs = 0, pair = 0, half = 0, tries = 0; bool with = false, settled = false; LONGLONG at = 0; unsigned moves = 0; Result half0 = {}; std::vector<double> d[5], rates; double sum[6] = {}; int longs[2] = {}; } g_run; // d: fps, 1% low, frames over 50 ms a minute, render, main. sum: fps, 1% low and spikes without and with
static void left(size_t from); static void judge(bool stopped); static void finish();
static void block(bool with) { const Item& i = g_run.todo[g_run.step]; g_run.with = with; tweak::Mask to = with ? i.on : i.off; bool stuck = tweak::g_stuck; tweak::apply(to); if (tweak::g_stuck && !stuck) { tell("Perf: a switch could not be taken out cleanly, so this comparison ends. Please restart the game before the next."); left(g_run.step); judge(true); finish(); return; } if (tweak::Mask not_ = tweak::now() ^ to) { tell("Perf: %s did not go %s, so this comparison ends.", names(not_, ", ").c_str(), not_ & to ? "on" : "off"); left(g_run.step); judge(true); finish(); return; } g_run.at = ticks(); g_run.settled = false; g_run.moves = g_moves; g_mixed = true; g_inBlock = false; }
static void pairs(size_t step) { g_run.step = step; g_run.pair = g_run.half = g_run.tries = 0; for (auto& v : g_run.d) v.clear(); for (auto& v : g_run.sum) v = 0; g_run.rates.clear(); g_run.longs[0] = g_run.longs[1] = 0; block(perf::onFirst(0)); }
static void finish() { tweak::apply(g_run.before); g_run.on = false; g_inBlock = false; }
static std::string words(const char* what, const perf::Verdict& v, const char* unit, bool more) { // more: is more better?
    char b[160]; if (v.n < perf::LEAST) snprintf(b, sizeof b, "%s: only %d pairs, too few to say", what, v.n); else if (!v.sign) snprintf(b, sizeof b, "%s: no clear difference (between %+.1f and %+.1f%s)", what, v.low, v.high, unit); else snprintf(b, sizeof b, "%s: %+.1f%s (between %+.1f and %+.1f), %s", what, v.mean, unit, v.low, v.high, more == (v.sign > 0) ? "better" : "worse"); return b;
}
static void whole(const char* path, const std::string& t) { HANDLE h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, 0, 0); if (h == INVALID_HANDLE_VALUE) return; DWORD w; WriteFile(h, t.data(), (DWORD)t.size(), &w, 0); CloseHandle(h); }
static std::vector<perf::Row> results() { std::vector<perf::Row> o; FILE* f = fopen(g_results, "rb"); if (!f) return o; o = perf::rows(f); fclose(f); for (auto& r : o) { if (r.name.empty()) r.name = g_named.of(r.zone); if (r.name.empty()) for (auto& q : o) if (q.zone == r.zone && !q.name.empty()) r.name = q.name; } return o; }
static void judge(bool stopped) { // one comparison is over: say it, keep it, and write the table anew
    int* over = g_run.longs; if (over[0] + over[1]) tell("Perf: %.60s: a frame took over a second in %d blocks without and %d with, which were thrown away.%s", g_run.todo[g_run.step].label.c_str(), over[0], over[1], over[1] > over[0] + 1 ? " The switch may be the cause." : "");
    if (g_run.d[0].empty()) { tell("Perf: %.60s, stopped before the first pair was done.", g_run.todo[g_run.step].label.c_str()); return; }
    const Item& i = g_run.todo[g_run.step]; perf::Row r; char t[32]; clock(t, sizeof t); r.when = t; r.zone = g_zone; r.name = g_named.name; r.label = i.label; r.off = names(i.off, "+"); r.on = names(i.on, "+"); r.pairs = (int)g_run.d[0].size(); if (int n = r.pairs) { double* s = g_run.sum; r.fpsOff = s[0] / n; r.lowOff = s[1] / n; r.spikesOff = s[2] / n; r.fpsOn = s[3] / n; r.lowOn = s[4] / n; r.spikesOn = s[5] / n; }
    perf::Verdict* v[5] = {&r.fps, &r.low1, &r.spikes, &r.render, &r.main}; for (int k = 0; k < 5; k++) *v[k] = k == 2 ? perf::verdict(g_run.d[k]) : perf::percent(perf::verdict(g_run.d[k])); r.longOff = over[0]; r.longOn = over[1]; bool capped = !r.fps.sign && perf::capped(g_run.rates);
    tell("Perf: %.60s, %d pairs of %d s%s. %.0f fps without, %.0f with.", r.label.c_str(), r.pairs, g_run.block, stopped ? ", stopped early" : "", r.fpsOff, r.fpsOn); tell("  %s", words("fps", r.fps, " %", true).c_str()); if (capped) tell("  But the rate was the same in every block: something holds it at %.0f, a limit or the screen, so no gain could show. Take that off and try again.", r.fpsOff); else if (r.pairs >= perf::LEAST && !r.fps.sign) tell("  A gain below about %.0f %% could not be seen here. For a longer look: /perf ab long %s", std::max(1., r.fps.high), r.label.c_str());
    tell("  For information only: 1%% low %.0f without, %.0f with.", r.lowOff, r.lowOn);
    g_host->log(g_host, "  For information only, each may look clear by chance:"); g_host->log(g_host, "  %s", words("1% low", r.low1, " %", true).c_str()); g_host->log(g_host, "  %s", words("frames over 50 ms", r.spikes, " a minute", false).c_str()); g_host->log(g_host, "  %s", words("render thread", r.render, " %", false).c_str()); g_host->log(g_host, "  %s", words("main thread", r.main, " %", false).c_str());
    for (int k = 0; k < tweak::COUNT; k++) if (auto& q = tweak::g_all[k]; q.tell && i.on & tweak::bit(k)) note("  ", q);
    if (r.pairs) put(g_results, g_results, (std::string(perf::ROW_HEAD) + "\r\n").c_str(), (perf::line(r) + "\r\n").c_str(), 0xFFFFFFF0); whole(g_readable, "The newest result of everything compared so far, for each zone: first what is clear, the largest gain on top. All of them: results.csv\r\n\r\n" + perf::table(perf::newest(results())));
}
static void left(size_t from) { std::string s; for (size_t i = from; i < g_run.todo.size(); i++) s += (s.empty() ? "" : " ") + g_run.todo[i].label; g_host->save(g_host, "Left", g_run.each ? s.c_str() : ""); } // for /perf ab go, also after a restart of the game
struct Ready { const char *name, *what, *switches; }; static const Ready g_ready[] = { // configurations that are there from the start; one saved under the same name goes first
    {"speed", "all that makes it faster and looks the same", ""},
    {"new", "speed, and what should look the same but nobody has looked at yet", "shade+twice+consts"},
    {"lean", "speed, and a little less detail far away", "far"},
    {"faster", "speed, and clearly less detail, grass, smoke, lamps and mirrors", "small+detail+grass+range+lamps+water"},
};
static tweak::Mask gains() { tweak::Mask m = 0; for (int i = 0; i < tweak::COUNT; i++) if (tweak::g_all[i].kind == tweak::GAIN) m |= tweak::bit(i); return m; }
static tweak::Mask mask(const std::string& s) { return perf::bits(s, tweak::find); }
static bool ready(const std::string& w, tweak::Mask* m) { for (auto& r : g_ready) if (w == r.name) { *m = gains() | mask(r.switches); for (int i = 0; i < tweak::COUNT; i++) if (*m & tweak::bit(i) && !tweak::able(tweak::g_all[i])) *m &= ~tweak::bit(i); return true; } return false; } // without what this client does not allow
static bool set(const std::string& w, tweak::Mask* m, bool* one) { // none, now, a switch, or a configuration
    *one = false; if (w == "none") { *m = 0; return true; } if (w == "now") { *m = tweak::now(); return true; } if (int i = tweak::find(w.c_str()); i >= 0) { *m = tweak::bit(i); *one = true; return true; }
    std::string s = saved(("Config." + w).c_str()); if (s.empty()) return ready(w, m); *m = mask(s); return true;
}
static bool usable(tweak::Mask m, const char* label) { // everything in it can be switched right now
    for (int i = 0; i < tweak::COUNT; i++) if (m & tweak::bit(i)) { auto& t = tweak::g_all[i]; if (t.kind == tweak::START && !t.on) { tell("Perf: %s is left out: %s takes effect only when the game starts.", label, t.name); return false; } if (t.kind != tweak::START && !tweak::able(t)) { tell("Perf: %s is left out: %s, %s.", label, t.name, t.why); return false; } char b[200]; if (t.soon && t.soon(b, sizeof b)) { tell("Perf: %s is left out, too soon for %s: %s.", label, t.name, b); return false; } } return true;
}
static void compare(std::vector<std::string> w) {
    using namespace tweak; if (g_run.on) { tell("Perf: a comparison is running already. /perf stop ends it."); return; } Run r; r.before = now(); r.block = Block; r.pairs = Pairs; Mask held = 0; for (int i = 0; i < COUNT; i++) if (g_all[i].kind == START && g_all[i].on) held |= bit(i); // those cannot be taken out, so they are in both
    if (w.size() == 1 && w[0] == "go") { std::string l = saved("Left"); if (l.empty()) { tell("Perf: nothing was left over."); return; } w = {"each"}; for (auto& n : perf::split(l, ' ')) { Mask m; bool one; if (set(n, &m, &one)) w.push_back(n); } if (w.size() == 1) { tell("Perf: nothing was left over."); return; } } // without a switch that is no more; "each" alone would mean all
    bool lengthy = !w.empty() && w[0] == "long"; if (lengthy) w.erase(w.begin());
    if (w.empty()) { tell("Perf: compare what? /perf ab all, each, or some of: %s. Two configurations: /perf ab <one> <other>", names(~(Mask)0, ", ").c_str()); return; }
    if (w[0] == "all" && w.size() == 1) { Mask m = 0; for (int i = 0; i < COUNT; i++) if (g_all[i].kind == GAIN && usable(bit(i), g_all[i].name)) m |= bit(i); if (m) r.todo.push_back({"all", held, m | held}); }
    else if (w[0] == "each") { r.each = true; r.block = EachBlock; r.pairs = EachPairs; if (w.size() == 1) for (auto& t : g_all) if (t.kind == GAIN) w.push_back(t.name);
        for (size_t i = 1; i < w.size(); i++) { Mask m; bool one; if (!set(w[i], &m, &one)) tell("Perf: %s is neither a switch nor a saved configuration.", w[i].c_str()); else if (m && usable(m, w[i].c_str())) r.todo.push_back({w[i], one ? r.before & ~m : held, one ? r.before | m : m | held}); } }
    else { Mask a = 0, b = 0; bool one = false, two; if (!set(w[0], &a, &one) || (w.size() > 1 && !set(w[1], &b, &two))) { tell("Perf: %s is neither a switch nor a saved configuration.", w[!set(w[0], &a, &one) ? 0 : 1].c_str()); return; }
        if (usable(a | b, w[0].c_str())) { if (w.size() > 1) r.todo.push_back({w[0] + "-to-" + w[1], a | held, b | held}); else r.todo.push_back({w[0], one ? r.before & ~a : held, one ? r.before | a : a | held}); } }
    if (r.todo.empty()) { tell("Perf: there is nothing to compare."); return; }
    if (int l = find("limit"); l >= 0) { bool named = false; for (auto& x : w) named |= x == "limit"; for (auto& i : r.todo) { if (!named && (r.before & bit(l)) && w[0] != "now") i.off &= ~bit(l), i.on &= ~bit(l); if (i.off & i.on & bit(l)) tell("Perf: the frame limit is on in both, so a gain may not show."); } } // a limit hides every gain
    if (lengthy) r.pairs *= 3; r.pairs += r.pairs % 2; g_run = r; g_run.on = true; int s = (int)r.todo.size() * r.pairs * 2 * r.block; std::string n; for (auto& i : r.todo) n += (n.empty() ? "" : ", ") + i.label;
    tell("Perf: comparing %s, %d min %02d s. Stay in one place with the same view. /perf stop ends it%s.", n.c_str(), s / 60, s % 60, r.each ? ", /perf ab go goes on" : ""); bool each = r.each; tell("Perf: this shows gains from about %s in a calm place, %s in a busy one.%s", lengthy ? each ? "3 %" : "2 %" : each ? "5 %" : "3 %", lengthy ? each ? "6 %" : "4 %" : each ? "10 %" : "8 %", lengthy ? "" : " For smaller ones: /perf ab long ..., three times as long."); left(0); pairs(0);
}
static void step() {
    if (!g_run.on) return; LONGLONG gone = (ticks() - g_run.at) / g_freq; if (!g_run.settled) { if (gone < Drop) return; g_run.settled = true; g_block.begin(); g_inBlock = true; return; } if (gone < g_run.block) return;
    g_inBlock = false; Result r = end(g_block); bool bad = g_moves != g_run.moves || g_block.away || r.s.n < 50 || r.s.longest > 1000; // another place, another window in front, or a loading screen: this pair says nothing
    if (g_moves == g_run.moves && !g_block.away && r.s.n >= 50 && r.s.longest > 1000) g_run.longs[g_run.with]++;
    if (bad) { g_host->log(g_host, "a pair is taken again: %s", g_moves != g_run.moves ? "another zone, or the UI was loaded" : g_block.away ? "another window was in front" : r.s.n < 50 ? "too few frames" : "a frame took over a second"); if (++g_run.tries > g_run.pairs * 2) { tell("Perf: too much changed meanwhile, giving up."); left(g_run.step); judge(true); finish(); return; } g_run.half = 0; block(perf::onFirst(g_run.pair)); return; }
    if (!g_run.half) { g_run.half0 = r; g_run.half = 1; block(!g_run.with); return; }
    g_run.rates.push_back(g_run.half0.s.fps); g_run.rates.push_back(r.s.fps); const Result &on = g_run.with ? r : g_run.half0, &off = g_run.with ? g_run.half0 : r; double a = off.s.over50 / off.s.seconds * 60, b = on.s.over50 / on.s.seconds * 60; g_run.half = 0;
    g_run.d[0].push_back(perf::change(off.s.fps, on.s.fps)); g_run.d[1].push_back(perf::change(off.s.low1, on.s.low1)); g_run.d[2].push_back(b - a); g_run.d[3].push_back(perf::change(off.render, on.render)); g_run.d[4].push_back(perf::change(off.main, on.main));
    double add[6] = {off.s.fps, off.s.low1, a, on.s.fps, on.s.low1, b}; for (int i = 0; i < 6; i++) g_run.sum[i] += add[i]; if (++g_run.pair < g_run.pairs) { block(perf::onFirst(g_run.pair)); return; }
    judge(false); left(g_run.step + 1); if (g_run.step + 1 < g_run.todo.size()) { pairs(g_run.step + 1); return; } if (g_run.todo.size() > 1) tell("Perf: done. The table, sorted by gain, is in results.txt."); finish();
}

// ---------- configurations: named sets of switches ----------
static size_t g_iniSize; // addon.ini as it was when we started: one that is much shorter is only half there
static const char* settings(const inifile::Keys& k) { // into addon.ini all at once: the core looks at the file twice a second and starts us anew when it has changed. One by one, that start could come in the middle, with half of the switches. On our own thread, so drawing does not wait for the tries
    char f[MAX_PATH + 32]; snprintf(f, sizeof f, "%saddon.ini", g_host->dir); const char* why = inifile::set(f, k, g_iniSize); if (why) g_host->log(g_host, "addon.ini was not changed: %s", why); return why;
}
static void loaded() { // "Loaded" came with the switches in one write, so it is there if they are. "Told" is the last one we spoke of
    char b[60] = ""; g_host->setting(g_host, "Loaded", "", b, sizeof b); const char* n = strchr(b, ' '); if (!n || saved("Told") == b) return; g_host->save(g_host, "Told", b); tell("Perf: configuration %s: %s", n + 1, names(tweak::now(), ", ").c_str());
}
static void config(const std::vector<std::string>& w) {
    using namespace tweak; char n[25] = ""; if (w.size() > 1) perf::tidy(w[1].c_str(), n, sizeof n); std::string k = std::string("Config.") + n;
    if (w.size() < 2 || !*n) { std::string b = saved("Configs"); tell("Perf: on now: %s. Saved: %s. /perf config save <name>, load <name>", names(now(), ", ").c_str(), b.empty() ? "nothing" : b.c_str()); for (auto& r : g_ready) { Mask m; ready(r.name, &m); tell("  %s: %s (%s)", r.name, r.what, names(m, ", ").c_str()); } tell("  none: all off"); return; }
    if (w[0] == "save") { if (!strcmp(n, "none") || !strcmp(n, "now") || !strcmp(n, "all") || !strcmp(n, "each") || !strcmp(n, "go") || !strcmp(n, "long") || find(n) >= 0) { tell("Perf: %s means something else already, please take another name.", n); return; }
        if (g_run.on) { tell("Perf: not while a comparison runs."); return; } std::string s = names(g_wish | now(), "+"); g_host->save(g_host, k.c_str(), s.c_str()); std::string b = saved("Configs"); if ((" " + b + " ").find(std::string(" ") + n + " ") == std::string::npos) g_host->save(g_host, "Configs", (b + (b.empty() ? "" : " ") + n).c_str()); tell("Perf: %s saved: %s", n, s.c_str()); return; }
    if (w[0] == "load") { Mask m; bool one; if (!set(n, &m, &one)) { tell("Perf: there is no configuration %s.", n); return; } if (g_run.on) finish();
        bool same = g_wish == m; for (int i = 0; i < COUNT; i++) same &= (num(g_all[i].key, 0, 0, 1) != 0) == !!(m & bit(i)); if (same) { tell("Perf: configuration %s is set already: %s", n, names(now(), ", ").c_str()); return; } // nothing would be written, so nothing would start anew and nobody answer
        inifile::Keys k; for (int i = 0; i < COUNT; i++) k.push_back({g_all[i].key, m & bit(i) ? "1" : "0"}); FILETIME t; GetSystemTimeAsFileTime(&t); char id[60]; snprintf(id, sizeof id, "%lx%08lx %s", t.dwHighDateTime, t.dwLowDateTime, n); k.push_back({"Loaded", id});
        if (const char* why = settings(k)) tell("Perf: %s was not loaded, as addon.ini of Perf could not be changed: %s. Nothing in it was touched.", n, why); return; } // written where the settings menu writes too; the addon then starts anew with it and says so, see loaded()
    tell("Perf: /perf config save <name>, load <name>");
}

static void whose() { // /perf heaps: who holds the memory. Reads only. For developers: works only with Heaps=1 in [Settings] of addon.ini, which nothing offers (docs/client/addresses.md, section 11)
    if (!num("Heaps", 0, 0, 1)) { tell("Perf: /perf heaps is a tool for developers and can make the game stand still, so it is off."); return; }
    if (g_run.on || action::running()) { tell("Perf: not while something is being compared. /perf stop ends it."); return; } char t[32], path[MAX_PATH + 32], old[MAX_PATH + 32]; clock(t, sizeof t); snprintf(path, sizeof path, "%sheaps.csv", g_host->dir); snprintf(old, sizeof old, "%sheaps.old.csv", g_host->dir);
    heaps::Result r = heaps::look(); put(path, old, heaps::HEAD, heaps::text(r, t, g_zone, g_named.name).c_str(), 2 << 20); heaps::say(r, tell);
}
static LONGLONG g_askAt; enum { ASKED = 10 }; // when /perf was typed without Record: it then counts for so many seconds
static void report() {
    if (!Record && !g_askAt && g_part.ms.size() < 200) { g_askAt = ticks(); g_part.begin(); tell("Perf: counting for %d seconds.", ASKED); return; } g_askAt = 0;
    Result n = end(g_part); if (n.s.n < 60) n = g_last; std::string sw = names(tweak::now(), ", "); if (!n.s.n) { tell("Perf: nothing measured yet."); return; }
    tell("Perf: %.0f fps, 1%% low %.0f, longest %.0f ms, zone %s%s%s. Processor time a frame: render thread %.1f ms, main thread %.1f ms. On: %s.", n.s.fps, n.s.low1, n.s.longest, g_zone, g_named.name.empty() ? "" : " ", g_named.name.c_str(), n.render, n.main, sw.c_str());
    if (char b[300]; tweak::umbra::say(b, sizeof b, n.eye)) tell("  %s", b);
    for (auto& t : tweak::g_all) if (t.on && t.tell) note("", t); else if (t.kind == tweak::START && !t.on && t.tried && !t.able && g_wish & tweak::bit((int)(&t - tweak::g_all))) tell("Perf: %s is off: %s.", t.name, t.why); // wanted, but it cannot
    if (tweak::sunglow::g_users == tweak::sunglow::COUNTS) { char b[300]; tweak::sunglow::tell(b, sizeof b); g_host->log(g_host, "sunglow is off: %s", b); } // to compare with
    if (tweak::logwait::g_users == tweak::logwait::COUNTS) { char b[400]; tweak::logwait::tell(b, sizeof b); g_host->log(g_host, "logwait is off: %s", b); }
    if (tweak::loadsign::g_users == tweak::loadsign::COUNTS) { char b[400]; tweak::loadsign::tell(b, sizeof b); g_host->log(g_host, "loadsign is off: %s", b); }
    if (tweak::netlock::g_users) { char b[900]; tweak::netlock::tell(b, sizeof b); tell("  %s.", b); } // chat and log
    { char b[400]; depth::say(b, sizeof b); tell("  %s.", b); g_host->log(g_host, "%s", b); }
    if (Watch) { char b[400]; watch::say(b, sizeof b); tell("Perf: %s.", b); }
    { char b[300]; if (halves::say(b, sizeof b)) tell("%s", b); }
    if (g_lines > 2 && g_early.s.n) tell("  %d minutes ago: %.0f fps, %.1f and %.1f ms.", since(g_earlyAt) / 60, g_early.s.fps, g_early.render, g_early.main);
    if (!g_run.on && !action::running()) { if (Record) line("perf"); else { Size z = measure(false); room(z); tour::now(g_zone, z.open, z.gap); } tour::say(tell, [](const char* z) { auto& n = g_named.of(z); return std::string(z) + (n.empty() ? "" : " " + n); }); if (Record) tweak::downloads::say(tell); }
    if (loading::g_last.n) tell("  %s", loads::plain(loading::g_last).c_str());
}
static void display() {
    auto& t = g_text[!g_side]; perf::Stat s = perf::stat(g_part.ms); Result r = end(g_part); std::string sw = names(tweak::now(), ", "); snprintf(t.line[0], 96, "%.0f fps, 1%% low %.0f, longest %.0f ms", s.fps, s.low1, s.longest); snprintf(t.line[1], 96, "render %.1f ms, main %.1f ms a frame", r.render, r.main);
    if (g_run.on) { snprintf(t.line[2], 96, "%.40s: %s, pair %d of %d", g_run.todo[g_run.step].label.c_str(), g_run.with ? "with" : "without", g_run.pair + 1, g_run.pairs); } else snprintf(t.line[2], 96, "on: %.80s", sw.c_str()); t.n = 3; if (tweak::crowded::nearby(t.line[3], 96)) t.n = 4; InterlockedExchange(&g_side, !g_side);
}
static void wish(bool early) { // the switches as the settings have them
    for (int i = 0; i < tweak::COUNT; i++) { auto& t = tweak::g_all[i]; if (!(g_wish & tweak::bit(i)) || (t.kind == tweak::START) != early) continue; if (tweak::turn(t, true)) g_host->log(g_host, "%s: on, %s", t.name, t.why); else tell("Perf: %s stays off, %s.", t.name, t.why); }
}
static void recording(bool on) { // /perf record, /perf record stop
    if (!on) { if (record::g_on) { InterlockedCompareExchange(&record::g_over, 1, 0); return; } tell("Perf: nothing is being recorded. /perf record begins."); return; } if (record::g_on) { tell("Perf: it is recording already, for %d minutes now, and goes on. At the end: /perf record stop", record::minutes()); return; } if (g_run.on || action::running()) { tell("Perf: not while something is being compared. /perf stop ends it."); return; }
    moment::stop(); lend(true); if (!record::begin(waysHead().c_str(), names(tweak::now(), ", "))) { lend(false); tell("Perf: the recording could not begin, its folder cannot be written."); return; } tell("Perf: recording, for up to two hours. Play as always. At the end type /perf record stop");
}
static DWORD WINAPI perfThread(void*) {
    while (!g_window) if (WaitForSingleObject(g_end, 50) == WAIT_OBJECT_0) return 0; g_began = born(); DWORD shows = tweak::g_render; tweak::g_render = tweak::renderThread(); if (!tweak::g_render && shows != tweak::g_main) tweak::g_render = shows; g_host->log(g_host, "the client's render thread: %s", tweak::g_render ? "found" : "not found, so its numbers are 0"); g_host->log(g_host, "writing down how the game runs: %s", Record ? "on" : "off (Record)"); bool list = Record && num("Lists", 1, 0, 1) != 0; if (list) { into("the count of the client's Flash lists"); list = flash::start(); } if (Record) g_host->log(g_host, "the client's Flash lists: %s", list ? "counted" : "not counted");
    if (Watch) { bool looks = lookOn(); g_host->log(g_host, "what the threads do in long frames: %s", looks ? "written into frames.csv" : "not to be seen"); into("who closes and opens the interface"); g_host->log(g_host, "who closes and opens the interface: %s", tweak::onesweep::notes(true) ? "written here" : "not to be seen"); }
    if (Record) { into("the client's own times"); grow::start(g_end); into("the count of the tidying after a change of zone"); } if (Record) g_host->log(g_host, "tidying after a change of zone: %s", tour::hook() ? "counted" : "not counted"); if (Record) into("the count of requests for files"); if (Record) g_host->log(g_host, "requests for files on their way: %s", tweak::downloads::hook(tweak::downloads::COUNTS) ? "counted" : "not counted"); wish(false); loaded();
    if (!depth::find(tweak::client())) g_host->log(g_host, "the depth of the drawing thread: not everything was found");
    { char f[MAX_PATH + 32]; snprintf(f, sizeof f, "%shang.txt", g_host->dir); into("the look whether the game stands still"); g_host->log(g_host, "where the game stands if it ever stands still: %s", hang::start(f, &g_shown, tweak::g_main, tweak::g_render, drawingLock(), [] { return IsIconic((HWND)(LONG_PTR)g_window) != 0; }) ? "written into hang.txt" : "not to be seen"); }
    loading::start(); LONG at = g_head; DWORD shown = 0, looked = 0; bool behind = false; g_sized = GetTickCount() - 30000; bool lent = false; g_part.begin(); record::again(waysHead().c_str(), [] { lend(true); });
    while (WaitForSingleObject(g_end, g_count || moment::busy() ? 20 : 250) == WAIT_TIMEOUT) {
        if (!record::g_on) lend(false); else if (GetTickCount() - g_sized >= (Record ? Every * 1000u + 20000 : 30000)) { Size z = measure(); room(z); sizes(z); } bool count = Record || Watch || Show || record::g_on || g_run.on || action::running() || g_askAt; if (count != g_count) { at = g_head; g_part.begin(); g_count = count; }
        LONG h = g_head; if (!g_count) at = h; /* noted for a mark alone */ if (h - at > RING / 2) at = h - RING / 2; LONGLONG from = g_block.at; for (; at != h; at++) { const Frame& f = g_ring[at & (RING - 1)]; g_part.ms.push_back(f.ms); action::frame(f.ms); if (g_inBlock && f.at > from + (LONGLONG)(f.ms * g_freq / 1000)) g_block.ms.push_back(f.ms); } // only frames that began in the block
        DWORD t = GetTickCount(); if (Record) spikes(); if (t - looked >= (count ? 250 : 200)) { looked = t; where(); loading::tick(); { char b[200]; if (tweak::givenup::ending(b, sizeof b)) g_host->log(g_host, "%s", b); } double work = count ? used(0) : 0; halves::hold(count, work); if (count) halves::look(work); if (Record) tour::tick(); tweak::downloads::look(); if (const char* w = tour::due(Record && (g_run.on || action::running()))) { if (Record) line(w); else addresses(); } if (!Record && t - g_roomAt >= g_roomFor * 1000) addresses(); DWORD front = 0; GetWindowThreadProcessId(GetForegroundWindow(), &front); bool away = behind = front != GetCurrentProcessId(); tweak::resting::g_now = tweak::resting::g_on && away && !g_fight && !tweak::gathering::g_out && !g_run.on && !action::running(); for (Part* p : {&g_part, &g_block}) { p->polls++; p->fights += g_fight; p->away |= away; } for (auto& t : tweak::g_all) if (t.on && t.tick) t.tick(); }
        moment::turn(g_keeps && !record::g_on && !g_run.on && !action::running(), behind); LONG ask = InterlockedExchange(&g_ask, 0); if (ask & ASK_REPORT) report(); if (ask & ASK_HEAPS) { if (record::g_on) tell("Perf: not while a recording runs."); else whose(); } if (ask & ASK_STOP) { if (action::running()) action::finish(true); else if (g_run.on) { left(g_run.step); judge(true); finish(); } else if (record::g_on) recording(false); else tell("Perf: nothing is being compared."); } if (ask & ASK_WORDS) { std::vector<std::string> w; char b[160]; lstrcpynA(b, g_words, sizeof b); for (char* p = strtok(_strlwr(b), " "); p; p = strtok(0, " ")) w.push_back(p); std::string f = w[0]; w.erase(w.begin()); if (f != "shaders" && f != "record") moment::stop(); /* a switch may change */ if (f == "shaders" && w.empty()) tweak::forge::shaders(tell); else if (f == "shaders") tweak::forge::anew(w, tell); else if (f == "record") { bool on = w.empty() || w[0] == "start" || w[0] == "on"; if (on || w[0] == "stop" || w[0] == "end" || w[0] == "off") recording(on); else tell("Perf: /perf record begins, /perf record stop ends it."); } else if (f != "config" && record::g_on) tell("Perf: not while a recording runs, it would change what is measured. /perf record stop ends it."); else if (f == "try") { if (g_run.on) tell("Perf: not while a comparison runs."); else action::begin(w.empty() ? "" : w[0].c_str(), g_freq, tell); } else if (action::running()) tell("Perf: not while a try runs. /perf stop ends it."); else if (f == "ab") compare(w); else config(w); }
        { static bool gone; if (!gone && !IsWindow((HWND)(LONG_PTR)g_window)) { gone = true; addresses(true); g_host->log(g_host, "the game's window is gone. Addresses free: %u MB, largest piece %u MB", g_room.open, g_room.gap); } } // the game ends
        { static int was = -1; static DWORD next; if (due::at(t, next)) { next = t + 1000; depth::roots(); int now = depth::state(); if (now != was) { was = now; char b[400]; depth::say(b, sizeof b); g_host->log(g_host, "login state %d: %s", now, b); } } } // rare: a change of zone or character
        step(); action::step(); if (action::running()) g_mixed = true; double gone = (double)(ticks() - g_part.at) / g_freq; if (g_askAt && gone >= ASKED) report(); if (gone >= Every && !g_inBlock && !g_askAt) { if (Record) line(); else { if (count) g_last = end(g_part); g_part.begin(); } }
        if (!Record && action::running() != lent) { lent = !lent; if (!lent) grow::unhook(); else if (grow::find()) { into("the count of files for the interface"); grow::hook(); } } // /perf try also says how many files the UI waited for
        if (Show && t - shown >= 500) { shown = t; display(); }
    }
    moment::stop(); if (!loading::stop()) tweak::g_stuck = true; if (!record::join()) tweak::g_stuck = true; lend(false); halves::hold(false, 0); if (!watch::stop()) tweak::g_stuck = true; if (!hang::stop()) tweak::g_stuck = true; if (!tweak::onesweep::notes(false)) tweak::g_stuck = true; if (g_run.on) finish(); action::g_a = action::State(); tweak::apply(0); for (auto& t : tweak::g_all) tweak::turn(t, false); if (!tweak::shipping::stay()) tweak::g_stuck = true; return 0; // everything back as the client had it, except the way to shaders that were given back
}
static void command(const char* w) { // runs in between frames, so it only leaves a note for our thread
    char own[24]; if (!_stricmp(w, "mark")) { static LONG n; snprintf(own, sizeof own, "mark mark-%ld", InterlockedIncrement(&n)); w = own; } // no word, as from a slot of the hotbar: they are counted
    if (!*w) InterlockedOr(&g_ask, ASK_REPORT); else if (!_stricmp(w, "show")) Show = !Show; else if (!_stricmp(w, "stop")) InterlockedOr(&g_ask, ASK_STOP); else if (!_stricmp(w, "heaps")) InterlockedOr(&g_ask, ASK_HEAPS); else if (!_strnicmp(w, "ab", 2) || !_strnicmp(w, "try", 3) || !_strnicmp(w, "config", 6) || !_strnicmp(w, "shaders", 7) || !_stricmp(w, "record") || !_strnicmp(w, "record ", 7)) { lstrcpynA(g_words, w, sizeof g_words); InterlockedOr(&g_ask, ASK_WORDS); }
    else if (!_strnicmp(w, "mark ", 5)) { char m[sizeof g_mark]; perf::tidy(w + 5, m, sizeof m); if (!*m) strcpy(m, "mark"); if (Record) { strcpy(g_mark, m); char b[96]; snprintf(b, sizeof b, "Perf: marked as %s in the table.", m); g_host->print(g_host, b); } g_host->log(g_host, "mark %s", m); // the log has the exact time, the table a line for half a minute
        if (g_keeps || record::g_on) { strcpy(moment::g_word, m); InterlockedExchange64(&moment::g_askedAt, ticks()); InterlockedExchange(&moment::g_ask, 1); } else if (!Record) g_host->print(g_host, "Perf: nothing is kept of it. In the settings of Perf under For testing: Keep the last seconds for a mark, or Record fps and memory in a file."); }
    else g_host->print(g_host, "/perf, /perf record (stop ends it), /perf show, /perf shaders (clear, clear all, restore), /perf mark (and a word, if you like), /perf ab <switch> (or all, each, go, two configurations; long before it: three times as long), /perf try <switch>, /perf stop, /perf config");
}
enum { LEAVES = 30000 }; // each switch that goes out waits until no thread of the game is in it, 0.07 s at least, and there are 50 and more. It is the addons' own thread that waits here, none of the game's
static bool stop() { SetEvent(g_end); DWORD t = GetTickCount(); if (WaitForSingleObject(g_thread, LEAVES) != WAIT_OBJECT_0) { g_host->log(g_host, "not everything was put back within %d s", LEAVES / 1000); tweak::remember(207); return false; } if (t = GetTickCount() - t; t > 5000) g_host->log(g_host, "putting everything back took %.1f s", t / 1e3); bool ok = flash::stop(); ok = grow::stop() && ok; ok = tweak::downloads::unhook(tweak::downloads::COUNTS) && ok; tweak::downloads::forget(); ok = tour::unhook() && ok && !tweak::g_stuck; CloseHandle(g_thread); CloseHandle(g_end); for (auto h : g_t) if (h) CloseHandle(h); if (g_card) g_card->Release(); return ok; }
static const Addon g_addon = {ADDON_ABI, "Perf", frame, stop};
BOOL WINAPI DllMain(HINSTANCE, DWORD why, void* ends) { if (why == DLL_PROCESS_DETACH && ends) tweak::logwait::gone(); if (why == DLL_THREAD_ATTACH) tweak::stacks::begun(); if (why == DLL_THREAD_DETACH) tweak::stacks::ended(); return TRUE; } // each thread of the game that begins or ends, for `stacks`
SWLPAD_ADDON {
    g_host = host; if (host->abi != ADDON_ABI) return 0; tweak::g_say = [](const char* s) { g_host->log(g_host, "%s", s); }; tweak::g_doing = [](const char* s) { session::doing(session::find(), s ? steps::SWITCH : 0, s ? steps::name(s) : 0); };
    tweak::g_code = [](int n) { session::give(session::find(), [](const char* f, auto... v) { g_host->log(g_host, f, v...); }, n, n == 207 ? parts::PUTBACK : n == 505 ? parts::ADDRESSES : n == 506 ? parts::HELPER : n == 503 ? parts::MEMORY : parts::LOADING); }; LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_freq = f.QuadPart; Show = num("Show", 0, 0, 1) != 0; Record = num("Record", 0, 0, 1) != 0; Watch = num("Watch", 0, 0, 1) != 0; g_keeps = num("Marks", 1, 0, 1) != 0; g_count = Record || Watch; X = num("X", 12, 0, 4000); Y = num("Y", 270, 0, 4000); Every = num("Every", 30, 1, 300); Block = num("Block", 20, 2, 120); Drop = num("Drop", 2, 0, Block - 1); Pairs = num("Pairs", 8, 1, 30); EachBlock = num("EachBlock", 12, 2, 120); EachPairs = num("EachPairs", 6, 1, 30); if (Drop >= EachBlock) Drop = EachBlock - 1; record::g_most = num("RecordSeconds", 7200, 5, 7200); LimitFps = num("LimitFps", 60, 20, 500); RestFps = num("RestFps", 30, 10, 120); lstrcpynA(tweak::forge::g_home, host->dir, sizeof tweak::forge::g_home); tweak::kept::g_most = num("StoreMb", 128, 64, 768); tweak::keeping::g_most = num("TexKeepMb", 512, 64, 2048); tweak::copies::g_early = num("CopiesEarly", 1, 0, 1) != 0;
    for (int i = 0; i < tweak::COUNT; i++) if (num(tweak::g_all[i].key, 0, 0, 1)) g_wish |= tweak::bit(i);
    { char f[MAX_PATH + 32]; snprintf(f, sizeof f, "%saddon.ini", host->dir); std::string t; if (inifile::read(f, &t) == inifile::WHOLE) g_iniSize = t.size(); }
    snprintf(g_csv, sizeof g_csv, "%sperf.csv", host->dir); snprintf(g_csvOld, sizeof g_csvOld, "%sperf.old.csv", host->dir); snprintf(g_spikes, sizeof g_spikes, "%sspikes.csv", host->dir); snprintf(g_spikesOld, sizeof g_spikesOld, "%sspikes.old.csv", host->dir); snprintf(g_kinds, sizeof g_kinds, "%smemory.csv", host->dir); snprintf(g_kindsOld, sizeof g_kindsOld, "%smemory.old.csv", host->dir);
    snprintf(g_frames, sizeof g_frames, "%sframes.csv", host->dir); snprintf(g_framesOld, sizeof g_framesOld, "%sframes.old.csv", host->dir);
    snprintf(g_results, sizeof g_results, "%sresults.csv", host->dir); snprintf(g_readable, sizeof g_readable, "%sresults.txt", host->dir);
    if (GetTickCount() - born() < 20000) wish(true); else for (int i = 0; i < tweak::COUNT; i++) if (g_wish & tweak::bit(i) && tweak::g_all[i].kind == tweak::START) { auto& t = tweak::g_all[i]; char w[96]; t.can(w, sizeof w); host->log(host, "%s: from the next start of the game on; now %s", t.name, w); } // 20 s: before the client has read its things
    g_end = CreateEventA(0, TRUE, FALSE, 0); g_thread = g_end ? CreateThread(0, 0, perfThread, 0, 0, 0) : 0; if (!g_thread) { for (auto& t : tweak::g_all) tweak::turn(t, false); return 0; } host->command(host, "perf", "how the game runs; /perf record, show, shaders, mark, ab, stop", command); return &g_addon;
}
