// The clothes, weapons and figures that "Full client" leaves out, fetched on the login screen and the list of characters, for whoever began to play before the launcher had them all (src/launcherextras.h). On trial, off unless FetchInGame=1. docs/client/loading.md, "Before the world".
// The same list as in the launcher (extras.h) and the same rules (fetch.h), but three files at a time. The client fetches them itself, with the one function its own DownloadScheduler uses (0x94E9D0): it downloads, checks the MD5, unpacks and writes. Nothing here loads anything or writes into RDB.
// Everything happens on a thread of ours. The client's threads only meet it where its own downloads meet them: at the lock of the index, which the client's thread for downloads holds while it writes a finished file.
// - Only in the login states 1 to 6. From the moment somebody enters the world nothing is ordered any more; what is under way, three at most, ends by itself.
// - Our lock on the index is held for a few comparisons. The order is given without any lock, as the client's scheduler does.
// - Whoever plays is never kept out: the list of characters waits only while numbers come from here and go up (ui/SwlPadLogin.as), and any fault, a full disk or ten seconds without a file end them.
#pragma once
#include <windows.h>
#include "patch.h"
#include "due.h"
#include "fetch.h"
#include "early.h"
namespace ahead {
using patch::U8; using extras::U; using extras::U64; enum { ONCE = 3, ROOM = 3000 /* MB that stay free: the client makes its files 1 GB at a time */, LEAST = 1000, SETTLES = 3000 /* ms after the first login screen: the client has just begun, and writes its index */, SLOW = 10000, FEW = 5 /* so few files are not worth a window */, S_LOCK = 0x30, S_FLAGS = 0x88, S_KEYS = 0xCC, S_COUNT = 0xD0, S_PLACES = 0xDC, S_PLACED = 0xE0, M_RESTS = 0x238, UNDER = 0x80, WRITES = 4 };
struct What { U none[4], id, kind; }; struct Place { U8 file, flags, lang[2]; U at, size; U8 hash[16]; }; static_assert(sizeof(Place) == 28 && sizeof(What) == 24, "as the client has them");
typedef U8* (*SourceFn)(); typedef bool (__stdcall *OrderFn)(const void* what, const void* place, U flags, U size);

class Client : public fetch::Hands {
    SourceFn source = 0; OrderFn give = 0; U8* const volatile* manager = 0; U8* s = 0; U keys = 0, places = 0, count = 0; template <class T> static T of(const U8* p, U off) { return *(const volatile T*)(p + off); }
    const Place* find(U kind, U id) const { const U* key = (const U*)keys; U a = 0, b = count; while (a < b) { const U m = a + (b - a) / 2; if (key[m * 2] != kind ? key[m * 2] < kind : key[m * 2 + 1] < id) a = m + 1; else b = m; } return a < count && key[a * 2] == kind && key[a * 2 + 1] == id ? (const Place*)places + a : 0; }
    static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1000. / f.QuadPart; } static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
public:
    double waited = 0, gave = 0; // the longest we stood for the lock of the index, which the main thread could have met as well; the longest an order took
    bool begin(HMODULE m) { // the order, the scheduler that uses it, and where it has the index from
        using namespace patch; U8 *e = only(m, "55 8B EC 83 E4 F8 81 EC A4 00 00 00 A1 ?? ?? ?? ?? 53 8B 5D 0C 56 57 89 44 24 14 B0 11 8D 7C 24 10"), *c = only(m, "8B F9 E8 ?? ?? ?? ?? 89 45 FC 85 C0 0F 84 ?? ?? ?? ?? A1 ?? ?? ?? ?? 80 B8 38 02 00 00 00 0F 85"); if (!e || !c) return false; U8* g = target(c + 2);
        if (!g || !patch::same(g, "55 8B EC 83 EC 08 53 56 C7 45 FC 00 00 00 00 57 8B 1D ?? ?? ?? ?? 8B 45 FC 8B 73 34 8B 4B 38") || !patch::same(e + 0xD7, "8B 7D 08 8B 57 14 8B 4D 10 81 E2 FF FF 1F 00") || !patch::same(e + 0x16D, "80 4B 01 88")) return false; // the id it is given: number at +0x10, kind at +0x14; "ordered" is set in the place
        auto at = *(U8***)(e + 13); if (at != *(U8***)(c + 19) || at != *(U8***)(g + 18) || !inside(at)) return false; manager = at; source = (SourceFn)g; give = (OrderFn)e; return true; }
    bool take() { s = 0; if (!*manager) return false; U8* p = source(); if (!p || IsBadReadPtr(p, 0xE8)) return false; keys = of<U>(p, S_KEYS); places = of<U>(p, S_PLACES); count = of<U>(p, S_COUNT); if (count < 1000 || count > extras::MOST || count != of<U>(p, S_PLACED) || !keys || !places || !(of<U>(p, S_FLAGS) & WRITES) || IsBadReadPtr((void*)keys, count * 8) || IsBadReadPtr((void*)places, count * 28)) return false; s = p; return true; }
    bool same() const { return s && *manager && source() == s && of<U>(s, S_KEYS) == keys && of<U>(s, S_PLACES) == places && of<U>(s, S_COUNT) == count; }
    bool rests() const { U8* m = *manager; return !m || of<U8>(m, M_RESTS); } // the client's own scheduler orders nothing now
    bool enter() override { return !rests(); } void leave() override {}
    fetch::Is look(const fetch::Want& w) override { CRITICAL_SECTION* l = (CRITICAL_SECTION*)(s + S_LOCK); const LONGLONG a = now(); EnterCriticalSection(l); waited = std::max(waited, ms(now() - a)); const Place* p = find(w.kind, w.id); const U8 file = p ? p->file : 0, f = p ? p->flags : 0; LeaveCriticalSection(l);
        return !p ? fetch::GONE : file != extras::GONE ? fetch::THERE : f & extras::REFUSED ? fetch::REFUSED : f & UNDER ? fetch::UNDERWAY : f & (extras::PACKAGE | extras::NEVER) ? fetch::GONE : fetch::MISSING; }
    bool order(const fetch::Want& w) override { const Place* p = find(w.kind, w.id); if (!p || !p->size) return false; const What what = {{}, w.id, w.kind}; const LONGLONG a = now(); const bool ok = give(&what, p, 0x100, 0); gave = std::max(gave, ms(now() - a)); return ok; } // 0x100: behind everything the client wants itself
    U errors() override { return 0; } U64 bytes() override { return 0; } // it shows by the files themselves
};

