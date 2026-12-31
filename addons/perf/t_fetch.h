// fetch: files the client does not have yet and takes from the publisher while you play. Two places in which everything stands still for longer than the file takes (docs/client/loading.md, "A file that is not there yet"):
//  - Before it connects, the client's library for downloads asks for the address of the publisher's computer by its name (gethostbyname), and waits for the answer while it holds the lock of all downloads. It forgets each answer after a minute, so after a while without downloads the next file asks again. Whoever orders a file waits for that lock, with the lock of all files in his hands, and then the drawing thread and the main thread wait for that one. Here the last answer is given at once, and a thread of ours asks anew every two minutes.
//  - Whoever wants such a file at once looks whether it has come, and if not sleeps for 100 ms. Here 1 ms. A look goes through two short lists; it orders nothing.
// What stays: who orders what, when, from whom, and what happens after an error. The very first question, one whose answer is older than five minutes (our own questions failed), and one that got no answer go the client's way.
// Only the library's own question leads to us (one operand in the code), not the three others the client has for its login and the like. Addresses are for IPv4, as that function knows no others.
#pragma once
extern "C" { __attribute__((used)) void* swlpad_fetchTo; }
namespace tweak { namespace fetching {
using patch::U8; enum { NAMES = 8, MOST = 8, ANSWERS = 16, SLEEP = 100 }; static DWORD FRESH = 120000, KEEP = 300000, AGAIN = 20000, TURN = 1000; // ms: when we ask anew, how old an answer may be, how soon after a failure, how often our thread looks. Not constants for the test
struct Host { char* name; char** aliases; short kind, length; char** list; }; typedef Host* (WINAPI* Ask)(const char*); // hostent of Winsock
struct Row { char name[128]; DWORD at[MOST]; int n; DWORD got, tried; }; static Row g_row[NAMES]; static SRWLOCK g_lock = SRWLOCK_INIT; // never held while somebody asks
struct Answer { Host h; char name[128]; char* none; DWORD at[MOST]; char* list[MOST + 1]; }; static Answer g_out[ANSWERS]; static volatile LONG g_next; // the library copies an answer before it goes on, so it only has to last that long
static void **g_at, **g_was; static U8* g_sleep; static volatile bool g_on; static volatile LONG g_work; static HANDLE g_end, g_thread; // the operand of the call, the client's import it named; the number of ms; in our code, which may take seconds, so not patch::g_in
struct Sum { unsigned n, failed; double ms, longest; void add(double t, bool ok) { n++; failed += !ok; ms += t; longest = std::max(longest, t); } }; static Sum g_waited, g_ours; static unsigned g_told; // under g_lock
struct Lock { Lock() { AcquireSRWLockExclusive(&g_lock); } ~Lock() { ReleaseSRWLockExclusive(&g_lock); } };
static double now() { LARGE_INTEGER t, f; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&f); return t.QuadPart * 1e3 / f.QuadPart; }
static bool keep(const char* name, const Host* h) { // with the lock
    if (!h || h->kind != 2 || h->length != 4 || !h->list || !h->list[0] || strlen(name) >= sizeof g_row[0].name) return false; DWORD t = GetTickCount(); Row* r = 0; for (auto& x : g_row) if (x.n && !_stricmp(x.name, name)) r = &x; if (!r) for (auto& x : g_row) if (!r || (r->n && (!x.n || t - x.got > t - r->got))) r = &x; // no room: the oldest makes way
    strcpy(r->name, name); r->n = 0; for (; r->n < MOST && h->list[r->n]; r->n++) memcpy(&r->at[r->n], h->list[r->n], 4); r->got = r->tried = t; return true;
}
static Host* known(const char* name) { // with the lock
    for (auto& r : g_row) if (r.n && GetTickCount() - r.got < KEEP && !_stricmp(r.name, name)) { Answer& a = g_out[(unsigned)InterlockedIncrement(&g_next) % ANSWERS]; strcpy(a.name, r.name); a.none = 0; int i = 0; for (; i < r.n; i++) { a.at[i] = r.at[i]; a.list[i] = (char*)&a.at[i]; } a.list[i] = 0; a.h = {a.name, &a.none, 2, 4, a.list}; g_told++; return &a.h; } return 0;
}
__attribute__((force_align_arg_pointer)) static Host* WINAPI onAsk(const char* name) { // on the client's thread for downloads, which holds their lock
    struct Work { Work() { InterlockedIncrement(&g_work); } ~Work() { InterlockedDecrement(&g_work); } } in; if (!g_on || !name) return ((Ask)*g_was)(name); { Lock l; if (Host* h = known(name)) return h; }
    double t = now(); Host* h = ((Ask)*g_was)(name); DWORD e = GetLastError(); t = now() - t; { Lock l; g_waited.add(t, h != 0); keep(name, h); } SetLastError(e); return h;
}
static DWORD WINAPI run(void* end) { // ours: asks anew before an answer gets old. The client waits for none of it
    while (WaitForSingleObject((HANDLE)end, TURN) == WAIT_TIMEOUT) for (auto& r : g_row) { char name[128]; { Lock l; DWORD t = GetTickCount(); if (!r.n || t - r.got < FRESH || t - r.tried < AGAIN) continue; r.tried = t; strcpy(name, r.name); } double t = now(); Host* h = ((Ask)*g_was)(name); t = now() - t; { Lock l; g_ours.add(t, h != 0); keep(name, h); } if (WaitForSingleObject((HANDLE)end, 0) != WAIT_TIMEOUT) return 0; } return 0;
}
static bool find() {
    using namespace patch; HMODULE m = client(); U8* a = only(m, "56 FF 15 ?? ?? ?? ?? 85 C0 75 1A 8B 4D 08 8B 11 56 68 ?? ?? ?? ?? 52 E8 ?? ?? ?? ?? 83 C4 0C 8B C7 5F 5E 5D C3 8B 4D 10 51 50 E8"); // asks; no answer: writes so; else copies it
    U8* b = only(m, "68 ?? ?? ?? ?? FF D3 6A 00 6A 64 FF 15 ?? ?? ?? ?? EB AE 68 ?? ?? ?? ?? FF D3 B0 01 5B C3"); if (!a || !b || (DWORD)(a + 3) & 3) return false; // not come yet: lets go of the lock, sleeps, looks again
    const char* text = *(const char**)(a + 18); if (!inside(text, 16) || strncmp(text, "gethostbyname(2)", 16) || !inside(*(void**)(a + 3)) || *(void**)(b + 1) != *(void**)(b + 20)) return false; g_at = (void**)(a + 3); g_was = *(void***)(a + 3); g_sleep = b + 10; swlpad_fetchTo = (void*)onAsk; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "both places were found" : NOT_FOUND); return ok; }
