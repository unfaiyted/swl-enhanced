// More columns for perf.csv, from the client's own statistics: it counts 29 numbers and 51 times in every frame, keeps the last 300 frames of each, and shows them to nobody. We read them, on a thread of our own.
// With them one long recording tells what goes with a falling frame rate (more to draw, more figures, more effects, memory of the graphics card, other programs, a slower processor) and what makes single frames long.
// One hook, on the function that opens a file for the UI: only there the client keeps no time.
#pragma once
#include "stutter.h"
extern "C" { void* swlpad_uiWas; }
namespace grow {
static const char HEAD[] = ",draws,states,tris,objects,figures,dynels,meshes,shaders,tex_mb,buffers_mb,targets,c_main_ms,c_render_ms,c_sync_ms,c_jobs_ms,c_flash_ms,c_step_ms,c_particles_ms,c_load_ms,c_gpuwait_ms,c_rest_ms,gpuwait_pct,particles,ui_loads,ui_load_ms,long,long_lost_ms,by_load,by_gpu,by_main,by_render,by_flash,by_jobs,by_shader,by_wait,worst_ms,worst_by,worst_main,worst_render,worst_load,worst_gpu,focus_pct,others_cores,wineserver_cores,calc_us,calc_cpu,store_mb";
// Sums since the last line: meshes, shaders, c_load_ms, ui_loads, ui_load_ms and from "long" to by_wait. The rest are means of a frame. What each one means: docs/perf-addon.md
enum { SIZE = 300, COLUMNS = 19, C_SHADERS = 7, C_MAIN = 11, C_RENDER = 12, C_JOBS = 14, C_FLASH = 15, C_LOAD = 18 };
struct Column { const char* name; bool real, sum; float by; }; // real: from the table of times. by: turns it into our unit
static const Column COLS[COLUMNS] = {{"DrawCalls", true, false, 1}, {"State Changes", true, false, 1}, {"Triangles per Frame", true, false, 1}, {"World Render Objects", false, false, 1}, {"Characters", false, false, 1}, {"SimpleDynels", false, false, 1}, {"Streamed Meshes", false, true, 1}, {"Shader Compilations", false, true, 1}, {"Used Texture Size", false, false, 1 / 1024.f},
    {"Used Vertex Buffer", false, false, 1 / 1024.f}, {"RT Pool Allocated VRAM", true, false, 1}, {"Main thread time", true, false, 1}, {"Render thread time", true, false, 1}, {"Thread Sync Time", true, false, 1}, {"Thread Job Wait", true, false, 1}, {"Scaleform Time", true, false, 1}, {"Step Time", true, false, 1}, {"Step Particles Time", true, false, 1}, {"Sync Loads Time", true, true, 1}};
static const volatile LONG *g_now, *g_cols[COLUMNS], *g_total, *g_particles; static const volatile float* g_query; static HANDLE g_thread; static CRITICAL_SECTION g_lock; static bool g_ready; static int g_last; static float g_asked; static LONGLONG g_sun; static stutter::Frame g_old[2];
static float g_gpu[SIZE], g_uiMs[SIZE]; static volatile LONG g_ui[SIZE], g_uiCount, g_opened; // for the same frames: waiting for the graphics card in ms, opening files for the UI in microseconds
static struct Sum { double col[COLUMNS] = {}, lost = 0, gpu = 0, rest = 0, ui = 0; int n = 0, late = 0, asked = 0, looks = 0, front = 0, by[stutter::CAUSES] = {}; stutter::Frame worst; } g_sum; struct Before { ULONGLONG busy = 0, own = 0, server = 0; DWORD at = 0; }; static Before g_before; static DWORD g_drawn;

// ---------- opening files for the UI ----------
static patch::Call g_calls[16]; static int g_callCount;
extern "C" __attribute__((used, force_align_arg_pointer)) unsigned swlpad_uiTime() { LARGE_INTEGER f, t; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&t); return (unsigned)(t.QuadPart / f.QuadPart * 1000000 + t.QuadPart % f.QuadPart * 1000000 / f.QuadPart); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_uiDone(unsigned from) { unsigned us = swlpad_uiTime() - from; LONG i = *g_now; if (us < 300 || i < 0 || i >= SIZE) return; InterlockedExchangeAdd(&g_ui[i], us); InterlockedIncrement(&g_uiCount); InterlockedIncrement(&g_opened); } // less than that: it was there already
__attribute__((naked)) static void onOpen() { __asm__(PATCH_IN "pushl $0; " PATCH_SAVE "call _swlpad_uiTime; movl %eax,160(%esp); " PATCH_LOAD "pushl 8(%esp); call *_swlpad_uiWas; " PATCH_SAVE "pushl 160(%esp); call _swlpad_uiDone; addl $4,%esp; " PATCH_LOAD "leal 4(%esp),%esp; " PATCH_OUT "ret $4"); }
static bool hook() { // every call of it
    using namespace patch; HMODULE m = tweak::client(); U8* f = only(m, "55 8B EC 83 E4 F8 81 EC B4 01 00 00 A1 ?? ?? ?? ?? 33 C4 89 84 24 B0 01 00 00 53 8B 5D 08 80 BB 00 01 00 00 00 56 57 0F 84 ?? ?? ?? ?? 83 BB F0 00 00 00 02"); if (!f) return false;
    Text t[8]; int n = texts(m, t, 8); g_callCount = 0; for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f) { if (g_callCount == 16) { g_callCount = 0; return false; } g_calls[g_callCount++] = {p, (void*)onOpen, f}; }
    swlpad_uiWas = f; for (int i = 0; i < g_callCount; i++) lead(g_calls[i]); return g_callCount > 0;
}
static bool unhook() { if (!g_callCount) return true; for (int i = 0; i < g_callCount; i++) patch::undo(g_calls[i]); g_callCount = 0; return patch::quiet(); }

