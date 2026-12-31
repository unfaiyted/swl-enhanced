// watch: what the client's threads DO in a long frame. The tables say how long a frame took and which thread was busy; this says with what.
// Once a frame has lasted 25 ms, a thread of ours looks every 1.5 ms where the main thread and the drawing thread stand, and which calls led there. Also at whoever else holds the lock of the drawing just then, and in turn at one of the client's other threads, among them those that load files. When the frame is over it is written into frames.csv: one line for each way that was seen, with how often. tools/frames adds them up.
// To look, a thread has to be stopped for a moment, never two at once. In between we ask for its registers and copy a piece of its stack, and do nothing else: no memory taken, no lock, no file, no line in the log. The stopped one may hold any lock, and whoever then wanted it would wait for ever. Everything that needs one comes after it runs again.
// The one thing left that can hold somebody up is our own thread losing its processor just then, on a computer that is full. So if a thread stood for over 10 ms the looking ends for that frame, and the fifth time it ends until the addon starts again. How long it took until it stood does not count for that: it was at its own work inside Windows, and that is written down too.
// What it cannot see: the first 25 ms of a frame, and what the client's threads do inside Windows or the driver (only which part of it they are in).
// Under Wine it also asks Linux about the two threads, without stopping them: how long each ran, how long it was ready but got no processor, how many pages of memory it had to be given, and from 60 ms on whether it sleeps or is held up inside Linux. That tells apart why nobody ran in a frame.
// Outside the game: test/findwatch.sh
#pragma once
#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <string.h>
#include <algorithm>
#include <string>
#include "stand.h"
namespace watch {
enum { WAYS = 32, COPY = 24 << 10, ROWS = 250, OTHERS = 48, FROM = 25, LEAST = 33, LONGEST = 3000, MINUTE = 60 }; static int g_from = FROM, g_least = LEAST, g_minute = MINUTE; static volatile LONG g_of; // the last three as they are now: /perf record looks closer. g_of: which frame of the ring is being written
// calls of a way, bytes of stack, different ways of a thread in one frame; ms: from when we look, from when a frame is written, when we give up (no picture at all: minimised); frames a minute
struct Code { DWORD base = 0, from = 0, to = 0; char name[16] = ""; HMODULE kept = 0; }; static Code g_code[5]; static int g_codes; static Code& g_client = g_code[0]; // code whose calls are followed: the client's, and what draws and compiles for it
enum { MAIN, RENDER, HOLDER, FILES, NET, OTHER, KINDS }; static const char* const NAMES[] = {"main", "render", "holder", "files", "net", "other"}; // holder: has the lock of the drawing, and is neither of the two. files, net: the same for the lock of all files and that of all downloads, if it is still the same one at the next look
static const volatile DWORD* (*g_also[2])(); static DWORD g_had[2]; // who has these two now; null: not known
struct Thread { DWORD id = 0; HANDLE h = 0; DWORD teb = 0, top = 0; }; static Thread g_t[2], g_o[OTHERS]; static DWORD g_ids[2]; static int g_others, g_turn; static DWORD g_listed; static const volatile DWORD* g_lock; // g_t: main, render. g_o: the others that have the client's code on their stack. g_lock: the lock's owner
static int g_owned[4]; // looks in which the lock was held by main, render, another, nobody
struct Way { DWORD leaf, module, at[WAYS]; int n, count; float first, last, stop; }; static Way g_ways[KINDS][ROWS]; static int g_rows[KINDS], g_notes[KINDS], g_more[KINDS]; // module: where the innermost address belongs. at: from the inside out. stop: the longest until it stood
static CONTEXT g_ctx; static DWORD g_copy[COPY / 4]; static LONGLONG g_freq, g_heldMost, g_heldAll, g_stopMost; static double g_stood, g_standing; // held: how long threads stood, stop: how long until one did. g_stood: the last one, in ms. g_standing: the longest of this look
static unsigned g_held, g_frames, g_skipped, g_waited; /* waited: looks before which it took longer than the limit until the thread stood */ static double g_long; static double g_tooLong = 10; static int g_patience = 5, g_slow; static HANDLE g_end, g_thread;
struct Side { bool ok = false; double ran = 0, ready = 0; unsigned long long minor = 0, major = 0; char state = 0; }; // what Linux says of a thread so far, in ms
struct Frames { volatile LONG* head; LONGLONG (*at)(LONG); float (*ms)(LONG); volatile bool* on; int (*turn)(); std::string (*about)(int); void (*put)(const char*); Side (*side)(int, bool); }; static Frames g_f; // the ring of frames: how many so far, when one ended, how long it was. turn: the client's own number of the frame. about: the columns in front of a line, once the frame is over. side: of main (0) or render (1), or nothing; with true only the state
static Side g_side[2][2]; static int g_state[2][3]; static double g_sideAt[2]; // from when we look, and when the frame was over; looks in which it ran, slept, was held up
static void sides(int i, double at) { g_sideAt[i] = at; for (int k = 0; k < 2; k++) g_side[i][k] = g_f.side ? g_f.side(k, false) : Side(); }
static LONGLONG ticks() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static double ms(LONGLONG t) { return t * 1000. / g_freq; }

static bool open(Thread& t, DWORD id) { // where its stack ends, read while it stands, so that it cannot end meanwhile
    struct { LONG status; DWORD teb, id[2], mask; LONG a, b; } i = {}; typedef LONG (WINAPI *Query)(HANDLE, int, void*, ULONG, ULONG*); auto q = (Query)(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQueryInformationThread"); t = Thread(); if (!id || id == GetCurrentThreadId() || !q) return false;
    HANDLE h = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, FALSE, id); if (!h) return false; stand::Safe safe(20); if (!safe.ok || GetProcessIdOfThread(h) != GetCurrentProcessId() || q(h, 0, &i, sizeof i, 0) || !i.teb || SuspendThread(h) == (DWORD)-1) { CloseHandle(h); return false; }
    g_ctx.ContextFlags = CONTEXT_CONTROL; bool ok = GetThreadContext(h, &g_ctx); LONGLONG stands = ticks(); DWORD top = ok ? *(volatile DWORD*)(i.teb + 4) : 0, low = ok ? *(volatile DWORD*)(i.teb + 8) : 0; ok = ok && g_ctx.Esp >= low && g_ctx.Esp < top; ResumeThread(h); safe.over(); g_stood = ms(ticks() - stands);
    if (!ok) { CloseHandle(h); return false; } t.id = id; t.h = h; t.teb = i.teb; t.top = top; return true;
}
static void close(Thread& t) { if (t.h) CloseHandle(t.h); t = Thread(); }

static void code(const char* name) { // held, so that it cannot be unloaded while we read in it
    if (g_codes == 5) return; HMODULE m = 0; if (!GetModuleHandleExA(name ? 0 : GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, name, &m) || !m) return; auto b = (BYTE*)m; auto nt = (IMAGE_NT_HEADERS32*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); Code& c = g_code[g_codes++]; c = Code(); c.base = (DWORD)b; c.from = c.base + s->VirtualAddress; c.to = c.from + s->Misc.VirtualSize; if (name) { c.kept = m; lstrcpynA(c.name, name, sizeof c.name); if (char* d = strchr(c.name, '.')) *d = 0; }
}
static void letgo() { for (int i = 0; i < g_codes; i++) if (g_code[i].kept) FreeLibrary(g_code[i].kept); g_codes = 0; }
static bool called(DWORD a) { // is there a call right before it? Otherwise it is no return address
    const Code* k = 0; for (int i = 0; i < g_codes && !k; i++) if (a >= g_code[i].from + 7 && a < g_code[i].to) k = &g_code[i]; if (!k) return false; auto c = (const BYTE*)a - 7; if (c[2] == 0xE8) { DWORD t = a + *(const int*)(c + 3); return t >= k->from && t < k->to; }
    return (c[5] == 0xFF && (c[6] & 0x38) == 0x10) || (c[4] == 0xFF && (c[5] & 0xF8) == 0x50) || (c[1] == 0xFF && (c[2] & 0x38) == 0x10) || (c[3] == 0xFF && c[4] == 0x54);
}
static bool note(Thread& t, int who, float at, const volatile DWORD* owns = 0) { // owns: only if it still has this lock while it stands
    if (!t.h) return false; DWORD n = 0, from = 0; stand::Safe safe; if (!safe.ok) return false; /* a DLL is being loaded, or the game ends: this look is left out */ LONGLONG a = ticks(); if (SuspendThread(t.h) == (DWORD)-1) return false; // it has ended
    // ---- from here on it stands: nothing that could wait for it ----
    g_ctx.ContextFlags = CONTEXT_CONTROL | CONTEXT_INTEGER; bool ok = GetThreadContext(t.h, &g_ctx); LONGLONG stands = ticks(); ok = ok && (!owns || *owns == t.id); // it also waits until the thread really stands. One that is deep in Windows, at the disk or giving back memory, goes on with that and stops when it comes out: up to 0.3 s, which costs it nothing
    if (ok && g_ctx.Esp < t.top) { from = std::max((DWORD)g_ctx.Esp, (DWORD)*(volatile DWORD*)(t.teb + 8)) & ~3u; if (from < t.top) { n = std::min((DWORD)COPY, t.top - from) / 4; auto s = (volatile const DWORD*)from; for (DWORD i = 0; i < n; i++) g_copy[i] = s[i]; } } // never below what the stack has so far: there is the page that makes it grow
    ResumeThread(t.h); safe.over();
    // ---- and now it runs again ----
    LONGLONG held = ticks() - stands, stop = stands - a; g_stood = ms(held); g_standing = std::max(g_standing, g_stood); g_stopMost = std::max(g_stopMost, stop); g_waited += ms(stop) > g_tooLong; g_held++; g_heldAll += held; g_heldMost = std::max(g_heldMost, held); if (!ok || !n) return false;
    Way w; w.leaf = g_ctx.Eip; w.n = 0; w.count = 1; w.first = w.last = at; w.stop = (float)ms(stop); for (DWORD i = 0; i < n && w.n < WAYS; i++) if (called(g_copy[i])) w.at[w.n++] = g_copy[i];
    MEMORY_BASIC_INFORMATION m; w.module = VirtualQuery((void*)w.leaf, &m, sizeof m) && m.State == MEM_COMMIT ? (DWORD)m.AllocationBase : 0; g_notes[who]++;
    for (int i = 0; i < g_rows[who]; i++) { Way& o = g_ways[who][i]; if (o.module == w.module && o.n == w.n && !memcmp(o.at, w.at, w.n * 4)) { o.count++; o.last = at; o.stop = std::max(o.stop, w.stop); return true; } }
    if (g_rows[who] < ROWS) g_ways[who][g_rows[who]++] = w; else g_more[who]++; return true;
}
static std::string address(DWORD a) { char b[40]; for (int i = 0; i < g_codes; i++) if (a >= g_code[i].from && a < g_code[i].to) { if (i) snprintf(b, sizeof b, "%s+%lx", g_code[i].name, a - g_code[i].base); else snprintf(b, sizeof b, "%lx", a - g_client.base + 0x400000); return b; } return ""; } // the client's as a plain number, as in the docs, all others with the module
static std::string place(const Way& w) { // the innermost address, which may be anywhere
    char b[MAX_PATH + 24], f[MAX_PATH]; std::string s = address(w.leaf); if (!s.empty()) return s; if (!w.module || !GetModuleFileNameA((HMODULE)w.module, f, sizeof f)) return "?";
    char* n = strrchr(f, '\\'); n = n ? n + 1 : f; if (char* d = strrchr(n, '.')) *d = 0; for (char* p = n; *p; p++) if (*p == ',' || *p == ' ') *p = '_'; snprintf(b, sizeof b, "%s+%lx", n, w.leaf - w.module); return b;
}
static bool ours(HANDLE h) { DWORD a = 0; typedef LONG (WINAPI *Query)(HANDLE, int, void*, ULONG, ULONG*); auto q = (Query)(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQueryInformationThread"); return q && !q(h, 9, &a, sizeof a, 0) && a >= g_client.from && a < g_client.to; } // does it start in the client's code? Asked without stopping it. Those of the driver, of DXVK and of any other module do not
static void list() { // the client's other threads. Only one not known yet is stopped, once, to see where its stack ends
    for (int k = 0; k < 2; k++) if (!g_t[k].h) open(g_t[k], g_ids[k]); int left = 0; for (int i = 0; i < g_others; i++) { DWORD c = 0; if (GetExitCodeThread(g_o[i].h, &c) && c == STILL_ACTIVE) g_o[left++] = g_o[i]; else close(g_o[i]); } g_others = left; g_listed = GetTickCount();
    static DWORD ids[512]; int n = 0; HANDLE h = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0); if (h == INVALID_HANDLE_VALUE) return; auto known = [](DWORD id) { for (int i = 0; i < g_others; i++) if (g_o[i].id == id) return true; return id == GetCurrentThreadId() || id == g_ids[0] || id == g_ids[1]; };
    THREADENTRY32 e = {}; e.dwSize = sizeof e; for (BOOL o = Thread32First(h, &e); o && n < 512; o = Thread32Next(h, &e)) if (e.th32OwnerProcessID == GetCurrentProcessId() && !known(e.th32ThreadID)) ids[n++] = e.th32ThreadID; CloseHandle(h);
    for (int i = 0; i < n && g_others < OTHERS; i++) { HANDLE t = OpenThread(THREAD_QUERY_INFORMATION, FALSE, ids[i]); bool in = t && GetProcessIdOfThread(t) == GetCurrentProcessId() && ours(t); if (t) CloseHandle(t); if (!in) continue; g_stood = 0; if (open(g_o[g_others], ids[i])) g_others++; if (g_stood > g_tooLong) return; } // the rest in a minute
}
static void look(float at) {
    note(g_t[MAIN], MAIN, at); note(g_t[RENDER], RENDER, at); if (g_lock) { DWORD id = *g_lock; g_owned[!id ? 3 : id == g_t[0].id ? 0 : id == g_t[1].id ? 1 : 2]++; if (id && id != g_t[0].id && id != g_t[1].id) for (int i = 0; i < g_others; i++) if (g_o[i].id == id) note(g_o[i], HOLDER, at, g_lock); }
    for (int k = 0; k < 2; k++) { const volatile DWORD* l = g_also[k] ? g_also[k]() : 0; DWORD id = l ? *l : 0, had = g_had[k]; g_had[k] = id; if (id && id == had && id != g_t[0].id && id != g_t[1].id) for (int i = 0; i < g_others; i++) if (g_o[i].id == id) note(g_o[i], FILES + k, at, l); } // these are taken all the time, for a moment
    if (g_others) note(g_o[g_turn++ % g_others], OTHER, at);
}
static const char HEAD[] = "frame_ms,thread,seen,of,first_ms,last_ms,stop_ms,way\r\n"; // after the columns of about()
static void write(double lasted, const std::string& about) {
    std::string o; char b[200]; for (int k = 0; k < KINDS; k++) { std::sort(g_ways[k], g_ways[k] + g_rows[k], [](const Way& a, const Way& b) { return a.count > b.count; });
        auto head = [&](int seen, double first, double last, double stop) { snprintf(b, sizeof b, "%.0f,%s,%d,%d,%.0f,%.0f,%.1f,", lasted, NAMES[k], seen, g_notes[k], first, last, stop); o += about + b; };
        for (int i = 0; i < g_rows[k]; i++) { const Way& w = g_ways[k][i]; head(w.count, w.first, w.last, w.stop); o += place(w); for (int j = 0; j < w.n; j++) o += " " + address(w.at[j]); o += "\r\n"; } if (g_more[k]) { head(g_more[k], 0, lasted, 0); o += "more\r\n"; } }
    int all = g_owned[0] + g_owned[1] + g_owned[2] + g_owned[3]; static const char* const BY[] = {"main", "render", "another", "nobody"}; for (int i = 0; i < 4; i++) if (g_owned[i]) { snprintf(b, sizeof b, "%.0f,lock,%d,%d,0,%.0f,0,%s\r\n", lasted, g_owned[i], all, lasted, BY[i]); o += about + b; }
    for (int k = 0; k < 2; k++) if (const Side &x = g_side[0][k], &y = g_side[1][k]; x.ok && y.ok) { double all_ = g_sideAt[1] - g_sideAt[0], ran = y.ran - x.ran, ready = y.ready - x.ready; snprintf(b, sizeof b, "%.0f,%s_linux,%.0f,%.0f,%.0f,%.0f,0,ran %.1f ready %.1f asleep %.1f pages %llu disk %llu states R%d S%d D%d\r\n", lasted, NAMES[k], ready, std::max(1., all_), g_sideAt[0], g_sideAt[1], ran, ready, std::max(0., all_ - ran - ready), y.minor - x.minor, y.major - x.major, g_state[k][0], g_state[k][1], g_state[k][2]); o += about + b; } // seen: ms it was ready and got no processor; of: ms looked at
    if (!o.empty()) g_f.put(o.c_str());
}
static double usual(LONG h) { double s = 0; int n = std::min(h, (LONG)64); for (int i = 1; i <= n; i++) s += std::min(g_f.ms(h - i), 100.f); return n ? s / n : 0; }
static DWORD WINAPI run(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_HIGHEST); int minute = 0, count = 0; auto rest = [](double t) { return WaitForSingleObject(g_end, (DWORD)std::max(1., t)) == WAIT_TIMEOUT; }; // high: it hardly works, but should not be put aside while somebody stands
    for (;;) { LONG h = *g_f.head; double gone = h ? ms(ticks() - g_f.at(h - 1)) : 1e9, from = h ? std::max((double)g_from, 1.5 * usual(h)) : g_from; if (!*g_f.on || gone > LONGEST) { if (!rest(50)) return 0; continue; } if (gone < from) { if (!rest(from - gone + .5)) return 0; continue; }
        int now = (int)(GetTickCount() / 60000); if (now != minute) { minute = now; count = 0; } bool seeing = count < g_minute && g_slow < g_patience, cut = false; for (int k = 0; k < KINDS; k++) g_rows[k] = g_notes[k] = g_more[k] = 0; memset(g_owned, 0, sizeof g_owned); memset(g_had, 0, sizeof g_had); int turn = g_f.turn ? g_f.turn() : -1; memset(g_state, 0, sizeof g_state); sides(0, gone);
        while (*g_f.head == h && *g_f.on && (gone = ms(ticks() - g_f.at(h - 1))) < LONGEST) { LONGLONG a = ticks(); g_standing = 0; if (seeing) look((float)gone); if (g_f.side && gone > 60) for (int k = 0; k < 2; k++) { char s = g_f.side(k, true).state; if (s) g_state[k][s == 'R' ? 0 : s == 'D' ? 2 : 1]++; } double whole = ms(ticks() - a); if (seeing && g_standing > g_tooLong) { seeing = false; cut = true; g_slow++; } if (!rest(std::max({gone > 300 ? 5. : 1.5, 20 * g_standing, std::min(20 * whole, 50.)}))) return 0; } // a thread that was long in Windows does not make us blind for seconds; each stands for at most about a twentieth of the time, however slow the looking is
        if (*g_f.head == h) continue; sides(1, std::max(g_sideAt[0], (double)g_f.ms(h))); double lasted = g_f.ms(h); if (lasted < g_least) continue; if (!seeing && !cut) { g_skipped++; continue; } count++; g_frames++; g_long += lasted;
        LONGLONG over = ticks(); while (*g_f.head < h + 3 && ms(ticks() - over) < 40) if (!rest(1)) return 0; g_of = h; write(lasted, g_f.about ? g_f.about(turn) : ""); if (!cut && GetTickCount() - g_listed > 60000) list(); // the client notes its own times up to a frame later
    }
}
static void end() { for (auto& t : g_t) close(t); for (int i = 0; i < g_others; i++) close(g_o[i]); g_others = 0; letgo(); }
static bool start(const Frames& f, DWORD main, DWORD render, const volatile DWORD* lock = 0) { // from our own thread, which is neither of the two
    LARGE_INTEGER q; QueryPerformanceFrequency(&q); g_freq = q.QuadPart; g_f = f; g_lock = lock; letgo(); for (const char* n : {(const char*)0, "d3d11.dll", "dxgi.dll", "d3dcompiler_43.dll", "d3dcompiler_47.dll"}) code(n);
    g_held = g_frames = g_skipped = g_waited = 0; g_slow = 0; g_heldMost = g_heldAll = g_stopMost = 0; g_long = 0; g_ids[0] = main; g_ids[1] = render; bool a = open(g_t[0], main), c = open(g_t[1], render); if (!a && !c) { letgo(); return false; } list();
    g_end = CreateEventA(0, TRUE, FALSE, 0); g_thread = g_end ? CreateThread(0, 128 << 10, run, 0, STACK_SIZE_PARAM_IS_A_RESERVATION, 0) : 0; if (g_thread) return true; if (g_end) CloseHandle(g_end); g_end = 0; end(); return false;
}
static bool stop() { if (!g_thread) return true; SetEvent(g_end); if (WaitForSingleObject(g_thread, 5000) != WAIT_OBJECT_0) return false; CloseHandle(g_thread); CloseHandle(g_end); g_thread = g_end = 0; end(); return true; } // it always finishes a look first, so nobody is left standing
static void say(char* o, int size) { snprintf(o, size, "%u long frames written down in frames.csv, %u more left out (at most %d a minute). For it threads were stopped %u times and stood %.0f microseconds each, at most %.1f ms, together %.1f%% of those frames; until one stood it took up to %.0f ms, inside Windows or because the computer is busy%s", g_frames, g_skipped, g_minute, g_held, g_held ? ms(g_heldAll) * 1000 / g_held : 0, ms(g_heldMost), g_long > 0 ? 100 * ms(g_heldAll) / g_long : 0, ms(g_stopMost), g_slow >= g_patience ? ". It took too long too often, the computer is busy: nothing more is looked at" : ""); }
}