static bool put(void* v) { DWORD o; if (!VirtualProtect(g_at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)g_at, (LONG)v); VirtualProtect(g_at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), g_at, 4); return true; }
static bool over() { // our thread: it may stand in a question that nobody answers
    if (g_end) SetEvent(g_end); if (g_thread && WaitForSingleObject(g_thread, 3000) != WAIT_OBJECT_0) { patch::g_stayed = true; return false; } if (g_thread) CloseHandle(g_thread); if (g_end) CloseHandle(g_end); g_thread = g_end = 0; return true;
}
static bool set(bool on) {
    if (on) { if (!over()) return false; { Lock l; memset(g_row, 0, sizeof g_row); g_waited = g_ours = {}; g_told = 0; } g_end = CreateEventA(0, TRUE, FALSE, 0); g_thread = g_end ? CreateThread(0, 256 << 10, run, g_end, STACK_SIZE_PARAM_IS_A_RESERVATION, 0) : 0; g_on = true; if (g_thread && put(&swlpad_fetchTo) && byte(g_sleep, 1)) return true; }
    g_on = false; bool ok = byte(g_sleep, SLEEP); if (!put(g_was)) { patch::g_led = true; ok = false; } ok = over() && ok; for (int i = 0; i < 60 && g_work; i++) Sleep(50); return patch::quiet(g_work) && ok && !on; // false: somebody still waits for an answer in here, and the addon stays in memory
}
static int tell(char* o, int size) {
    Lock l; auto &w = g_waited, &u = g_ours; if (!w.n && !g_told) return snprintf(o, size, "the client has not asked for an address yet"); int names = 0; for (auto& r : g_row) names += r.n > 0; // the names themselves are nobody's business
    return snprintf(o, size, "%u questions for the address of a file server: %u answered at once, %u waited for, %.0f ms in all, the longest %.0f. We asked %u times beside it for %d names, %.0f ms each, the longest %.0f, %u without an answer", g_told + w.n, g_told, w.n, w.ms, w.longest, u.n, names, u.n ? u.ms / u.n : 0., u.longest, u.failed);
}
} }