static void (*g_log)(const char*, ...); static std::string g_dir; static HANDLE g_end, g_thread; static volatile LONG g_want = -1, g_got, g_all, g_left; static Client g_client; static int (*g_state)() = early::state; // g_want: as the settings have it, -1: not read yet. g_got, g_all: MB; g_left: minutes and 1, 0 not known. All 0: nothing to wait for
static long room() { ULARGE_INTEGER f; return GetDiskFreeSpaceExA((g_dir + "RDB").c_str(), &f, 0, 0) ? (long)std::min<ULONGLONG>(f.QuadPart / 1000000, 0x7FFFFFFF) : -1; }
static bool may() { const int s = g_state(); return g_want == 1 && s >= 1 && s <= 6; }
static bool over() { return WaitForSingleObject(g_end, 0) == WAIT_OBJECT_0; }
static std::string failFile() { return g_dir + "swlpad\\extras.txt"; } static fetch::Fails fails() { fetch::Fails f; extras::File r(failFile()); const U64 n = r.good() ? r.size() : 0; if (n && n < 2u << 20) { std::string t((size_t)n, 0); if (r.read(0, &t[0], (U)n)) f.read(t.c_str()); } return f; } // the same file as the launcher's
static bool missing(std::vector<extras::Want>& want, extras::Index& x) { // reads files only. What the launcher has found out is used
    using namespace extras; const DWORD t = GetTickCount(); { File f(g_dir + "swlpad\\fullclient.txt"); char c = 0; if (f.good() && f.read(0, &c, 1) && c == '0') { g_log("files ahead: \"Full client\" is not ticked in the launcher's options, so nothing is fetched"); return false; } } if (!readIndex(g_dir + "RDB\\le.idx", x)) { g_log("files ahead: the index cannot be read"); return false; } if (!fetch::complete(x)) { g_log("files ahead: this is not the full client, so nothing is fetched"); return false; } const std::string kept = g_dir + "swlpad\\extras.bin"; Book old, now; extras::load(kept, old); auto data = std::make_shared<Data>(g_dir + "RDB\\"); int n = 0;
    const Result r = make(old, x, [data](const Entry& e, extras::U8* to) { return (*data)(e, to); }, [&](U, U) { if (++n % 64 == 0) Sleep(1); return may() && !over(); }, now); if (r == STOPPED) return false; if (r == ODD) { g_log("files ahead: the lists of models are not as expected"); return false; } if (r == MADE) { CreateDirectoryA((g_dir + "swlpad").c_str(), 0); extras::save(kept, now); }
    Sum s; want = extras::missing(now, x, &s); fails().sift(want, x); g_log("files ahead: %u files are missing, %u MB to load, found out in %lu ms", (unsigned)want.size(), fetch::Job::mb(s.allNet()), GetTickCount() - t); return !want.empty(); }
