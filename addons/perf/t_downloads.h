// downloads: while a file is still on its way from the publisher, the client asks for it again and again without a pause: every answer "later" puts the request back at once, and up to half of the processors do nothing else. See docs/client/allocations.md, section 1, and second-reading.md, section C.
//  - The client takes all requests that wait, gives them to its helpers, and begins the next round only when all of them are done (0x466001). So it is enough that one of them waits: with the switch the first that hears "later" sleeps 1 ms. Whoever comes meanwhile goes straight on.
//  - No request is ever kept by us. The thread that has it passes it on, exactly once, to the client's own function. Who orders from the publisher, how often, and what happens after an error stays the client's: only the answer "later" comes here, not "once more" after an error, and never the main thread.
//  - What waits with it: one helper, and the next round of files that are there already, by about 1 ms, and only while something is being downloaded.
//  - At the end of the game the same place serves `givenup` (see t_givenup.h): a request it says will never be answered is not put back. We let go of it with the client's own function, as 0x96BDC0 itself does with one it does not take.
// The count is there without the switch too, as soon as Record is on: how often requests were put back, for how many files, by how many threads, and the processor time of the helpers.
// All of it hangs on one entry in the table of functions of the client's source of files (LocalRDBSource_c), which changes in one go. The two calls themselves are seven bytes across a border of eight, and a dozen threads run through them at that very moment. We know both by where they come back to.
#pragma once
extern "C" { void *swlpad_dlWas, *swlpad_dlFree; volatile unsigned swlpad_dlBack[2]; volatile LONG swlpad_dlIn; }
namespace tweak { namespace downloads {
using patch::U8; enum { SEATS = 128, FILES = 4096, RECENT = 300 }; static void** g_slot; static volatile LONG g_on, g_sleeper, g_slept; static volatile LONG g_users; static SRWLOCK g_change = SRWLOCK_INIT; static bool (*volatile g_drop)(void*); enum { COUNTS = 1, SLEEPS = 2, DROPS = 4 }; // g_sleeper: somebody sleeps. g_change: who changes the entry; DROPS comes from the main thread, at the end of the game
// ---------- counting, on the client's threads ----------
struct alignas(64) Seat { volatile LONG thread; volatile LONG turns; volatile DWORD last; }; static Seat g_seat[SEATS]; // a line of the cache for each thread, so that they do not hold each other up
struct File { volatile LONG key; volatile DWORD last; }; static File g_file[FILES]; static volatile LONG g_files;
static void count(void* request) {
    DWORD now = GetTickCount(), me = GetCurrentThreadId(); unsigned s = me / 4 * 0x9E3779B1u >> 25; for (int i = 0; i < SEATS; i++, s = (s + 1) % SEATS) { LONG who = g_seat[s].thread; if (!who) who = InterlockedCompareExchange(&g_seat[s].thread, (LONG)me, 0); if (!who || who == (LONG)me) { g_seat[s].turns++; g_seat[s].last = now; break; } }
    auto id = (DWORD*)((U8*)request + 0x28); DWORD key = (id[0] * 0x9E3779B1u ^ id[1]) * 0x85EBCA6Bu; key ^= key >> 15; if (!key) key = 1; // a file, by its kind and number
    File* row = g_file + key % (FILES / 8) * 8; for (int again = 0; again < 3; again++) { File* old = 0; for (int i = 0; i < 8; i++) { File& f = row[i]; if ((DWORD)f.key == key) { if (f.last != now) f.last = now; return; } if (!old && (!f.key || now - f.last > 2000)) old = &f; } if (!old) return; LONG was = old->key; if (InterlockedCompareExchange(&old->key, (LONG)key, was) == was) { old->last = now; InterlockedIncrement(&g_files); return; } } // eight places for each; a file nobody asked for in 2 s makes room
}
// ---------- the breath ----------
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_dlTurn(void* request) { // 1: it is not put back
    if (request && g_users & DROPS && swlpad_dlFree && g_drop(request)) return 1; if (request && g_users & (COUNTS | SLEEPS)) count(request); if (!g_on || InterlockedCompareExchange(&g_sleeper, 1, 0)) return 0; InterlockedIncrement(&g_slept); Sleep(1); InterlockedExchange(&g_sleeper, 0); return 0;
}
// Stands in the table for "take this request" (source in ecx, request on the stack). New requests go straight on. Those that were answered "later" are known by where the call comes from
__attribute__((naked)) static void onAdd() { __asm__("movl (%esp),%eax; cmpl _swlpad_dlBack,%eax; je 1f; cmpl _swlpad_dlBack+4,%eax; je 1f; jmp *_swlpad_dlWas; "
    "1: lock; incl _swlpad_dlIn; pushl %ecx; pushl 8(%esp); call _swlpad_dlTurn; addl $4,%esp; popl %ecx; testl %eax,%eax; jne 2f; lock; decl _swlpad_dlIn; jmp *_swlpad_dlWas; "
    "2: pushl %edi; movl 8(%esp),%edi; call *_swlpad_dlFree; popl %edi; xorl %eax,%eax; lock; decl _swlpad_dlIn; ret $4"); } // the client's function wants the request in edi
// ---------- on and off ----------
static bool find() {
    using namespace patch; HMODULE m = client(); U8* p = only(m, "C7 47 68 00 00 00 00 51 8B 4D 0C 8B C4 C7 00 00 00 00 00 85 C9 74 2B 89 08 8B 51 08 8D 41 08 81 FA 40 0C AA 3B 74 14 B9 01 00 00 00 F0 0F C1 08 8B 13 8B 42 2C 8B CB FF D0 EB A8 8B 11 8B 42 0C FF D0 8B 13 8B 42 2C 8B CB FF D0 EB 96"); // "later": waiting again, and back into the queue
    void** t = vtable(m, ".?AVLocalRDBSource_c@@"); if (!p || !t) return false; U8* add = (U8*)t[11];
    if (!code(add, 0x60) || !same(add, "55 8B EC 83 E4 F8 83 EC 0C 53 56 8B F1 33 DB 57 39 9E D0 00 00 00 75 1A 8B 7D 08 3B FB 74 08 89 5D 08 E8 ?? ?? ?? ?? 32 C0 5F 5E 5B 8B E5 5D C2 04 00")) return false;
    g_slot = t + 11; swlpad_dlWas = add; swlpad_dlBack[0] = (DWORD)p + 0x39; swlpad_dlBack[1] = (DWORD)p + 0x4B;
    U8* let = target(add + 0x22); swlpad_dlFree = same(let, "55 8B EC 83 E4 F8 51 8B 47 08 56 3D 40 0C AA 3B 74 2D 8D 4F 08 83 CA FF F0 0F C1 11 4A 85 D2 7F 27 57 E8") ? let : 0; return true; // 0x402C60: one holder less
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static bool slot(void* v) { DWORD o; if (!VirtualProtect(g_slot, 4, PAGE_READWRITE, &o)) return false; InterlockedExchangePointer(g_slot, v); VirtualProtect(g_slot, 4, o, &o); return true; }
struct Change { Change() { AcquireSRWLockExclusive(&g_change); } ~Change() { ReleaseSRWLockExclusive(&g_change); } };
static bool hook(int who) { Change c; if (!found()) return false; if (!g_users && !slot((void*)onAdd)) return false; g_users |= who; return true; }
static bool unhook(int who) { Change c; if (!(g_users & who)) return true; g_users &= ~who; if (g_users) return !(who & DROPS) || settled([] { return swlpad_dlIn; }, [](int ms) { Sleep(ms); }); return *g_slot == (void*)onAdd && slot(swlpad_dlWas) && settled([] { return swlpad_dlIn; }, [](int ms) { Sleep(ms); }); }
static bool can(char* why, int size) { bool ok = found(); snprintf(why, size, ok ? "the place was found" : "this client is not as expected"); return ok; }
static bool set(bool on) { if (on) { if (!hook(SLEEPS)) return false; InterlockedExchange(&g_slept, 0); InterlockedExchange(&g_on, 1); return true; } InterlockedExchange(&g_on, 0); return unhook(SLEEPS); } // off while the count stays: at most one thread sleeps to the end of its millisecond, in code that stays too
// ---------- what it says, on our own thread ----------
struct Now { int files, threads; unsigned long long turns; }; static struct { unsigned long long turns, before; int files, threads; double waited, busy, rate; DWORD at; LONG filesAt, sleptAt; } g_seen; // since the last line. waited: seconds, of all files together. busy: seconds in which one waited
static LONG g_turnsAt[SEATS];
static Now now() { Now n = {}; DWORD t = GetTickCount(); for (int i = 0; i < SEATS; i++) { LONG v = g_seat[i].turns; n.turns += (DWORD)(v - g_turnsAt[i]); g_turnsAt[i] = v; n.threads += g_seat[i].thread && t - g_seat[i].last < RECENT; } for (auto& f : g_file) n.files += f.key && t - f.last < RECENT; return n; }
static void look() { // four times a second
    if (!g_users) return; DWORD t = GetTickCount(); double s = g_seen.at ? (t - g_seen.at) / 1e3 : 0; if (g_seen.at && s < .1) return; Now n = now(); g_seen.at = t; g_seen.turns += n.turns; g_seen.files = std::max(g_seen.files, n.files); g_seen.threads = std::max(g_seen.threads, n.threads); g_seen.waited += n.files * s; if (n.files) g_seen.busy += s; if (s > 0) g_seen.rate = std::max(g_seen.rate, n.turns / s);
}
struct Helper { DWORD id; HANDLE h; ULONGLONG used; }; static std::vector<Helper> g_helper;
static ULONGLONG spent(HANDLE h) { FILETIME a, b, k, u; return GetThreadTimes(h, &a, &b, &k, &u) ? (((ULONGLONG)k.dwHighDateTime << 32) | k.dwLowDateTime) + (((ULONGLONG)u.dwHighDateTime << 32) | u.dwLowDateTime) : 0; }
static double helpers(int* many) { // processor seconds of the client's helpers since the last time, and how many there are. A helper is known by what lies on its stack (see jobstacks) or because it has put back a request
    double sum = 0; *many = 0; if (!jobstacks::found()) return -1; std::vector<DWORD> is = jobstacks::workers(); for (auto& s : g_seat) if (s.thread) is.push_back(s.thread);
    for (DWORD id : is) { bool known = false; for (auto& h : g_helper) known |= h.id == id; if (!known) if (HANDLE h = OpenThread(THREAD_QUERY_INFORMATION, FALSE, id)) g_helper.push_back({id, h, g_seen.before ? 0 : spent(h)}); }
    for (size_t i = 0; i < g_helper.size();) { auto& h = g_helper[i]; ULONGLONG u = spent(h.h); if (u > h.used) { sum += (u - h.used) / 1e7; h.used = u; } DWORD code; if (GetExitCodeThread(h.h, &code) && code != STILL_ACTIVE) { CloseHandle(h.h); g_helper.erase(g_helper.begin() + i); continue; } ++*many; i++; } g_seen.before = 1; return sum;
}
static const char HEAD[] = ",dl_files,dl_most,dl_threads,dl_turns,dl_breaths,dl_rate,dl_busy_s,dl_wait_ms,helpers,helpers_s";
static struct { LONG files; int most, threads; unsigned long long turns; double cpu; } g_told; // the last line
static void line(char* o, int size) { // for perf.csv: since the last line
    if (!(g_users & COUNTS)) { snprintf(o, size, ",,,,,,,,,,"); return; } look(); LONG slept = g_slept; if (slept < g_seen.sleptAt) g_seen.sleptAt = 0; LONG all = g_files, files = all - g_seen.filesAt; int many; double cpu = helpers(&many); snprintf(o, size, ",%ld,%d,%d,%llu,%ld,%.0f,%.1f,%.0f,%d,%.2f", files, g_seen.files, g_seen.threads, g_seen.turns, slept - g_seen.sleptAt, g_seen.rate, g_seen.busy, files > 0 ? g_seen.waited * 1e3 / files : 0., many, cpu); g_told = {files, g_seen.files, g_seen.threads, g_seen.turns, cpu}; auto before = g_seen.before; auto at = g_seen.at; g_seen = {}; g_seen.before = before; g_seen.at = at; g_seen.filesAt = all; g_seen.sleptAt = slept;
}
static void say(void (*tell)(const char*, ...)) { auto& t = g_told; if (g_users & COUNTS && t.files > 0) tell("  Downloads since the last line: %ld files, at most %d at once. They were asked for %llu times by %d threads; the game's helpers worked %.1f s.", t.files, t.most, t.turns, t.threads, t.cpu); } // for /perf
static void forget() { for (auto& h : g_helper) CloseHandle(h.h); g_helper.clear(); }
static int tell(char* o, int size) { look(); LONG n = g_slept; return snprintf(o, size, "%ld breaths of 1 ms; since the last line of the table %.1f s with files on their way, at most %d at once, asked for up to %.0f times a second by %d threads", n, g_seen.busy, g_seen.files, g_seen.rate, g_seen.threads); }
} }
