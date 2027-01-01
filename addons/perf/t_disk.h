// The game's large files (RDB/00.rdbdata and so on, 34 of about 1 GB). Whatever the client needs of them, one function reads (0xF9A040), at one call (0xF9A080) of the function that asks Windows (0x8732A0). Who wants something of it stands at that call:
//  - beside: the client opens each of these files once, for one reader at a time (without FILE_FLAG_OVERLAPPED). Windows holds a lock on such a handle through the whole read, so of up to 12 loaders that want something of the same file one reads and the others stand still; and so does the main thread, if it is among them. Whoever finds a file in use gets a handle of our own for his read. Wine has no such lock: nothing to win there.
//  - foresee: what a place needed of these files at the last visit is read once more when it is loaded, forwards through the disk, on a thread of ours. The bytes are thrown away: they are then in the system's memory for files, and the client's own reads find them there. For hard disks, memory cards and the first visit after the computer was started; if the files are in memory already it does nothing useful. See foresee.h.
//  - counts: what the reads of a loading screen cost, for its line in the log (loading.h). Always there while Perf is on; between loading screens, and without the other two, a read goes straight on.
//  - None of them changes what is read. If anything about a file is not as expected, or a read of ours comes back short, the client's own function reads.
#pragma once
#include "foresee.h"
#include <map>
#include <string>
#include <unordered_set>
extern "C" { __attribute__((used)) void* swlpad_diskWas; }
namespace tweak { namespace disk {
using patch::U8; typedef long long L; enum { BESIDE = 1, FORESEE = 2, COUNTS = 4 }; enum { FILES = foresee::FILES, OWN = 7 };
struct Own { volatile LONG taken; HANDLE file, of; }; // of: the client's handle it was opened beside
struct File { volatile LONG busy; Own own[OWN]; }; static File g_file[FILES];
struct Sum { unsigned n, met, own, waited, failed; double bytes, ms, worst, ownMs, waitedMs; }; static Sum g_sum; static CRITICAL_SECTION g_lock; static bool g_made; static volatile LONG g_users, g_in; static patch::Call g_call; static std::wstring g_dir; // g_in: loaders in our code, for as long as they read, so not in patch::g_in
struct Hold { Hold() { EnterCriticalSection(&g_lock); } ~Hold() { LeaveCriticalSection(&g_lock); } };
static void (*g_note)(int file, unsigned at, unsigned len, double ms); // foresee
static L now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; } static double ms(L t) { static double f; if (!f) { LARGE_INTEGER q; QueryPerformanceFrequency(&q); f = 1e3 / q.QuadPart; } return t * f; }
struct Span { // how long something goes on that several threads do at once: of all together, and while at least one does. What is not over yet counts up to now
    struct Now { L area = 0, any = 0; }; SRWLOCK lock = SRWLOCK_INIT; int n = 0; L last = 0; Now sum; void to(L t) { if (n > 0) { sum.area += n * (t - last); sum.any += t - last; } last = t; }
    void step(int by) { AcquireSRWLockExclusive(&lock); to(disk::now()); n += by; ReleaseSRWLockExclusive(&lock); } Now now() { AcquireSRWLockExclusive(&lock); to(disk::now()); Now s = sum; ReleaseSRWLockExclusive(&lock); return s; }
};
struct Load { Span::Now span; unsigned reads = 0, met = 0; double bytes = 0, metMs = 0; }; static Span g_span; static Load g_load; static double g_slowest; static volatile LONG g_counting; // only grow. slowest: in ms, since worst(true)
static Load loaded() { Load l = {}; if (!g_made) return l; { Hold h; l = g_load; } l.span = g_span.now(); return l; } static double worst(bool anew) { if (!g_made) return 0; Hold h; double w = g_slowest; if (anew) g_slowest = 0; return w; }
static const char* text(const U8* s, unsigned& n) { n = *(const unsigned*)(s + 16); unsigned room = *(const unsigned*)(s + 20); if (n < 10 || n > 259 || room < n || room > 4096) return 0; return room >= 16 ? *(const char* const*)s : (const char*)s; } // a text of the client's library
// Which of the large files is this? The reader's file stands in a row of them at +0x100 of the client's source of files, 0x44 bytes each, its path at +0x28. One caller has a file of another kind, without a path: it is known by the line before its call, `lea eax,[row+n*4+100h]` for all the others. -1: none of them
static int which(const U8* ret, const U8* file, const char** path, unsigned* len) {
    if (patch::inside(ret - 12, 12) && !patch::same(ret - 12, "8D 84 ?? 00 01 00 00 E8")) return -1; // a call from outside the client is that of `reads`, which stands at one of the others
    unsigned n; const char* p = text(file + 0x28, n); if (!p || memcmp(p + n - 8, ".rdbdata", 8)) return -1; unsigned v = 0, i = n - 8, d = 0; for (unsigned ten = 1; i && p[i - 1] >= '0' && p[i - 1] <= '9' && d < 3; i--, d++, ten *= 10) v += (p[i - 1] - '0') * ten; if (!d || v >= 250) return -1; *path = p; *len = n; return (int)v;
}
static std::wstring wide(const char* p, unsigned n) { wchar_t w[300]; int k = MultiByteToWideChar(CP_UTF8, 0, p, n, w, 299); return std::wstring(w, k > 0 ? k : 0); }
static HANDLE open(const std::wstring& path, DWORD how) { return CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, how, 0); }
static bool alike(HANDLE a, HANDLE b) { BY_HANDLE_FILE_INFORMATION x, y; return GetFileInformationByHandle(a, &x) && GetFileInformationByHandle(b, &y) && x.dwVolumeSerialNumber == y.dwVolumeSerialNumber && x.nFileIndexLow == y.nFileIndexLow && x.nFileIndexHigh == y.nFileIndexHigh; }
static void close(Own& o) { if (o.file) CloseHandle(o.file); o.file = o.of = 0; }
static bool aside(File& f, HANDLE theirs, const char* path, unsigned n, void* to, unsigned at, unsigned len) { // a read with a handle of our own
    for (auto& o : f.own) { if (InterlockedExchange(&o.taken, 1)) continue; if (!(g_users & BESIDE)) { InterlockedExchange(&o.taken, 0); return false; } /* switched off since he looked: leave() may have closed this one already, and nobody would close it again */ bool ok = false; if (o.of != theirs) close(o); if (!o.file) { HANDLE h = open(wide(path, n), FILE_FLAG_RANDOM_ACCESS); if (h != INVALID_HANDLE_VALUE) { if (alike(h, theirs)) { o.file = h; o.of = theirs; } else CloseHandle(h); } }
        if (o.file) { OVERLAPPED v = {}; v.Offset = at; DWORD got = 0; ok = ReadFile(o.file, to, len, &got, &v) && got == len; if (!ok) close(o); } InterlockedExchange(&o.taken, 0); return ok; }
    return false; // all in use: he waits, as without us
}
static unsigned theirs(U8* file, unsigned len, void* to, unsigned at, unsigned high) { unsigned a = high, d = at, c = (unsigned)to; __asm__ volatile("pushl %%eax; pushl %%edx; pushl %%ecx; call *_swlpad_diskWas" : "+a"(a), "+d"(d), "+c"(c) : "S"(file), "D"(len) : "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return a; }
extern "C" { unsigned __cdecl swlpad_diskRead(const U8*, U8*, unsigned, void*, unsigned, unsigned) __asm__("_swlpad_diskRead"); }
extern "C" __attribute__((used, force_align_arg_pointer)) unsigned __cdecl swlpad_diskRead(const U8* ret, U8* file, unsigned len, void* to, unsigned at, unsigned high) {
    InterlockedIncrement(&g_in); DWORD e = GetLastError(); const char* path = 0; unsigned n = 0; HANDLE h = *(HANDLE*)(file + 0x24); int i = high || !len || !to || !h || h == INVALID_HANDLE_VALUE || !(file[4] & 1) || (!g_counting && !(g_users & ~COUNTS)) ? -1 : which(ret, file, &path, &n); if (i < 0) { unsigned r = theirs(file, len, to, at, high); InterlockedDecrement(&g_in); return r; }
    File& f = g_file[i]; bool met = InterlockedIncrement(&f.busy) > 1, own = false, counted = g_counting != 0; if (counted) g_span.step(1); L from = now(); if (met && g_users & BESIDE) own = aside(f, h, path, n, to, at, len); unsigned r = len; if (!own) { r = theirs(file, len, to, at, high); e = GetLastError(); } double t = ms(now() - from); if (counted) g_span.step(-1); InterlockedDecrement(&f.busy);
    { Hold l; Sum& s = g_sum; s.n++; s.bytes += len; s.ms += t; s.worst = std::max(s.worst, t); s.met += met; if (own) { s.own++; s.ownMs += t; } else if (met) { s.waited++; s.waitedMs += t; } s.failed += r != len; if (counted) { Load& c = g_load; c.reads++; c.bytes += len; if (met) { c.met++; c.metMs += t; } g_slowest = std::max(g_slowest, t); } if (g_dir.empty()) { unsigned k = n - 8; while (k && path[k - 1] >= '0' && path[k - 1] <= '9') k--; g_dir = wide(path, k); } if (g_note && r == len) g_note(i, at, len, t); }
    SetLastError(e); InterlockedDecrement(&g_in); return r; // as after the client's own read
}
__attribute__((naked)) static void onDisk() { __asm__("movl 4(%ebp),%eax; pushl 12(%esp); pushl 12(%esp); pushl 12(%esp); pushl %edi; pushl %esi; pushl %eax; call _swlpad_diskRead; addl $24,%esp; ret $12"); } // the file in esi, the length in edi; the caller's frame is that of 0xF9A040
static bool find() { static bool looked; if (!looked) { looked = true; using namespace patch; U8* p = only(client(), "8B 4D 10 8B 55 0C 8B 43 08 51 52 50 E8 ?? ?? ?? ?? 33 C9 3B C7 75 1A 3B 4D 18 75 15 8B 45 0C"); U8* f = p ? target(p + 12) : 0;
        if (f && same(f, "55 8B EC 83 EC 14 53 8B 5D 08 C7 45 08 00 00 00 00 85 FF") && same(f + 0x32, "F6 46 04 01") && same(f + 0x51, "8B 46 24 83 F8 FF")) { swlpad_diskWas = f; g_call = {p + 12, (void*)onDisk, f}; } } return g_call.at != 0; }
static bool idle() { for (int i = 0; i < 200 && g_in; i++) Sleep(50); return patch::quiet(g_in); } // nobody new comes in when this is asked: only the longest read is waited for
static bool use(int who) { if (!find()) return false; if (!g_made) { InitializeCriticalSection(&g_lock); g_made = true; } if (who != COUNTS && !(g_users & ~COUNTS)) { Hold l; g_sum = {}; } if (!g_users) { if (!patch::lead(g_call)) { patch::undo(g_call); return false; } } InterlockedOr(&g_users, who); return true; }
static bool leave(int who) { // false: our code must stay
    if (!(g_users & who)) return true; InterlockedAnd(&g_users, ~who); bool ok = true; if (!g_users) { ok = patch::undo(g_call); ok = idle() && ok; }
    int i = 0; if (who == BESIDE) for (auto& f : g_file) for (auto& o : f.own) { if (!o.file && !o.taken) continue; bool mine; while (!(mine = !InterlockedExchange(&o.taken, 1)) && i++ < 2000) Sleep(5); if (!mine) { ok = false; continue; } close(o); InterlockedExchange(&o.taken, 0); } return ok; // whoever still reads with one is waited for, 10 s in all; after that it stays open, never closed under a read
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, "%s", ok ? "the place was found" : NOT_FOUND); return ok; }
}
namespace beside {
static bool set(bool on) { return on ? disk::use(disk::BESIDE) : disk::leave(disk::BESIDE); }
static int say(char* o, int size, const disk::Sum& s) { return snprintf(o, size, "%u reads of the large files, %.0f MB, %.2f ms each, the longest %.0f; %u wanted a file that somebody was reading: %u read it at the same time, %.2f ms each, %u the client's way, %.2f ms each; %u failed", s.n, s.bytes / 1048576, s.n ? s.ms / s.n : 0., s.worst, s.met, s.own, s.own ? s.ownMs / s.own : 0., s.waited, s.waited ? s.waitedMs / s.waited : 0., s.failed); }
static int tell(char* o, int size) { disk::Sum s; { disk::Hold l; s = disk::g_sum; disk::g_sum = {}; } return std::min(say(o, size, s), size - 1); } // since the last time
}
namespace foreseen {
using namespace foresee; using disk::Hold; enum { AGAIN = 20 * 60000, FRESH = 10000, AFTER = 5000, FIRST = 60000, EVERY = 300000, MOST_MB = 1024 };
static char g_folder[MAX_PATH]; static HANDLE g_thread, g_wake; static volatile LONG g_stop; static int g_known; // the folder: only for the test, otherwise the addon's
struct Now { int zone; DWORD labelled, calm; bool out; U serial; Visit all; List before; bool read; size_t saved; DWORD savedAt; }; static Now g_now; // before: what was known of the place, once `read`
struct Ended { int zone; Visit all; List before; bool read; U serial; }; static std::vector<Ended> g_ended; static int g_want; static Signs g_signs; static std::unordered_set<U64> g_there; static std::map<int, DWORD> g_did;
struct Sum { unsigned hits, misses, pieces, zones, bySigns; double hitMs, missMs, mb, ms; }; static Sum g_sum;
static std::string file(int zone) { char b[40]; snprintf(b, sizeof b, "files_%d.bin", zone); return std::string(*g_folder ? g_folder : forge::g_home) + b; }
static List load(int zone) { HANDLE h = CreateFileA(file(zone).c_str(), GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return List(); DWORD n = GetFileSize(h, 0), got = 0; std::vector<char> b; if (n <= sizeof(Piece) * (MOST + 1)) { b.resize(n); if (n && (!ReadFile(h, b.data(), n, &got, 0) || got != n)) b.clear(); } CloseHandle(h); return foresee::unpack(b.data(), b.size()); }
static void store(int zone, const List& l) { auto b = foresee::pack(l); std::string to = file(zone), part = to + ".new"; HANDLE h = CreateFileA(part.c_str(), GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0); if (h == INVALID_HANDLE_VALUE) return; DWORD w = 0; bool ok = WriteFile(h, b.data(), (DWORD)b.size(), &w, 0) && w == b.size(); CloseHandle(h); if (!ok || !MoveFileExA(part.c_str(), to.c_str(), MOVEFILE_REPLACE_EXISTING)) DeleteFileA(part.c_str()); }
// All below with the lock held
static void label(int zone) { g_now.zone = zone; g_now.labelled = GetTickCount(); if (zone) g_want = zone; }
static void begin(int zone) { if (g_now.zone && !g_now.all.empty()) g_ended.push_back({g_now.zone, std::move(g_now.all), std::move(g_now.before), g_now.read, g_now.serial}); g_now.all = Visit(); g_now.before = List(); g_now.read = false; g_now.saved = 0; g_now.savedAt = GetTickCount(); g_now.serial++; g_signs.still(); g_there.clear(); g_want = 0; label(zone); }
static void note(int f, U at, U len, double ms) {
    U64 k = key(f, at); bool there = g_there.count(k); (there ? g_sum.hits : g_sum.misses)++; (there ? g_sum.hitMs : g_sum.missMs) += ms; bool early = g_now.out || GetTickCount() - g_now.calm < AFTER;
    if (g_now.all.size() >= MOST || !g_now.all.emplace(k, Piece{(U)f, at, len, early ? (U)EARLY : 0u}).second || !g_now.out || g_now.zone || g_want) return; if (int z = g_signs.seen(k, GetTickCount())) { g_want = z; g_sum.bySigns++; SetEvent(g_wake); }
}
static void zone(int z) { g_known = z; if (!g_thread) return; { Hold l; if (!g_now.zone) label(z); else if (z != g_now.zone) begin(z); } SetEvent(g_wake); } // from where(), when the client says another zone
static void tick() { // a few times a second
    Hold l; bool out = gathering::g_out; DWORD t = GetTickCount(); if (out && !g_now.out && !(g_now.zone && t - g_now.labelled < FRESH)) begin(0); if (!out && g_now.out) g_now.calm = t; if (!out && !g_now.zone && g_known) label(g_known); g_now.out = out; // the same zone once more is not told by zone()
}
// Our thread. It has a low priority, but not while it holds the lock: the client's loaders and main thread come by here with every read, and would wait until a busy processor has time for us
struct Brief { Brief() { SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_NORMAL); EnterCriticalSection(&disk::g_lock); } ~Brief() { LeaveCriticalSection(&disk::g_lock); SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); } };
static void save(bool all) {
    std::vector<Ended> ended; { Brief l; ended.swap(g_ended); if (g_now.zone && g_now.all.size() > g_now.saved && !g_now.out && (all || GetTickCount() - g_now.savedAt > (g_now.saved ? EVERY : FIRST))) { ended.push_back({g_now.zone, g_now.all, g_now.before, g_now.read, g_now.serial}); g_now.saved = g_now.all.size(); g_now.savedAt = GetTickCount(); } }
    for (auto& e : ended) { if (!e.read) { e.before = load(e.zone); Brief l; if (e.serial == g_now.serial && !g_now.read) { g_now.before = e.before; g_now.read = true; } } store(e.zone, merge(e.before, e.all)); }
}
static bool over(int zone, U serial) { if (g_stop) return true; Brief l; return g_now.serial != serial || (g_want && g_want != zone); }
static bool fetch(int zone) { // false: nothing is known yet of where the files are, ask once more
    U serial; std::wstring dir; { Brief l; serial = g_now.serial; dir = disk::g_dir; } if (dir.empty()) return false; List all = load(zone); { Brief l; if (g_now.serial != serial) return true; if (g_now.zone == zone && !g_now.read) { g_now.before = all; g_now.read = true; } auto d = g_did.find(zone); if (d != g_did.end() && GetTickCount() - d->second < AGAIN) return true; for (auto& p : all) if (g_now.all.count(key(p))) p.len = 0; }
    all.erase(std::remove_if(all.begin(), all.end(), [](const Piece& p) { return !p.len; }), all.end()); if (all.empty()) return true; MEMORYSTATUSEX m; m.dwLength = sizeof m; if (!GlobalMemoryStatusEx(&m)) return true; auto way = plan(all, std::min<U64>((U64)MOST_MB << 20, m.ullAvailPhys / 2)); char* to = (char*)VirtualAlloc(0, RUN, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE); if (!to) return true;
    HANDLE h = INVALID_HANDLE_VALUE; U open = ~0u; { Brief l; g_sum.zones++; g_did[zone] = GetTickCount(); }
    for (auto& r : way) { if (over(zone, serial)) { Brief l; g_did.erase(zone); break; } { Brief l; bool need = false; for (U i = r.first; i < r.first + r.n; i++) need |= !g_now.all.count(key(all[i])); if (!need) continue; }
        if (r.file != open) { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); wchar_t name[24]; swprintf(name, 24, L"%02u.rdbdata", r.file); h = disk::open(dir + name, 0); open = r.file; } if (h == INVALID_HANDLE_VALUE) continue;
        disk::L from = disk::now(); bool ok = true; for (U got = 0; ok && got < r.len && !g_stop;) { OVERLAPPED v = {}; v.Offset = r.at + got; DWORD n = 0; ok = ReadFile(h, to, std::min<U>(RUN, r.len - got), &n, &v) && n; got += n; } double took = disk::ms(disk::now() - from); if (!ok) continue;
        { Brief l; if (g_now.serial == serial) for (U i = r.first; i < r.first + r.n; i++) if (!g_now.all.count(key(all[i]))) { g_there.insert(key(all[i])); g_sum.pieces++; } g_sum.mb += r.len / 1048576.; g_sum.ms += took; }
        if (!(all[r.first].note & EARLY) || !gathering::g_out) Sleep(std::min(200, (int)took)); } // what is not wanted at once, and everything as soon as somebody plays, leaves the disk half of the time to others
    if (h != INVALID_HANDLE_VALUE) CloseHandle(h); VirtualFree(to, 0, MEM_RELEASE); return true;
}
static void signs() { Signs s; s.begin(); WIN32_FIND_DATAA f; std::string any = std::string(*g_folder ? g_folder : forge::g_home) + "files_*.bin"; HANDLE h = FindFirstFileA(any.c_str(), &f); if (h != INVALID_HANDLE_VALUE) { do { int z = atoi(f.cFileName + 6); if (z > 0) s.add(z, load(z)); } while (!g_stop && FindNextFileA(h, &f)); FindClose(h); } s.ready(); Brief l; g_signs.all.swap(s.all); g_signs.still(); }
static DWORD WINAPI work(void*) { SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); signs(); while (!g_stop) { WaitForSingleObject(g_wake, 500); if (g_stop) break; int z; { Brief l; z = g_want; } if (z && fetch(z)) { Brief l; if (g_want == z) g_want = 0; } save(false); } save(true); return 0; }
static bool set(bool on) {
    if (on) { if (g_thread || !disk::use(disk::FORESEE)) return false; g_stop = 0; { Hold l; U serial = g_now.serial; g_now = Now(); g_now.serial = serial + 1; g_now.savedAt = GetTickCount(); g_now.out = gathering::g_out; g_sum = {}; g_did.clear(); g_there.clear(); g_ended.clear(); g_want = 0; if (!g_now.out && g_known) label(g_known); disk::g_note = note; }
        g_wake = CreateEventA(0, FALSE, FALSE, 0); g_thread = g_wake ? CreateThread(0, 0, work, 0, 0, 0) : 0; if (g_thread) return true; }
    if (!(disk::g_users & disk::FORESEE)) return !on; { Hold l; disk::g_note = 0; } bool ok = true; if (g_thread) { InterlockedExchange(&g_stop, 1); SetEvent(g_wake); ok = WaitForSingleObject(g_thread, 20000) == WAIT_OBJECT_0; if (ok) { CloseHandle(g_thread); g_thread = 0; } } if (ok && g_wake) { CloseHandle(g_wake); g_wake = 0; } return disk::leave(disk::FORESEE) && ok && !on;
}
static int tell(char* o, int size) { Sum s; int z; size_t n; { Hold l; s = g_sum; g_sum = {}; z = g_now.zone; n = g_now.all.size(); } // since the last time
    return std::min(snprintf(o, size, "%.0f MB for %u places read beforehand in %.1f s, %u pieces, %u of the places known by their first files; the game's own reads: %u of these, %.2f ms each, and %u others, %.2f ms each; this visit to %d wanted %u pieces", s.mb, s.zones, s.ms / 1e3, s.pieces, s.bySigns, s.hits, s.hits ? s.hitMs / s.hits : 0., s.misses, s.misses ? s.missMs / s.misses : 0., z, (unsigned)n), size - 1); }
} }
