// gather: the client takes its memory 64 KB at a time, so Linux gives it small pages of 4 KB and almost never large ones of 2 MB. The processor knows where only 4,096 pages are, 16 MB of small ones, and has to look up the rest at each visit. This asks Linux to put the client's heap and its pools for small blocks into large pages.
//  - Nothing of the client changes, neither code nor addresses nor content. Linux copies a piece of 2 MB to a place where it is in one, and whoever touches it meanwhile waits.
//  - That wait is why nothing is gathered while you play: in the test other threads stood once for each piece, mostly under 1 ms, but up to 8. So only at the login and in loading screens, from a thread of its own, one piece after another. The exception is a comparison: what we split ourselves is gathered again when it goes on.
//  - Its thread has the ordinary priority: with a lower one it could be put aside in the middle of a piece, and the others would wait for that, too.
//  - Which: the areas in the client's own list and its pools, only whole pieces of which three quarters are in memory. What is added is counted for each piece, 128 MB at most at a time: what the client has given back since, or let go of altogether, counts no more; it stops while the computer has less than 2 GB to spare, and for this round when Linux finds no room.
//  - If the client returns 64 KB out of a piece, Linux splits that one by itself; the rest stays valid. The store and the client's "free" return nothing to Windows, only trimming does.
//  - Only where it can work, see pages.h. Everywhere else it says so once and does nothing.
// Switched off, the pieces are split again, so that a comparison is one. The parts still lie side by side then, which the processor likes better than how it was before: a comparison shows a little too little rather than too much.
#pragma once
#include "pages.h"
#include "t_trim.h"
#include "t_ready.h"
namespace tweak { namespace gathering {
typedef unsigned U; enum { FULL = pages::PARTS * 3 / 4, MOST_MB = 128, PAUSE = 3000 }; enum { OFF, TRYING, WORKS, CANNOT };
static volatile LONG g_out; // the addon says: no world to be seen (login, choice of characters, a zone loads)
static U g_spare = 2048, g_patience = 5000; // MB the computer must have free; ms for the second process. Changed only by the test
static HANDLE g_thread, g_stop; static volatile LONG g_state; static char g_no[120]; static CRITICAL_SECTION g_lock; static bool g_made; // the lock: for the numbers below and the lists
static struct { U rounds, pieces, again, thin, torn, nomem, other, low, full; int last; double longest, all; long before; } g_did;
static std::vector<U> g_has, g_split; // sorted: what we gathered; what was split when it went off
struct Added { U at, n; }; static std::vector<Added> g_added; static U g_most = MOST_MB * 256; // small pages that were not in memory before and are there by our doing, for each piece, sorted. g_most: of all. Changed only by the test
static Added* added(U p) { auto i = std::lower_bound(g_added.begin(), g_added.end(), p, [](const Added& a, U p) { return a.at < p; }); if (i == g_added.end() || i->at != p) i = g_added.insert(i, {p, 0}); return &*i; }
static U sum() { U n = 0; for (auto& a : g_added) n += a.n; return n; }
static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1e3 / f.QuadPart; } static LONGLONG clock() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
struct Hold { Hold() { EnterCriticalSection(&g_lock); } ~Hold() { LeaveCriticalSection(&g_lock); } };
static bool has(const std::vector<U>& v, U p) { return std::binary_search(v.begin(), v.end(), p); } static void put(std::vector<U>& v, U p) { auto i = std::lower_bound(v.begin(), v.end(), p); if (i == v.end() || *i != p) v.insert(i, p); }
static long large() { // MB of the whole process in large pages, -1: not known. Reads a file of Linux, some ms
    char p[64], b[4096]; snprintf(p, sizeof p, "Z:\\proc\\%d\\smaps_rollup", pages::me()); HANDLE h = CreateFileA(p, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return -1; DWORD n = 0; bool ok = ReadFile(h, b, sizeof b - 1, &n, 0); CloseHandle(h); b[ok ? n : 0] = 0; char* l = strstr(b, "AnonHugePages:"); return l ? atol(l + 14) / 1024 : -1;
}
typedef std::pair<U, U> Range; // from, to
static std::vector<U> cut(std::vector<Range> v) { // whole pieces in what lies side by side
    std::sort(v.begin(), v.end()); std::vector<U> r; for (size_t i = 0; i < v.size();) { U a = v[i].first, b = v[i].second; for (i++; i < v.size() && v[i].first <= b; i++) b = std::max(b, v[i].second); for (U p = (a + pages::PIECE - 1) & ~(pages::PIECE - 1); p >= a && p < b && b - p >= pages::PIECE; p += pages::PIECE) r.push_back(p); } return r;
}
static std::vector<U> find() { // the client's memory at this moment. If some of it goes right after, Linux says no to that piece, or it is somebody else's and as harmless there
    using namespace trimming; std::vector<Range> v; v.reserve(8192); if (U8* h = heap()) if (lock(h)) { for (Area* a = &at<Area>(h, 0x1BC); a && v.size() < 4096; a = a->next) if (a->at) v.push_back({(U)a->at, (U)a->at + a->size}); unlock(h); }
    std::vector<U> small; small.reserve(4096); if (CRITICAL_SECTION* l = found() ? *g_poolLock : 0) if (enter(l)) { Pool** t = *g_pools; for (U i = 0, n = t ? *g_poolCount : 0; i < n && small.size() < 4096; i++) small.push_back((U)t[i]); LeaveCriticalSection(l); }
    MEMORY_BASIC_INFORMATION m; for (U p : small) if (VirtualQuery((void*)p, &m, sizeof m) && m.State == MEM_COMMIT && m.Type == MEM_PRIVATE && m.Protect == PAGE_READWRITE) v.push_back({(U)m.BaseAddress, (U)m.BaseAddress + (U)m.RegionSize}); return cut(std::move(v));
}
static bool room() { MEMORYSTATUSEX m = {sizeof m}; return GlobalMemoryStatusEx(&m) && m.ullAvailPhys >> 20 >= g_spare; }
static void anew(const std::vector<U>& v) { // v: the client's memory now. What is missing in a piece has been given back, and first of that what we added: the client gives back only what it does not use
    Hold l; size_t k = 0; for (auto a : g_added) { int in = std::binary_search(v.begin(), v.end(), a.at) ? pages::here(a.at) : -1; U gone = in < 0 ? a.n : pages::PARTS - in; if (a.n > gone) g_added[k++] = {a.at, a.n - gone}; } g_added.resize(k);
}
static bool one(U p) { // false: enough for this round
    int in = pages::here(p); if (in < 0) { Hold l; g_did.torn++; return true; } if (in < FULL) { Hold l; g_did.thin++; return true; } U more = pages::PARTS - in; if (more) { Hold l; if (sum() + more > g_most) { g_did.full++; return true; } }
    LONGLONG t = clock(); int r = pages::gather(p); double took = ms(clock() - t); Hold l; g_did.all += took; g_did.longest = std::max(g_did.longest, took); if (!r) { (has(g_has, p) ? g_did.again : g_did.pieces)++; put(g_has, p); if (more) added(p)->n += more; return true; }
    g_did.last = r; auto i = std::lower_bound(g_has.begin(), g_has.end(), p); if (i != g_has.end() && *i == p) g_has.erase(i); if (r == pages::NOMEM || r == pages::BUSY) { g_did.nomem++; return false; } (r == pages::INVALID ? g_did.torn : g_did.other)++; return true;
}
static bool ended(DWORD wait = 0) { return WaitForSingleObject(g_stop, wait) == WAIT_OBJECT_0; }
static void round_(bool all) { // all: also what should be large already, for the client may have used the place anew
    if (!room()) { Hold l; g_did.low++; return; } std::vector<U> v = find(); if (all) anew(v); if (all) { Hold l; std::vector<U> still; std::set_intersection(g_has.begin(), g_has.end(), v.begin(), v.end(), std::back_inserter(still)); g_has.swap(still); } { Hold l; g_did.rounds++; g_did.thin = 0; } int n = 0;
    for (U p : v) { if (!all && has(g_has, p)) continue; if (!g_out || ended(1)) return; if (++n % 32 == 0 && !room()) { Hold l; g_did.low++; return; } if (!one(p)) return; } // only this thread changes the lists while it runs
}
static int second() { // tries it in a process of its own. What that ends with, 0: it could not be started, -1: no answer, -2: we are to stop
    std::string exe = *forge::g_exe ? forge::g_exe : std::string(forge::g_home) + "swlpad_shaders.exe", line = "\"" + exe + "\" pages"; if (!*forge::g_exe && !*forge::g_home) return 0; STARTUPINFOA i = {}; i.cb = sizeof i; i.dwFlags = STARTF_USESHOWWINDOW; i.wShowWindow = SW_HIDE; PROCESS_INFORMATION p = {}; if (!CreateProcessA(exe.c_str(), &line[0], 0, 0, FALSE, CREATE_NO_WINDOW, 0, 0, &i, &p)) return 0; CloseHandle(p.hThread);
    HANDLE w[2] = {p.hProcess, g_stop}; DWORD r = WaitForMultipleObjects(2, w, FALSE, g_patience), code = 0; if (r == WAIT_OBJECT_0) GetExitCodeProcess(p.hProcess, &code); else TerminateProcess(p.hProcess, 0); CloseHandle(p.hProcess); return r == WAIT_OBJECT_0 ? (int)code : r == WAIT_OBJECT_0 + 1 ? -2 : -1;
}
static void cannot(const char* why) { lstrcpynA(g_no, why, sizeof g_no); InterlockedExchange(&g_state, CANNOT); if (g_say) { char s[200]; snprintf(s, sizeof s, "gather: does nothing here, %s", g_no); g_say(s); } }
static DWORD WINAPI run(void*) {
    static bool good; if (!good) { int r = second(); if (r == -2) return 0; good = r == pages::GOOD; if (!good) { cannot(!r ? "swlpad_shaders.exe could not be started to try it" : r == -1 ? "the trial in a second process gave no answer" : r == pages::CAUGHT ? "this Wine catches calls of Linux" : r == pages::REFUSED ? "Linux refuses it" : r == pages::BROKEN ? "the trial in a second process came out wrong" : "the trial in a second process broke down"); return 0; } }
    if (!pages::open()) { cannot("this Wine catches calls of Linux"); return 0; } if (g_did.before < 0) g_did.before = large(); InterlockedExchange(&g_state, WORKS); // the byte also here, for it is this process and this thread that count
    std::vector<U> v; { Hold l; v.swap(g_split); } for (U p : v) { if (ended(1)) { Hold l; g_split = v; return 0; } if (!one(p)) break; }
    for (bool before = false; !ended(50);) { if (!g_out) { before = false; continue; } round_(!before); before = true; for (int i = 0; i < PAUSE / 50 && g_out; i++) if (ended(50)) return 0; } return 0;
}
static bool can(char* why, int size) { if (!pages::fits(why, size)) return false; if (!trimming::found()) { snprintf(why, size, "this client is not as expected"); return false; } if (g_state == CANNOT) { snprintf(why, size, "%s", g_no); return false; } return true; }
static bool set(bool on) {
    if (on) { if (!g_made) { InitializeCriticalSection(&g_lock); g_made = true; g_did.before = -1; } if (!(g_stop = CreateEventA(0, TRUE, FALSE, 0))) return false; if (g_state != CANNOT) g_state = TRYING; g_thread = g_state == CANNOT ? 0 : CreateThread(0, 0, run, 0, 0, 0); if (g_thread || g_state == CANNOT) return true; CloseHandle(g_stop); g_stop = 0; g_state = OFF; return false; }
    if (g_stop) SetEvent(g_stop); if (g_thread) { if (WaitForSingleObject(g_thread, 10000) != WAIT_OBJECT_0) return false; CloseHandle(g_thread); g_thread = 0; } if (g_stop) CloseHandle(g_stop); g_stop = 0; if (g_state == CANNOT) return true; g_state = OFF; // false: a call of Linux has not come back, so the addon stays where it is
    int n = 0; for (U p : g_has) { pages::split(p); if (++n % 16 == 0) Sleep(1); } for (U p : g_has) put(g_split, p); g_has.clear(); return true; // no call here unless the trial went well: otherwise the list is empty
}
static bool soon(char* o, int size) { // is there anything to compare?
    if (g_state == CANNOT) { snprintf(o, size, "it does nothing here, %s", g_no); return true; } bool some = false; if (g_made) { Hold l; some = g_has.size() + g_split.size() >= 16; } if (some) return false; snprintf(o, size, "turn it on and go through a loading screen, so that there is something to compare"); return true;
}
static int tell(char* o, int size) {
    if (g_state == CANNOT) return snprintf(o, size, "does nothing here, %s", g_no); if (g_state != WORKS) return snprintf(o, size, "is being tried in a second process"); long now = large(); Hold l; auto& d = g_did; char mb[90]; if (now < 0 || d.before < 0) snprintf(mb, sizeof mb, "how much is in large pages is not known"); else snprintf(mb, sizeof mb, "%ld MB in large pages at first, %ld now", d.before, now); if (!d.rounds && !d.pieces && !d.again) return snprintf(o, size, "%s; waits for a loading screen", mb);
    return snprintf(o, size, "%s; %u pieces of 2 MB gathered, %u once more, in %u rounds; %u too empty; refused: %u not whole, %u no room, %u other (last %d); %u rounds cut short by little free memory, %u pieces by our limit; longest %.1f ms, all %.0f ms; %.1f MB of what is in memory now was added by us", mb, d.pieces, d.again, d.rounds, d.thin, d.torn, d.nomem, d.other, d.last, d.low, d.full, d.longest, d.all, sum() / 256.);
}
} }