// ---------- the client's statistics ----------
static bool find() { // the tables and the number of the frame, all from the one function that closes a frame
    using namespace patch; HMODULE m = tweak::client(); U8* p = only(m, "33 C9 8B 45 08 8B 30 8B 81 ?? ?? ?? ?? 8B 58 04 01 58 08 8D 50 04 33 DB 87 1A 83 C1 04 89 5C B0 0C 83 F9 74 72 DC EB 07 8D A4 24 00 00 00 00 8B B7 ?? ?? ?? ?? 8B 4D 08 8B 11 8D 9E CC 04 00 00 53 89 55 F8 FF 15");
    U8* c = only(m, "75 0C 09 3D ?? ?? ?? ?? 89 1D ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? F6 05"); U8* f = c ? target(c + 19) : 0; if (!p || !f || p < f || p > f + 0x400) return false;
    auto now = *(LONG**)(c + 10); if (*(LONG**)(c + 15) != now || !inside(now)) return false; auto ints = *(char***)(p + 9), reals = *(char***)(p + 49); if (!inside(ints, 0x74) || !inside(reals, 0xCC)) return false;
    auto look = [&](const char* name, bool real) { char** t = real ? reals : ints; for (int i = 0, n = real ? 0xCC / 4 : 0x74 / 4; i < n; i++) if (char* o = t[i]; inside(o, 12 + SIZE * 4)) if (char* s = *(char**)o; inside(s, 32) && !strcmp(s, name)) return (const volatile LONG*)(o + 12); return (const volatile LONG*)0; };
    for (int i = 0; i < COLUMNS; i++) g_cols[i] = look(COLS[i].name, COLS[i].real); g_total = look("Total Time", true);
    if (U8* q = only(m, "DF 2D ?? ?? ?? ?? 68 ?? ?? ?? ?? DC 0D ?? ?? ?? ?? DC 0D ?? ?? ?? ?? D9 5C 24 1C FF D6 D9 05 ?? ?? ?? ?? 68 ?? ?? ?? ?? D8 44 24 1C D9 1D ?? ?? ?? ?? FF D3 D9 05")) if (char* v = *(char**)(q + 31); inside(v - 4, 16)) if (char* s = *(char**)(v - 4); inside(s, 16) && !strcmp(s, "QueryWait")) g_query = (float*)v; // the same kind of thing, but in no table: it only grows, once a frame, just before the number of the frame goes up
    if (U8* q = only(m, "A1 ?? ?? ?? ?? 51 8B 0D ?? ?? ?? ?? 52 8B 15 ?? ?? ?? ?? 50 A1 ?? ?? ?? ?? 51 52 50")) if (inside(*(void**)(q + 15))) g_particles = *(LONG**)(q + 15); // drawn so far
    g_now = now; return g_total != 0;
}
static float value(int c, int i) { if (!g_cols[c]) return 0; LONG v = g_cols[c][i]; if (!COLS[c].real) return (float)v; float f; memcpy(&f, &v, 4); return f > -1e9f && f < 1e9f ? f : 0; }
static stutter::Frame frame(int i) { stutter::Frame f; LONG t = g_total[i]; memcpy(&f.total, &t, 4); if (!(f.total >= 0 && f.total < 1e6f)) f.total = 0; f.main = value(C_MAIN, i); f.render = value(C_RENDER, i); f.jobs = value(C_JOBS, i); f.flash = value(C_FLASH, i); f.load = value(C_LOAD, i); f.shaders = (int)value(C_SHADERS, i); return f; }
static void poll() { // every 10 ms, so that a long frame is alone in its turn and what only grows can be given to it
    static float usual; static int turn; bool often = turn++ % 25 == 0; int now = *g_now; if (now < 0 || now >= SIZE) return; int n = stutter::fresh(g_last, now, SIZE); bool front = false;
    if (often) { DWORD id = 0; GetWindowThreadProcessId(GetForegroundWindow(), &id); front = id == GetCurrentProcessId(); std::vector<float> all; for (int i = 0; i < SIZE; i++) if (float t = frame(i).total) all.push_back(t); usual = stutter::usual(all); }
    if (!n && !often) return; EnterCriticalSection(&g_lock); if (often) { g_sum.looks++; g_sum.front += front; }
    if (n && g_query) { float asked = *g_query, d = (asked - g_asked) / n; if (!(d >= 0 && d < 1e5f)) d = 0; g_asked = asked; LONGLONG sun = tweak::sunglow::g_waited; if (tweak::sunglow::g_freq) d += (float)((sun - g_sun) * 1e3 / tweak::sunglow::g_freq / n); /* the client counts this wait nowhere */ g_sun = sun; for (int k = 0; k < n; k++) g_gpu[(g_last + k) % SIZE] = d; }
    for (; n; n--, g_last = (g_last + 1) % SIZE) { g_sum.n++; for (int c = 0; c < COLUMNS; c++) g_sum.col[c] += value(c, g_last); stutter::Frame f = frame(g_last); f.gpu = g_gpu[g_last]; float ui = InterlockedExchange(&g_ui[g_last], 0) / 1000.f; g_uiMs[g_last] = ui; f.load += ui; g_sum.ui += ui; g_sum.gpu += f.gpu; g_sum.asked += f.gpu >= 1; g_sum.rest += f.total - std::max(f.main, f.render); /* also below 0: the client's times of one frame partly belong to its neighbour, over many it evens out */ // judged is the one before it, as its neighbour is known only now
        if (stutter::isLong(g_old[1].total, usual)) { stutter::Frame w = stutter::around(g_old[0], g_old[1], f, usual); g_sum.late++; g_sum.lost += w.total - usual; g_sum.by[stutter::cause(w)]++; if (w.total > g_sum.worst.total) g_sum.worst = w; } g_old[0] = g_old[1]; g_old[1] = f; }
    LeaveCriticalSection(&g_lock);
}
static DWORD WINAPI run(void* end) { while (WaitForSingleObject((HANDLE)end, 10) == WAIT_TIMEOUT) poll(); return 0; }
static bool start(HANDLE end) { if (!find()) return false; int now = *g_now; g_last = now < 0 || now >= SIZE ? 0 : now; g_asked = g_query ? *g_query : 0; g_drawn = g_particles ? *g_particles : 0; InitializeCriticalSection(&g_lock); g_ready = true; hook(); tweak::logwait::use(tweak::logwait::COUNTS, true); tweak::loadsign::use(tweak::loadsign::COUNTS, true); tweak::netlock::use(tweak::netlock::COUNTS, true); tweak::sunglow::use(tweak::sunglow::COUNTS, true); g_sun = tweak::sunglow::g_waited; g_thread = CreateThread(0, 0, run, end, 0, 0); return g_thread != 0; }