static bool (*g_missing)(std::vector<extras::Want>&, extras::Index&) = missing; static long (*g_room)() = room; // the test has its own
static void none() { InterlockedExchange(&g_all, 0); }
static DWORD WINAPI run(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); DWORD seen = 0, roomed = 0, moved = 0, began = 0; U had = 0; fetch::Job job(false, ONCE); extras::Index index; bool paused = false;
    while (WaitForSingleObject(g_end, job.is == fetch::GETS && !paused ? 50 : 500) == WAIT_TIMEOUT) { const DWORD now = GetTickCount();
        if (!may()) { none(); if (!job.files) seen = 0; if (job.is == fetch::GETS) { if (!paused) g_log("files ahead: no more orders now, %u of %u files are here; %u did not come. The index was locked for %.1f ms at most when we looked, an order took %.1f ms at most", job.have, job.files, (unsigned)job.failed.size(), g_client.waited, g_client.gave); paused = true; job.sign(now); } continue; } if (paused) { paused = false; moved = now; } // on the way into the world, or switched off
        if (job.is == fetch::OFF) { if (!seen) seen = due::stamp(now); if (now - seen < SETTLES) continue; if (!g_client.take()) { g_log("files ahead: the client's index is not as expected, nothing is fetched"); break; }
            std::vector<extras::Want> want; if (!g_missing(want, index)) { if (may() || over()) break; seen = 0; continue; } /* on the way into the world: the next time */ U64 need = 0; for (auto& w : want) need += w.disk(); const long mb = g_room(); if (mb < 0 || (U64)mb < need / 1000000 + ROOM) { g_log("files ahead: %u MB would be needed with what has to stay free, %ld MB are free, so nothing is fetched", (unsigned)(need / 1000000 + ROOM), mb); break; }
            index.lists = {}; began = moved = GetTickCount(); job.look(began); job.found(std::move(want), began); g_log("files ahead: they are fetched, %d at a time", ONCE); continue; }
        if (now - roomed >= 2000) { roomed = now; if (const long mb = g_room(); mb >= 0 && mb < LEAST) job.give(fetch::ROOM); } if (g_client.rests()) { none(); job.sign(now); continue; } job.step({now, true, g_client.same()}, g_client); if (job.have != had) had = job.have, moved = now;
        if (job.is == fetch::GETS && now - moved < SLOW && job.files - job.have >= FEW) { InterlockedExchange(&g_got, fetch::Job::mb(job.got)); InterlockedExchange(&g_left, job.minutes(now) + 1); InterlockedExchange(&g_all, std::max<LONG>(1, fetch::Job::mb(job.all))); } else none();
        if (job.is != fetch::GETS) { const double s = (now - began) / 1000.; g_log("files ahead: %s, %u of %u files, %u MB in %.0f s; %u did not come. The index was locked for %.1f ms at most when we looked, an order took %.1f ms at most", job.is == fetch::ALL ? "done" : fetch::said(job.why), job.have, job.files, fetch::Job::mb(job.got), s, (unsigned)job.failed.size(), g_client.waited, g_client.gave);
            if (!job.failed.empty()) { fetch::Fails f = fails(); f.add(job.failed, index); const std::string t = f.text(); if (FILE* o = fopen(failFile().c_str(), "wb")) { fwrite(t.data(), 1, t.size(), o); fclose(o); } } break; } }
    none(); return 0; }
// For the clip on the list of characters, behind the numbers of the shaders: " got all minutes", or nothing
static int line(char* o, int size) { const LONG all = g_all; return all ? snprintf(o, size, " %ld %ld %ld", g_got, all, g_left) : 0; }
static void want(bool on) { InterlockedExchange(&g_want, on); if (!on || g_thread || !g_end) return; static bool tried; const int s = g_state(); if (tried || s < 1 || s > 6) return; tried = true; if (!g_client.begin(patch::g_base ? (HMODULE)patch::g_base : GetModuleHandleA(0))) { g_log("files ahead: this client is not as expected, nothing is fetched"); return; } g_thread = CreateThread(0, 0, run, 0, 0, 0); } // about once a second, on our own thread. A game in the world never begins it
static void start(const char* dir, void (*log)(const char*, ...)) { g_dir = dir; g_log = log; g_end = CreateEventA(0, TRUE, FALSE, 0); }
static bool stop() { if (!g_end) return true; SetEvent(g_end); if (g_thread) { if (WaitForSingleObject(g_thread, 3000) != WAIT_OBJECT_0) { g_log("files ahead: the client does not answer, so our code stays in memory"); return false; } CloseHandle(g_thread); g_thread = 0; } CloseHandle(g_end); g_end = 0; return true; }
}
