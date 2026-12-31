// logwait: the client writes each line of its log (ClientLog.txt) into the file at once, with one WriteFile a line, on the thread that has something to say, and under the one lock of its log (0x3582634): while the disk is busy that thread stands, and so does everybody else who has a line. Read in docs/client/mainthread.md, "The log". Here the thread only copies its line into a store, and a thread of ours writes what is there, several lines at once.
//  - Which lines, their text and their order stay the client's: it still makes each line itself, under its own lock, so only one thread at a time comes here. The bytes go through its own function for writing, to its own open file.
//  - No line is dropped. If the store is full (256 KB, some thousand lines), whoever comes writes what is in it and then his own line, and waits as without us.
//  - Whoever reads the file finds what was said before: the store is emptied before the client puts the end of its log into a report, before its one place that writes past its log, before it closes the file. Our own interface tells our DLL things through this log: our thread is woken by the first line that comes into an empty store.
//  - At the end of the game and at the beginning of its report of a crash the store is emptied and stays out of use from then on. What ends the game before that point (killed from outside) can take the lines of the last moment, those the disk has not taken yet.
// It counts without the switch too, while Record is on or a recording runs: then our code only stands around the client's own writing.
#pragma once
extern "C" { __attribute__((used)) void* swlpad_lgTo[9]; __attribute__((used)) volatile LONG swlpad_lgIn; __attribute__((used)) struct { void** table; } swlpad_lgFile; } // lgTo: the client's functions at our places. lgIn: threads in our code, also while they write
namespace tweak { namespace logwait {
using patch::U8; enum { ROOM = 1 << 18, COUNTS = 1, QUEUE = 2, PUT = 0x50 / 4, WRITE = 0x10 / 4, PATIENCE = 10000 }; typedef U8* (__cdecl *File)(); typedef bool (__fastcall *Put)(void*, void*, const char*, int); typedef unsigned (__fastcall *Write)(void*, void*, const void*, unsigned);
static patch::Call g_call[9]; static const volatile U8* g_open; static U8* const volatile* g_real; static void* g_table[PUT + 1]; static volatile LONG g_users, g_on, g_ended; // open: does the client have its file open? real: where it keeps it
// ---------- the store: one who puts in (whoever holds the lock of the client's log), one who takes out (whoever holds g_out) ----------
static char g_room[ROOM]; static volatile LONG g_head, g_tail; static unsigned g_skip = ROOM; static SRWLOCK g_out = SRWLOCK_INIT; static volatile DWORD g_owner; static HANDLE g_thread, g_wake; static volatile LONG g_asleep, g_stop; // head, tail: bytes so far, they only grow. skip: where the last round ended, as no line is cut in two
struct Sum { unsigned lines, bytes, slow, full, fill, writes, failed; double ms, most, main, writeMost; }; static Sum g_sum, g_second; // since the last /perf, and since the last second of a recording. main: the longest on the main thread
static double ms(LONGLONG t) { static double f; if (!f) { LARGE_INTEGER q; QueryPerformanceFrequency(&q); f = 1e3 / q.QuadPart; } return t * f; } static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static bool keep(const char* s, unsigned n) { // false: no room
    unsigned h = g_head, at = h % ROOM, pass = at + n > ROOM ? ROOM - at : 0; if (h - (unsigned)g_tail + pass + n > ROOM) return false;
    if (pass) { g_skip = at; at = 0; } else if (at + n == ROOM) g_skip = ROOM; memcpy(g_room + at, s, n); InterlockedExchange(&g_head, h + pass + n); unsigned fill = h + pass + n - g_tail; if (fill > g_sum.fill) g_sum.fill = fill; if (fill > g_second.fill) g_second.fill = fill;
    if (g_asleep && InterlockedExchange(&g_asleep, 0)) SetEvent(g_wake); return true;
}
static void some() { // writes what lies there in one piece. g_tail goes on only when it is in the file
    unsigned t = g_tail, h = InterlockedCompareExchange(&g_head, 0, 0); if (t == h) return; unsigned at = t % ROOM, n = h - t; if (t / ROOM != h / ROOM) { if (at >= g_skip) { InterlockedExchange(&g_tail, t - at + ROOM); return; } n = g_skip - at; }
    U8* f = *g_real; LONGLONG a = now(); bool ok = f && (*(Write**)f)[WRITE](f, 0, g_room + at, n) == n; double m = ms(now() - a); for (Sum* s : {&g_sum, &g_second}) { s->writes++; s->failed += !ok; if (m > s->writeMost) s->writeMost = m; }
    InterlockedExchange(&g_tail, at + n == ROOM || (t / ROOM != h / ROOM && at + n == g_skip) ? t - at + ROOM : t + n); // a line that cannot be written is gone, as without us
}
static bool empty(DWORD patience) { // everything that was said before is in the file afterwards. false: not in this time, or it is the writer itself that crashed
    if (g_head == g_tail) return true; DWORD me = GetCurrentThreadId(), from = GetTickCount(); if (g_owner == me) return false;
    if (patience == INFINITE) AcquireSRWLockExclusive(&g_out); else while (!TryAcquireSRWLockExclusive(&g_out)) { if (GetTickCount() - from >= patience) return false; Sleep(1); }
    g_owner = me; while (g_head != g_tail && (patience == INFINITE || GetTickCount() - from < patience)) some(); g_owner = 0; ReleaseSRWLockExclusive(&g_out); return g_head == g_tail;
}
static DWORD WINAPI work(void*) {
    for (;;) { while (g_head != g_tail) { AcquireSRWLockExclusive(&g_out); g_owner = GetCurrentThreadId(); some(); g_owner = 0; ReleaseSRWLockExclusive(&g_out); } if (g_stop) return 0; InterlockedExchange(&g_asleep, 1); if (g_head == g_tail && !g_stop) WaitForSingleObject(g_wake, 1000); InterlockedExchange(&g_asleep, 0); }
}
// ---------- where we stand ----------
__attribute__((force_align_arg_pointer)) static bool __fastcall onPut(void*, void*, const char* s, int zero) { // in the place of the client's "write this text", for its log alone
    DWORD e = GetLastError(); LONGLONG a = now(); U8* f = ((File)swlpad_lgTo[0])(); unsigned n = s ? strlen(s) : 0; bool can = g_on && !g_ended && *g_open && f && n && !(U8)zero, ok = true, full = can && !keep(s, n);
    if (!can || full) { if (g_head != g_tail) empty(g_ended ? PATIENCE : INFINITE); ok = (*(Put**)f)[PUT](f, 0, s, zero); } double m = ms(now() - a); bool main = g_main && GetCurrentThreadId() == g_main; for (Sum* t : {&g_sum, &g_second}) { t->lines++; t->bytes += n; t->ms += m; t->slow += m >= 1; t->full += full; if (m > t->most) t->most = m; if (main && m > t->main) t->main = m; }
    if (!can || full) return InterlockedDecrement(&swlpad_lgIn), ok; SetLastError(e); InterlockedDecrement(&swlpad_lgIn); return ok;
}
__attribute__((naked)) static void onFile() { __asm__("lock; incl _swlpad_lgIn; movl $_swlpad_lgFile,%eax; ret"); } // the client asks where its file is and calls "write this text" of it right after: it gets one of ours, whose only function counts the thread out again
extern "C" { __attribute__((used, force_align_arg_pointer)) void swlpad_lgEmpty() { DWORD e = GetLastError(); empty(PATIENCE); SetLastError(e); } __attribute__((used, force_align_arg_pointer)) void swlpad_lgEnd() { DWORD e = GetLastError(); InterlockedExchange(&g_ended, 1); empty(PATIENCE); SetLastError(e); } }
#define LG_BEFORE(name, what, to) __attribute__((naked)) static void name() { __asm__("lock; incl _swlpad_lgIn; " PATCH_SAVE "call _swlpad_" what "; " PATCH_LOAD "lock; decl _swlpad_lgIn; jmp *_swlpad_lgTo+" to); }
LG_BEFORE(onReport, "lgEmpty", "8") LG_BEFORE(onReport2, "lgEmpty", "12") LG_BEFORE(onPast, "lgEmpty", "16") LG_BEFORE(onClose, "lgEnd", "20") LG_BEFORE(onExit, "lgEnd", "24") LG_BEFORE(onCrash, "lgEnd", "28")
#undef LG_BEFORE
__attribute__((naked)) static void onAbort() { __asm__("call *_swlpad_lgTo+32; lock; incl _swlpad_lgIn; " PATCH_SAVE "call _swlpad_lgEnd; " PATCH_LOAD "lock; decl _swlpad_lgIn; ret"); } // after the report of a failed check that ends the game
static void gone() { if (g_head == g_tail || !g_real || !*g_real) return; for (int i = 0; i < 8 && g_head != g_tail; i++) some(); } // the process ends, all other threads are no more, perhaps in the middle of a write: so no lock. A piece that was being written then may stand there twice, rather than not at all
// ---------- on and off ----------
static bool find() {
    using namespace patch; static bool looked, found; if (looked) return found; looked = true; HMODULE m = client(); if (!m) return false;
    U8 *twice = only(m, "80 3D ?? ?? ?? ?? 00 74 17 E8 ?? ?? ?? ?? 8B 10 6A 00 8B C8 8B 42 50 68 ?? ?? ?? ?? FF D0 EB 12"), *line = only(m, "80 3D ?? ?? ?? ?? 00 74 17 E8 ?? ?? ?? ?? 8B 4C 24 0C 8B 10 8B 52 50 6A 00 51 8B C8 FF D2 EB 12"), *file = line ? target(line + 9) : 0; // "the line before came so many times", and the line. Both in one function, under the lock
    if (!twice || !file || twice > line || line - twice > 0x80 || target(twice + 9) != file || !same(file, "80 3D ?? ?? ?? ?? 00 74 06 A1 ?? ?? ?? ?? C3") || *(U8**)(file + 2) != *(U8**)(line + 2)) return false;
    U8 *in = line - 0x1B3, *out = line + 0x9C; if (!same(in, "68 ?? ?? ?? ?? FF 15 ?? ?? ?? ?? 8B 75 10 8B 45 0C 8B 7D 08 56 50 57 E8") || !same(out, "68 ?? ?? ?? ?? FF 15") || *(DWORD*)(in + 1) != *(DWORD*)(out + 1)) return false; // the lock: taken before, let go after
    U8* open = *(U8**)(file + 2); U8** real = *(U8***)(file + 10); if (!inside(open) || !inside(real)) return false;
    U8 *close = only(m, "55 8B EC 83 E4 F8 51 A1 ?? ?? ?? ?? 56 50 E8 ?? ?? ?? ?? 83 C4 04 C7 05 ?? ?? ?? ?? 00 00 00 00 33 F6 8B 86"), *past = only(m, "8D 74 24 64 E8 ?? ?? ?? ?? 8B 44 24 64 83 C4 08 80 3D ?? ?? ?? ?? 00 74 1A 39 7C 24 70 73 02 8B C6 8B 0D"), *exit = only(m, "E8 ?? ?? ?? ?? 53 FF 15 ?? ?? ?? ?? CC"), *crash = only(m, "89 65 E8 8B F9 E8 ?? ?? ?? ?? 57 E8 ?? ?? ?? ?? 83 C4 04 E8 ?? ?? ?? ?? E8"), *abort = only(m, "8D 4C 24 1C E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? 6A 00 FF 15 ?? ?? ?? ?? 50 FF 15 ?? ?? ?? ?? EB");
    if (!close || !past || !exit || !crash || !abort || *(U8***)(close + 0x24) != real || *(U8**)(past + 18) != open || *(U8***)(past + 35) != real) return false;
    U8* quits = target(exit); if (!quits || quits != target(crash + 5) || !same(quits, "A1 ?? ?? ?? ?? 56 50 FF 15")) return false; // the client takes back what it told Windows about crashes: at its end, and first thing in one
    U8* at[2]; int n = 0; Text t[8]; for (int i = 0, k = patch::texts(m, t, 8); i < k; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 24; p < e && (p = (U8*)memchr(p, 0x68, e - p)); p++) if (same(p, "68 10 27 00 00 BE ?? ?? ?? ?? 8B CB E8") && inside(*(U8**)(p + 6), 14) && !memcmp(*(U8**)(p + 6), "ClientLog.txt", 14)) { if (n == 2) return false; at[n++] = p + 12; } // the last 10,000 letters of the log go into a report: of a crash or a failed check, and of a player
    if (n != 2 || target(at[0]) != target(at[1])) return false; void* const to[] = {(void*)onFile, (void*)onFile, (void*)onReport, (void*)onReport2, (void*)onPast, (void*)onClose, (void*)onExit, (void*)onCrash, (void*)onAbort}; U8* const site[] = {twice + 9, line + 9, at[0], at[1], past + 4, close + 14, exit, crash + 5, abort + 9};
    for (int i = 0; i < 9; i++) { U8* was = target(site[i]); if (!was) return false; g_call[i] = {site[i], to[i], was}; } for (int i = 0; i < 9; i++) swlpad_lgTo[i] = g_call[i].was; g_table[PUT] = (void*)onPut; swlpad_lgFile.table = g_table; g_open = open; g_real = real; return found = true;
}
static bool outside(int ms) { for (int i = 0; swlpad_lgIn; i++) { if (i >= ms) return false; Sleep(1); } return true; }
static bool use(LONG who, bool on) { // on the addon's own thread. The first two places are led through us as long as one of the two wants it, the others only with the store
    using namespace patch; bool ok = true; if (on) { if (!find()) return false; if (g_users & who) return true;
        if (who == QUEUE) { if (g_ended || g_thread) return false; g_stop = 0; g_asleep = 0; if (!g_wake) g_wake = CreateEventA(0, FALSE, FALSE, 0); g_thread = g_wake ? CreateThread(0, 64 << 10, work, 0, STACK_SIZE_PARAM_IS_A_RESERVATION, 0) : 0; ok = g_thread != 0; for (int i = 2; ok && i < 9; i++) ok = lead(g_call[i]); }
        if (ok && !g_users) ok = lead(g_call[0]) && lead(g_call[1]); InterlockedOr(&g_users, who); if (ok) { if (who == QUEUE) InterlockedExchange(&g_on, 1); return true; } }
    if (!(g_users & who)) return !on;
    if (who == QUEUE) { InterlockedExchange(&g_on, 0); ok = outside(PATIENCE) && empty(PATIENCE); // from here on nobody puts anything in, so the client's own way cannot overtake a line
        if (ok && g_thread) { InterlockedExchange(&g_stop, 1); SetEvent(g_wake); ok = WaitForSingleObject(g_thread, PATIENCE) == WAIT_OBJECT_0; if (ok) { CloseHandle(g_thread); g_thread = 0; } } for (int i = 2; i < 9; i++) ok = undo(g_call[i]) && ok; } // if the disk does not answer for so long, our thread goes on until it does, and this DLL stays
    InterlockedAnd(&g_users, ~who); if (!g_users) for (int i = 0; i < 2; i++) ok = undo(g_call[i]) && ok; ok = outside(PATIENCE) && ok; return quiet(swlpad_lgIn) && ok && !on;
}
static bool can(char* why, int size) { bool ok = find(); snprintf(why, size, "%s", ok ? "the places were found" : NOT_FOUND); return ok; }
static bool set(bool on) { if (on) g_sum = {}; return use(QUEUE, on); }
static Sum second() { Sum s = g_second; g_second = {}; return s; } // for a recording
static int tell(char* o, int size) { // since the last time
    Sum s = g_sum; g_sum = {}; int n = snprintf(o, size, "%u lines of the game's log, %.0f KB; ", s.lines, s.bytes / 1024.); if (n >= size) return size - 1;
    if (!(g_users & QUEUE)) return std::min(n + snprintf(o + n, size - n, "the game wrote them itself and waited %.1f ms, the longest %.2f ms (main thread %.2f), %u took 1 ms or more", s.ms, s.most, s.main, s.slow), size - 1);
    return std::min(n + snprintf(o + n, size - n, "the game waited %.2f ms for them, the longest %.2f ms (main thread %.2f), %u took 1 ms or more; our thread wrote them in %u pieces, the longest took %.2f ms; at most %.1f of 256 KB were waiting, %u times it was full; %u could not be written", s.ms, s.most, s.main, s.slow, s.writes, s.writeMost, s.fill / 1024., s.full, s.failed), size - 1);
}
} }