// ---------- the computer ----------
static ULONGLONG when(FILETIME f) { return ((ULONGLONG)f.dwHighDateTime << 32) | f.dwLowDateTime; }
// Under Wine, wineserver works for the game: for files, and for waiting that involves several programs. It is the one who opens files, so what is "self" to the system is wineserver. In 100 ns; 0: no Wine, or not to be seen.
static ULONGLONG server() {
    if (!tweak::wine()) return 0; /* on real Windows Z: can be a network drive, and a dead one answers after seconds */ HANDLE h = CreateFileA("Z:\\proc\\self\\stat", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return 0; char b[600]; DWORD n = 0; ReadFile(h, b, sizeof b - 1, &n, 0); CloseHandle(h); b[n] = 0;
    char* p = strstr(b, "(wineserver"); p = p ? strrchr(p, ')') : 0; unsigned long long u, k; return p && sscanf(p + 1, " %*c %*s %*s %*s %*s %*s %*s %*s %*s %*s %*s %llu %llu", &u, &k) == 2 ? (u + k) * 100000 : 0;
}
struct Load { double others = 0, server = 0; };
static Load load(Before& w = g_before) { // each who asks has a "before" of its own. processors kept busy since the last call: by everything but the game and its wineserver, and by that
    FILETIME a, b, idle, k, u; DWORD t = GetTickCount(); Load r; if (!GetSystemTimes(&idle, &k, &u)) return r; ULONGLONG busy = when(k) + when(u) - when(idle); if (!GetProcessTimes(GetCurrentProcess(), &a, &b, &k, &u)) return r; ULONGLONG own = when(k) + when(u), srv = server();
    if (w.at && t != w.at) { double ms = 1e4 * (t - w.at); if (srv && w.server) r.server = std::max(0., (double)(LONGLONG)(srv - w.server) / ms); r.others = std::max(0., ((double)(LONGLONG)(busy - w.busy) - (double)(LONGLONG)(own - w.own)) / ms - r.server); } w.busy = busy; w.own = own; w.server = srv; w.at = t; return r;
}
static double calc(int* cpu) { // on the processors the render thread may use
    struct { LONG status; void* teb; HANDLE id[2]; DWORD_PTR mask; LONG a, b; } info = {}; typedef LONG (WINAPI *Query)(HANDLE, int, void*, ULONG, ULONG*); auto q = (Query)GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQueryInformationThread"); DWORD_PTR old = 0;
    if (HANDLE t = tweak::g_render ? OpenThread(THREAD_QUERY_INFORMATION, FALSE, tweak::g_render) : 0) { if (q && q(t, 0, &info, sizeof info, 0) == 0 && info.mask) old = SetThreadAffinityMask(GetCurrentThread(), info.mask); CloseHandle(t); }
    double best = 1e9; LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); volatile unsigned x = 1; for (int r = 0; r < 5; r++) { QueryPerformanceCounter(&a); for (int i = 0; i < 20000; i++) x = x * 1664525u + 1013904223u; QueryPerformanceCounter(&b); best = std::min(best, (b.QuadPart - a.QuadPart) * 1e6 / f.QuadPart); }
    *cpu = (int)GetCurrentProcessorNumber(); if (old) SetThreadAffinityMask(GetCurrentThread(), old); return best;
}
static int line(char* o, int size) {
    Sum s; if (g_ready) { EnterCriticalSection(&g_lock); s = g_sum; g_sum = Sum(); LeaveCriticalSection(&g_lock); } int n = 0; auto add = [&](const char* f, auto v) { if (n < size) n += snprintf(o + n, size - n, f, v); };
    for (int c = 0; c < COLUMNS; c++) if (!g_cols[c] || !s.n) add("%s", ","); else { double v = s.col[c] * COLS[c].by / (COLS[c].sum ? 1 : s.n); add(v < 100 && COLS[c].real ? ",%.2f" : ",%.0f", v); }
    LONG opened = InterlockedExchange(&g_uiCount, 0); DWORD drawn = g_particles ? *g_particles : 0, more = drawn - g_drawn; g_drawn = drawn;
    if (!s.n) add("%s", ",,,,,,,,,,,,,,,,,,,,,,,"); else {
        if (g_query) { add(",%.2f", s.gpu / s.n); add(",%.2f", std::max(0., s.rest / s.n)); add(",%d", 100 * s.asked / s.n); } else { add(",,%.2f", std::max(0., s.rest / s.n)); add("%s", ","); } if (g_particles && more < 0x80000000u) add(",%.0f", (double)more / s.n); else add("%s", ",");
        if (g_callCount) { add(",%ld", opened); add(",%.0f", s.ui); } else add("%s", ",,"); add(",%d", s.late); add(",%.0f", s.lost); for (int v : s.by) add(",%d", v);
        add(",%.0f", s.worst.total); add(",%s", s.late ? stutter::NAMES[stutter::cause(s.worst)] : ""); add(",%.0f", s.worst.main); add(",%.0f", s.worst.render); add(",%.0f", s.worst.load); add(",%.0f", s.worst.gpu); add(",%d", s.looks ? 100 * s.front / s.looks : 0); }
    Load l = load(); add(",%.1f", l.others); if (g_before.server) add(",%.2f", l.server); else add("%s", ","); int cpu; add(",%.0f", calc(&cpu)); add(",%d", cpu); add(",%d", tweak::kept::g_on ? (int)(tweak::kept::g_bytes >> 20) : tweak::smallcache::held()); if (n >= size) *o = 0; return *o ? n : 0;
}
static bool stop() { bool ok = unhook(); ok = tweak::sunglow::use(tweak::sunglow::COUNTS, false) && ok; ok = tweak::logwait::use(tweak::logwait::COUNTS, false) && ok; ok = tweak::loadsign::use(tweak::loadsign::COUNTS, false) && ok; ok = tweak::netlock::use(tweak::netlock::COUNTS, false) && ok; if (g_thread) { if (WaitForSingleObject(g_thread, 3000) != WAIT_OBJECT_0) return false; CloseHandle(g_thread); g_thread = 0; } if (g_ready) { g_ready = false; DeleteCriticalSection(&g_lock); } return ok; }
}
